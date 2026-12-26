extends Ability
## Jumps the way the player is walking, or aiming when they stand still. It goes past enemies,
## bullets and cover, but never lands inside one or outside the arena. Nothing hurts for a moment
## afterwards, so it is safe to land in the thick of things and shoot a way out.

## In metres.
var distance := 7.5
## Seconds in which nothing hurts, from the jump.
var safe_for := 0.4
## It does nothing if it can't get at least this far.
var shortest := 1.5

var _safe_left := 0.0


func protects() -> bool:
	return _safe_left > 0.0


func _act(delta: float) -> void:
	_safe_left = maxf(_safe_left - delta, 0.0)


func _use() -> bool:
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var way := Vector3(move.x, 0.0, move.y).normalized()
	if way == Vector3.ZERO:
		way = -_player.global_basis.z
	var from := _player.global_position
	var to := _landing(from, way)
	if from.distance_to(to) < shortest:
		return false
	_player.global_position = to
	_player.reset_physics_interpolation()
	_safe_left = safe_for
	_player.protect(maxf(_player._immunity_left, safe_for)) # which makes them blink
	var arena := _player.get_parent()
	AbilityEffect.add(arena, AbilityEffect.Kind.LEAVE, from, 1.1, 0.35)
	AbilityEffect.add(arena, AbilityEffect.Kind.TRAIL, from, 0.35, 0.3, to)
	AbilityEffect.add(arena, AbilityEffect.Kind.ARRIVE, to, 1.3, 0.35)
	return true


## The furthest clear spot. Beside a wall it slides along it.
func _landing(from: Vector3, way: Vector3) -> Vector3:
	var arena := _player.get_parent() as Arena
	var reach := distance
	while reach >= shortest:
		var to := arena.inside(from + way * reach, 0.5)
		if _is_clear(to):
			return to
		reach -= 0.25
	return from


func _is_clear(at: Vector3) -> bool:
	var shape: CollisionShape3D = _player.get_node("Shape")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape.shape
	query.transform.origin = at + shape.position + Vector3.UP * 0.05
	query.collision_mask = _player.collision_mask
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
