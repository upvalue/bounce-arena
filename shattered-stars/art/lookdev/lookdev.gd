extends Node3D
## Stages the same busy fight in each look, and saves pictures.
##   godot --path . res://art/lookdev/lookdev.tscn -- --look=reliquary
##   ... -- --shots=/some/folder            every look, every view
##   ... -- --shots=/some/folder --look=drowned --view=game --visitors=reliquary

const ROOM := Vector2(20, 14)
const TALL := 2.0
const VIEWS := {
	# where the camera looks, its offset from there, field of view
	"game": [Vector3(0, 0, 0.3), Vector3(0, 17, 9), 45.0],
	"turned": [Vector3(0, 0, 0), Vector3(8.6, 17, 11.0), 45.0],
	"close": [Vector3(-1.6, 0.6, 0.2), Vector3(0, 6.2, 5.0), 40.0],
}

var look: Dictionary
var visitors := "" # another faction that supplies half the enemies
var stage: SubViewport
var world: Node3D
var ramps: Texture2D
var camera := Camera3D.new()


func _ready() -> void:
	# A fixed 1280x800 picture, whatever size the window is.
	var frame := SubViewport.new()
	frame.size = Vector2i(1280, 800)
	frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(frame)
	stage = frame
	var shown := TextureRect.new()
	shown.texture = frame.get_texture()
	shown.set_anchors_preset(Control.PRESET_FULL_RECT)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(shown)
	stage.add_child(camera)
	var wanted := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() == 2:
			wanted[parts[0]] = parts[1]
	visitors = wanted.get("visitors", "")
	var names: Array = [wanted.look] if wanted.has("look") else Looks.ALL.keys()
	if not wanted.has("shots"):
		_build(names[0])
		_view(wanted.get("view", "game"))
		return
	for look_name: String in names:
		_build(look_name)
		for view: String in ([wanted.view] if wanted.has("view") else VIEWS.keys()):
			_view(view)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			stage.get_texture().get_image().save_png(
					"%s/%s%s_%s.png" % [wanted.shots, look_name, "" if visitors.is_empty() else "_with_" + visitors, view])
	get_tree().quit()


func _view(view: String) -> void:
	var v: Array = VIEWS[view]
	camera.fov = v[2]
	camera.look_at_from_position(v[0] + v[1], v[0])
	camera.current = true


func _build(look_name: String) -> void:
	if world != null:
		world.free()
	world = Node3D.new()
	stage.add_child(world)
	look = Looks.ALL[look_name]
	ramps = _ramps()
	_environment()
	_room(look_name)
	_fight(look_name)
	_screen(look_name)


## The look's four palette rows, as the world shader wants them.
func _ramps() -> ImageTexture:
	var palette: Image = preload("res://art/lookdev/textures/palette.png").get_image()
	var image := Image.create(16, 4, false, Image.FORMAT_RGB8)
	for y in 4:
		for x in 16:
			image.set_pixel(x, y, palette.get_pixel(x, look.rows[y]))
	return ImageTexture.create_from_image(image)


func _environment() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(look.background)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(look.ambient[0])
	e.ambient_light_energy = look.ambient[1]
	var holder := WorldEnvironment.new()
	holder.environment = e
	world.add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.95, 0.6, 0)
	sun.light_color = Color(look.sun[0])
	sun.light_energy = look.sun[1]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	world.add_child(sun)
	var c := ROOM / 2.0 - Vector2(2.2, 1.2)
	for at: Array in [[Vector3(-c.x, 2.0, -c.y), 0], [Vector3(c.x, 2.0, -c.y), 1],
			[Vector3(-c.x, 2.0, c.y), 1], [Vector3(c.x, 2.0, c.y), 0], [Vector3(0, 2.0, -c.y), 0]]:
		var lamp := OmniLight3D.new()
		lamp.position = at[0]
		lamp.light_color = Color(look.lamps[at[1]])
		lamp.light_energy = look.lamp_energy
		lamp.omni_range = 7.5
		lamp.omni_attenuation = 1.2
		world.add_child(lamp)


