extends SceneTree
## Checks the goblins and their poison. Run it like the smoke test:
##   godot --headless --fixed-fps 60 --script res://tests/goblin_test.gd

var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	DebugOptions.wizard_mode = false
	DebugOptions.no_damage = false
	await _test_pools()
	await _test_sickness()
	await _test_runt()
	await _test_grunt()
	await _test_sporeback()
	await _test_bilger()
	await _test_puffcap()
	await _test_chief_bombs()
	await _test_chief()
	print("%d failures" % failures)
	quit(1 if failures > 0 else 0)


func _test_pools() -> void:
	var arena := await _practice()
	var player := arena.player
	player.global_position = Vector3(6, 0, 0)
	var poison := Poison.of(arena)
	poison.add_pool(player.global_position)
	await _steps(25)
	_check(player.health == 10, "a pool is harmless while it spreads")
	await _steps(35)
	_check(player.health == 9, "then standing in it hurts")
	await _steps(60)
	_check(player.health == 8, "once a second")
	poison.add_pool(player.global_position)
	poison.add_pool(player.global_position)
	await _steps(120)
	_check(player.health == 6, "more pools in one place don't hurt more")
	player.global_position = Vector3(-6, 0, 0)
	await _steps(120)
	_check(player.health == 6, "walking out of it stops it")
	await _steps(60 * 5)
	_check(poison.pools.is_empty() and poison.get_child_count() == 0, "pools dry up and are removed")

	var robot := arena.add_enemy(load("res://scenes/enemies/mite.tscn"), Vector3(4, 0, 4))
	var goblin := arena.add_enemy(load("res://scenes/enemies/grunt.tscn"), Vector3(-4, 0, 4))
	for enemy: Enemy in [robot, goblin]:
		enemy.set_physics_process(false)
		enemy.health = 20
		poison.add_pool(enemy.global_position)
	await _steps(120)
	_check(robot.health < 20 and goblin.health == 20, "poison hurts robots but not goblins")

	for i in 40:
		poison.add_pool(Vector3(i % 8, 0, i / 8), i % 5 == 0)
	await _steps(70)
	var covered := 0.0
	for pool in poison.pools:
		covered += pool.covers()
	_check(covered <= Poison.MOST, "only so much floor is ever poisoned")
	poison.clear()
	await _steps(70)
	_check(poison.pools.is_empty(), "poison can be cleared")


func _test_sickness() -> void:
	var arena := await _practice()
	var player := arena.player
	var poison := Poison.of(arena)
	poison.infect(player)
	await _steps(85)
	_check(player.health == 10 and poison.is_sick(player), "being poisoned takes a moment to hurt")
	await _steps(60 * 5)
	_check(player.health == 7 and not poison.is_sick(player), "it hurts three times, then wears off")
	poison.infect(player)
	await _steps(60)
	poison.infect(player)
	await _steps(60 * 6)
	_check(player.health == 4, "being poisoned again restarts it")
	poison.infect(player)
	await _steps(10)
	var healed := player.health + Item.create("medkit").heal
	player.take(Item.create("medkit"))
	await _steps(150)
	_check(player.health == healed, "a medkit cures it")
	poison.infect(player)
	var body := player.get_node("Visual")
	await process_frame # so that the body is gone by the time the poison notices
	player.take_damage(999)
	await _steps(5)
	_check(not poison.is_sick(player), "dying ends it")
	_check(is_instance_valid(body) and body.find_children("*", "MeshInstance3D", true, false).all(
			func(part: MeshInstance3D) -> bool: return part.material_overlay == null), "and the body isn't left green")


func _test_runt() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(-6, 0, 0)
	arena.add_enemy(load("res://scenes/enemies/runt.tscn"), Vector3(2, 0, 0))
	for i in 240:
		await _steps(1)
		if arena.kills > 0:
			break
	_check(arena.kills == 1 and arena.player.health == 9, "a runt bursts when it reaches the player")
	_check(Poison.of(arena).pools.size() == 1, "and leaves poison")
	arena = await _practice()
	arena.player.global_position = Vector3(-9, 0, 0)
	var runt := arena.add_enemy(load("res://scenes/enemies/runt.tscn"), Vector3(5, 0, 5))
	runt.take_damage(99)
	await _steps(3)
	_check(Poison.of(arena).pools.size() == 1 and arena.player.health == 10, "shooting one far away leaves the poison there")


