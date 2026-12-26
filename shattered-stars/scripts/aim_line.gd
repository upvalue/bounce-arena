extends Node3D
## Shows where a shot will go, up to and just past its first bounce. Off unless turned on in
## the debug options.

@export var length := 14.0
@export var length_after_bounce := 3.0
@export var width := 0.04

var _segments: Array[MeshInstance3D] = []


func _ready() -> void:
	top_level = true
	visible = DebugOptions.bullet_path
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(Bullets.PLAYER_COLOR, 0.35)
	var mesh := BoxMesh.new()
	mesh.material = material
	for i in 2:
		var segment := MeshInstance3D.new()
		segment.mesh = mesh
		segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(segment)
		_segments.append(segment)


func _physics_process(_delta: float) -> void:
	visible = DebugOptions.bullet_path
	if not visible:
		return
	var player: Node3D = get_parent()
	var from := Vector3(player.global_position.x, Bullets.HEIGHT, player.global_position.z)
	var direction := -player.global_basis.z
	var wall := _cast(from, direction, length)
	var end: Vector3 = wall.get("position", from + direction * length)
	_draw_segment(0, from, end)
	_segments[1].visible = not wall.is_empty() and not wall.normal.is_zero_approx()
	if _segments[1].visible:
		var bounced := direction.bounce(wall.normal)
		var start := end + bounced * 0.02
		var next := _cast(start, bounced, length_after_bounce)
		_draw_segment(1, start, next.get("position", start + bounced * length_after_bounce))


func _cast(from: Vector3, direction: Vector3, distance: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
			from, from + direction * distance, Bullets.WORLD_LAYER | Bullets.SHIELD_LAYER)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _draw_segment(index: int, from: Vector3, to: Vector3) -> void:
	var span := to - from
	if span.length() < 0.01:
		_segments[index].hide()
		return
	_segments[index].show()
	var facing := Basis.looking_at(span).scaled_local(Vector3(width, width, span.length()))
	_segments[index].global_transform = Transform3D(facing, (from + to) / 2.0)
