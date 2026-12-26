extends Node3D
## The raiders and their arena, seen from the game's own camera, with a fight frozen in the middle of it.
##   godot --path . res://art/raiders/look.tscn                       arrow keys move the camera
##   SCENE=res://art/raiders/look.tscn sh art/shoot.sh /some/folder [--view=game]

const RAIDERS := "res://assets/factions/raiders/"
const SLUG := 0
const PELLET := 1
const LANCE := 2
const SHELL := 3
const VIEWS := {
	# where the camera looks, its offset from there, field of view
	"game": [Vector3(0, 0, 0), Vector3(0, 36, 17), 34.0],
	"lineup": [Vector3(0, 0.6, 40), Vector3(0, 9, 7), 45.0],
	"boss": [Vector3(5.4, 0.6, -0.4), Vector3(0, 9, 6.4), 40.0],
	"close": [Vector3(-3.4, 0.6, 0.6), Vector3(0, 9, 6.4), 45.0],
	"wall": [Vector3(-3.4, 0.6, -9.4), Vector3(0, 9, 7), 45.0],
}
const PLAYER_AT := Vector3(-1.0, 0, 3.0)
const BOSS_AT := Vector3(5.4, 0, -0.4)

var _shots: Array[Array] = []

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	var wanted := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() == 2:
			wanted[parts[0]] = parts[1]
	if ResourceLoader.exists(RAIDERS + "arena/arena.tscn"):
		add_child(load(RAIDERS + "arena/arena.tscn").instantiate())
	else:
		_plain_floor(Vector3.ZERO)
	_plain_floor(Vector3(0, 0, 40))
	_lineup()
	_fight()
	_view(wanted.get("view", "game"))
	if not wanted.has("shots"):
		return
	for view: String in (wanted.view.split(",") if wanted.has("view") else VIEWS.keys()):
		_view(view)
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.save_png("%s/%s.png" % [wanted.shots, view])
		picture.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		var viewport := get_viewport().get_viewport_rid()
		print("VIEW ", view, " brightness ", snappedf(picture.get_pixel(0, 0).get_luminance(), 0.001), " draws ",
				RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
				RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


func _process(delta: float) -> void:
	var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	camera.position += Vector3(move.x, 0, move.y) * delta * 8.0


func _view(view: String) -> void:
	camera.fov = VIEWS[view][2]
	camera.look_at_from_position(VIEWS[view][0] + VIEWS[view][1], VIEWS[view][0])


func _plain_floor(at: Vector3) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(24, 24)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.13, 0.13, 0.13)
	plane.material = grey
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = plane
	floor_mesh.position = at + Vector3(0, -0.01, 0)
	add_child(floor_mesh)


func _lineup() -> void:
	var x := -6.6
	for kind: String in ["gunhand", "scatter", "shield", "longshot", "lobber", "spinner"]:
		_stand(kind, Vector3(x, 0, 39), Vector3(0.5, 0, 1))
		_stand(kind, Vector3(x, 0, 42), Vector3(-0.3, 0, -1))
		x += 2.6
	_player(Vector3(8.6, 0, 40.5))