func _test_grunt() -> void:
	var arena := await _practice()
	arena.player.health = 1000
	arena.player.global_position = Vector3(-6, 0, 0)
	arena.add_enemy(load("res://scenes/enemies/grunt.tscn"), Vector3(1, 0, 0))
	var most := 0
	for i in 60 * 30:
		await _steps(1)
		most = maxi(most, arena.bullets.live.size())
	_check(most >= 2, "a grunt fires two shots")
	_check(arena.player.health < 1000, "and hits a player who stands still")


func _test_sporeback() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(-6, 0, 0)
	var back := arena.add_enemy(load("res://scenes/enemies/sporeback.tscn"), Vector3(0, 0, 0))
	await _steps(300)
	_check(arena.player.health < 10, "a sporeback claws")
	back.take_damage(99)
	await _steps(3)
	var pools := Poison.of(arena).pools
	_check(pools.size() == 1 and pools[0].radius == Poison.LARGE, "and leaves a large pool")


func _test_bilger() -> void:
	var arena := await _practice()
	var player := arena.player
	player.global_position = Vector3(-6, 0, 0)
	var bilger := arena.add_enemy(load("res://scenes/enemies/bilger.tscn"), Vector3(1, 0, 0))
	for i in 600:
		await _steps(1)
		if Poison.of(arena).is_sick(player):
			break
	_check(Poison.of(arena).is_sick(player), "a bilger's spray poisons the player")
	bilger.set_physics_process(false)
	bilger.health = 8
	var ahead := -bilger.global_basis.z
	bilger.take_bullet(1, bilger.global_position + ahead * 0.6)
	_check(bilger.health == 7, "its front takes normal damage")
	bilger.take_bullet(1, bilger.global_position - ahead * 0.6)
	_check(bilger.health == 4, "its tank takes triple")


func _test_puffcap() -> void:
	for dodges in [false, true]:
		var arena := await _practice()
		var player := arena.player
		player.global_position = Vector3(-5, 0, 0)
		var cap := arena.add_enemy(load("res://scenes/enemies/puffcap.tscn"), Vector3(5, 0, 0))
		while get_nodes_in_group("lobs").is_empty():
			await _steps(1)
		if dodges:
			player.global_position = Vector3(-5, 0, 3)
		cap.take_damage(99)
		await _steps(70)
		_check(Poison.of(arena).pools.size() == 1 and Poison.of(arena).pools[0].at.distance_to(Vector3(-5, 0, 0)) < 0.1,
				"a pot leaves poison where the player stood")
		await _steps(60)
		_check((player.health < 10) != dodges, "which %s" % ("can be dodged" if dodges else "hurts"))


func _test_chief_bombs() -> void:
	for dodges in [false, true]:
		var arena := await _practice()
		var player := arena.player
		player.global_position = Vector3(8, 0, -8)
		var chief: Chief = arena.add_enemy(load("res://scenes/enemies/chief.tscn"), Vector3(-7, 0, -8))
		chief._last_move = Chief.Move.CHARGE
		chief._helpers_left = 60.0
		var thrown := 0
		var began := 0
		var landed_after := 0
		for i in 60 * 12:
			await _steps(1)
			var bombs := get_nodes_in_group("lobs").size()
			if thrown == 0 and bombs > 0:
				began = i
			thrown = maxi(thrown, bombs)
			if dodges and began > 0:
				player.global_position.z = minf(player.global_position.z + player.speed * 0.6 / 60.0, 8.0)
			if began > 0 and landed_after == 0 and not Poison.of(arena).pools.is_empty():
				landed_after = i - began
			if began > 0 and i > began + 60 * 3:
				break
		_check(began > 0 and thrown in [2, 3], "the chief bombs a player who is far away, a few at a time")
		_check(landed_after >= 70, "with over a second of warning")
		_check((player.health < player.max_health) != dodges, "which %s" % (
				"an easy walk dodges" if dodges else "hurts one who stands still"))


