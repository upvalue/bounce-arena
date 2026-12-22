extends Ability
## Turns the player's own bounced bullets safe again and throws them outwards. They are as good as
## newly fired, so they will bounce, and be dangerous, all over again.

var radius := 4.5


func _use() -> bool:
	var caught := false
	for bullet in _bullets().live:
		var offset := _offset_to(bullet)
		if not bullet.from_player or bullet.bounces == 0 or offset.length() > radius:
			continue
		caught = true
		bullet.bounces = 0
		bullet.direction = offset.normalized() if offset.length() > 0.1 else -bullet.direction
		bullet.speed = _player.gun.bullet_speed
		bullet.time_left = _bullets().lifetime
		bullet.passed.clear()
		bullet.gone = Bullets.MUZZLE + 0.01 # a bullet still inside the gun isn't drawn
	if caught:
		Sounds.play("ability_pulse")
		AbilityEffect.add(_player.get_parent(), AbilityEffect.Kind.PULSE, global_position, radius, 0.45)
	return caught
