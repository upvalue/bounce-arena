extends Node3D
## The Star reliquary at a higher level of detail: modelled area, baked light, characters and bullets.
##   godot --path . res://art/hifi/hifi.tscn                      walk the camera with the arrow keys
##   ... -- --shots=/some/folder [--view=game] [--limit=1] [--pixel=2]   save pictures and quit

const HERE := "res://art/hifi/"
const VIEWS := {
	# where the camera looks, its offset from there, field of view
	"game": [Vector3(0, 0, 0.2), Vector3(0, 17, 9), 45.0],
	"close": [Vector3(-0.6, 0.7, 0.3), Vector3(0, 6.2, 5.0), 40.0],
	"apse": [Vector3(0, 0.6, -5.2), Vector3(0, 9.5, 7.4), 45.0],
	"west": [Vector3(-11.0, 0.3, -3.6), Vector3(0, 11, 6.5), 45.0],
	"east": [Vector3(10.6, 0.3, 0.2), Vector3(0, 10, 5.6), 45.0],
	"whole": [Vector3(0.5, 0, -1.2), Vector3(0, 25, 13), 45.0],
	"bullets": [Vector3(0.4, 0.9, 0.2), Vector3(0, 4.6, 2.9), 40.0],
}
const SHOT := {
	"shot": [Vector3(0.25, 0.72, 1.0), Vector3(0.93, 1.0, 1.0), 0, 0.5],
	"danger": [Vector3(1.0, 0.86, 0.06), Vector3(1.0, 1.0, 0.80), 1, 1.0],
	"enemy_shot": [Vector3(1.0, 0.13, 0.06), Vector3(1.0, 0.84, 0.78), 2, 0.55],
}

var stage := SubViewport.new()
var final := SubViewport.new()
var camera := Camera3D.new()
var materials: Array[ShaderMaterial] = []
var lamp_at: Array[Vector4] = []
var lamp_colour: Array[Vector4] = []
var shot_at: Array[Vector4] = []
var shot_colour: Array[Vector4] = []
var finish := ShaderMaterial.new()


