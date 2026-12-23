extends "res://tests/smoke_test.gd"
## Checks the aliens: hatching, splitting, hiding and their boss. Run it like the smoke test:
##   godot --headless --fixed-fps 60 --script res://tests/aliens_test.gd


func _run() -> void:
	DebugOptions.set_wizard_mode(false)
	await _test_eggs()
	await _test_trine()
	await _test_biting()
	await _test_brooder()
	await _test_spire()
	await _test_ink()
	await _test_matriarch()
	print("%d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


func _alien(arena: Arena, type: String, at: Vector3) -> Enemy:
	return arena.add_enemy(load("res://scenes/enemies/%s.tscn" % type), at)


func _count(arena: Arena, name_start: String) -> int:
	return arena.enemies().filter(func(enemy: Enemy) -> bool:
		return enemy.scene_file_path.get_file().begins_with(name_start)).size()


func _test_eggs() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(9, 0, 9)
	_alien(arena, "egg", Vector3(-6, 0, 0))
	await _steps(60 * 6)
	_check(_count(arena, "egg") == 1 and _count(arena, "hatchling") == 0, "an egg waits")
	await _steps(75)
	_check(_count(arena, "egg") == 0 and _count(arena, "hatchling") == 2, "then lets out two hatchlings")

	arena = await _practice()
	arena.player.global_position = Vector3(9, 0, 9)
	_alien(arena, "egg", Vector3(-6, 0, 0)).take_damage(999)
	await _steps(60 * 8)
	_check(arena.enemies().is_empty() and arena.kills == 1, "one killed in time lets out none")

	arena = await _practice()
	arena.player.global_position = Vector3(9, 0, 9)
	for i in 25:
		_alien(arena, "egg", Vector3(-9 + i % 5, 0, -9 + i / 5))
	await _steps(60 * 9)
	_check(_count(arena, "egg") == 25, "eggs wait while the arena is full")


func _test_trine() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(9, 0, 9)
	var trine := _alien(arena, "trine", Vector3(-4, 0, -9))
	await _steps(10)
	trine.take_damage(999)
	await _steps(1)
	_check(_count(arena, "shard") == 3, "a trine splits into three shards")
	await _steps(40)
	var shards := arena.enemies()
	var spread := shards[0].global_position.distance_to(shards[1].global_position)
	_check(spread > 1.5, "which are thrown apart")
	_check(shards.all(func(shard: Enemy) -> bool: return shard.get_node("Hiding").is_hidden()), "and fade out")
	shards[0].take_damage(1)
	await _steps(30)
	_check(not shards[0].get_node("Hiding").is_hidden() and shards[1].get_node("Hiding").is_hidden(),
			"a hit brings one back into view")

	# Next to the player, whose health shows when each was able to bite.
	arena = await _practice()
	arena.player.global_position = Vector3(-6, 0, 0)
	var shard := _alien(arena, "shard", Vector3(-1, 0, 0))
	var hiding: Hiding = shard.get_node("Hiding")
	var seen := 0
	while arena.player.health == 10 and seen < 60 * 20:
		await _steps(1)
		seen = seen + 1 if hiding._faded < 0.5 else 0
	_check(arena.player.health < 10 and seen >= 30, "a shard is in view for half a second before it bites")


func _test_biting() -> void:
	for type: String in ["hatchling", "trine"]:
		var arena := await _practice()
		arena.player.global_position = Vector3(-6, 0, 0)
		_alien(arena, type, Vector3(-1, 0, 0))
		await _steps(60 * 4)
		_check(arena.player.health < 10, "a %s bites" % type)


func _test_brooder() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(-6, 0, 0)
	var brooder: Brooder = _alien(arena, "brooder", Vector3(2, 0, 0))
	var most := 0
	for i in 60 * 60:
		await _steps(1)
		most = maxi(most, _count(arena, "egg"))
		for enemy in arena.enemies():
			if not enemy is Egg and not enemy is Brooder:
				enemy.take_damage(999)
	_check(most in [1, 2, 3] and brooder._laid == 4 and _count(arena, "egg") == 0, "a brooder lays four eggs, then stops")
	brooder.take_damage(1)
	await _steps(3)
	_check(get_nodes_in_group("ink").size() == 1, "it lets out ink when first hit")
	brooder.take_damage(999)
	await _steps(3)
	_check(_count(arena, "egg") == 2 and get_nodes_in_group("ink").size() == 2, "it spills two eggs, under more ink")


func _test_spire() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(3, 0, 0)
	var spire: Spire = _alien(arena, "spire", Vector3(-9, 0, 0))
	while not spire._is_open:
		await _steps(1)
	spire.take_bullet(1, Vector3.ZERO)
	_check(spire.health == spire.full_health - 2, "an open spire takes double")
	await _steps(120)
	var eggs := arena.enemies().filter(func(enemy: Enemy) -> bool: return enemy is Egg)
	_check(eggs.size() == 1 and eggs[0].global_position.distance_to(arena.player.global_position) < 5.0,
			"it lobs an egg near the player")
	spire.take_bullet(1, Vector3.ZERO)
	_check(spire.health == spire.full_health - 3, "a closed one takes normal damage")


func _test_ink() -> void:
	var arena := await _practice()
	for i in 4:
		InkCloud.let_out(arena, Vector3(i * 3 - 6, 0, 0), 1.0)
		await _steps(5)
	await _steps(5)
	_check(get_nodes_in_group("ink").size() == 2, "at most two clouds are thick at once")
	await _steps(60 * 7)
	_check(arena.find_children("*", "InkCloud", false, false).is_empty() and get_nodes_in_group("ink").is_empty(),
			"clouds go away")


func _test_matriarch() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(9, 0, 9)
	var boss: Matriarch = _alien(arena, "matriarch", Vector3.ZERO)
	boss.set_physics_process(false)
	await _steps(3)
	_shoot_from(arena, Vector3(0, 0, 6), Vector3.FORWARD) # she faces -Z, so this is a plate
	await _steps(25)
	_check(boss.health == boss.full_health and boss._plate_health[1] == boss.plate_health - 1
			and arena.bullets.live[0].direction.z > 0.0, "bullets bounce off her plates and wear them down")
	arena.bullets.live.clear()
	_shoot_from(arena, Vector3(0, 0, -7), Vector3.BACK)
	await _steps(30)
	_check(boss.health == boss.full_health - 1, "her head takes normal damage")
	boss._shields[1].struck.emit(999)
	await _steps(5)
	_check(boss.plates_lost == 1 and _count(arena, "trine") == boss.trines_a_plate and not is_instance_valid(boss._shields[1]),
			"a broken plate becomes a trine")
	_check(boss.get_node("Hiding").is_hidden() and get_nodes_in_group("ink").size() == 1, "and she hides in ink")
	await _steps(30)
	var skin: MeshInstance3D = boss.get_node("Visual").find_child("Body", true, false)
	_check(skin.material_override != null and skin.material_override.render_priority > 5, "but is drawn on top of it")
	boss.take_damage(1)
	await _steps(30)
	_check(boss.get_node("Hiding")._faded == 0.0 and skin.material_override != null, "a hit shows her at once, still above the ink")
	await _steps(60 * 6)
	_check(skin.material_override == null, "she looks normal once the ink is gone")
	boss.take_damage(ceili(boss.full_health / 2.0) + 2)
	await _steps(5)
	_check(boss.plates_lost == 2, "a plate also comes off as she is hurt")
	arena.go_to_wave(0)
	await _steps(5)

	# A long fight with nobody shooting.
	arena = await _practice()
	DebugOptions.no_damage = true
	boss = _alien(arena, "matriarch", Vector3(-7, 0, 0))
	arena.player.global_position = Vector3(7, 0, 0)
	var charged := 0
	var unseen := false
	var inside := true
	for i in 60 * 80:
		await _steps(1)
		if i in [600, 1500, 2400]:
			boss.take_damage(ceili(boss.full_health / 4.0))
		for enemy in arena.enemies():
			if absf(enemy.position.x) > 11.0 or absf(enemy.position.z) > 11.0:
				if inside:
					print("outside: %s at %s" % [enemy.scene_file_path, enemy.position])
				inside = false
			if enemy != boss and i % 200 == 0:
				enemy.take_damage(999)
		if boss.state == Rammer.State.CHARGE:
			charged += 1
			unseen = unseen or boss.get_node("Hiding")._faded > 0.0
		if i == 60 * 30:
			arena.player.global_position = Vector3(0, 0, 9)
	_check(boss.plates_lost == 3 and charged > 0 and not unseen, "she charges, and never out of sight")
	_check(inside, "everything stays in the arena")
	DebugOptions.no_damage = false
	for i in 3:
		_alien(arena, "trine", Vector3(-9 + i * 2, 0, 9))
	_alien(arena, "brooder", Vector3(-9, 0, 7))
	await _steps(5)
	boss.take_damage(9999)
	await _steps(5)
	_check(arena.enemies().is_empty(), "everything dies with her")
	await _steps(200)
