class_name Brood
## Lets enemies loose from another enemy: hatchlings from an egg, shards from a trine.


## Adds one as close as it can to a spot, without putting it inside cover or a wall.
## Returns null outside an arena, or when nothing fits.
static func let_loose(from: Node3D, scene: PackedScene, at: Vector3) -> Enemy:
	return add(from.get_parent() as Arena, scene, at, from.global_position)


static func add(arena: Arena, scene: PackedScene, at: Vector3, from: Vector3) -> Enemy:
	if arena == null or not arena.stage in [Arena.Stage.FIGHT, Arena.Stage.PRACTICE]:
		return null
	var spot := free_spot(arena, at, from)
	return arena.add_enemy(scene, spot) if spot != Vector3.INF else null


## Being shoved by the boss must never push one into a wall, or the wave could never end.
## The arena does this too, but before anyone moves, so one could still end each frame in a wall.
static func keep_inside(who: Enemy) -> void:
	var arena := who.get_parent() as Arena
	if arena != null:
		who.position = arena.inside(who.position, 0.5)


## The first clear place on the way back from `at` to `from`, then around both.
static func free_spot(arena: Arena, at: Vector3, from: Vector3, radius := 0.45) -> Vector3:
	at = arena.inside(Vector3(at.x, 0.0, at.z), 0.8)
	from = arena.inside(Vector3(from.x, 0.0, from.z), 0.8)
	for i in 4:
		var spot := at.lerp(from, i / 3.0)
		if _is_free(arena, spot, radius):
			return spot
	for reach: float in [0.8, 1.6, 2.4]:
		for i in 8:
			var spot := arena.inside(from + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8) * reach, 0.8)
			if _is_free(arena, spot, radius):
				return spot
	return Vector3.INF


## Clear of walls and cover. Other enemies don't matter: they push past each other.
static func _is_free(arena: Arena, at: Vector3, radius: float) -> bool:
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = at + Vector3.UP
	query.collision_mask = Bullets.WORLD_LAYER
	return arena.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