func _ready() -> void:
	var wanted := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() == 2:
			wanted[parts[0]] = parts[1]
	for v: SubViewport in [stage, final]:
		v.size = Vector2i(1280, 800)
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
	stage.msaa_3d = Viewport.MSAA_4X
	finish.shader = load(HERE + "finish.gdshader")
	finish.set_shader_parameter("lut", load("res://art/hifi/textures/snap256.png"))
	finish.set_shader_parameter("limit", float(wanted.get("limit", "0")))
	finish.set_shader_parameter("pixel", float(wanted.get("pixel", "1")))
	_picture(final, stage, finish)
	_picture(self, final, null)
	stage.add_child(camera)

	_environment()
	_lamps("reliquary")
	_room("reliquary")
	_fight()
	_share_lights()
	_view(wanted.get("view", "game"))
	if not wanted.has("shots"):
		return
	for view: String in ([wanted.view] if wanted.has("view") else VIEWS.keys()):
		_view(view)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		final.get_texture().get_image().save_png("%s/%s%s.png" % [wanted.shots, view, wanted.get("name", "")])
	print("DRAWS ", RenderingServer.viewport_get_render_info(stage.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			" TRIANGLES ", RenderingServer.viewport_get_render_info(stage.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	get_tree().quit()


func _process(delta: float) -> void:
	var move := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	camera.position += Vector3(move.x, 0, move.y) * delta * 8.0


func _picture(parent: Node, from: SubViewport, material: Material) -> void:
	var shown := TextureRect.new()
	shown.texture = from.get_texture()
	if material == null:
		shown.set_anchors_preset(Control.PRESET_FULL_RECT)
	else:
		shown.size = Vector2(1280, 800)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.material = material
	parent.add_child(shown)


func _view(view: String) -> void:
	var v: Array = VIEWS[view]
	camera.fov = v[2]
	camera.look_at_from_position(v[0] + v[1], v[0])
	camera.current = true


func _environment() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.010, 0.018)
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_strength = 0.9
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 0.85
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var holder := WorldEnvironment.new()
	holder.environment = e
	stage.add_child(holder)
	var key := DirectionalLight3D.new() # moonlight from above; the only light with moving shadows
	key.rotation = Vector3(-1.02, 0.62, 0)
	key.light_color = Color(0.84, 0.86, 1.0)
	key.light_energy = 0.13
	key.shadow_enabled = true
	key.shadow_blur = 1.6
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 40.0
	stage.add_child(key)


func _lamps(room: String) -> void:
	for lamp: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(HERE + "models/%s.json" % room)):
		var at := Vector3(lamp.at[0], lamp.at[1], lamp.at[2])
		var c := Color(lamp.colour[0], lamp.colour[1], lamp.colour[2])
		lamp_at.append(Vector4(at.x, at.y, at.z, 0))
		lamp_colour.append(Vector4(c.r, c.g * c.g, c.b * c.b, lamp.watts * 0.014))
		_card(0, at, Vector2.ONE * (1.2 + lamp.watts * 0.014), c, 0.30)


## A soft picture on a card. Flat on the floor unless it turns itself.
func _card(kind: int, at: Vector3, size: Vector2, colour: Color, strength: float, turn := 0.0) -> MeshInstance3D:
	var mesh: PrimitiveMesh
	if kind == 0:
		mesh = QuadMesh.new()
	else:
		mesh = PlaneMesh.new()
	mesh.size = size
	var m := ShaderMaterial.new()
	m.shader = load(HERE + "soft.gdshader")
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("colour", Vector3(colour.r, colour.g, colour.b))
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("seed", at.x * 3.7 + at.z)
	m.render_priority = 5 if kind == 0 else 1
	mesh.material = m
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation.y = turn
	stage.add_child(node)
	return node


func _surface(name_: String, room: String) -> Material:
	var glows := {"void": [Vector3(.012, .010, .018), Vector3(.012, .010, .018)], "candle": [Vector3(1, .62, .25), Vector3(1, .95, .75)], "star": [Vector3(.55, .72, 1), Vector3(1, 1, 1)], "vial": [Vector3(.15, .8, .42), Vector3(.75, 1, .85)],
			"visor": [Vector3(.05, .5, .72), Vector3(.45, .95, 1)], "foe_light": [Vector3(.8, .22, .05), Vector3(1, .6, .3)], "ember": [Vector3(.9, .35, .05), Vector3(1, .85, .45)]}
	var m := ShaderMaterial.new()
	if glows.has(name_):
		m.shader = load(HERE + "glow.gdshader")
		m.set_shader_parameter("colour", glows[name_][0])
		m.set_shader_parameter("core", glows[name_][1])
		return m
	m.shader = load(HERE + "surface.gdshader")
	var path := HERE + "textures/" + name_
	m.set_shader_parameter("colour_map", load(path + "_a.png"))
	m.set_shader_parameter("normal_map", load(path + "_n.png"))
	m.set_shader_parameter("surface_map", load(path + "_m.png"))
	if ResourceLoader.exists(path + "_e.png"):
		m.set_shader_parameter("glow_map", load(path + "_e.png"))
		m.set_shader_parameter("glow_strength", 0.72)
	if not room.is_empty():
		m.set_shader_parameter("has_bake", 1.0)
		m.set_shader_parameter("baked", load(HERE + "textures/%s_light.png" % room))
	materials.append(m)
	return m


func _paint(root: Node, room := "") -> void:
	var made := {}
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var name_: String = node.mesh.surface_get_material(i).resource_name
			if not made.has(name_):
				made[name_] = _surface(name_, room)
			node.set_surface_override_material(i, made[name_])
	for m: Material in made.values():
		if room.is_empty() and m is ShaderMaterial:
			m.set_shader_parameter("ambient", Vector3(0.075, 0.075, 0.095))


func _room(room: String) -> void:
	var body: Node3D = (load(HERE + "models/%s.glb" % room) as PackedScene).instantiate()
	stage.add_child(body)
	_paint(body, room)
	for m in materials:
		m.set_shader_parameter("exposure", 0.8)
	_card(4, Vector3(0, 0.22, -1), Vector2(34, 24), Color(0.40, 0.42, 0.55), 0.06)
	for b: Array in [[1.1, -1.2, 1.5, .4], [-3.4, 0.9, 1.1, 2.], [3.3, 1.6, 1.8, 1.2], [-9.2, -.9, 1.6, 0.], [10.2, .3, 1.7, 3.]]:
		_card(2, Vector3(b[0], 0.014, b[1]), Vector2.ONE * b[2] * 1.5, Color(0.17, 0.012, 0.012), 0.88, b[3])
	for b: Array in [[-1.0, -2.3, 1.6], [2.9, -0.7, 1.2], [5.6, 2.6, 1.7], [-5.8, 1.0, 1.5]]:
		_card(3, Vector3(b[0], 0.013, b[1]), Vector2.ONE * b[2] * 1.4, Color.BLACK, 0.7)


func _fight() -> void:
	_character("marine", Vector3(-1.9, 0, 1.0), Vector3(1, 0, -0.45), 0.6)
	_character("clawer", Vector3(0.9, 0, 0.9), Vector3(-1, 0, 0.05), 0.0)
	_character("clawer", Vector3(-5.6, 0, -0.5), Vector3(1, 0, 0.35), 2.2)
	_character("clawer", Vector3(0.4, 0, 4.2), Vector3(-0.35, 0, -1), 1.1)
	_character("gunman", Vector3(4.9, 0, -0.3), Vector3(-1, 0, 0.1), 0.4)
	_character("gunman", Vector3(5.9, 0, 4.0), Vector3(-1, 0, -0.35), 2.6)
	_character("gunman", Vector3(0.7, 0, -4.6), Vector3(-0.3, 0, 1), 1.7)
	_character("gunman", Vector3(11.4, 0, -0.3), Vector3(-1, 0, 0), 1.0)
	_character("clawer", Vector3(-12.6, 0, -2.6), Vector3(0.2, 0, 1), 0.4)
	for b: Array in [[-0.2, 0.05, 1, -.45], [1.7, -0.85, 1, -.45], [3.9, -1.8, 1, -.45], [-0.9, 2.9, .3, 1], [3.4, 1.4, 1, .3]]:
		_bullet(b, "shot")
	for b: Array in [[3.3, .1, -1, .1], [2.6, 2.2, -1, -.3], [0.0, -2.0, -.3, 1], [-0.7, -3.0, -.4, 1], [4.0, 3.5, -1, -.35],
			[-3.7, 2.0, 1, -.2], [9.2, -.3, -1, 0], [2.3, -.1, -1, .4]]:
		_bullet(b, "enemy_shot")
	for b: Array in [[-3.3, -1.2, 1, 1], [-0.1, 2.4, -1, .4], [3.1, -3.7, 0, 1], [6.6, 0.9, 0, 1], [-6.4, 1.7, 0, 1],
			[-3.0, 4.8, 1, 0], [-9.4, -0.8, 1, 0], [2.4, 0.6, 1, .3]]:
		_bullet(b, "danger")


func _bullet(b: Array, kind: String) -> void:
	var look: Array = SHOT[kind]
	var at := Vector3(b[0], 1.05, b[1])
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.3, 2.3) if kind == "shot" else Vector2(1.9, 1.9)
	var m := ShaderMaterial.new()
	m.shader = load(HERE + "shot.gdshader")
	m.render_priority = 10
	m.set_shader_parameter("colour", look[0])
	m.set_shader_parameter("core", look[1])
	m.set_shader_parameter("kind", look[2])
	m.set_shader_parameter("seed", b[0] * 1.7 + b[1])
	plane.material = m
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.position = at
	node.rotation.y = atan2(-b[2], -b[3])
	stage.add_child(node)
	var c: Vector3 = look[0]
	shot_at.append(Vector4(at.x, 0.75, at.z, 0))
	shot_colour.append(Vector4(c.x * c.x, c.y * c.y, c.z * c.z, look[3]))
	if kind == "danger":
		_shards(at, b[0] * 3.1 + b[1], Vector3(b[2], 0, b[3]).normalized())


