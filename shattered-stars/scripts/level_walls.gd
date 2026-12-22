@tool
class_name LevelWalls
extends Walls
## Builds a generated level out of plain blocks, a stand-in until the proper pieces are used.
## Bullets and characters treat it like any other room.

const SQUARE := LevelLayout.METRES
const CRATE := preload("res://assets/textures/crate.png")
const LAMP_COLORS: Array[Color] = [Color(0.45, 1.0, 0.7), Color(1.0, 0.84, 0.62), Color(0.7, 0.78, 1.0), Color(1.0, 0.45, 0.35)]

var layout: LevelLayout


## Where the middle of a square is in the world. The level is centred on 0, 0.
func place(cell: Vector2i) -> Vector3:
	return _to_world(Vector2(cell) + Vector2(0.5, 0.5))


func square_at(point: Vector3) -> Vector2i:
	return Vector2i((Vector2(point.x, point.z) / SQUARE + Vector2(layout.size) / 2.0).floor())


func _to_world(at: Vector2) -> Vector3:
	var from_middle := (at - Vector2(layout.size) / 2.0) * SQUARE
	return Vector3(from_middle.x, 0.0, from_middle.y)


func _build() -> void:
	for child in get_children():
		child.free()
	if layout == null:
		return
	var floors: Dictionary[Vector2i, bool] = {}
	var walls: Dictionary[Vector2i, bool] = {}
	var pillars: Dictionary[Vector2i, bool] = {}
	for cell in layout.cells:
		floors[cell] = true
		match layout.at(cell):
			LevelLayout.CUT:
				_add_corner(cell)
			LevelLayout.PILLAR:
				pillars[cell] = true
			LevelLayout.COVER:
				_add_block(place(cell) + Vector3.UP * 0.9, Vector3(SQUARE * 0.8, 1.8, SQUARE * 0.8),
						CRATE, Color.WHITE, null)
		for y in range(-1, 2):
			for x in range(-1, 2):
				var beside := cell + Vector2i(x, y)
				if layout.at(beside) == LevelLayout.EMPTY:
					walls[beside] = true
	for area in _boxes(floors):
		_add_area(area, -1.0, 0.0, FLOOR, FLOOR_TINT, floor_material)
	for area in _boxes(walls) + _boxes(pillars):
		_add_area(area, 0.0, HEIGHT, WALL, WALL_TINT, wall_material)
	_add_partitions()
	for room in layout.rooms:
		_add_lamp(room)


## One lamp in the middle of each room, reaching a little past its walls. Its colour shows the room's
## role: green for the start, red for the exit, warm on the way there and cool in side rooms.
func _add_lamp(room: LevelLayout.RoomPlan) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = _to_world(Vector2(room.area.position) + Vector2(room.area.size) / 2.0) + Vector3.UP * 5.0
	lamp.light_color = LAMP_COLORS[room.role]
	lamp.light_energy = 2.6
	lamp.omni_range = maxi(room.area.size.x, room.area.size.y) * SQUARE / 2.0 + 5.0
	add_child(lamp)


## Covers the squares with as few rectangles as is easy, so there are fewer things to draw.
func _boxes(squares: Dictionary[Vector2i, bool]) -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	var left := squares.duplicate()
	for y in layout.size.y:
		for x in layout.size.x:
			if not left.has(Vector2i(x, y)):
				continue
			var area := Rect2i(x, y, 1, 1)
			while left.has(Vector2i(area.end.x, y)):
				area.size.x += 1
			while range(x, area.end.x).all(func(i: int) -> bool: return left.has(Vector2i(i, area.end.y))):
				area.size.y += 1
			for j in range(y, area.end.y):
				for i in range(x, area.end.x):
					left.erase(Vector2i(i, j))
			found.append(area)
	return found


func _add_area(area: Rect2i, bottom: float, top: float, texture: Texture2D, tint: Color, material: Material) -> void:
	var middle := _to_world(Vector2(area.position) + Vector2(area.size) / 2.0)
	middle.y = (bottom + top) / 2.0
	_add_block(middle, Vector3(area.size.x * SQUARE, top - bottom, area.size.y * SQUARE), texture, tint, material)


## Joins partitions that carry on in a line into one block.
func _add_partitions() -> void:
	for line in layout.partitions:
		var along := Vector3i(1, 0, 0) if line.z == 0 else Vector3i(0, 1, 0)
		if layout.partitions.has(line - along):
			continue
		var count := 1
		while layout.partitions.has(line + along * count):
			count += 1
		var box := LevelLayout.partition_box(line).merge(LevelLayout.partition_box(line + along * (count - 1)))
		# slightly different heights, so tops that overlap don't flicker
		var top := HEIGHT - (0.03 if line.z == 0 else 0.06)
		_add_block(_to_world(box.get_center()) + Vector3.UP * top / 2.0,
				Vector3(box.size.x * SQUARE, top, box.size.y * SQUARE), WALL, WALL_TINT.lightened(0.3), wall_material)


## A wall across the corner of a room, at 45 degrees.
func _add_corner(cell: Vector2i) -> void:
	var faces := layout.cut_faces(cell)
	var middle := Vector2(cell) + Vector2(0.5, 0.5)
	var away := Vector2(-faces) * 0.5
	# the corner furthest from the room, and the two either side of it
	var footprint: Array[Vector2] = [middle + away, middle + Vector2(-away.x, away.y), middle + Vector2(away.x, -away.y)]
	if (footprint[1] - footprint[0]).cross(footprint[2] - footprint[0]) < 0.0:
		footprint = [footprint[0], footprint[2], footprint[1]]
	var centre := place(cell)
	var points := PackedVector3Array()
	for at in footprint:
		points.append(_to_world(at) - centre)
	for i in 3:
		points.append(points[i] + Vector3.UP * HEIGHT)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# only the top and the side facing the room can be seen
	for i: int in [3, 4, 5, 1, 2, 5, 1, 5, 4]:
		surface.set_uv(Vector2(points[i].x + points[i].z, -points[i].y) / SQUARE)
		surface.add_vertex(points[i])
	surface.generate_normals()
	surface.generate_tangents()
	var material := wall_material
	if material == null:
		var plain := StandardMaterial3D.new()
		plain.albedo_texture = WALL
		plain.albedo_color = WALL_TINT
		material = plain
	surface.set_material(material)
	var visual := MeshInstance3D.new()
	visual.mesh = surface.commit()
	var solid := ConvexPolygonShape3D.new()
	solid.points = points
	var shape := CollisionShape3D.new()
	shape.shape = solid
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.position = centre
	body.add_child(visual)
	body.add_child(shape)
	add_child(body)
