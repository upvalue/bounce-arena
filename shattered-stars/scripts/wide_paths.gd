class_name WidePaths
## Finds the way round cover for something too wide to just walk at the player.
## Looks at the arena once, so make a new one after cover changes.

## Squares are 1 m, centred on whole metres.
const EDGE := 10

var _grid := AStarGrid2D.new()


func _init(space: PhysicsDirectSpaceState3D, radius: float) -> void:
	_grid.region = Rect2i(-EDGE, -EDGE, EDGE * 2 + 1, EDGE * 2 + 1)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Bullets.WORLD_LAYER
	for x in range(-EDGE, EDGE + 1):
		for z in range(-EDGE, EDGE + 1):
			query.transform.origin = Vector3(x, 1.0, z)
			if not space.intersect_shape(query, 1).is_empty():
				_grid.set_point_solid(Vector2i(x, z))


## Which way to drive now to end up as close to there as it can get.
func way(from: Vector3, to: Vector3) -> Vector3:
	var start := nearest_free(from)
	var path := _grid.get_id_path(start, nearest_free(to), true)
	var next := Vector3(start.x, 0.0, start.y)
	# Head for the furthest point it can drive straight to.
	for square in path:
		var point := Vector3(square.x, 0.0, square.y)
		if not is_clear(from, point):
			break
		next = point
	return Vector3(next.x - from.x, 0.0, next.z - from.z)


## Whether it fits all along a straight line.
func is_clear(from: Vector3, to: Vector3) -> bool:
	var steps := ceili(from.distance_to(to) / 0.4)
	for i in range(1, steps + 1):
		var at := from.lerp(to, i / float(steps))
		if _is_solid(Vector2i(roundi(at.x), roundi(at.z))):
			return false
	return true


func random_free() -> Vector3:
	for attempt in 50:
		var square := Vector2i(randi_range(-EDGE, EDGE), randi_range(-EDGE, EDGE))
		if not _grid.is_point_solid(square):
			return Vector3(square.x, 0.0, square.y)
	return Vector3.ZERO


func nearest_free(at: Vector3) -> Vector2i:
	var here := Vector2(at.x, at.z)
	var best := Vector2i.ZERO
	var best_distance := INF
	for x in range(-EDGE, EDGE + 1):
		for z in range(-EDGE, EDGE + 1):
			var distance := here.distance_squared_to(Vector2(x, z))
			if distance < best_distance and not _grid.is_point_solid(Vector2i(x, z)):
				best = Vector2i(x, z)
				best_distance = distance
	return best


func _is_solid(square: Vector2i) -> bool:
	return not _grid.is_in_boundsv(square) or _grid.is_point_solid(square)