## The bounced shot has come apart: a burning core with broken pieces of its shell flying round it,
## and crumbs along the way it came.
func _shards(at: Vector3, seed_: float, way: Vector3) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(seed_)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# a sharp-edged sliver of thick glass
	var sliver := func(from: Vector3, out: Vector3, long: Vector3, size: float) -> void:
		var side := out.cross(long).normalized()
		var corners := [from + long * size, from + side * size * dice.randf_range(0.28, 0.5) + long * size * dice.randf_range(-0.2, 0.3),
				from - long * size * dice.randf_range(0.5, 0.8), from - side * size * dice.randf_range(0.28, 0.5) + long * size * dice.randf_range(-0.3, 0.2)]
		var peaks := [from + out * size * 0.22, from - out * size * 0.16]
		for i in 4:
			for peak: Vector3 in peaks:
				var tri := [corners[i], corners[(i + 1) % 4], peak]
				var n: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
				if n.dot((tri[0] + tri[1] + tri[2]) / 3.0 - from) < 0.0:
					n = -n
				else:
					tri.reverse()
				for v: Vector3 in tri:
					st.set_normal(n)
					st.add_vertex(v)
	var tilt := Basis.from_euler(Vector3(dice.randf_range(-0.4, 0.4), 0, dice.randf_range(-0.4, 0.4)))
	for i in 8:
		var turn := i * TAU / 8.0 + dice.randf_range(-0.2, 0.2)
		var out := tilt * Vector3(cos(turn), dice.randf_range(-0.25, 0.45), sin(turn)).normalized()
		var long := (out.cross(Vector3.UP).normalized() * dice.randf_range(0.5, 1.0) + out * dice.randf_range(0.2, 1.1)).normalized()
		sliver.call(out * dice.randf_range(0.27, 0.40), out.cross(long).cross(long).normalized(), long, dice.randf_range(0.12, 0.21))
	for i in 8:
		var from := -way * (0.48 + i * 0.15) + Vector3(dice.randfn(0, 0.08), dice.randfn(0, 0.05), dice.randfn(0, 0.08))
		var long := Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized()
		sliver.call(from, long.cross(Vector3(0.3, 0.8, 0.5)).normalized(), long, 0.085 - i * 0.007)
	var m := ShaderMaterial.new()
	m.shader = load(HERE + "glow.gdshader")
	m.set_shader_parameter("colour", Vector3(1.0, 0.84, 0.04))
	m.set_shader_parameter("core", Vector3(1.0, 1.0, 0.70))
	m.set_shader_parameter("root", 0.42)
	m.render_priority = 11
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = m
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(node)


