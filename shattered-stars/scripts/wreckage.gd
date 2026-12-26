class_name Wreckage
extends Node3D
## Breaks enemies into pieces when they die: a white flash, sparks, smoke, then burnt pieces of the
## model on a scorched floor. Works with any model, so new enemies get it without any extra art.
##
## Each model is cut up once and kept. After that, all the broken enemies of one kind are drawn
## together and the shaders in assets/effects/ do the moving, so a whole crowd can go at once.

const PIECES_SHADER := preload("res://assets/effects/wreckage_pieces.gdshader")
const BURST_SHADER := preload("res://assets/effects/wreckage_burst.gdshader")
## An enemy with this hit_radius gets a burst of size 1.
const USUAL_RADIUS := 0.6
## Broken enemies of one kind at once. The oldest goes when there are more.
const MOST := 40
## How long pieces stay on the floor, for an enemy of size 1.
const PIECES_STAY := 2.6
const BURST_LASTS := 6.0
const SMOKE := 6
const SPARKS := 14
## Pieces in each metre of a model part, and the most for one part.
const PIECES_PER_METRE := 4.5
const MOST_PIECES := 24


## Everything of one kind that is broken at the moment, drawn together.
class Batch:
	var drawn: MultiMeshInstance3D
	var lasts: Array[float] = []
	var places: Array[Transform3D] = []
	## Age, a random number, and which way the shot was going (x, z).
	var details: Array[Color] = []
	## Size, and how long it lasts.
	var sizes: Array[Color] = []


	func add(place: Transform3D, size: float, push: Vector3, seconds: float) -> void:
		if places.size() >= MOST:
			_remove(0)
		lasts.append(seconds)
		places.append(place)
		details.append(Color(0.0, randf(), push.x, push.z))
		sizes.append(Color(size, seconds, 0.0))
		draw()


	func advance(delta: float) -> void:
		if places.is_empty():
			return
		for i in range(places.size() - 1, -1, -1):
			details[i].r += delta
			if details[i].r >= lasts[i]:
				_remove(i)
		draw()


	func draw() -> void:
		var all := drawn.multimesh
		for i in places.size():
			all.set_instance_transform(i, places[i])
			all.set_instance_color(i, sizes[i])
			all.set_instance_custom_data(i, details[i])
		all.visible_instance_count = places.size()
		drawn.visible = not places.is_empty()


	func _remove(i: int) -> void:
		lasts.remove_at(i)
		places.remove_at(i)
		details.remove_at(i)
		sizes.remove_at(i)


## Cut-up models, and their materials, by scene or material path.
static var _cut: Dictionary[String, ArrayMesh] = {}
static var _materials: Dictionary[Material, ShaderMaterial] = {}
static var _burst_mesh: ArrayMesh

var _batches: Dictionary[Mesh, Batch] = {}


## The wreckage in an arena, made the first time it's needed.
static func of(arena: Node) -> Wreckage:
	var found := arena.get_node_or_null("Wreckage") as Wreckage
	if found == null:
		found = Wreckage.new()
		found.name = "Wreckage"
		arena.add_child(found)
	return found


static func size_for(hit_radius: float) -> float:
	return hit_radius / USUAL_RADIUS


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _process(delta: float) -> void:
	for batch: Batch in _batches.values():
		batch.advance(delta)


## Breaks up whatever model is under this node, which should then be hidden or removed.
## The push is which way the shot was going, or zero to fly apart evenly.
func shatter(visual: Node3D, size: float, push := Vector3.ZERO) -> void:
	var place := visual.global_transform.orthonormalized()
	var mesh := _pieces_of(visual)
	if mesh != null:
		_batch(mesh).add(place, size, place.basis.inverse() * push, PIECES_STAY * sqrt(size))
	burst(place.origin, size, push)


## Only the flash, sparks, smoke and scorch mark.
func burst(at: Vector3, size: float, push := Vector3.ZERO) -> void:
	if _burst_mesh == null:
		_burst_mesh = _make_burst()
	_batch(_burst_mesh).add(Transform3D(Basis(), at), size, push, BURST_LASTS)


## For a boss: takes over the model, which shakes and pops for a while before it breaks up.
func shatter_slowly(visual: Node3D, size: float, reach: Vector2, seconds := 1.5) -> void:
	visual.reparent(self)
	visual.process_mode = Node.PROCESS_MODE_DISABLED
	visual.scale = Vector3.ONE
	visual.reset_physics_interpolation()
	var home := visual.position
	var pops := roundi(seconds / 0.15)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in pops:
		tween.tween_callback(func() -> void:
			visual.position = home + Vector3(randf_range(-0.1, 0.1), 0.0, randf_range(-0.1, 0.1))
			var spot := Vector3(randf_range(-reach.x, reach.x), 1.0, randf_range(-reach.y, reach.y))
			burst(visual.global_transform * spot, 0.9 + 0.6 * i / pops))
		# They come faster towards the end.
		tween.tween_interval(seconds / pops * lerpf(1.5, 0.5, float(i) / pops))
	tween.tween_callback(func() -> void:
		visual.position = home
		shatter(visual, size)
		visual.queue_free())


