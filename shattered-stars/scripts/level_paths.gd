class_name LevelPaths
extends RefCounted
## Helps enemies find their way through a generated level. One of these is shared by all of them:
## it works out how far every square is from the player, and only again when the player changes square.

const CLEARANCE := 0.6

var _walls: LevelWalls
var _layout: LevelLayout
var _target := Vector2i(-1, -1)
var _steps: Dictionary[Vector2i, int] = {}


func _init(walls: LevelWalls) -> void:
	_walls = walls
	_layout = walls.layout


## Which way to walk to get to the target. Straight there when nothing is in the way.
func way(walker: Node3D, target: Vector3) -> Vector3:
	var from := walker.global_position
	var straight := Vector3(target.x - from.x, 0.0, target.z - from.z)
	if _can_walk_straight(walker, straight):
		return straight
	_measure_from(_floor_near(target))
	var here := _floor_near(from)
	var best := here
	for y in range(-1, 2):
		for x in range(-1, 2):
			var next := here + Vector2i(x, y)
			if _steps.get(next, 9999) < _steps.get(best, 9999) and _can_go(here, x, y):
				best = next
	if best == here:
		return straight
	var to := _walls.place(best) - from
	to.y = 0.0
	return to


## Checks both shoulders, so nobody tries to cut a corner too finely.
func _can_walk_straight(walker: Node3D, way_there: Vector3) -> bool:
	var space := walker.get_world_3d().direct_space_state
	var shoulder := way_there.normalized().cross(Vector3.UP) * CLEARANCE
	for side: Vector3 in [shoulder, -shoulder]:
		var from := walker.global_position + side + Vector3.UP * Bullets.HEIGHT
		var query := PhysicsRayQueryParameters3D.create(from, from + way_there, Bullets.WORLD_LAYER)
		query.hit_from_inside = true
		if not space.intersect_ray(query).is_empty():
			return false
	return true


func _can_go(from: Vector2i, x: int, y: int) -> bool:
	var across := Vector2i(x, 0)
	var down := Vector2i(0, y)
	if x == 0 or y == 0:
		return _layout.can_step(from, across + down)
	return _layout.can_step(from, across) and _layout.can_step(from + across, down) \
			and _layout.can_step(from, down) and _layout.can_step(from + down, across)


func _measure_from(target: Vector2i) -> void:
	if target == _target:
		return
	_target = target
	_steps = {target: 0}
	var queue: Array[Vector2i] = [target]
	var next := 0
	while next < queue.size():
		var cell := queue[next]
		next += 1
		for side in LevelLayout.SIDES:
			if not _steps.has(cell + side) and _layout.can_step(cell, side):
				_steps[cell + side] = _steps[cell] + 1
				queue.append(cell + side)


## The open square someone is on, or the nearest one if they are squeezed into a cut corner.
func _floor_near(point: Vector3) -> Vector2i:
	var here := _walls.square_at(point)
	if _layout.at(here) == LevelLayout.FLOOR:
		return here
	var best := here
	var best_distance := INF
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell := here + Vector2i(x, y)
			var distance := _walls.place(cell).distance_to(point)
			if _layout.at(cell) == LevelLayout.FLOOR and distance < best_distance:
				best = cell
				best_distance = distance
	return best
