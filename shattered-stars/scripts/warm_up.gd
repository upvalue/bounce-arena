class_name WarmUp
extends Node3D
## Draws everything a game will need for a few frames behind a loading screen, then removes itself.
## The first time something is drawn, its shaders are compiled, which would otherwise freeze the
## game in the middle of a fight. Each scene only needs this once per launch.

const FRAMES := 4

static var _done: Dictionary[String, bool] = {}

var _frames_left := FRAMES


## Does nothing if everything has already been drawn.
static func run(arena: Arena, scenes: Array[PackedScene]) -> void:
	var needed: Array[PackedScene] = []
	for scene in scenes:
		if not _done.has(scene.resource_path):
			_done[scene.resource_path] = true
			needed.append(scene)
	if needed.is_empty():
		return
	var warm_up := WarmUp.new()
	warm_up.position = arena.player.position
	arena.add_child(warm_up)
	warm_up._add_cover()
	warm_up._add_bullet(arena.bullets.multimesh.mesh)
	# Shaders differ with and without a lamp nearby, so draw one of each.
	for i in needed.size():
		warm_up._add_copy(needed[i], Vector3(i * 1.5 - 3.0, 0.0, -3.0))
		warm_up._add_copy(needed[i], Vector3(i * 1.5 - 3.0, 0.0, 3.0))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.0, 4.0)
	lamp.omni_range = 5.0
	warm_up.add_child(lamp)


func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left <= 0:
		queue_free()


func _add_cover() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	var cover := ColorRect.new()
	cover.color = Color.BLACK
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)
	add_child(layer)


## Only the look matters: the copy doesn't act, collide or count as an enemy.
func _add_copy(scene: PackedScene, at: Vector3) -> void:
	var copy: Node3D = scene.instantiate()
	copy.process_mode = Node.PROCESS_MODE_DISABLED
	copy.position = at
	for group in copy.get_groups():
		copy.remove_from_group(group)
	add_child(copy)
	var visual := copy.get_node("Visual")
	if copy is Enemy or copy is Bomb:
		Wreckage.of(self).shatter(visual, 1.0) # also cuts up the model ahead of time
	if visual.has_method("attack"):
		visual.attack() # shows the muzzle flash


func _add_bullet(mesh: Mesh) -> void:
	var bullet := MultiMeshInstance3D.new()
	bullet.multimesh = MultiMesh.new()
	bullet.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	bullet.multimesh.use_colors = true
	bullet.multimesh.mesh = mesh
	bullet.multimesh.instance_count = 1
	bullet.multimesh.set_instance_transform(0, Transform3D(Basis(), Vector3.UP))
	bullet.multimesh.set_instance_color(0, Color.WHITE)
	bullet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bullet)