func _test_chief() -> void:
	var arena := await _practice()
	var player := arena.player
	DebugOptions.no_damage = true
	player.global_position = Vector3(8, 0, 0)
	var chief: Chief = arena.add_enemy(load("res://scenes/enemies/chief.tscn"), Vector3(-7, 0, 0))
	chief.set_physics_process(false)
	await _steps(2)
	var ahead := -chief.global_basis.z
	chief.take_bullet(4, chief.global_position + ahead)
	_check(chief.health == chief.full_health - 2, "the chief's front takes half damage")
	chief.take_bullet(4, chief.global_position - ahead)
	_check(chief.health == chief.full_health - 6, "its back takes all of it")
	for i in 3:
		chief.take_bullet(1, chief.global_position + ahead)
	_check(chief.health == chief.full_health - 7, "weak shots at its front add up")
	chief.state = Rammer.State.STUNNED
	chief.take_bullet(4, chief.global_position + ahead)
	_check(chief.health == chief.full_health - 15, "and it takes double while stunned")
	chief.state = Rammer.State.ROAM
	chief.set_physics_process(true)

	for stage in [1, 2, 3]:
		chief.health = [chief.full_health, chief.full_health / 2, chief.full_health / 5][stage - 1]
		var seen: Dictionary[String, int] = {}
		var held_up := 0
		var longest := 0
		var last := chief.global_transform
		var was := chief.state
		for i in 60 * 240:
			# Its moves are random, so give it longer if it hasn't used them all.
			if i > 60 * 75 and (stage == 1 or (seen.has("slams") and seen.has("breathes"))):
				break
			await _steps(1)
			if i % 200 == 0:
				# Every other time it is near enough to be breathed on.
				var near := chief.global_position if i % 400 == 0 else Vector3.ZERO
				var reach := 4.0 if i % 400 == 0 else 10.0
				player.global_position = arena.inside(near + Vector3(randf_range(-reach, reach), 0, randf_range(-reach, reach)), 1.0)
				for enemy in arena.enemies():
					if enemy != chief:
						enemy.take_damage(99)
			if chief.state != was and chief.state == Rammer.State.CHARGE:
				seen["charges"] = seen.get("charges", 0) + 1
			was = chief.state
			if chief._slammed:
				seen["slams"] = 1
			if chief._spray._on:
				seen["breathes"] = 1
			for enemy in arena.enemies():
				if enemy != chief:
					seen[String(enemy.name).rstrip("0123456789").split("@")[-1 if not "@" in enemy.name else 1]] = 1
			# Slowly turning or breathing isn't being stuck.
			if chief.global_transform.is_equal_approx(last) and chief.state in [Rammer.State.ROAM, Rammer.State.AIM] \
					and chief._move == Chief.Move.CHARGE:
				held_up += 1
				longest = maxi(longest, held_up)
			else:
				held_up = 0
			last = chief.global_transform
		print("      stage %d: %s, longest still %d" % [stage, seen, longest])
		_check(chief.stage == stage and seen.get("charges", 0) >= 2 and seen.has("Runt"), "stage %d charges and brings runts" % stage)
		_check((seen.has("slams") and seen.has("breathes")) == (stage > 1), "stage %d %s" % [stage,
				"doesn't slam or breathe" if stage == 1 else "slams and breathes too"])
		_check(longest < 60, "it never gets stuck")
	_check(not chief._lid.visible, "its lid comes off")
	DebugOptions.no_damage = false


func _practice() -> Arena:
	var none: Array[String] = []
	Arena.set_up(0, "standard", none, true)
	change_scene_to_file(Arena.SCENE)
	await _steps(3)
	return current_scene


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _check(passed: bool, what: String) -> void:
	print(("PASS  " if passed else "FAIL  ") + what)
	if not passed:
		failures += 1
