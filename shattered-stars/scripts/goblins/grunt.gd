extends Shooter
## Fires pairs of badly aimed shots, and circles the player in between.

var _around := 1.0 if randf() < 0.5 else -1.0


func _act(target: Player, delta: float) -> void:
	super(target, delta)
	if _windup_left > 0.0 or _shots_left > 0:
		return
	# The rest of the time it only stands still when it is at the right distance.
	var offset := _way_to(target)
	if _can_see(target) and absf(offset.length() - preferred_distance) < 1.0:
		_walk(offset.rotated(Vector3.UP, _around * PI / 2.0), delta)


func _shoot() -> void:
	super()
	if randf() < 0.3:
		_around = -_around
