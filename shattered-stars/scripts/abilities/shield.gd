extends Ability
## Surrounds the player for a moment. Nothing hurts them, and bullets bounce off it, so it makes
## the crossfire worse. The player's own fresh shots still go out through it.

var seconds := 1.5
var radius := 1.15

var _left := 0.0
var _bubble: AbilityEffect


func protects() -> bool:
	return _left > 0.0


func _use() -> bool:
	_left = seconds
	Sounds.play("ability_shield")
	_bubble = AbilityEffect.add(self, AbilityEffect.Kind.SHIELD, global_position, radius, seconds)
	return true


func _act(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	var bullets := _bullets()
	for bullet in bullets.live:
		if bullet.from_player and bullet.bounces == 0:
			continue
		var offset := _offset_to(bullet)
		if offset.length() > radius + Bullets.RADIUS * bullet.size or offset.dot(bullet.direction) >= 0.0:
			continue
		var normal := offset.normalized()
		# An extra bounce, so it doesn't use up one of the bullet's own.
		bullet.bounces += 1
		bullet.bounces_allowed += 1
		bullets._show_bounce(bullet, normal)
		bullet.gone = 0.0
		bullet.direction = bullet.direction.bounce(normal)
		bullet.passed.clear()
		if is_instance_valid(_bubble): # it can fade just before the shield ends
			_bubble.flash()
