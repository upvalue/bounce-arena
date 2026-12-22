class_name LevelGenerator
extends RefCounted
## Turns a set of LevelRules and a seed into a LevelLayout. The same two always give the same level.
##
## 1. Build the main path: a room at the left end, then one room after another until the right end.
##    Rooms sit back to back with a doorway through the wall, so hallways only appear where the rules
##    ask for them.
## 2. Join side rooms on wherever there is space above, below and between.
## 3. Open extra doorways between rooms that ended up close together, to make circuits.
## 4. Arrange partitions, pillars and cover inside each room.
##
## Each step has its own random numbers, so changing what goes inside rooms leaves the rooms alone.

const FLOOR := LevelLayout.FLOOR
const CUT := LevelLayout.CUT
const PILLAR := LevelLayout.PILLAR
const COVER := LevelLayout.COVER
const SIDES := LevelLayout.SIDES

## Squares between two rooms: one for each room's wall.
const WALLS := 2
const OUTLINES_TO_TRY := 25
const TRIES_PER_OUTLINE := 60
## Valid spots to compare before choosing one.
const SPOTS_TO_COMPARE := 10
## Squares you can see across, wall to wall, before new rooms are steered out of line.
const LONG_VIEW := 14
## A main path is good enough once it ends this close to the right end.
const CLOSE_TO_END := 6
const PATHS_TO_TRY := 12

var _rules: LevelRules
var _plan: LevelLayout
var _dice := RandomNumberGenerator.new()
## Which room each square belongs to. Hallway and doorway squares are -1.
var _owner: Dictionary[Vector2i, int] = {}
## Where rooms may go. Shortened to the end of the main path once that is built.
var _space := Rect2i()


static func generate(rules: LevelRules, level_seed: int) -> LevelLayout:
	return LevelGenerator.new()._generate(rules, level_seed)


func _generate(rules: LevelRules, level_seed: int) -> LevelLayout:
	_rules = rules
	_build_main_path(level_seed)
	var exit_room := _plan.rooms.size() - 1
	while _plan.rooms.size() < rules.rooms and _attach_room(false):
		pass
	_use_dice(2)
	_add_circuits()
	_mark_route(0, exit_room)
	for i in _plan.rooms.size():
		_use_dice(100 + i)
		_furnish(i)
	_move_to_origin()
	return _plan


func _use_dice(step: int) -> void:
	_dice.seed = hash([_plan.seed_used, step])


# --- Room outlines ---------------------------------------------------------------------------------


## An outline's squares, with its top left corner at 0, 0.
class Outline:
	var kind: String
	var size: Vector2i
	var cells: Dictionary[Vector2i, int] = {}


func _random_outline() -> Outline:
	var outline := Outline.new()
	outline.kind = _pick({"plain": _rules.plain, "cut corners": _rules.cut_corners,
			"octagon": _rules.octagon, "L": _rules.l_shape, "T": _rules.t_shape,
			"cross": _rules.cross_shape, "Z": _rules.z_shape}, "plain")
	var long := _random_side()
	# never more than about twice as long as it is wide, or it reads as a hallway
	var short := maxi(maxi(mini(4, long), ceili(long * 0.5)), roundi(long * _dice.randf_range(0.55, 1.0)))
	if outline.kind in ["L", "T", "cross", "Z"]:
		long = maxi(long, 9)
		short = maxi(short, 8)
	outline.size = Vector2i(long, short) if _dice.randf() < 0.58 else Vector2i(short, long)
	outline.size = outline.size.min(Vector2i(_rules.width, _rules.height))
	for y in outline.size.y:
		for x in outline.size.x:
			outline.cells[Vector2i(x, y)] = FLOOR
	var turn := _dice.randi() % 4
	match outline.kind:
		"cut corners":
			var cut := _dice.randi_range(1, clampi((short - 2) / 3, 1, 3))
			for corner: int in _corner_choice():
				_cut_corner(outline, (corner + turn) % 4, cut)
		"octagon":
			for corner in 4:
				_cut_corner(outline, corner, maxi(1, (short - 1) / 3))
		"L":
			_bite_corner(outline, turn, _bite(outline.size, 1))
		"T":
			var bite := _bite(outline.size, 2)
			_bite_corner(outline, turn, bite)
			_bite_corner(outline, (turn + 1) % 4, bite)
		"cross":
			var bite := _bite(outline.size, 2)
			for corner in 4:
				_bite_corner(outline, corner, bite)
		"Z":
			var bite := _bite(outline.size, 2)
			_bite_corner(outline, turn, bite)
			_bite_corner(outline, (turn + 2) % 4, bite)
	return outline


