class_name WarningLine
extends Node3D
## A thin red line along the way a shot is about to go, round corners too.

const COLOR := Color(1.0, 0.13, 0.06)
const WIDTH := 0.06

var _segments: Array[MeshInstance3D] = []
var _material := StandardMaterial3D.new()


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hide()


## `strength` is how solid it is, 0 to 1.
func show_path(from: Vector3, direction: Vector3, bounces: int, strength: float) -> void:
	show()
	_material.albedo_color = Color(COLOR, strength)
	var at := Vector3(from.x, Bullets.HEIGHT, from.z)
	var way := Vector3(direction.x, 0.0, direction.z).normalized()
	var space := get_world_3d().direct_space_state
	for i in bounces + 1:
		var query := PhysicsRayQueryParameters3D.create(at, at + way * 40.0, Bullets.WORLD_LAYER)
		var wall := space.intersect_ray(query)
		var end: Vector3 = wall.get("position", at + way * 40.0)
		_draw(i, at, end)
		if wall.is_empty() or wall.normal.is_zero_approx():
			break
		way = way.bounce(wall.normal)
		at = end + way * 0.02


func _draw(index: int, from: Vector3, to: Vector3) -> void:
	if index >= _segments.size():
		var box := BoxMesh.new()
		box.material = _material
		var segment := MeshInstance3D.new()
		segment.mesh = box
		segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(segment)
		_segments.append(segment)
	var span := to - from
	_segments[index].visible = span.length() > 0.05
	if _segments[index].visible:
		_segments[index].global_transform = Transform3D(
				Basis.looking_at(span).scaled_local(Vector3(WIDTH, WIDTH, span.length())), (from + to) / 2.0)
