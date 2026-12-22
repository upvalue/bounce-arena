class_name LevelMapView
extends Control
## Draws one LevelLayout from above, scaled to fit. Knows nothing about how levels are made.

signal picked

const BACKGROUND := Color("0f1215")
const WALL := Color("59626b")
const GRID := Color(1, 1, 1, 0.045)
const PARTITION := Color("d5dbe0")
const SOLID := Color("7d8891")
const LOOSE := Color("a07d4e")
const FLOORS: Array[Color] = [Color("23493a"), Color("2a3138"), Color("322c43"), Color("532d2d")]
const DOORWAY := Color("343d45")
const EXTRA_DOORWAY := Color("2f5468")
const START := Color("5fd39a")
const EXIT := Color("f0685a")
const ITEM := Color("b79bff")
const ROUTE := Color(1, 1, 1, 0.28)
## As in scripts/bullets.gd: blue until the first bounce, then yellow, when it can hurt you.
const SHOT := Color("22d8f5")
const BOUNCED := Color("ffe14d")
## About how much floor the game's camera shows at once, in metres.
const SCREEN := Vector2(25, 18)
const SHOTS := 12
const BOUNCES := 3

var level: LevelLayout:
	set(value):
		level = value
		_surfaces = level.surfaces()
		_way = _find_way()
		queue_redraw()
var caption := "":
	set(value):
		caption = value
		queue_redraw()
var show_route := true
var show_shots := false
var show_screen := false
## Where test shots are fired from, in squares. Follows the mouse.
var _aim := Vector2(-1, -1)
var _surfaces := PackedVector2Array()
var _way := PackedVector2Array()
var _scale := 1.0
var _offset := Vector2.ZERO


func _init() -> void:
	clip_contents = true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (show_shots or show_screen):
		_aim = (event.position - _offset) / _scale
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit()


func aim_from(square: Vector2) -> void:
	_aim = square
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)
	if level == null:
		return
	var margin := Vector2(12, 12)
	var space := size - margin * 2.0 - Vector2(0, 20 if caption != "" else 0)
	_scale = minf(space.x / level.size.x, space.y / level.size.y)
	_offset = margin + (space - Vector2(level.size) * _scale) / 2.0
	if caption != "":
		draw_string(get_theme_default_font(), Vector2(12, size.y - 10), caption, HORIZONTAL_ALIGNMENT_LEFT,
				size.x - 24, 13, Color("aeb8c0"))
	draw_set_transform(_offset, 0.0, Vector2.ONE * _scale)
	_draw_walls()
	_draw_floor()
	_draw_fittings()
	if show_route:
		_draw_route()
	_draw_marks()
	if show_screen and _aim.x >= 0:
		var area := SCREEN / LevelLayout.METRES
		draw_rect(Rect2(_aim - area / 2.0, area), Color(1, 1, 1, 0.5), false, 1.5 / _scale)
	if show_shots and level.at(Vector2i(_aim.floor())) == LevelLayout.FLOOR:
		_draw_shots()


func _draw_walls() -> void:
	for cell in level.cells:
		for y in range(-1, 2):
			for x in range(-1, 2):
				if level.at(cell + Vector2i(x, y)) == LevelLayout.EMPTY:
					# walls are 2 m deep, but only the edge facing the floor matters here
					var box := Rect2(Vector2(cell), Vector2.ONE).grow(0.3)
					draw_rect(box.intersection(Rect2(Vector2(cell + Vector2i(x, y)), Vector2.ONE)), WALL)


func _draw_floor() -> void:
	var colours: Dictionary[Vector2i, Color] = {}
	for room in level.rooms:
		for cell in room.cells:
			colours[cell] = FLOORS[room.role]
	for link in level.links:
		for y in range(link.area.position.y, link.area.end.y):
			for x in range(link.area.position.x, link.area.end.x):
				colours[Vector2i(x, y)] = EXTRA_DOORWAY if link.extra else DOORWAY
	for cell in colours:
		var at := Vector2(cell)
		if level.at(cell) == LevelLayout.CUT:
			draw_rect(Rect2(at, Vector2.ONE), WALL)
			var faces := level.cut_faces(cell)
			var corner := at + Vector2(1 if faces.x > 0 else 0, 1 if faces.y > 0 else 0)
			draw_colored_polygon(PackedVector2Array([corner, corner - Vector2(faces.x, 0),
					corner - Vector2(0, faces.y)]), colours[cell])
		else:
			draw_rect(Rect2(at, Vector2.ONE), colours[cell])
			draw_rect(Rect2(at, Vector2.ONE), GRID, false, 1.0 / _scale)