func _random_side() -> int:
	# big_rooms of 0.5 spreads sizes evenly; lower or higher leans to one end
	var lean := pow(4.0, 1.0 - _rules.big_rooms * 2.0)
	return roundi(lerpf(_rules.smallest, maxi(_rules.smallest, _rules.largest), pow(_dice.randf(), lean)))


func _corner_choice() -> Array:
	return [[0, 1, 2, 3], [0, 1, 2, 3], [0, 2], [0, 1], [0]][_dice.randi() % 5]


## How much to take out of a corner. `sharing` is how many corners along a side lose this much.
## What is left stays at least 4 wide, and wider if it is long, so an arm doesn't read as a hallway.
func _bite(size: Vector2i, sharing: int) -> Vector2i:
	var bite := Vector2i(roundi(size.x * _dice.randf_range(0.25, 0.5)), roundi(size.y * _dice.randf_range(0.25, 0.5)))
	var left := Vector2i(maxi(4, ceili(size.y * 0.4)), maxi(4, ceili(size.x * 0.4)))
	return bite.min((size - left) / sharing)


## Corners go clockwise from the top left.
func _from_corner(outline: Outline, corner: int, x: int, y: int) -> Vector2i:
	return Vector2i(x if corner in [0, 3] else outline.size.x - 1 - x,
			y if corner in [0, 1] else outline.size.y - 1 - y)


func _cut_corner(outline: Outline, corner: int, cut: int) -> void:
	for y in cut:
		for x in cut - y:
			var cell := _from_corner(outline, corner, x, y)
			if x + y == cut - 1:
				outline.cells[cell] = CUT
			else:
				outline.cells.erase(cell)


func _bite_corner(outline: Outline, corner: int, bite: Vector2i) -> void:
	for y in bite.y:
		for x in bite.x:
			outline.cells.erase(_from_corner(outline, corner, x, y))


# --- Placing and joining rooms -----------------------------------------------------------------------


## Tries a few paths and keeps the first that gets close to the right end, or else the longest.
func _build_main_path(level_seed: int) -> void:
	var best_attempt := 0
	var best_end := -1
	for attempt in PATHS_TO_TRY:
		var end := _try_main_path(level_seed, attempt)
		if end >= _rules.width - CLOSE_TO_END:
			best_end = end
			best_attempt = attempt
			break
		if end > best_end:
			best_end = end
			best_attempt = attempt
	_try_main_path(level_seed, best_attempt)
	_space.size.x = best_end


## Returns how far right the path got.
func _try_main_path(level_seed: int, attempt: int) -> int:
	_plan = LevelLayout.new()
	_plan.seed_used = level_seed
	_owner.clear()
	_space = Rect2i(0, 0, _rules.width, _rules.height)
	_use_dice(1000 + attempt)
	var first := _random_outline()
	_add_room(first, Vector2i(0, _dice.randi_range(0, _rules.height - first.size.y)))
	while _plan.rooms.size() < _rules.rooms and _attach_room(true):
		if _plan.rooms[-1].area.end.x >= _rules.width - CLOSE_TO_END:
			break
	# the exit has to be the furthest right, so drop any rooms after the one that got there
	var end := 0
	for room in _plan.rooms:
		end = maxi(end, room.area.end.x)
	while _plan.rooms[-1].area.end.x < end:
		_remove_last_room()
	return end


func _remove_last_room() -> void:
	var room: LevelLayout.RoomPlan = _plan.rooms.pop_back()
	var link: LevelLayout.Link = _plan.links.pop_back()
	for cell in room.cells + _cells_in(link.area):
		_plan.cells.erase(cell)
		_owner.erase(cell)


