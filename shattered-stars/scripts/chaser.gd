extends Enemy
## Runs straight at the nearest player and hits them up close.

@export var damage := 2
@export var attack_range := 1.3
@export var attack_interval := 0.8
## Warning time before a hit lands. Getting out of reach in time avoids it.
@export var windup := 0.35

var _attack_cooldown := 0.0
var _windup_left := 0.0


func _act(target: Player, delta: float) -> void:
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	var offset := target.global_position - global_position
	offset.y = 0.0
	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0 and offset.length() <= attack_range + 0.2:
			target.take_damage(damage)
		return
	if offset.length() <= attack_range:
		_face(offset)
		if _attack_cooldown == 0.0:
			_attack_cooldown = attack_interval
			_windup_left = windup
			_pulse(1.35, windup)
			$Visual.attack()
		return
	var way := _way_to(target)
	_face(way)
	_walk(way, delta)
