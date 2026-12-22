extends Enemy
## Runs at the player with a pot of spores, which bursts when it gets there or is shot.
## Either way it leaves poison, so where it dies matters.

@export var damage := 1
@export var bursts_within := 1.1
## Warning time once it is close. Getting away in time avoids the hit, but not the poison.
@export var windup := 0.2

var _windup_left := 0.0


func _ready() -> void:
	killed.connect(func() -> void: Poison.of(get_parent()).add_pool(global_position))


func _act(target: Player, delta: float) -> void:
	var offset := _way_to(target)
	_face(offset)
	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0:
			if offset.length() <= bursts_within + 0.2:
				target.take_damage(damage)
			take_damage(health)
	elif offset.length() <= bursts_within:
		_windup_left = windup
		_pulse(1.4, windup)
	else:
		_walk(offset, delta)
