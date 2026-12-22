class_name LevelLayout
extends RefCounted
## A finished floor plan: plain data on a grid of 2 m squares, with nothing about how it is drawn.
## Walls are not stored. They stand on the empty squares around the floor, as the ship pieces expect.

const METRES := 2.0
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]

## CUT is a wall across a room's corner at 45 degrees.
enum { EMPTY, FLOOR, CUT, PILLAR, COVER }
## SIDE is a room off the route from the start to the exit.
enum Role { START, ROUTE, SIDE, EXIT }


class RoomPlan:
	var area: Rect2i
	## Every square inside the outline, including any with pillars or cover on them.
	var cells: Array[Vector2i] = []
	var role := Role.SIDE
	var outline := ""
	var inside := "open"


class Link:
	var from: int
	var to: int
	var area: Rect2i
	## Squares walked from one room to the other. 2 is just the thickness of the walls.
	var length: int
	var width: int
	## Not needed to reach every room, but gives a way round.
	var extra := false


var seed_used := 0
var size := Vector2i.ZERO
var cells: Dictionary[Vector2i, int] = {}
var rooms: Array[RoomPlan] = []
var links: Array[Link] = []
## Thin partitions along the edges of squares. (x, y, 0) is the top edge of square x, y; (x, y, 1) its left edge.
var partitions: Dictionary[Vector3i, bool] = {}
## Rooms from the start to the exit, by the shortest way.
var route: Array[int] = []
var start := Vector2i.ZERO
var exit := Vector2i.ZERO
## One in each side room, as a reason to go there.
var items: Array[Vector2i] = []


func at(cell: Vector2i) -> int:
	return cells.get(cell, EMPTY)


## Whether you can step from a square to the one beside it.
func can_step(from: Vector2i, side: Vector2i) -> bool:
	return at(from) == FLOOR and at(from + side) == FLOOR and not partitions.has(edge(from, side))


## The edge between a square and the one beside it.
static func edge(cell: Vector2i, side: Vector2i) -> Vector3i:
	match side:
		Vector2i.UP: return Vector3i(cell.x, cell.y, 0)
		Vector2i.DOWN: return Vector3i(cell.x, cell.y + 1, 0)
		Vector2i.LEFT: return Vector3i(cell.x, cell.y, 1)
	return Vector3i(cell.x + 1, cell.y, 1)


## Whether the room is to the right of, and above, a CUT square.
func cut_faces(cell: Vector2i) -> Vector2i:
	return Vector2i(1 if at(cell + Vector2i.RIGHT) != EMPTY and at(cell + Vector2i.RIGHT) != CUT else -1,
			-1 if at(cell + Vector2i.UP) != EMPTY and at(cell + Vector2i.UP) != CUT else 1)


## Everything a bullet can bounce off, as pairs of points measured in squares.
func surfaces() -> PackedVector2Array:
	var lines := PackedVector2Array()
	for cell in cells:
		var corner := Vector2(cell)
		match at(cell):
			FLOOR, COVER:
				for side in SIDES:
					if at(cell + side) in [EMPTY, PILLAR]:
						var middle := corner + Vector2(0.5, 0.5) + Vector2(side) * 0.5
						var along := Vector2(side.y, side.x) * 0.5
						lines.append_array([middle - along, middle + along])
				if at(cell) == COVER:
					_add_box(lines, Rect2(corner, Vector2.ONE).grow(-0.1))
			CUT:
				var faces := cut_faces(cell)
				if faces.x == -faces.y:
					lines.append_array([corner, corner + Vector2.ONE])
				else:
					lines.append_array([corner + Vector2.DOWN, corner + Vector2.RIGHT])
	for wall in partitions:
		_add_box(lines, partition_box(wall))
	return lines


## A partition's footprint, in squares. It is 0.4 m thick.
static func partition_box(wall: Vector3i) -> Rect2:
	var from := Vector2(wall.x, wall.y)
	return Rect2(from, Vector2.RIGHT if wall.z == 0 else Vector2.DOWN).grow(0.1)


func _add_box(lines: PackedVector2Array, box: Rect2) -> void:
	var a := box.position
	var b := Vector2(box.end.x, a.y)
	var c := box.end
	var d := Vector2(a.x, box.end.y)
	lines.append_array([a, b, b, c, c, d, d, a])


## The longest stretch that is 6 m wide or less from wall to wall, in metres. Partitions and cover
## don't count as walls. This is measured from the floor, so it catches rooms that act like hallways too.
func longest_hallway() -> float:
	var longest := 0
	for along: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var across := Vector2i(along.y, along.x)
		for cell in cells:
			if _is_narrow(cell, across) and not _is_narrow(cell - along, across):
				var length := 1
				while _is_narrow(cell + along * length, across):
					length += 1
				longest = maxi(longest, length)
	return longest * METRES


func _is_narrow(cell: Vector2i, across: Vector2i) -> bool:
	if at(cell) in [EMPTY, CUT]:
		return false
	var width := 1
	for side: Vector2i in [across, -across]:
		var here := cell + side
		while width <= 3 and at(here) not in [EMPTY, CUT]:
			width += 1
			here += side
	return width <= 3


## The longest straight line of open floor, across or up and down the level, in metres.
func longest_clear_line() -> float:
	var longest := 0
	for cell in cells:
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if at(cell) != FLOOR or can_step(cell, -side):
				continue
			var length := 1
			var here := cell
			while can_step(here, side):
				here += side
				length += 1
			longest = maxi(longest, length)
	return longest * METRES


## Lists anything that would make the level unplayable or that the wall pieces can't build. Empty is good.
func problems() -> PackedStringArray:
	var found := PackedStringArray()
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side in SIDES:
			if can_step(cell, side) and not reached.has(cell + side):
				reached[cell + side] = true
				queue.append(cell + side)
	for cell in cells:
		if at(cell) == FLOOR and not reached.has(cell):
			found.append("floor at %s can't be reached" % cell)
	for needed: Vector2i in items + [start, exit]:
		if at(needed) != FLOOR:
			found.append("start, exit or item at %s isn't on open floor" % needed)
	for cell in cells:
		for side in SIDES:
			if at(cell + side) == EMPTY and not wall_fits(cells, cell + side):
				found.append("no wall piece fits at %s" % (cell + side))
	return found


## Wall pieces face the floor on one side, or on two sides that meet at a corner.
static func wall_fits(on: Dictionary[Vector2i, int], cell: Vector2i) -> bool:
	var open := SIDES.map(func(side: Vector2i) -> bool: return on.get(cell + side, EMPTY) not in [EMPTY, CUT])
	return open.count(true) <= 2 and not (open[0] and open[2]) and not (open[1] and open[3])
