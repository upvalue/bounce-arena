extends Node3D
## The alien set in its arena, from the game's camera and light, with bullets to check they stay easy to see.
##   godot --path . res://art/aliens/scene.tscn -- [--view=game] [--shots=/some/folder]
## Views: game (a wave, from the game's camera), crowd (far more than the game allows at once), close, lineup, hatch, boss.
## Without --view, --shots saves all of them. Everything moves, so it also shows how the parts are meant to be used.

const SET := "res://assets/factions/aliens/"
# where the camera looks, its offset from there, field of view
const VIEWS := {
	"game": [Vector3.ZERO, Vector3(0, 36, 17), 34.0],
	"crowd": [Vector3.ZERO, Vector3(0, 36, 17), 34.0],
	"boss": [Vector3.ZERO, Vector3(0, 36, 17), 34.0],
	"hiding": [Vector3.ZERO, Vector3(0, 36, 17), 34.0],
	"hiding_close": [Vector3(0.6, 0.4, 3.4), Vector3(0, 11.5, 7.0), 46.0],
	"ink_stages": [Vector3.ZERO, Vector3(0, 36, 17), 34.0],
	"vanish": [Vector3(0, 0.4, -0.2), Vector3(0, 6.6, 4.6), 42.0],
	"close": [Vector3(-1.5, 0.4, 0.4), Vector3(0, 8.2, 6.4), 42.0],
	"lineup": [Vector3(0, 0.6, -0.2), Vector3(0, 6.4, 8.6), 42.0],
	"hatch": [Vector3(0, 0.4, 0), Vector3(0, 3.6, 4.6), 36.0],
	"mother": [Vector3(0, 0.9, 0), Vector3(0, 7.4, 7.4), 44.0],
	"corner": [Vector3(-7.0, 0.4, -7.0), Vector3(3.0, 8.0, 8.5), 46.0],
}
const PLAYER := Vector3(1.4, 0, 3.6)
# colour, core and shape, as in art/ship/walk.gd: your shot, your shot after a bounce, enemy fire
const LOOKS := [[Vector3(0.25, 0.72, 1.0), Vector3(0.93, 1.0, 1.0)], [Vector3(1.0, 0.86, 0.06), Vector3(1.0, 1.0, 0.80)],
		[Vector3(1.0, 0.13, 0.06), Vector3(1.0, 0.84, 0.78)]]

var _things: Node3D
var _moving: Array[Dictionary] = []
var _time := 0.0

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	var wanted := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() == 2:
			wanted[parts[0]] = parts[1]
	if ResourceLoader.exists(SET + "arena/arena.tscn"):
		add_child(load(SET + "arena/arena.tscn").instantiate())
	_show(wanted.get("view", "game"))
	if not wanted.has("shots"):
		return
	for view: String in ([wanted.view] if wanted.has("view") else VIEWS.keys()):
		_show(view)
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