func _batch(mesh: Mesh) -> Batch:
	if _batches.has(mesh):
		return _batches[mesh]
	var batch := Batch.new()
	batch.drawn = MultiMeshInstance3D.new()
	batch.drawn.multimesh = MultiMesh.new()
	batch.drawn.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.drawn.multimesh.use_colors = true
	batch.drawn.multimesh.use_custom_data = true
	batch.drawn.multimesh.mesh = mesh
	batch.drawn.multimesh.instance_count = MOST
	# The shaders move things further than the engine can tell.
	batch.drawn.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(100, 20, 100))
	batch.drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch.drawn)
	_batches[mesh] = batch
	return batch


static func _pieces_of(visual: Node3D) -> ArrayMesh:
	var key := ""
	for child in visual.get_children():
		if not child.scene_file_path.is_empty():
			key = child.scene_file_path
			break
	if not key.is_empty() and _cut.has(key):
		return _cut[key]
	var mesh := _cut_up(visual)
	if not key.is_empty():
		_cut[key] = mesh
	return mesh


## Cuts every part of a model into pieces. Each corner remembers the middle of its own piece.
static func _cut_up(visual: Node3D) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	var to_visual := visual.global_transform.affine_inverse()
	for part: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null:
			continue
		var place := to_visual * part.global_transform
		for surface in part.mesh.get_surface_count():
			var material := part.get_active_material(surface)
			if material is BaseMaterial3D and material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
			_cut_part(part.mesh.surface_get_arrays(surface), place, tools[material])
	var cut := ArrayMesh.new()
	for material in tools:
		tools[material].commit(cut)
		cut.surface_set_material(cut.get_surface_count() - 1, _material_for(material))
	return cut if cut.get_surface_count() > 0 else null


static func _cut_part(arrays: Array, place: Transform3D, tool: SurfaceTool) -> void:
	if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
		return
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs := PackedVector2Array()
	if arrays[Mesh.ARRAY_TEX_UV] != null:
		uvs = arrays[Mesh.ARRAY_TEX_UV]
	var order := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] != null:
		order = arrays[Mesh.ARRAY_INDEX]
	if order.is_empty():
		order = PackedInt32Array(range(corners.size()))

	var middles := PackedVector3Array()
	var box := AABB()
	for t in floori(order.size() / 3.0):
		var middle := place * ((corners[order[t * 3]] + corners[order[t * 3 + 1]] + corners[order[t * 3 + 2]]) / 3.0)
		middles.append(middle)
		box = AABB(middle, Vector3.ZERO) if t == 0 else box.expand(middle)
	if middles.is_empty():
		return

	# Each piece grows from the triangle furthest from all the pieces so far.
	var count := clampi(roundi(box.get_longest_axis_size() * PIECES_PER_METRE), 1, MOST_PIECES)
	var piece_of := PackedInt32Array()
	piece_of.resize(middles.size())
	var nearest := PackedFloat32Array()
	nearest.resize(middles.size())
	nearest.fill(INF)
	var next := 0
	for piece in count:
		var seed_at := middles[next]
		var furthest := -1.0
		for t in middles.size():
			var gap := middles[t].distance_squared_to(seed_at)
			if gap < nearest[t]:
				nearest[t] = gap
				piece_of[t] = piece
			if nearest[t] > furthest:
				furthest = nearest[t]
				next = t

	var boxes: Array[AABB] = []
	boxes.resize(count)
	var started := PackedByteArray()
	started.resize(count)
	for t in middles.size():
		var piece := piece_of[t]
		boxes[piece] = boxes[piece].expand(middles[t]) if started[piece] else AABB(middles[t], Vector3.ZERO)
		started[piece] = 1
	var chance := PackedFloat32Array()
	for piece in count:
		chance.append(randf())

	var turned := place.basis.orthonormalized()
	for t in middles.size():
		var piece := piece_of[t]
		var middle := boxes[piece].get_center()
		for i in 3:
			var corner := order[t * 3 + i]
			tool.set_normal(turned * normals[corner])
			tool.set_uv(uvs[corner] if not uvs.is_empty() else Vector2.ZERO)
			tool.set_uv2(Vector2(boxes[piece].get_longest_axis_size(), 0.0))
			tool.set_custom(0, Color(middle.x, middle.y, middle.z, chance[piece]))
			tool.add_vertex(place * corners[corner])


## The burnt version of a model's own material.
static func _material_for(source: Material) -> ShaderMaterial:
	if source != null and _materials.has(source):
		return _materials[source]
	var burnt := ShaderMaterial.new()
	burnt.shader = PIECES_SHADER
	if source is BaseMaterial3D:
		burnt.set_shader_parameter("tint", source.albedo_color)
		if source.albedo_texture != null:
			burnt.set_shader_parameter("colour", source.albedo_texture)
	else:
		burnt.set_shader_parameter("tint", Color(0.4, 0.4, 0.4))
	if source != null:
		_materials[source] = burnt
	return burnt


## One square for each puff, spark and so on. Later ones are drawn on top.
static func _make_burst() -> ArrayMesh:
	var kinds: Array[int] = [0]
	for i in SMOKE:
		kinds.append(1)
	kinds.append(2)
	for i in SPARKS:
		kinds.append(3)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for kind in kinds:
		var details := Color(kind, randf(), randf(), randf())
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv(corner)
			tool.set_custom(0, details)
			tool.add_vertex(Vector3(corner.x, 0.0, corner.y))
	var material := ShaderMaterial.new()
	material.shader = BURST_SHADER
	material.render_priority = -1 # under anything else see-through, such as bullets
	tool.set_material(material)
	return tool.commit()