func _material(texture: String, row: int, second := 1, shift := 0.0, glow := Color.BLACK) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/lookdev/world.gdshader")
	m.set_shader_parameter("detail", load("res://art/lookdev/textures/%s.png" % texture))
	m.set_shader_parameter("ramps", ramps)
	m.set_shader_parameter("row", row)
	m.set_shader_parameter("second_row", second)
	m.set_shader_parameter("value_shift", shift)
	m.set_shader_parameter("glow", glow)
	if texture == "trim":
		m.set_shader_parameter("slide", Vector2(1.0, 1.0))
	return m


## A box with cut-off edges. The cut catches the light, which is what makes it look heavy.
func _chunk(at: Vector3, size: Vector3, cut: float, material: Material, turn := 0.0) -> MeshInstance3D:
	var h := size / 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# point on the face along `axis` at the corner given by signs
	var p := func(s: Vector3, axis: int) -> Vector3:
		var v := Vector3(s.x * h.x, s.y * h.y, s.z * h.z)
		for i in 3:
			if i != axis:
				v[i] -= s[i] * cut
		return v
	var face := func(points: Array) -> void:
		var n: Vector3 = (points[1] - points[0]).cross(points[2] - points[0]).normalized()
		var middle := Vector3.ZERO
		for q: Vector3 in points:
			middle += q
		if n.dot(middle) < 0.0:
			n = -n
		else:
			points.reverse() # Godot's front faces are clockwise
		for i in range(1, points.size() - 1):
			for q: Vector3 in [points[0], points[i], points[i + 1]]:
				st.set_normal(n)
				st.add_vertex(q)
	var signs := [-1.0, 1.0]
	for axis in 3:
		var b := (axis + 1) % 3
		var c := (axis + 2) % 3
		for s: float in signs:
			var quad := []
			for pair: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var corner := Vector3.ZERO
				corner[axis] = s; corner[b] = pair.x; corner[c] = pair.y
				quad.append(p.call(corner, axis))
			face.call(quad)
			for t: float in signs: # the edge between this axis and the next one
				var one := Vector3.ZERO
				one[axis] = s; one[b] = t; one[c] = -1.0
				var two := one
				two[c] = 1.0
				face.call([p.call(one, axis), p.call(two, axis), p.call(two, b), p.call(one, b)])
	for x: float in signs:
		for y: float in signs:
			for z: float in signs:
				var corner := Vector3(x, y, z)
				face.call([p.call(corner, 0), p.call(corner, 1), p.call(corner, 2)])
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = material
	node.position = at
	node.rotation.y = turn
	world.add_child(node)
	return node