func _show(view: String) -> void:
	camera.fov = VIEWS[view][2]
	camera.look_at_from_position(VIEWS[view][0] + VIEWS[view][1], VIEWS[view][0])
	if _things != null:
		_things.free()
	_moving.clear()
	_things = Node3D.new()
	add_child(_things)
	match view:
		"lineup":
			var x := -5.2
			for type: String in ["hatchling", "egg", "shard", "trine", "brooder", "spire"]:
				_add(type, Vector3(x, 0, 0.6), Vector3(x * 0.6, 0, 9))
				x += {"hatchling": 1.4, "egg": 1.6, "shard": 2.1, "trine": 2.6, "brooder": 2.7}.get(type, 0.0)
			_marine(Vector3(-3.0, 0, 2.6), Vector3(0.3, 0, -1))
		"hatch":
			for i in 4:
				var egg := _add("egg", Vector3(-1.95 + i * 1.3, 0, 0), Vector3(-1.95 + i * 1.3, 0, 9))
				_moving.pop_back()
				_open_egg(egg, [0.0, 0.25, 0.65, 1.0][i])
				if i == 3:
					_part(egg, "Yolk").hide()
			for at: Vector3 in [Vector3(1.4, 0, 1.0), Vector3(2.3, 0, 0.95), Vector3(2.7, 0, 0.1)]:
				_add("hatchling", at, Vector3(-3, 0, 5))
		"vanish":
			for i in 5:
				_cloak(_add("shard", Vector3(-3.6 + i * 1.8, 0, 1.0), Vector3(-3.6 + i * 1.8, 0, 9)), i / 4.0)
				_cloak(_add("hatchling", Vector3(-3.6 + i * 1.8, 0, -0.9), Vector3(-3.6 + i * 1.8, 0, 9)), i / 4.0)
		"ink_stages":
			# bursting out along the back, thinning away along the front, and the boss hidden in the middle
			for i in 3:
				_ink(Vector3(-7.2 + i * 7.2, 0, -7.0), 0.3).set_instance_shader_parameter("grow", [0.3, 0.6, 1.0][i])
				_ink(Vector3(-7.2 + i * 7.2, 0, 7.2), 0.3).set_instance_shader_parameter("fade", [0.3, 0.6, 0.85][i])
			_cloak(_add("matriarch", Vector3.ZERO, PLAYER), 1.0)
		"hiding", "hiding_close":
			_crowd({"egg": 5, "hatchling": 9, "shard": 2, "trine": 2, "brooder": 1}, 5)
			_add("brooder", Vector3(3.4, 0, 6.6), PLAYER)
			for at: Vector3 in [Vector3(2.4, 0, 8.2), Vector3(4.6, 0, 5.4), Vector3(4.9, 0, 7.8)]:
				_add("egg", at, PLAYER)
			for at: Vector3 in [Vector3(-1.4, 0, 2.2), Vector3(-0.4, 0, 0.6), Vector3(1.8, 0, 0.8), Vector3(-6.2, 0, -0.6)]:
				_cloak(_add("shard", at, PLAYER), 1.0)
			_ink(Vector3(3.2, 0, 6.2), 0.3)
			_ink(Vector3(-7.0, 0, -7.6), 0.8)
			_fight()
			for b: Array in [[4.0, 7.2, -.6, -1, 1], [2.0, 6.6, 1, -.4, 1], [5.6, 6.2, -1, -.2, 0], [3.4, 5.2, -1, -.6, 2], [-6.6, -8.0, 1, .6, 1], [-7.6, -6.4, .4, 1, 2]]:
				_bullet(b)
		"mother":
			_add("matriarch", Vector3.ZERO, Vector3(-2, 0, 8))
			_marine(Vector3(-3.6, 0, 2.8), Vector3(1, 0, -0.8))
		"boss":
			_add("matriarch", Vector3(0, 0, 0), PLAYER)
			_crowd({"egg": 7, "hatchling": 14, "shard": 3}, 3)
			_fight()
		"crowd":
			_crowd({"egg": 12, "hatchling": 60, "shard": 14, "trine": 8, "brooder": 5}, 7)
			_posts(4)
			_fight()
		_:
			_crowd({"egg": 5, "hatchling": 11, "shard": 3, "trine": 4, "brooder": 2}, 5)
			_posts(2)
			_fight()


func _process(delta: float) -> void:
	_time += delta
	for thing in _moving:
		_animate(thing.node, thing.type, _time + thing.offset)


## How each model is meant to move. The game's own scripts can copy from here.
func _animate(node: Node3D, type: String, time: float) -> void:
	match type:
		"hatchling", "shard":
			node.position.y = absf(sin(time * 14.0)) * 0.05
			node.rotation.z = sin(time * 14.0) * 0.10
		"trine":
			node.rotation.y = time * 3.0
		"egg":
			_part(node, "Yolk").scale = Vector3.ONE * (1.0 + 0.05 * sin(time * 5.0))
			_open_egg(node, 0.06 + 0.06 * sin(time * 5.0))
		"brooder":
			_part(node, "Sac").scale = Vector3.ONE * (1.0 + 0.04 * sin(time * 2.5))
			_swing_legs(node, time * 5.0)
		"spire":
			var open := maxf(0.0, sin(time * 1.6))
			for i in 3:
				_part(node, "Blade%d" % (i + 1)).rotation.x = -0.35 * open
			_part(node, "Throat").scale.y = 1.0 + 0.12 * open
		"matriarch":
			_swing_legs(node, time * 3.0)
			for side: String in ["L", "R"]:
				_part(node, "Sac" + side).scale = Vector3.ONE * (1.0 + 0.04 * sin(time * 2.0 + (0.0 if side == "L" else PI)))


func _swing_legs(node: Node3D, time: float) -> void:
	for i in 2:
		var legs: Node3D = _part(node, "LegsA" if i == 0 else "LegsB")
		legs.rotation.y = sin(time + i * PI) * 0.09
		legs.rotation.x = maxf(0.0, cos(time + i * PI)) * 0.05


func _open_egg(egg: Node3D, amount: float) -> void:
	for i in 3:
		_part(egg, "Petal%d" % (i + 1)).rotation.x = -1.3 * amount