func _character(model: String, at: Vector3, facing: Vector3, step: float) -> void:
	var body: Node3D = (load(HERE + "models/%s.glb" % model) as PackedScene).instantiate()
	stage.add_child(body)
	body.position = at
	body.rotation.y = atan2(-facing.x, -facing.z)
	var first := materials.size()
	_paint(body)
	for i in range(first, materials.size()):
		materials[i].set_shader_parameter("rim", Vector3(0.10, 0.26, 0.34) if model == "marine" else Vector3(0.24, 0.10, 0.07))
	_card(1, at + Vector3(0, 0.02, 0), Vector2.ONE * 1.5, Color.BLACK, 0.8)
	var torso := body.find_child("*Torso", true, false) as Node3D
	torso.rotation.x = -0.42 if model == "clawer" else -0.12
	for i in 2:
		var swing := sin(step + i * PI)
		var thigh := body.find_child(["*LThigh", "*RThigh"][i], true, false) as Node3D
		var shin := body.find_child(["*LShin", "*RShin"][i], true, false) as Node3D
		var arm := body.find_child(["*UpperArm", "*UpperArm_001"][i], true, false) as Node3D
		thigh.rotation.x = swing * 0.7 + 0.1
		shin.rotation.x = -maxf(0.0, cos(step + i * PI)) * 1.0 - 0.3
		if arm != null:
			arm.rotation = Vector3(0.9 - swing * 0.5, 0, (-0.22 if i == 0 else 0.22))


func _share_lights() -> void:
	while lamp_at.size() < 16:
		lamp_at.append(Vector4(0, -99, 0, 0)); lamp_colour.append(Vector4.ZERO)
	while shot_at.size() < 24:
		shot_at.append(Vector4(0, -99, 0, 0)); shot_colour.append(Vector4.ZERO)
	for m in materials:
		m.set_shader_parameter("lamp_at", lamp_at)
		m.set_shader_parameter("lamp_colour", lamp_colour)
		m.set_shader_parameter("shot_at", shot_at)
		m.set_shader_parameter("shot_colour", shot_colour)