func _room(look_name: String) -> void:
	var floor_material := _material(look.textures[0], 0, 1, -0.06)
	var wall := _material(look.textures[1], 0)
	var trim := _material("trim", look.trim_row, 1, -0.1)
	var dark := _material("trim", 0, 1, -0.25)
	var lit := _material("trim", 3, 3, 0.2, Color(look.glow))
	_chunk(Vector3(0, -0.5, 0), Vector3(ROOM.x + 6, 1, ROOM.y + 6), 0.01, floor_material)
	for side: Array in [[Vector3(0, 0, -1), ROOM.x, ROOM.y], [Vector3(0, 0, 1), ROOM.x, ROOM.y],
			[Vector3(-1, 0, 0), ROOM.y, ROOM.x], [Vector3(1, 0, 0), ROOM.y, ROOM.x]]:
		var out: Vector3 = side[0]
		var along := Vector3(absf(out.z), 0, absf(out.x))
		var place := func(a: float, y: float, depth: float) -> Vector3:
			return along * a + Vector3(0, y, 0) + out * (side[2] / 2.0 + depth)
		var box := func(a: float, y: float, d: float) -> Vector3:
			return along * a + Vector3(0, y, 0) + out.abs() * d
		var length: float = side[1]
		_chunk(place.call(0, TALL / 2, 0.75), box.call(length + 3.0, TALL, 1.1), 0.05, wall)
		_chunk(place.call(0, 0.2, 0.15), box.call(length, 0.4, 0.5), 0.14, trim)
		_chunk(place.call(0, TALL, 0.75), box.call(length + 3.0, 0.35, 1.3), 0.12, dark)
		var bays := int(length / 3.3)
		var gap := length / bays
		for i in bays + 1:
			var a := -length / 2.0 + i * gap
			_chunk(place.call(a, TALL / 2 + 0.15, 0.45), box.call(0.75, TALL + 0.5, 0.9), 0.16, trim)
			if i < bays:
				_bay(look_name, place, box, a + gap / 2.0, gap, lit, trim, dark)
	_floor_feature(look_name, trim, dark, lit)
	for c: Array in [[Vector3(1.2, 0, -2.9), Vector3(2.5, 1.6, 2.2)], [Vector3(2.2, 0, 3.6), Vector3(3.8, 1.6, 1.5)],
			[Vector3(-6.2, 0, 3.9), Vector3(1.6, 1.6, 1.6)], [Vector3(-5.4, 0, -4.2), Vector3(1.5, 1.6, 1.5)]]:
		_cover(look_name, c[0], c[1], trim, dark, lit)


func _bay(look_name: String, place: Callable, box: Callable, a: float, gap: float,
		lit: Material, trim: Material, dark: Material) -> void:
	match look_name:
		"slagworks": # furnace slots behind bars
			_chunk(place.call(a, 0.95, 0.24), box.call(gap * 0.42, 0.5, 0.12), 0.02, lit)
			for i in 4:
				_chunk(place.call(a + (i - 1.5) * gap * 0.12, 0.95, 0.12), box.call(0.12, 0.8, 0.14), 0.03, dark)
		"drowned": # pipes and a round port
			for y: float in [0.75, 1.05]:
				_chunk(place.call(a, y, 0.1), box.call(gap, 0.18, 0.18), 0.07, trim)
			_chunk(place.call(a, 1.45, 0.18), box.call(0.8, 0.34, 0.1), 0.12, lit)
		"reliquary": # tall pointed windows of coloured glass
			for i: int in [-1, 0, 1]:
				var h := 1.45 if i == 0 else 1.0
				_chunk(place.call(a + i * 0.52, 0.4 + h / 2.0, 0.17), box.call(0.36, h, 0.1), 0.049, lit)
			_chunk(place.call(a, 0.42, 0.05), box.call(1.9, 0.16, 0.3), 0.05, trim)
		"bonefield": # one red line in a deep groove
			_chunk(place.call(a, 1.2, 0.18), box.call(gap * 0.7, 0.4, 0.08), 0.02, dark)
			_chunk(place.call(a, 1.2, 0.14), box.call(gap * 0.6, 0.1, 0.08), 0.02, lit)


func _floor_feature(look_name: String, trim: Material, dark: Material, lit: Material) -> void:
	match look_name:
		"slagworks":
			_chunk(Vector3(8.3, -0.02, 0), Vector3(1.3, 0.1, ROOM.y), 0.02, lit)
			for z in 9:
				_chunk(Vector3(8.3, 0.03, -6.0 + z * 1.5), Vector3(1.5, 0.1, 0.22), 0.03, dark)
			for x: float in [7.55, 9.05]:
				_chunk(Vector3(x, 0.05, 0), Vector3(0.25, 0.2, ROOM.y), 0.05, trim)
		"drowned":
			for x: float in [-3.4, 3.4]:
				_chunk(Vector3(x, 0.0, 0), Vector3(0.7, 0.05, ROOM.y), 0.01, dark)
				for z in 14:
					_chunk(Vector3(x, 0.03, -6.5 + z), Vector3(0.6, 0.06, 0.3), 0.02, trim)
		"reliquary": # the shattered star, laid into the floor
			for i in 8:
				var turn := i * TAU / 8.0 + 0.2
				var reach := 4.4 if i % 2 == 0 else 2.7
				var way := Vector3(sin(turn), 0, cos(turn))
				_shard(way * 0.5, way * reach, 0.42 if i % 2 == 0 else 0.3, trim)
		"bonefield":
			for r: float in [3.0, 3.35]:
				for i in 40:
					var turn := i * TAU / 40.0
					if i % 10 != 0:
						_chunk(Vector3(sin(turn) * r, 0.0, cos(turn) * r), Vector3(r * 0.15, 0.03, 0.12), 0.005, dark, turn)


