extends Enemy
## Runs straight at the nearest player and hits them up close.

@export var damage := 2
@export var attack_range := 1.3
@export var attack_interval := 0.8

var _attack_cooldown := 0.0


func _act(target: Player, delta: float) -> void:
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	var offset := target.global_position - global_position
	offset.y = 0.0
	if offset.length() <= attack_range:
		if _attack_cooldown == 0.0:
			_attack_cooldown = attack_interval
			target.take_damage(damage)
			$Visual.attack()
		return
	_face(offset)
	velocity = offset.normalized() * speed
	move_and_slide()