func _add_room(outline: Outline, at: Vector2i) -> void:
	var room := LevelLayout.RoomPlan.new()
	room.outline = outline.kind
	room.area = Rect2i(at, outline.size)
	for cell in outline.cells:
		_plan.cells[cell + at] = outline.cells[cell]
		_owner[cell + at] = _plan.rooms.size()
		room.cells.append(cell + at)
	_plan.rooms.append(room)


## Joins one more room on. False if there is no space for it.
## Main path rooms follow on from the last one. Others can go anywhere.
func _attach_room(on_path: bool) -> bool:
	# settle on a room first, then find it a place, or small rooms would win for being easier to fit
	for attempt in OUTLINES_TO_TRY:
		if _attach(_random_outline(), on_path):
			return true
	return false


func _attach(outline: Outline, on_path: bool) -> bool:
	var best_score := -INF
	var best_at: Vector2i
	var best_link: LevelLayout.Link
	var spots := 0
	for attempt in TRIES_PER_OUTLINE:
		var parent := _plan.rooms.size() - 1 if on_path else _dice.randi() % _plan.rooms.size()
		var side: Vector2i = SIDES[_dice.randi() % 4]
		if on_path:
			side = Vector2i.RIGHT
			if _dice.randf() < _rules.wander:
				side = Vector2i.UP if _dice.randf() < 0.5 else Vector2i.DOWN
		var width := _doorway_width(side, _plan.rooms[parent].area.size, outline.size)
		var length := _connection_length()
		var doors_out := _door_spots(_plan.cells, _plan.rooms[parent].cells, side, width)
		var own: Array[Vector2i] = []
		own.assign(outline.cells.keys())
		var doors_in := _door_spots(outline.cells, own, -side, width)
		if doors_out.is_empty() or doors_in.is_empty():
			continue
		var out := doors_out[_dice.randi() % doors_out.size()]
		var at := out + side * (length + 1) - doors_in[_dice.randi() % doors_in.size()]
		if not _room_fits(outline, at):
			continue
		var link := _make_link(parent, _plan.rooms.size(), out, side, width, length)
		if not _link_fits(link, outline, at):
			continue
		var score := _dice.randf() * 6.0
		# doorways lined up across several rooms make one long view, which feels like a hallway
		var view := _open_line(out, -side) + length + (outline.size.x if side.x != 0 else outline.size.y)
		score -= maxi(0, view - LONG_VIEW) * 1.5
		if score > best_score:
			best_score = score
			best_at = at
			best_link = link
		spots += 1
		if spots >= SPOTS_TO_COMPARE:
			break
	if best_link == null:
		return false
	_add_room(outline, best_at)
	_add_link(best_link)
	return true


## Always narrower than both rooms, so that two of them don't run together into one long one.
func _doorway_width(side: Vector2i, room: Vector2i, other: Vector2i) -> int:
	var width := _dice.randi_range(3, 4) if _dice.randf() < _rules.wide_doorways else 2
	var narrowest := mini(room.y, other.y) if side.x != 0 else mini(room.x, other.x)
	return clampi(narrowest - 2, 2, width)


## Squares of open floor in a straight line from here.
func _open_line(from: Vector2i, side: Vector2i) -> int:
	var length := 0
	while _plan.at(from + side * length) == FLOOR:
		length += 1
	return length


func _connection_length() -> int:
	if _dice.randf() < _rules.hallways:
		return _dice.randi_range(WALLS + 1, maxi(WALLS + 1, _rules.longest_hallway))
	return WALLS


## Squares on one side of a room where a doorway of this width could start.
func _door_spots(on: Dictionary[Vector2i, int], cells: Array[Vector2i], side: Vector2i, width: int) -> Array[Vector2i]:
	var along := Vector2i(absi(side.y), absi(side.x))
	var spots: Array[Vector2i] = []
	for cell in cells:
		var fits := true
		for i in width:
			if on.get(cell + along * i, 0) != FLOOR or on.has(cell + along * i + side):
				fits = false
				break
		if fits:
			spots.append(cell)
	return spots


func _make_link(from: int, to: int, door: Vector2i, side: Vector2i, width: int, length: int) -> LevelLayout.Link:
	var along := Vector2i(absi(side.y), absi(side.x))
	var link := LevelLayout.Link.new()
	link.from = from
	link.to = to
	link.width = width
	link.length = length
	var first := door + side
	var last := door + side * length + along * (width - 1)
	link.area = Rect2i(first.min(last), (last - first).abs() + Vector2i.ONE)
	return link