func _add(type: String, at: Vector3, look_at_point: Vector3) -> Node3D:
	var node: Node3D = load(SET + "%s/%s.tscn" % [type, type]).instantiate()
	_things.add_child(node)
	node.position = at
	var way := look_at_point - at
	node.rotation.y = atan2(-way.x, -way.z)
	_moving.append({"node": node, "type": type, "offset": at.x * 1.7 + at.z * 2.3})
	return node


## Swaps in the hiding material and says how hidden it is. Put the usual material back by clearing the override.
func _cloak(model: Node3D, amount: float) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var usual: String = mesh.mesh.surface_get_material(0).resource_name
		mesh.material_override = load(SET + "materials/%s_cloak.tres" % usual)
		mesh.set_instance_shader_parameter("cloak", amount)


func _ink(at: Vector3, seed_number: float) -> MeshInstance3D:
	var cloud: MeshInstance3D = load(SET + "ink_cloud/ink_cloud.tscn").instantiate()
	_things.add_child(cloud)
	cloud.position = at
	cloud.set_instance_shader_parameter("seed", seed_number)
	cloud.set_instance_shader_parameter("player_at", PLAYER)
	return cloud


func _posts(count: int) -> void:
	for i in count:
		_add("spire", [Vector3(-9, 0, 0), Vector3(9, 0, 9), Vector3(0, 0, -9), Vector3(-9, 0, -9)][i], PLAYER)


func _crowd(counts: Dictionary, seed_number: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_number
	var taken: Array[Vector3] = [Vector3(0, 1.7, -5), Vector3(-4.6, 1.7, 2.8), Vector3(4.6, 1.7, 2.8), Vector3(6.6, 2.2, -4.2),
			Vector3(-6.6, 2.2, -4.2), Vector3(0, 2.2, 6.4), PLAYER + Vector3.UP * 1.4,
			Vector3(-9, 1.0, 0), Vector3(9, 1.0, 9), Vector3(0, 1.0, -9), Vector3(-9, 1.0, -9)]
	if counts.size() == 3:
		taken.append(Vector3(0, 3.2, 0))
	var types := counts.keys()
	types.reverse() # largest first
	for type: String in types:
		var radius: float = {"hatchling": 0.42, "egg": 0.6, "shard": 0.6, "trine": 1.0, "brooder": 1.2}[type]
		for i in counts[type]:
			for attempt in 60:
				var at := Vector3(random.randf_range(-9.8, 9.8), 0, random.randf_range(-9.8, 9.8))
				if taken.all(func(other: Vector3) -> bool: return Vector2(other.x - at.x, other.z - at.z).length() > radius + other.y):
					taken.append(at + Vector3.UP * radius)
					_add(type, at, PLAYER)
					break


func _marine(at: Vector3, way: Vector3) -> void:
	var player: Node3D = load("res://scenes/player.tscn").instantiate()
	var body: Node3D = player.get_node("Visual")
	player.remove_child(body)
	player.free()
	body.model = load("res://art/hifi/models/marine.glb")
	_things.add_child(body)
	body.position = at
	body.rotation.y = atan2(-way.x, -way.z)


func _fight() -> void:
	_marine(PLAYER, Vector3(-1, 0, -0.5))
	for b: Array in [[0.0, 1.8, -1, -.5, 0], [-2.0, .8, -1, -.5, 0], [3.4, -1.6, 1, -1, 0], [-4.2, 2.4, 1, .6, 1], [2.6, 6.2, -.5, -1, 1], [7.4, -2.0, -1, .5, 1],
			[-7.6, 6.8, 1, -.6, 1], [-1.2, -4.4, .2, 1, 1], [6.4, 1.2, -1, .2, 1], [-3.0, -1.8, 1, 1, 2], [5.2, -7.6, -.6, 1, 2]]:
		_bullet(b)


func _bullet(b: Array) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (2.3 if b[4] == 0 else 1.9)
	var material := ShaderMaterial.new()
	material.shader = load("res://art/hifi/shot.gdshader")
	material.render_priority = 10
	material.set_shader_parameter("colour", LOOKS[b[4]][0])
	material.set_shader_parameter("core", LOOKS[b[4]][1])
	material.set_shader_parameter("kind", b[4])
	material.set_shader_parameter("seed", b[0] * 1.7 + b[1])
	plane.material = material
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = Vector3(b[0], 1.2, b[1])
	node.rotation.y = atan2(-b[2], -b[3])
	_things.add_child(node)


func _part(node: Node3D, part: String) -> Node3D:
	return node.find_child(part, true, false)