func _fight() -> void:
	_player(PLAYER_AT)
	_stand("broadside", BOSS_AT, Vector3(-0.6, 0, 1))
	for foe: Array in [["gunhand", -7.6, -2.2], ["gunhand", -6.0, -7.6], ["gunhand", 9.0, 5.0], ["gunhand", -9.0, 8.4], ["gunhand", -5.0, 8.6],
			["scatter", -4.6, 0.6], ["scatter", 1.0, 8.0], ["shield", 1.6, 5.6], ["shield", -2.0, -2.4], ["longshot", -10.0, -9.6], ["longshot", 9.8, 9.6],
			["lobber", 9.4, -7.6], ["spinner", -2.0, -7.0]]:
		var at := Vector3(foe[1], 0, foe[2])
		_stand(foe[0], at, PLAYER_AT - at)
	var burst := (PLAYER_AT - Vector3(-7.6, 0, -2.2)).normalized()
	for i in 3:
		_shoot(Vector3(-7.6, 0, -2.2) + burst * (2.4 + i), burst, SLUG)
	for i in 7: # the Scatter's fan
		var way := (PLAYER_AT - Vector3(1.0, 0, 8.0)).normalized().rotated(Vector3.UP, (i - 3) * 0.145)
		_shoot(Vector3(1.0, 0, 8.0) + way * 2.2, way, PELLET)
	for i in 9: # the Spinner's sweep
		var way := (PLAYER_AT - Vector3(-2, 0, -7)).normalized().rotated(Vector3.UP, 0.5 - i * 0.07)
		_shoot(Vector3(-2, 0, -7) + way * (2.0 + i * 0.85), way, SLUG)
	for i in 18: # the boss's spiral
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0 + (i / 6) * 0.35)
		_shoot(BOSS_AT + way * (2.6 + (i / 6) * 1.5), way, SLUG)
	_shoot(Vector3(2.4, 0, 1.0), Vector3(-1, 0, 0.5), SHELL)
	_shoot(Vector3(0.8, 0, 0.2), Vector3(-0.6, 0, 1), SHELL)
	_shoot(Vector3(-6.4, 0, -4.4), Vector3(0.7, 0, 1), LANCE)
	_shoot(Vector3(5.6, 0, 7.0), Vector3(-1, 0, -0.62), LANCE)
	for shot: Array in [[0.2, 2.2, 1, -0.4, 0], [2.0, 4.4, -0.4, -1, 1], [-4.0, 5.2, 1, 0.5, 1], [-6.8, 2.6, 1, -0.6, 1], [6.8, 1.6, -1, 0.3, 1]]:
		_own_shot(shot)
	var drawn: MultiMeshInstance3D = load(RAIDERS + "raider_shots/raider_shots.tscn").instantiate()
	add_child(drawn)
	drawn.multimesh = drawn.multimesh.duplicate()
	drawn.multimesh.instance_count = _shots.size()
	drawn.multimesh.visible_instance_count = -1
	for i in _shots.size():
		drawn.multimesh.set_instance_transform(i, Transform3D(Basis.looking_at(_shots[i][1]), _shots[i][0] + Vector3.UP * 1.2))
		drawn.multimesh.set_instance_color(i, Color("ff210f"))
		drawn.multimesh.set_instance_custom_data(i, Color(_shots[i][2], i * 0.37, 0, 0))


func _shoot(at: Vector3, way: Vector3, shape: int) -> void:
	_shots.append([at, way.normalized(), shape])


func _stand(kind: String, at: Vector3, facing: Vector3) -> void:
	var model: Node3D = load(RAIDERS + "%s/%s.tscn" % [kind, kind]).instantiate()
	add_child(model)
	model.position = at
	model.rotation.y = atan2(-facing.x, -facing.z)
	var step := at.x + at.z
	for i in 2:
		var thigh := model.find_child("*" + ["LThigh", "RThigh"][i], true, false) as Node3D
		if thigh != null and kind != "broadside":
			thigh.rotation.x = sin(step + i * PI) * 0.5
			(model.find_child("*" + ["LShin", "RShin"][i], true, false) as Node3D).rotation.x = -maxf(0.0, cos(step + i * PI)) * 0.8 - 0.1


func _player(at: Vector3) -> void:
	var marine := Node3D.new()
	marine.add_child(load("res://art/hifi/models/marine.glb").instantiate())
	add_child(marine)
	marine.position = at
	marine.rotation.y = -1.9
	for mesh: MeshInstance3D in marine.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var path := "res://assets/materials/%s.tres" % mesh.mesh.surface_get_material(i).resource_name
			if ResourceLoader.exists(path):
				mesh.set_surface_override_material(i, load(path))


## The player's own shots from art/hifi, to check that raiders' shots are never mistaken for them.
func _own_shot(b: Array) -> void:
	var looks := [[Vector3(0.25, 0.72, 1.0), Vector3(0.93, 1.0, 1.0)], [Vector3(1.0, 0.86, 0.06), Vector3(1.0, 1.0, 0.80)]]
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.1
	var m := ShaderMaterial.new()
	m.shader = load("res://art/hifi/shot.gdshader")
	m.render_priority = 10
	m.set_shader_parameter("colour", looks[b[4]][0])
	m.set_shader_parameter("core", looks[b[4]][1])
	m.set_shader_parameter("kind", b[4])
	m.set_shader_parameter("seed", b[0] * 1.7 + b[1])
	plane.material = m
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(b[0], 1.2, b[1])
	node.rotation.y = atan2(-b[2], -b[3])
	add_child(node)
