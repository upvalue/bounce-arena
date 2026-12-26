extends Node3D
## The goblin warren with the camera and light the game would use, and a fight frozen in the middle of it.
##   godot --path . res://art/goblins/walk.tscn                          arrow keys move the camera
##   ... -- --shots=/some/folder [--view=game] [--time=1]             save pictures and quit; time=1 also measures speed

const GOBLINS := "res://assets/factions/goblins/"
const VIEWS := {
	# where the camera looks, its offset from there, field of view
	"game": [Vector3(0, 0, 0.6), Vector3(0, 17, 9), 45.0],
	"throne": [Vector3(0, 0.8, -6.6), Vector3(0, 8.6, 6.4), 45.0],
	"farm": [Vector3(10, 0.5, 0.4), Vector3(0, 9.4, 6.8), 45.0],
	"camp": [Vector3(-5.4, 0.5, -1.0), Vector3(0, 8.4, 6.0), 45.0],
	"close": [Vector3(0.6, 0.8, -2.0), Vector3(0, 5.6, 4.6), 40.0],
	"whole": [Vector3(1, 0, -0.5), Vector3(0, 27, 14), 45.0],
}

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	var wanted := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() == 2:
			wanted[parts[0]] = parts[1]
	_view(wanted.get("view", "game"))
	_fight()
	if not wanted.has("shots"):
		return
	for view: String in ([wanted.view] if wanted.has("view") else VIEWS.keys()):
		_view(view)
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.save_png("%s/%s.png" % [wanted.shots, view])
		picture.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		var viewport := get_viewport().get_viewport_rid()
		var count := func(what: int) -> int:
			return RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, what) \
					+ RenderingServer.viewport_get_render_info(viewport, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, what)
		print("VIEW ", view, " brightness ", snappedf(picture.get_pixel(0, 0).get_luminance(), 0.001),
				" draws ", count.call(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
				" triangles ", count.call(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	print("TEXTURE MEMORY MB ", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)
	get_tree().quit()


func _process(delta: float) -> void:
	var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	camera.position += Vector3(move.x, 0, move.y) * delta * 8.0


func _view(view: String) -> void:
	camera.fov = VIEWS[view][2]
	camera.look_at_from_position(VIEWS[view][0] + VIEWS[view][1], VIEWS[view][0])


func _fight() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOBLINS + "source/level_plan.json"))
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	var body: Node3D = player.get_node("Visual")
	player.remove_child(body)
	player.free()
	_stand(body, Vector3(plan.player[0], 0, plan.player[1]), Vector3(1, 0, -1))
	for i in plan.enemies.size():
		var foe: Array = plan.enemies[i]
		var model: Node3D = load(GOBLINS + "%s/%s.tscn" % [foe[0], foe[0]]).instantiate()
		_stand(model, Vector3(foe[1], 0, foe[2]), Vector3(plan.player[0] - foe[1], 0, plan.player[1] - foe[2]))
		if foe[0] != "puffcap":
			for leg in 2:
				var swing := sin(i + leg * PI)
				model.find_child(["LThigh", "RThigh"][leg], true, false).rotation.x = swing * 0.55 + 0.1
				model.find_child(["LShin", "RShin"][leg], true, false).rotation.x = -maxf(0.0, cos(i + leg * PI)) * 0.9 - 0.2
	_stand(load(GOBLINS + "spore_cloud/spore_cloud.tscn").instantiate(), Vector3(-2.6, 0, 3.6), Vector3.FORWARD)
	for b: Array in [[-0.2, .3, 1, -1, 0], [1.4, -1.4, 1, -1, 0], [-2.4, 4.0, -.4, 1, 0], [1.6, -3.4, -.5, 1, 2], [2.0, -1.7, -1, .9, 2], [-3.6, 1.5, 1, 0, 2],
			[10.2, 1.0, -1, 0, 2], [-3.4, 3.2, 1, .6, 1], [.6, 6.6, -.5, -1, 1], [4.6, -.8, -1, .5, 1], [-3.2, -4.6, 1, -.6, 1], [9.2, -2.4, .2, 1, 1], [-9.0, .4, 1, 0, 1]]:
		_bullet(b)


func _stand(model: Node3D, where: Vector3, facing: Vector3) -> void:
	add_child(model)
	model.position = where
	model.rotation.y = atan2(-facing.x, -facing.z)


## The bullets from art/hifi, to check that they stay the clearest things on screen.
func _bullet(b: Array) -> void:
	var looks := [[Vector3(0.25, 0.72, 1.0), Vector3(0.93, 1.0, 1.0)], [Vector3(1.0, 0.86, 0.06), Vector3(1.0, 1.0, 0.80)], [Vector3(1.0, 0.13, 0.06), Vector3(1.0, 0.84, 0.78)]]
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (2.3 if b[4] == 0 else 1.9)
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