## A flat, long diamond on the floor.
func _shard(from: Vector3, to: Vector3, wide: float, material: Material) -> void:
	var side := (to - from).normalized().cross(Vector3.UP) * wide
	var middle := from.lerp(to, 0.3)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector3 in [from, middle - side, to, from, to, middle + side]:
		st.set_normal(Vector3.UP)
		st.add_vertex(q + Vector3(0, 0.02, 0))
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = material.duplicate()
	(node.material_override as ShaderMaterial).set_shader_parameter("value_shift", -0.14)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)


func _cover(look_name: String, at: Vector3, size: Vector3, trim: Material, dark: Material, lit: Material) -> void:
	var body := _material(look.textures[1], look.cover_row, look.cover_row)
	_chunk(at + Vector3(0, 0.15, 0), size * Vector3(1, 0, 1) + Vector3(0.25, 0.3, 0.25), 0.1, dark)
	_chunk(at + Vector3(0, size.y / 2, 0), size, 0.18, body)
	match look_name:
		"slagworks", "drowned":
			for s: float in [-0.3, 0.3]:
				_chunk(at + Vector3(size.x * s, size.y / 2, 0), Vector3(0.28, size.y + 0.14, size.z + 0.14), 0.08, trim)
			_chunk(at + Vector3(0, size.y, 0), Vector3(size.x * 0.3, 0.1, size.z * 0.4), 0.03, lit)
		"reliquary": # a tomb with a lid
			_chunk(at + Vector3(0, size.y, 0), Vector3(size.x + 0.2, 0.3, size.z + 0.2), 0.12, trim)
			_chunk(at + Vector3(0, size.y + 0.18, 0), Vector3(size.x * 0.7, 0.16, size.z * 0.55), 0.07, body)
			_chunk(at + Vector3(0, size.y + 0.25, 0), Vector3(size.x * 0.45, 0.08, 0.14), 0.03, lit)
		"bonefield":
			_chunk(at + Vector3(0, size.y, 0), Vector3(size.x * 0.75, 0.08, size.z * 0.75), 0.03, dark)
			_chunk(at + Vector3(0, size.y + 0.03, 0), Vector3(size.x * 0.75, 0.08, 0.12), 0.02, lit)


