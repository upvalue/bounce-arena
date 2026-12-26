extends Node3D
## The goblin set in a dim ship room, under ordinary Godot lights, with bullets to check they stay easy to see.
##   godot --path . res://art/goblins/scene.tscn -- [--view=game] [--shots=/some/folder]
## Views: game (the game's camera), close, enemies, growths. Without --view, --shots saves all of them.

const SET := "res://assets/factions/goblins/"
const VIEWS := {
	"game": [Vector3(0, 17, 9), Vector3(0, 0, 0), 45.0],
	"close": [Vector3(-0.5, 7.5, 6.2), Vector3(-0.5, 0.3, 0.6), 45.0],
	"enemies": [Vector3(-0.6, 3.6, 7.6), Vector3(-0.6, 0.7, 2.6), 45.0],
	"growths": [Vector3(-3.5, 4.6, 2.2), Vector3(-3.5, 0.7, -4.0), 55.0],
}
# asset, x, z, turn in degrees (0 faces away from the camera)
const PLACES := [
	["grunt", -3.4, 2.6, 165], ["grunt", 3.6, 0.4, 100], ["grunt", 5.6, 3.4, 60], ["sporeback", -0.9, 2.4, 200], ["sporeback", 4.4, -2.6, 150],
	["puffcap", 1.6, 3.2, 170], ["puffcap", -7.4, 0.6, 250], ["mushroom_cluster", -5.6, 3.6, 0], ["mushroom_cluster", 7.8, -3.6, 120],
	["mushroom_cluster", -8.4, -2.4, 50], ["wall_growth", -3.4, -5.0, 180], ["wall_growth", 4.2, -5.0, 180], ["floor_growth", -4.6, -1.6, 20],
	["floor_growth", 2.0, -1.6, 140], ["burst_conduit", -7.6, -4.2, 180], ["overgrown_terminal", -0.2, -4.3, 180], ["scrap_barricade", -1.0, -0.9, 170],
	["spore_still", 7.0, 0.8, 230], ["totem", 1.8, -4.0, 180], ["spore_cloud", 0.9, 0.9, 0],
]
# colour, core, shape and brightness, as in art/hifi/hifi.gd
const BULLETS := {
	"shot": [Vector3(0.25, 0.72, 1.0), Vector3(0.93, 1.0, 1.0), 0],
	"bounced": [Vector3(1.0, 0.86, 0.06), Vector3(1.0, 1.0, 0.80), 1],
	"enemy": [Vector3(1.0, 0.13, 0.06), Vector3(1.0, 0.84, 0.78), 2],
}

var views := VIEWS
var places := PLACES
## x, z, scale, grow, fade
var pools := []
var player_at := Vector3(-2.2, 0, 4.4)


func _ready() -> void:
	var wanted := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() == 2:
			wanted[parts[0]] = parts[1]
	_room()
	for place: Array in places:
		var path: String = SET + "%s/%s.tscn" % [place[0], place[0]]
		if not ResourceLoader.exists(path):
			push_warning("Not made yet: " + place[0])
			continue
		var asset: Node3D = load(path).instantiate()
		add_child(asset)
		asset.position = Vector3(place[1], 0, place[2])
		asset.rotation.y = deg_to_rad(place[3])
	var marine: Node3D = load("res://assets/models/characters/marine.glb").instantiate()
	add_child(marine)
	marine.position = player_at
	for mesh: MeshInstance3D in marine.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = load("res://assets/models/characters/characters.tres")
	for b: Array in [["shot", 1.0, 0.5, 1, -1], ["bounced", 0.4, 1.4, 1, 0], ["enemy", 1.5, 1.4, -1, 0.3], ["shot", -4.4, -1.4, 0.3, -1],
			["bounced", -4.2, -2.2, 1, 1], ["enemy", 2.3, -1.8, 0, 1], ["bounced", 6.3, -3.0, 1, 0], ["enemy", -6.0, 2.4, 1, 0.2]]:
		_bullet(b)
	for i in pools.size():
		_pool(pools[i], fmod(i * 0.37, 1.0))
	var camera := Camera3D.new()
	add_child(camera)
	camera.current = true
	_aim(camera, wanted.get("view", "game"))
	if not wanted.has("shots"):
		return
	for i in 10:
		await get_tree().process_frame
	for view: String in ([wanted.view] if wanted.has("view") else views.keys()):
		_aim(camera, view)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s%s.png" % [wanted.shots, view, wanted.get("name", "")])
	get_tree().quit()


func _aim(camera: Camera3D, view: String) -> void:
	camera.fov = views[view][2]
	camera.look_at_from_position(views[view][0], views[view][1])


func _room() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.012, 0.016)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.6, 0.72)
	environment.ambient_light_energy = 0.3
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-1.05, 0.6, 0)
	key.light_color = Color(0.8, 0.86, 1.0)
	key.light_energy = 0.55
	key.shadow_enabled = true
	add_child(key)
	for lamp: Array in [[-6.5, -2.5, Color(1.0, 0.72, 0.45)], [6.5, 1.5, Color(1.0, 0.72, 0.45)], [0.5, -3.2, Color(0.75, 0.6, 0.85)]]:
		var light := OmniLight3D.new()
		light.position = Vector3(lamp[0], 2.4, lamp[1])
		light.light_color = lamp[2]
		light.light_energy = 1.6
		light.omni_range = 7.0
		add_child(light)
	_block(Vector3(0, -0.1, 0), Vector3(20, 0.2, 12), "deck", 0.25)
	_block(Vector3(0, 1.25, -5.25), Vector3(20.5, 2.5, 0.5), "panel", 0.33)
	_block(Vector3(-10, 1.25, 0), Vector3(0.5, 2.5, 11), "panel", 0.33)
	_block(Vector3(10, 1.25, 0), Vector3(0.5, 2.5, 11), "panel", 0.33)


func _block(at: Vector3, size: Vector3, surface: String, repeat: float) -> void:
	var box := BoxMesh.new()
	box.size = size
	var material: StandardMaterial3D = load("res://assets/materials/%s.tres" % surface).duplicate()
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * repeat
	box.material = material
	var node := MeshInstance3D.new()
	node.mesh = box
	node.position = at
	add_child(node)


func _bullet(b: Array) -> void:
	var look: Array = BULLETS[b[0]]
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (2.3 if b[0] == "shot" else 1.9)
	var material := ShaderMaterial.new()
	material.shader = load("res://art/hifi/shot.gdshader")
	material.render_priority = 10
	material.set_shader_parameter("colour", look[0])
	material.set_shader_parameter("core", look[1])
	material.set_shader_parameter("kind", look[2])
	material.set_shader_parameter("seed", b[1] * 1.7 + b[2])
	plane.material = material
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(b[1], 1.05, b[2])
	node.rotation.y = atan2(-b[3], -b[4])
	add_child(node)


func _pool(p: Array, seed_: float) -> void:
	var pool: MeshInstance3D = load(SET + "poison_pool/poison_pool.tscn").instantiate()
	add_child(pool)
	pool.position = Vector3(p[0], pool.position.y, p[1])
	pool.scale = Vector3(p[2], 1, p[2])
	pool.set_instance_shader_parameter("grow", p[3])
	pool.set_instance_shader_parameter("fade", p[4])
	pool.set_instance_shader_parameter("seed", seed_)