func _add_link(link: LevelLayout.Link) -> void:
	for cell in _cells_in(link.area):
		_plan.cells[cell] = FLOOR
		_owner[cell] = -1
	_plan.links.append(link)


func _cells_in(area: Rect2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			found.append(Vector2i(x, y))
	return found


## True if it is inside the level's limits, with space for a wall on both sides of every gap.
func _room_fits(outline: Outline, at: Vector2i) -> bool:
	if not _space.encloses(Rect2i(at, outline.size)):
		return false
	for cell in outline.cells:
		for y in range(-WALLS, WALLS + 1):
			for x in range(-WALLS, WALLS + 1):
				if _plan.cells.has(cell + at + Vector2i(x, y)):
					return false
	return true


## True if a connection is clear of everything but the two rooms it joins, and can be walled in.
func _link_fits(link: LevelLayout.Link, outline: Outline = null, at := Vector2i.ZERO) -> bool:
	var near: Dictionary[Vector2i, int] = {}
	for cell in _cells_in(link.area.grow(WALLS + 1)):
		if link.area.has_point(cell):
			if _plan.cells.has(cell):
				return false
			near[cell] = FLOOR
		elif _plan.cells.has(cell):
			if link.area.grow(WALLS).has_point(cell) and _owner[cell] not in [link.from, link.to]:
				return false
			near[cell] = _plan.cells[cell]
		elif outline != null and outline.cells.has(cell - at):
			near[cell] = outline.cells[cell - at]
	for cell in _cells_in(link.area.grow(1)):
		if not near.has(cell) and not LevelLayout.wall_fits(near, cell):
			return false
	return true


func _add_circuits() -> void:
	var longest := maxi(WALLS, _rules.longest_hallway)
	for added in roundi(_rules.circuits * _plan.rooms.size()):
		var best: LevelLayout.Link
		var best_score := 0.0
		for i in _plan.rooms.size():
			var steps := _steps_from(i)
			for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				for door in _door_spots(_plan.cells, _plan.rooms[i].cells, side, 2):
					var length := 0
					while length <= longest and not _plan.cells.has(door + side * (length + 1)):
						length += 1
					var landing := door + side * (length + 1)
					var other: int = _owner.get(landing, -1)
					# only worth it when it saves a walk
					if length < WALLS or length > longest or other < 0 or steps[other] < 3:
						continue
					var width := _doorway_width(side, _plan.rooms[i].area.size, _plan.rooms[other].area.size)
					if not _lands_flat(door, -side, width) or not _lands_flat(landing, side, width):
						continue
					var link := _make_link(i, other, door, side, width, length)
					var view := _open_line(door, -side) + length + _open_line(landing, side)
					var score := 4.0 + steps[other] - (length - WALLS) * 0.7 - maxi(0, view - LONG_VIEW) * 0.3 + _dice.randf() * 2.0
					if score > best_score and _link_fits(link):
						best_score = score
						best = link
		if best == null:
			return
		best.extra = true
		_add_link(best)


func _lands_flat(at: Vector2i, side: Vector2i, width: int) -> bool:
	var along := Vector2i(absi(side.y), absi(side.x))
	for i in width:
		if _plan.at(at + along * i) != FLOOR or _plan.cells.has(at + along * i - side):
			return false
	return true


# --- Start, exit and the way between them --------------------------------------------------------------


## How many doorways each room is from the given one.
func _steps_from(room: int) -> Dictionary[int, int]:
	var steps: Dictionary[int, int] = {room: 0}
	var queue: Array[int] = [room]
	while not queue.is_empty():
		var here: int = queue.pop_front()
		for next in _neighbours(here):
			if not steps.has(next):
				steps[next] = steps[here] + 1
				queue.append(next)
	return steps


func _neighbours(room: int) -> Array[int]:
	var found: Array[int] = []
	for link in _plan.links:
		if link.from == room:
			found.append(link.to)
		elif link.to == room:
			found.append(link.from)
	return found


func _mark_route(from: int, to: int) -> void:
	var steps := _steps_from(from)
	var here := to
	_plan.route = [to]
	while here != from:
		for next in _neighbours(here):
			if steps[next] == steps[here] - 1:
				here = next
				break
		_plan.route.push_front(here)
	for room in _plan.route:
		_plan.rooms[room].role = LevelLayout.Role.ROUTE
	_plan.rooms[from].role = LevelLayout.Role.START
	_plan.rooms[to].role = LevelLayout.Role.EXIT
	_plan.start = _far_corner(from, Vector2i.LEFT)
	_plan.exit = _far_corner(to, Vector2i.RIGHT)
	for i in _plan.rooms.size():
		if _plan.rooms[i].role == LevelLayout.Role.SIDE:
			_plan.items.append(_far_corner(i))


## The square furthest from a room's doorways, but not hard against a wall if that can be helped.
## `towards` pulls it to one end of the room.
func _far_corner(room: int, towards := Vector2i.ZERO) -> Vector2i:
	var best := _plan.rooms[room].area.get_center()
	var best_score := -INF
	for cell in _plan.rooms[room].cells:
		if _plan.at(cell) != FLOOR:
			continue
		var score := 100.0
		for link in _plan.links:
			if link.from == room or link.to == room:
				score = minf(score, Vector2(cell).distance_to(Vector2(link.area.position) + Vector2(link.area.size - Vector2i.ONE) / 2.0))
		score += (cell.x * towards.x + cell.y * towards.y) * 2.0
		for side in SIDES:
			if _plan.at(cell + side) != FLOOR:
				score -= 1.5
		if score > best_score:
			best_score = score
			best = cell
	return best


# --- Inside rooms ----------------------------------------------------------------------------------


## Something to put in a room. Nothing is added to the level until it has been checked.
class Fittings:
	var solids: Dictionary[Vector2i, int] = {}
	var partitions: Dictionary[Vector3i, bool] = {}


func _furnish(index: int) -> void:
	var room := _plan.rooms[index]
	var clear := _keep_clear(index)
	var weights := {"open": _rules.open, "pillars": _rules.pillars, "dividers": _rules.dividers,
			"baffles": _rules.baffles, "bays": _rules.bays, "inner room": _rules.inner_room,
			"corner screens": _rules.corner_screens, "pinwheel": _rules.pinwheel}
	while not weights.is_empty():
		var kind := _pick(weights, "open")
		var placed := kind == "open"
		for attempt in 4:
			if placed:
				break
			var fittings := _arrange(kind, room, clear)
			placed = fittings.solids.size() + fittings.partitions.size() * 0.5 >= 2.0 and _try_fittings(index, fittings)
		if placed:
			room.inside = kind
			break
		weights.erase(kind) # doesn't suit this room, so try something else
	_scatter_cover(index, clear)


## Squares that must stay empty: just inside each doorway, and around the start, exit or item.
func _keep_clear(index: int) -> Dictionary[Vector2i, bool]:
	var clear: Dictionary[Vector2i, bool] = {}
	for link in _plan.links:
		if index in [link.from, link.to]:
			for cell in _cells_in(link.area.grow(2)):
				# straight in front of the doorway, not to the sides of it
				var inside := link.area
				if cell.x in range(inside.position.x, inside.end.x) or cell.y in range(inside.position.y, inside.end.y):
					clear[cell] = true
	for spot: Vector2i in [_plan.start, _plan.exit] + _plan.items:
		if _owner.get(spot, -1) == index:
			clear[spot] = true
			for side in SIDES:
				clear[spot + side] = true
	return clear


func _arrange(kind: String, room: LevelLayout.RoomPlan, clear: Dictionary[Vector2i, bool]) -> Fittings:
	var fittings := Fittings.new()
	var size := room.area.size
	# Work as if every room were wider than it is tall, and turn the result round for the others.
	var turned := size.y > size.x or (size.x == size.y and _dice.randf() < 0.5)
	if turned:
		size = Vector2i(size.y, size.x)
	var w := size.x
	var h := size.y
	# Lists of [x, y, length] for lines running along or down, and [x, y] for solid squares.
	var across: Array[Vector3i] = []
	var down: Array[Vector3i] = []
	var solid: Array[Vector2i] = []
	match kind:
		"pillars":
			if w >= 6 and h >= 5:
				if w >= 9 and h >= 7 and _dice.randf() < 0.35: # one block in the middle
					var block := Vector2i(2 + w % 2 + (2 if w >= 12 else 0), 2 + h % 2)
					for y in block.y:
						for x in block.x:
							solid.append((size - block) / 2 + Vector2i(x, y))
				else:
					var gap := 3 + (1 if w >= 11 and _dice.randf() < 0.5 else 0)
					var rows: Array[int] = [h / 2]
					if h >= 6 and h != 7:
						rows = [h / 2 - 2, h / 2 + 1 + h % 2]
					for y in rows:
						for x in _spread(w, gap):
							solid.append(Vector2i(x, y))
		"dividers":
			if w >= 6 and h >= 4:
				var count := 1 if w < 10 else 2 if w < 15 or _dice.randf() < 0.5 else 3
				var opening := 2 if h < 9 else 3
				var style := _dice.randi() % 3
				for i in count:
					var x := roundi(w * (i + 1.0) / (count + 1.0))
					match style:
						0: # way through in the middle
							var arm := (h - opening) / 2
							down.append_array([Vector3i(x, 0, arm), Vector3i(x, h - arm, arm)])
						1: # ways round both ends
							down.append(Vector3i(x, 2, h - 4))
						2: # way through at one end, then the other
							down.append(Vector3i(x, 0 if i % 2 == 0 else opening, h - opening))
		"baffles":
			if w >= 7 and h >= 5:
				var gap := 3 if w < 12 or _dice.randf() < 0.4 else 4
				var count := (w - 2) / gap
				var first := (w - (count - 1) * gap) / 2
				var length := clampi(roundi(h * _dice.randf_range(0.45, 0.65)), 2, h - 2)
				var flip := _dice.randi() % 2
				for i in count:
					down.append(Vector3i(first + i * gap, 0 if (i + flip) % 2 == 0 else h - length, length))
		"bays":
			if w >= 6 and h >= 5:
				var depth := 2 if h < 11 else 3
				var both := h >= depth * 2 + 3
				var gap := 3 if w >= 7 or _dice.randf() < 0.5 else 2
				var count := (w - 1) / gap
				var first := (w - (count - 1) * gap) / 2
				var top_only := _dice.randf() < 0.5
				var lips := _dice.randf() < 0.4 # short returns that half close each bay
				for i in count:
					var x := first + i * gap
					for top: bool in ([true, false] if both else [top_only]):
						down.append(Vector3i(x, 0 if top else h - depth, depth))
						if lips:
							across.append(Vector3i(x if i < count / 2.0 else x - 1, depth if top else h - depth, 1))
		"inner room":
			if w >= 8 and h >= 7:
				var inset := Vector2i(2 if w < 12 else 3, 2 if h < 11 else 3)
				var box := size - inset * 2
				var style := _dice.randi() % 3
				var opening := Vector2i(2 + box.x % 2, 2 + box.y % 2)
				var arm := (box - opening) / 2
				for far: int in [0, 1]:
					var y := inset.y + box.y * far
					var x := inset.x + box.x * far
					if style != 1: # open in the middle of the long sides
						across.append_array([Vector3i(inset.x, y, arm.x), Vector3i(inset.x + box.x - arm.x, y, arm.x)])
					else:
						across.append(Vector3i(inset.x, y, box.x))
					if style == 1 or style == 2: # open in the middle of the short sides
						down.append_array([Vector3i(x, inset.y, arm.y), Vector3i(x, inset.y + box.y - arm.y, arm.y)])
					else:
						down.append(Vector3i(x, inset.y, box.y))
		"corner screens":
			if w >= 7 and h >= 6:
				var inset := Vector2i(2 if w < 11 else 3, 2 if h < 10 else 3)
				var arm := Vector2i(clampi((w - inset.x * 2 - 2) / 2, 1, 3), clampi((h - inset.y * 2 - 1) / 2, 1, 2))
				var facing_out := _dice.randf() < 0.35
				for right: int in [0, 1]:
					for low: int in [0, 1]:
						var x := inset.x if right == 0 else w - inset.x
						var y := inset.y if low == 0 else h - inset.y
						across.append(Vector3i(x if right == 0 else x - arm.x, y, arm.x))
						if facing_out:
							x = x + arm.x if right == 0 else x - arm.x
						down.append(Vector3i(x, y if low == 0 else y - arm.y, arm.y))
		"pinwheel":
			if w >= 7 and h >= 7:
				var centre := size / 2
				var hub := Vector2i(1 if w < 11 else 2, 1 if h < 11 else 2)
				var arm := Vector2i(clampi(w / 4, 2, 4), clampi(h / 4, 2, 3))
				across.append_array([Vector3i(centre.x - hub.x - arm.x + 1, centre.y - hub.y, arm.x),
						Vector3i(centre.x + hub.x - 1, centre.y + hub.y, arm.x)])
				down.append_array([Vector3i(centre.x + hub.x, centre.y - hub.y - arm.y + 1, arm.y),
						Vector3i(centre.x - hub.x, centre.y + hub.y - 1, arm.y)])
	for line in across:
		for i in line.z:
			_add_partition(fittings, room, clear, Vector3i(line.x + i, line.y, 0), turned)
	for line in down:
		for i in line.z:
			_add_partition(fittings, room, clear, Vector3i(line.x, line.y + i, 1), turned)
	for spot in solid:
		var cell := room.area.position + (Vector2i(spot.y, spot.x) if turned else spot)
		if _plan.at(cell) == FLOOR and not clear.has(cell) and not _touches_edge(cell):
			fittings.solids[cell] = PILLAR
	_drop_stubs(fittings)
	return fittings


## Removes 2 m scraps standing alone, left where a longer partition would have blocked a doorway.
func _drop_stubs(fittings: Fittings) -> void:
	var ends: Dictionary[Vector2i, int] = {}
	for line in fittings.partitions:
		for end in _ends(line):
			ends[end] = ends.get(end, 0) + 1
	for line in fittings.partitions.keys():
		if _ends(line).all(func(end: Vector2i) -> bool: return ends[end] == 1 and not _meets_wall(end)):
			fittings.partitions.erase(line)


func _ends(line: Vector3i) -> Array[Vector2i]:
	var from := Vector2i(line.x, line.y)
	return [from, from + (Vector2i.RIGHT if line.z == 0 else Vector2i.DOWN)]


## Whether any of the four squares around this point is part of the walls.
func _meets_wall(point: Vector2i) -> bool:
	for around: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, -Vector2i.ONE]:
		if _plan.at(point + around) in [LevelLayout.EMPTY, CUT]:
			return true
	return false


