extends Ability
## Throws back everything near the player. Dangerous bullets, the enemies' as well, become safe blue
## ones that fly outwards and stop at the first wall. Enemies are pushed away and held up for a
## moment, except bosses and those that never move. Poison dries up, and the player is cured.

const PUSH_TIME := 0.25

var radius := 5.5
## How far enemies are pushed, in metres.
var push := 4.0
## Seconds before they act again.
var stun := 1.2

var _push_left := 0.0
var _pushed: Array[Enemy] = []


func _use() -> bool:
	_catch_enemies()
	var bullets := _catch_bullets()
	var poison := Poison.of(_player.get_parent()).clear_near(_player, radius)
	if _pushed.is_empty() and not bullets and not poison:
		return false
	AbilityEffect.add(_player.get_parent(), AbilityEffect.Kind.PULSE, global_position, radius, 0.45)
	return true


func _act(delta: float) -> void:
	if _push_left <= 0.0:
		return
	_push_left -= delta
	for enemy: Variant in _pushed:
		if is_instance_valid(enemy) and enemy.is_alive():
			var way: Vector3 = enemy.global_position - global_position
			way.y = 0.0
			enemy.move_and_collide(way.normalized() * push / PUSH_TIME * delta)


func _catch_enemies() -> void:
	_pushed.clear()
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_alive() and not enemy.boss and not enemy.rooted \
				and enemy.global_position.distance_to(global_position) <= radius:
			enemy.hold_up(stun)
			_pushed.append(enemy)
	_push_left = PUSH_TIME


func _catch_bullets() -> bool:
	var bullets := _bullets()
	var caught := false
	for bullet in bullets.live:
		var offset := _offset_to(bullet)
		var dangerous := not bullet.from_player or (bullet.bounces > 0 and not bullet.safe)
		if not dangerous or offset.length() > radius:
			continue
		caught = true
		if not bullet.from_player:
			bullet.from_player = true
			bullet.shooter_id = _player.get_instance_id()
			bullet.bursts = 0
			bullet.ignores.clear()
			bullet.damage = maxi(bullet.damage, _player.gun.damage)
		bullet.safe = true
		bullet.bounces = 0
		bullet.bounces_allowed = 0
		bullet.direction = offset.normalized() if offset.length() > 0.1 else -bullet.direction
		bullet.speed = _player.gun.bullet_speed
		bullet.time_left = bullets.lifetime
		bullet.passed.clear()
		bullet.left_enemy = 0
		bullet.gone = Bullets.MUZZLE + 0.01 # a bullet still inside the gun isn't drawn
	return caught