func _draw_fittings() -> void:
	for cell in level.cells:
		match level.at(cell):
			LevelLayout.PILLAR:
				draw_rect(Rect2(Vector2(cell), Vector2.ONE), SOLID)
			LevelLayout.COVER:
				draw_rect(Rect2(Vector2(cell), Vector2.ONE).grow(-0.1), LOOSE)
	for wall in level.partitions:
		draw_rect(LevelLayout.partition_box(wall), PARTITION)


func _draw_route() -> void:
	for i in _way.size() - 1:
		draw_dashed_line(_way[i], _way[i + 1], ROUTE, 0.14, 0.5)


## The walk from start to exit, square by square and then pulled straight where nothing is in the way.
func _find_way() -> PackedVector2Array:
	# keep to the rooms on the route, as a side room can be just as short to walk through
	var allowed: Dictionary[Vector2i, bool] = {}
	for room in level.route:
		for cell in level.rooms[room].cells:
			allowed[cell] = true
	for link in level.links:
		if link.from in level.route and link.to in level.route:
			for y in range(link.area.position.y, link.area.end.y):
				for x in range(link.area.position.x, link.area.end.x):
					allowed[Vector2i(x, y)] = true
	var came_from: Dictionary[Vector2i, Vector2i] = {level.exit: level.exit}
	var queue: Array[Vector2i] = [level.exit]
	var next := 0
	while next < queue.size() and not came_from.has(level.start):
		var cell := queue[next]
		next += 1
		for side in LevelLayout.SIDES:
			if allowed.has(cell + side) and level.can_step(cell, side) and not came_from.has(cell + side):
				came_from[cell + side] = cell
				queue.append(cell + side)
	if not came_from.has(level.start):
		return PackedVector2Array()
	var half := Vector2.ONE / 2.0
	var here := level.start
	var points := PackedVector2Array([Vector2(here) + half])
	while here != level.exit:
		var ahead := came_from[here]
		if ahead != level.exit and _is_clear(points[-1], Vector2(came_from[ahead]) + half):
			here = ahead
			continue
		points.append(Vector2(ahead) + half)
		here = ahead
	return points


func _is_clear(from: Vector2, to: Vector2) -> bool:
	for line in range(0, _surfaces.size(), 2):
		if Geometry2D.segment_intersects_segment(from, to, _surfaces[line], _surfaces[line + 1]) != null:
			return false
	return true


func _draw_marks() -> void:
	var half := Vector2.ONE / 2.0
	draw_circle(Vector2(level.start) + half, 0.55, START)
	draw_rect(Rect2(Vector2(level.exit), Vector2.ONE), EXIT)
	for item in level.items:
		var at := Vector2(item) + half
		draw_colored_polygon(PackedVector2Array([at + Vector2.UP * 0.5, at + Vector2.RIGHT * 0.5,
				at + Vector2.DOWN * 0.5, at + Vector2.LEFT * 0.5]), ITEM)


## Shots in every direction, followed through the same number of bounces as the game's normal gun.
func _draw_shots() -> void:
	for i in SHOTS:
		var here := _aim
		var way := Vector2.from_angle(TAU * (i + 0.5) / SHOTS)
		for leg in BOUNCES + 1:
			var hit := here + way * 200.0
			var surface := Vector2.ZERO
			for line in range(0, _surfaces.size(), 2):
				var point: Variant = Geometry2D.segment_intersects_segment(
						here + way * 0.001, hit, _surfaces[line], _surfaces[line + 1])
				if point != null:
					hit = point
					surface = _surfaces[line + 1] - _surfaces[line]
			draw_line(here, hit, Color(SHOT, 0.75) if leg == 0 else Color(BOUNCED, 0.55 - leg * 0.12), 0.07)
			if surface == Vector2.ZERO:
				break
			way = way.bounce(surface.orthogonal().normalized())
			here = hit