## Evenly spaced positions, centred, that stay off the walls.
func _spread(length: int, gap: int) -> Array[int]:
	var count := maxi(1, (length - 3) / gap + 1)
	var first := (length - 1 - (count - 1) * gap) / 2
	var found: Array[int] = []
	for i in count:
		found.append(first + i * gap)
	return found


func _add_partition(fittings: Fittings, room: LevelLayout.RoomPlan, clear: Dictionary[Vector2i, bool],
		line: Vector3i, turned: bool) -> void:
	if turned:
		line = Vector3i(line.y, line.x, 1 - line.z)
	line += Vector3i(room.area.position.x, room.area.position.y, 0)
	var here := Vector2i(line.x, line.y)
	var beside := here + (Vector2i.UP if line.z == 0 else Vector2i.LEFT)
	if _plan.at(here) == FLOOR and _plan.at(beside) == FLOOR and not clear.has(here) and not clear.has(beside):
		fittings.partitions[line] = true


func _touches_edge(cell: Vector2i) -> bool:
	return SIDES.any(func(side: Vector2i) -> bool: return _plan.at(cell + side) in [LevelLayout.EMPTY, CUT])


## Loose cover, mostly against walls and partitions, where machines and crates would stand.
func _scatter_cover(index: int, clear: Dictionary[Vector2i, bool]) -> void:
	var room := _plan.rooms[index]
	var wanted := roundi(room.cells.size() * _rules.cover * _dice.randf_range(0.6, 1.4))
	var mirrored := _dice.randf() < _rules.tidiness
	for attempt in wanted * 8:
		if wanted <= 0:
			return
		var cell := room.cells[_dice.randi() % room.cells.size()]
		if not _touches_edge(cell) and _dice.randf() < 0.6:
			continue
		var fittings := Fittings.new()
		var spots: Array[Vector2i] = [cell]
		if _dice.randf() < 0.4:
			spots.append(cell + SIDES[_dice.randi() % 4])
		if mirrored:
			for spot in spots.duplicate():
				spots.append(room.area.position + room.area.end - Vector2i.ONE - spot)
		var fits := true
		for spot in spots:
			fits = fits and _owner.get(spot, -1) == index and _plan.at(spot) == FLOOR and not clear.has(spot)
			fittings.solids[spot] = COVER
		if fits and _try_fittings(index, fittings):
			wanted -= fittings.solids.size()