func _fight(home: String) -> void:
	var guest := home if visitors.is_empty() else visitors
	_character("marine", Vector3(-2.4, 0, 0.9), Vector3(1, 0, -0.55), 0.6, "player")
	_character("clawer", Vector3(0.6, 0, 0.6), Vector3(-1, 0, 0.1), 0.0, home)
	_character("clawer", Vector3(-6.4, 0, -0.6), Vector3(1, 0, 0.3), 2.2, guest)
	_character("clawer", Vector3(-1.2, 0, 4.9), Vector3(-0.2, 0, -1), 1.1, home)
	_character("gunman", Vector3(6.0, 0, -4.6), Vector3(-1, 0, 0.6), 0.4, guest)
	_character("gunman", Vector3(6.2, 0, 1.6), Vector3(-1, 0, 0), 2.6, home)
	_character("gunman", Vector3(-2.6, 0, -5.0), Vector3(0, 0, 1), 1.7, guest)
	for b: Array in [[-0.9, 0.05, 1, -.55], [1.3, -0.95, 1, -.55], [4.6, -1.9, 1, -.3], [-1.3, 2.6, .3, 1], [3.6, 1.2, 1, .1]]:
		_bullet(b, "shot")
	for b: Array in [[4.7, -3.6, -1, .6], [2.9, 0.4, -1, .1], [-0.4, -1.4, -.6, 1], [-2.6, -2.9, 0, 1], [4.4, 5.6, -1, 0],
			[-4.1, 1.9, 1, -.2], [7.0, 4.4, -.4, 1], [-3.6, -1.5, .3, 1]]:
		_bullet(b, "enemy_shot")
	for b: Array in [[-4.3, -0.9, 1, 1], [-0.2, 2.3, -1, .4], [3.4, -5.4, 0, 1], [6.9, -1.2, 0, 1], [-7.9, 2.3, 0, 1],
			[-3.7, 5.3, 1, 0], [-8.3, -3.9, 1, 0], [4.9, 0.0, 1, 0]]:
		_bullet(b, "danger")


func _bullet(b: Array, kind: String) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (1.5 if kind == "danger" else 1.35)
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/lookdev/bullet.gdshader")
	m.render_priority = 10
	m.set_shader_parameter("color", Color(Looks.BULLET[kind]))
	m.set_shader_parameter("core", Color(Looks.BULLET[kind]).lerp(Color.WHITE, 0.45))
	m.set_shader_parameter("edge", Color(Looks.BULLET.edge))
	m.set_shader_parameter("armed", 1.0 if kind == "danger" else 0.0)
	m.set_shader_parameter("halo", 0.3)
	plane.material = m
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(b[0], 1.2, b[1])
	node.rotation.y = atan2(-b[2], -b[3])
	world.add_child(node)


func _character(model: String, at: Vector3, facing: Vector3, step: float, side: String) -> void:
	var body: Node3D = load("res://assets/models/characters/%s.glb" % model).instantiate()
	world.add_child(body)
	body.position = at
	body.rotation.y = atan2(-facing.x, -facing.z)
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/lookdev/character.gdshader")
	m.set_shader_parameter("albedo", preload("res://assets/textures/characters.png"))
	m.set_shader_parameter("glow_map", preload("res://assets/textures/characters_glow.png"))
	var paint: Array = Looks.PLAYER if side == "player" else Looks.ALL[side].enemy
	m.set_shader_parameter("tint", Color(paint[0]))
	m.set_shader_parameter("tint_amount", paint[1])
	m.set_shader_parameter("glow", Color(paint[2]))
	m.set_shader_parameter("rim", Color(paint[3]))
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = m
	var torso := body.find_child("*Torso", true, false) as Node3D
	if torso != null:
		torso.rotation.x = -0.42 if model == "clawer" else -0.12
	for i in 2:
		var swing := sin(step + i * PI)
		var thigh := body.find_child(["*LThigh", "*RThigh"][i], true, false) as Node3D
		var shin := body.find_child(["*LShin", "*RShin"][i], true, false) as Node3D
		var arm := body.find_child(["*UpperArm", "*UpperArm_001"][i], true, false) as Node3D
		if thigh != null:
			thigh.rotation.x = swing * 0.7 + 0.1
			shin.rotation.x = -maxf(0.0, cos(step + i * PI)) * 1.0 - 0.3
		if arm != null:
			arm.rotation = Vector3(0.9 - swing * 0.5, 0, (-0.22 if i == 0 else 0.22))


func _screen(look_name: String) -> void:
	var quad := QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = preload("res://art/lookdev/screen.gdshader")
	m.render_priority = -100
	m.set_shader_parameter("lut", load("res://art/lookdev/textures/snap_%s.png" % look_name))
	m.set_shader_parameter("dither", 0.018)
	m.set_shader_parameter("outline", 0.45)
	quad.material = m
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.extra_cull_margin = 16384
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(node)