## Adds the fittings if you can still get everywhere, with a way 4 m wide between all the doorways.
func _try_fittings(index: int, fittings: Fittings) -> bool:
	for cell in fittings.solids:
		_plan.cells[cell] = fittings.solids[cell]
	for line in fittings.partitions:
		_plan.partitions[line] = true
	if _all_reachable(index) and _wide_way_through(index):
		return true
	for cell in fittings.solids:
		_plan.cells[cell] = FLOOR
	for line in fittings.partitions:
		_plan.partitions.erase(line)
	return false


func _all_reachable(index: int) -> bool:
	var open: Array[Vector2i] = _plan.rooms[index].cells.filter(
			func(cell: Vector2i) -> bool: return _plan.at(cell) == FLOOR)
	var reached := _flood(open[0], func(cell: Vector2i, side: Vector2i) -> bool:
			return _owner.get(cell + side, -1) == index and _plan.can_step(cell, side))
	return reached.size() == open.size()


## Checks with something 2 squares across, named by its top left square.
func _wide_way_through(index: int) -> bool:
	var doors: Array[Vector2i] = []
	for link in _plan.links:
		if index in [link.from, link.to]:
			doors.append(link.area.position)
	var reached := _flood(doors[0], func(cell: Vector2i, side: Vector2i) -> bool:
			var next := cell + side
			var owner: int = _owner.get(next, -1)
			return (owner == index or owner == -1) and _wide_spot(next))
	return doors.all(func(door: Vector2i) -> bool: return reached.has(door))


func _wide_spot(cell: Vector2i) -> bool:
	return _plan.can_step(cell, Vector2i.RIGHT) and _plan.can_step(cell, Vector2i.DOWN) \
			and _plan.can_step(cell + Vector2i.ONE, Vector2i.UP) and _plan.can_step(cell + Vector2i.ONE, Vector2i.LEFT)


func _flood(from: Vector2i, can_go: Callable) -> Dictionary[Vector2i, bool]:
	var reached: Dictionary[Vector2i, bool] = {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side in SIDES:
			if not reached.has(cell + side) and can_go.call(cell, side):
				reached[cell + side] = true
				queue.append(cell + side)
	return reached


# --- Helpers ---------------------------------------------------------------------------------------


func _pick(weights: Dictionary, otherwise: String) -> String:
	var total := 0.0
	for name: String in weights:
		total += weights[name]
	var roll := _dice.randf() * total
	for name: String in weights:
		roll -= weights[name]
		if roll < 0.0:
			return name
	return otherwise


## Shifts everything so the top left square is 0, 0, with space for the outside walls.
func _move_to_origin() -> void:
	var area := _plan.rooms[0].area
	for room in _plan.rooms:
		area = area.merge(room.area)
	for link in _plan.links:
		area = area.merge(link.area)
	area = area.grow(1)
	var shift := -area.position
	_plan.size = area.size
	var cells: Dictionary[Vector2i, int] = {}
	for cell in _plan.cells:
		cells[cell + shift] = _plan.cells[cell]
	_plan.cells = cells
	var partitions: Dictionary[Vector3i, bool] = {}
	for line in _plan.partitions:
		partitions[line + Vector3i(shift.x, shift.y, 0)] = true
	_plan.partitions = partitions
	for room in _plan.rooms:
		room.area.position += shift
		for i in room.cells.size():
			room.cells[i] += shift
	for link in _plan.links:
		link.area.position += shift
	for i in _plan.items.size():
		_plan.items[i] += shift
	_plan.start += shift
	_plan.exit += shift
