extends SceneTree
## Plays the game with simulated input and checks the basics work.
## See "Testing" in the README for how to run it.

const TITLE := "res://scenes/title_screen.tscn"
const PLAYTEST := "res://scenes/playtest.tscn"
const CHASER := preload("res://scenes/enemies/chaser.tscn")
const SHOOTER := preload("res://scenes/enemies/shooter.tscn")
const TURRET := preload("res://scenes/enemies/turret.tscn")

var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await _test_as_released()
	DebugOptions.wizard_allowed = true
	await _test_title_screen()
	await _test_how_to_play()
	await _test_playtest_menu()
	await _test_launch_options()
	_test_content()
	await _test_moving_and_shooting()
	await _test_bodies()
	await _test_bouncing()
	await _test_enemy_bullets()
	await _test_enemy_shots()
	await _test_lobbing()
	await _test_calling_in()
	await _test_turret()
	await _test_raiders()
	await _test_broadside()
	await _test_walking_round_cover()
	await _test_robots()
	await _test_breaking_apart()
	await _test_bombs()
	await _test_hauler()
	await _test_characters()
	await _test_gun_items()
	await _test_strange_gun_items()
	await _test_projectiles()
	await _test_limits()
	await _test_health_items()
	await _test_abilities()
	await _test_every_wave()
	await _test_hurry()
	await _test_whole_game()
	await _test_dying()
	await _test_pausing()
	await _test_screenshot_mode()
	await _test_display()
	await _test_wizard_mode()
	await _test_item_editor()
	await _test_sounds()
	print("%d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


## What a player gets: no wizard mode anywhere, and dying goes back to wave 1 with nothing.
func _test_as_released() -> void:
	_check(not DebugOptions.wizard_mode and not DebugOptions.wizard_allowed, "wizard mode is off unless asked for")
	var title := await _open(TITLE)
	var entries := title.get_node("Menu").get_children().map(func(entry: Button) -> String: return entry.text)
	_check(entries == ["Start game", "Credits", "Quit"], "and the title doesn't mention it")
	await _press_button(JOY_BUTTON_A)
	var arena: Arena = current_scene
	arena.player.take(Item.create("rubber"))
	arena.player.take(Item.create("warp"))
	arena.go_to_wave(3)
	await _steps(240)
	_check(arena.stage == Arena.Stage.FIGHT and not arena.enemies().is_empty(), "a run reaches wave 3")
	await _press_start()
	var menu: Node = arena.get_node("PauseScreen/Menu")
	var shown := menu.get_children().map(func(entry: Button) -> String: return entry.text)
	_check(shown.size() == 6 and not shown.any(func(text: String) -> bool:
			return text.contains("Wave") or text.contains("Character") or text.contains("tems") or text.contains("izard")),
			"nor does the pause screen")
	await _press_start()
	arena.player._immunity_left = 0.0
	arena.player.take_damage(999)
	await _steps(120)
	_check(arena.ended and not paused and not arena.get_node("PauseScreen").visible, "dying ends the run")
	await _press_start()
	await _steps(5)
	arena = current_scene
	_check(not arena.ended and arena.wave_number == 1 and arena.player.items.is_empty() and arena.kills == 0
			and arena.run_time < 1.0 and arena.player.health == arena.player.max_health and arena.enemies().is_empty(),
			"and playing again starts from wave 1 with nothing")
	await _steps(240)
	_check(arena.stage == Arena.Stage.FIGHT and not arena.enemies().is_empty(), "which then plays")


func _test_title_screen() -> void:
	var choices := {"Start game": "Arena", "Playtest": "Playtest"}
	for index in choices.size():
		var title := await _open(TITLE)
		for i in index:
			await _press_button(JOY_BUTTON_DPAD_DOWN)
		var button := root.gui_get_focus_owner() as Button
		_check(button != null and button.text == choices.keys()[index], "gamepad reaches %s" % choices.keys()[index])
		await _press_button(JOY_BUTTON_A)
		_check(current_scene != title and current_scene.name == choices.values()[index],
				"%s opens from the title" % choices.keys()[index])
	await _press_button(JOY_BUTTON_B)
	_check(current_scene.name == "TitleScreen", "B goes from the playtest menu to the title")
	await _open("res://scenes/credits.tscn")
	await _press_button(JOY_BUTTON_B)
	_check(current_scene.name == "TitleScreen", "and from the credits")
	await _open(PLAYTEST)
	await _press_key(KEY_ESCAPE)
	_check(current_scene.name == "TitleScreen", "so does Esc")

	var shape := root.size
	for window: Vector2i in [Vector2i(1280, 800), Vector2i(960, 1400), Vector2i(2560, 1080)]:
		root.size = window
		var title := await _open(TITLE)
		var menu: Control = title.get_node("Menu")
		_check(Rect2(Vector2.ZERO, title.size).encloses(menu.get_rect()), "title menu fits a window of %s" % window)
		var credit: Button = title.get_node("Credit")
		_check(Rect2(Vector2.ZERO, title.size).encloses(credit.get_rect()) and not credit.get_rect().intersects(menu.get_rect()),
				"the music's credit fits a window of %s" % window)
		var help: Control = title.get_node("HowToPlay")
		_check(Rect2(Vector2.ZERO, title.size).encloses(help.get_rect()) and not help.get_rect().intersects(menu.get_rect())
				and not help.get_rect().intersects(credit.get_rect()), "how to play fits a window of %s" % window)
		credit.pressed.emit()
		await _steps(3)
		_check(current_scene.name == "Credits", "and opens the credits")
	root.size = shape

	var title := await _open(TITLE)
	var menu: Control = title.get_node("Menu")
	var width := menu.size.x
	root.size = Vector2i(960, 1400)
	await _steps(5)
	_check(menu.size.x > width, "title menu grows with the window")
	root.size = shape
	await _steps(5)
	_check(is_equal_approx(menu.size.x, width), "title menu shrinks back")

	var entry: Button = menu.get_child(1)
	var at := root.get_final_transform() * entry.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	Input.parse_input_event(move)
	await _steps(3)
	_check(entry.has_focus(), "pointing at an entry chooses it")
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.pressed = down
		Input.parse_input_event(click)
		await _steps(3)
	_check(current_scene.name == "Playtest", "clicking an entry opens it")


func _test_how_to_play() -> void:
	var title := await _open(TITLE)
	var help: HowToPlay = title.get_node("HowToPlay")
	await _press_button(JOY_BUTTON_DPAD_UP)
	_check(help.using_gamepad and help._keys[2].text == "Right trigger", "how to play is for a gamepad once one is used")
	await _press_key(KEY_DOWN)
	_check(not help.using_gamepad and help._keys[2].text == "Left click", "and for the keyboard once that is")
	var used := {"shoot": [MOUSE_BUTTON_LEFT, JOY_AXIS_TRIGGER_RIGHT], "ability": [MOUSE_BUTTON_RIGHT, JOY_AXIS_TRIGGER_LEFT]}
	for action: String in used:
		var events := InputMap.action_get_events(action)
		_check(events.any(func(event: InputEvent) -> bool:
				return event is InputEventMouseButton and event.button_index == used[action][0])
				and events.any(func(event: InputEvent) -> bool:
				return event is InputEventJoypadMotion and event.axis == used[action][1]),
				"what it says for %s is right" % action)


func _test_playtest_menu() -> void:
	await _open(PLAYTEST)
	await _press_button(JOY_BUTTON_DPAD_RIGHT)
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_DPAD_LEFT)
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_A)
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_DPAD_RIGHT)
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_A)
	_check(current_scene is Arena and current_scene.wave_number == 2, "playtest menu picks the wave")
	_check(Arena.start_character == Characters.ALL.keys()[-1], "playtest menu picks the character")
	_check(current_scene.player.items.size() == 2 and current_scene.player.ability != null,
			"playtest menu can add an item for each wave skipped, and an ability")
	await _press_key(KEY_TAB)
	_check(current_scene.name == "Playtest", "Tab goes back to the playtest menu")


func _test_launch_options() -> void:
	root.get_node("Launcher").set_up("3", "heavy", "rubber,splitter")
	_check(Arena.start_wave == 3 and Arena.start_character == "heavy"
			and Arena.start_items == (["rubber", "splitter"] as Array[String]) and Arena.playtesting,
			"launch options set the wave, character and items")
	root.get_node("Launcher").set_up("4", "", "random")
	_check(Arena.start_items.size() == 3, "random items match the waves skipped")
	root.get_node("Launcher").set_up("", "", "", "warp")
	_check(Arena.start_items == (["warp"] as Array[String]), "launch options set the ability")
	_check(Arena.start_character == "standard", "the usual character is used when none is given")
	Arena.starts_paused = true
	var arena := await _start(3)
	for i in 10:
		await process_frame
	var screen: CanvasLayer = arena.get_node("PauseScreen")
	_check(paused and screen.visible and arena.enemies().is_empty(), "a game can start paused")
	screen.close()
	_check(not paused and arena.wave_number == 3, "and carries on from the wave it was given")
	arena = await _start(3)
	for i in 10:
		await process_frame
	_check(not paused, "only the first game starts paused")


## Catches misspelt names and settings in content/.
func _test_content() -> void:
	var gun := Gun.new()
	for id in Items.ALL:
		var item := Item.new()
		var known: bool = Items.ALL[id].keys().all(func(key: String) -> bool: return key in item)
		if known:
			item = Item.create(id)
			var ability := Ability.create(item) if not item.ability.is_empty() else null
			known = ability == null or item.settings.keys().all(func(key: String) -> bool: return key in ability)
			if ability != null:
				ability.free()
			known = known and (item.add.keys() + item.times.keys()).all(func(key: String) -> bool: return key in gun)
		_check(known, "item %s is valid" % id)
	for id in Characters.ALL:
		var character := Character.new()
		var known: bool = Characters.ALL[id].keys().all(func(key: String) -> bool: return key in character)
		if known:
			character = Character.create(id)
			known = character.gun.keys().all(func(key: String) -> bool: return key in gun) \
					and character.items.all(func(item: String) -> bool: return Items.ALL.has(item))
		_check(known, "character %s is valid" % id)
	for i in Waves.ALL.size():
		var wave := Wave.new()
		var group := Wave.Group.new()
		var settings := Waves.ALL[i]
		var known: bool = settings.keys().all(func(key: String) -> bool: return key in wave or key == "enemies") \
				and settings.enemies.all(func(entry: Dictionary) -> bool:
					return entry.keys().all(func(key: String) -> bool: return key in group) \
							and ResourceLoader.exists(Wave.ENEMIES % entry.type) \
							and entry.get("from", "edge") in ["anywhere", "edge", "post", "boss"]) \
				and (settings.get("drops", []) + settings.get("include", [])).all(func(item: String) -> bool: return Items.ALL.has(item))
		_check(known, "wave %d is valid" % (i + 1))


func _test_moving_and_shooting() -> void:
	var arena := await _practice()
	var start: Vector3 = arena.player.global_position
	Input.action_press("move_right")
	await _steps(20)
	Input.action_release("move_right")
	_check(arena.player.global_position.x > start.x + 1.0, "player moves right")
	await _steps(15)

	arena.player.global_position = Vector3(-6, 0, 0)
	var chaser: Enemy = arena.add_enemy(CHASER, Vector3(4, 0, 0))
	await _steps(75)
	_check(chaser.global_position.x < 3.5, "chaser moves toward player")
	Input.action_press("aim_right")
	Input.action_press("shoot")
	await _steps(80)
	Input.action_release("shoot")
	Input.action_release("aim_right")
	_check(arena.kills == 1, "shooting kills an enemy")

	arena = await _practice()
	arena.add_enemy(CHASER, arena.player.global_position + Vector3(1.5, 0, 0))
	await _steps(600)
	_check(not arena.player.is_alive() and arena.ended, "chaser can kill the player")
	Input.action_press("restart")
	await _steps(3)
	Input.action_release("restart")
	await _steps(3)
	_check(current_scene.player.is_alive(), "restart works after dying")


func _test_bodies() -> void:
	var arena := await _practice()
	for scene: PackedScene in [CHASER, SHOOTER]:
		var enemy: Enemy = arena.add_enemy(scene, Vector3(4, 0, 0))
		enemy.set_physics_process(false)
		var body: Node3D = enemy.get_node("Visual")
		_check(body.find_child("*Hips") != null, "%s has a jointed model" % enemy.name)
		await _steps(3)
		enemy.take_damage(99)
		await _steps(60)
		_check(is_instance_valid(body) and body.get_parent() == arena and body.rotation.x > 1.0,
				"killed enemy falls over")
		await _steps(400)
		_check(not is_instance_valid(body), "body is cleared away")


func _test_bouncing() -> void:
	# The player stands 6 m from the right wall, so a straight shot comes back at them.
	for rule: Bullets.SelfHit in [Bullets.SelfHit.AFTER_BOUNCE, Bullets.SelfHit.NEVER]:
		var arena := await _practice()
		var player: Player = arena.player
		player.global_position = Vector3(5, 0, 0)
		await _steps(2)
		arena.bullets.self_hit = rule
		arena.bullets.fire(player, Vector3.RIGHT, 14.0, 5)
		await _steps(15)
		_check(player.health == player.max_health, "own bullet is safe before it bounces")
		await _steps(45)
		if rule == Bullets.SelfHit.NEVER:
			_check(player.health == player.max_health, "self-damage can be turned off")
		else:
			_check(player.health == player.max_health - arena.bullets.self_damage,
					"own bullet does self-damage after a bounce")

	var arena := await _practice()
	arena.player.global_position = Vector3(0, 0, -7.5)
	arena.bullets.armed_time = 9.0
	arena.bullets.fire(arena.player, Vector3.RIGHT, 14.0, 1)
	arena.player.global_position = Vector3(0, 0, 0)
	var most_bounces := 0
	for i in 360:
		await _steps(1)
		if not arena.bullets.live.is_empty():
			most_bounces = maxi(most_bounces, arena.bullets.live[0].bounces)
	_check(most_bounces == arena.bullets.max_bounces, "bullet bounces up to the limit")
	_check(arena.bullets.live.is_empty(), "bullet disappears at the end")


func _test_enemy_bullets() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(-6, 0, 0)
	var shooter: Enemy = arena.add_enemy(SHOOTER, Vector3(2, 0, 0))
	await _steps(240)
	_check(arena.player.health < arena.player.max_health, "shooter hits the player")
	_check(shooter.health == 3, "shooter isn't hurt by its own direct shot")

	arena = await _practice()
	arena.player.global_position = Vector3(0, 0, -5)
	var first: Enemy = arena.add_enemy(SHOOTER, Vector3(-5, 0, 4))
	var second: Enemy = arena.add_enemy(SHOOTER, Vector3(0, 0, 4))
	first.set_physics_process(false)
	second.set_physics_process(false)
	arena.bullets.fire(first, Vector3.RIGHT, 9.0, 1)
	await _steps(60)
	_check(second.health == 2, "enemies can shoot each other")


func _test_enemy_shots() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(9, 0, 9)
	var enemy := _dummy(arena, Vector3.ZERO)
	var shot := EnemyShot.new()
	shot.count = 5
	shot.spread = 40.0
	shot.reach = 3.0
	shot.shape = Bullets.Shape.PELLET
	arena.bullets.fire_shot(enemy, Vector3.RIGHT, shot)
	_check(arena.bullets.live.size() == 5 and is_equal_approx(
			arena.bullets.live[0].direction.angle_to(arena.bullets.live[4].direction), deg_to_rad(40.0)),
			"a fan has the right number and width")
	await _steps(40)
	_check(arena.bullets.live.is_empty(), "short shots fizzle out")
	arena.bullets.fire_ring(enemy, 12, shot)
	_check(arena.bullets.live.size() == 12, "a ring has the right number")
	arena.bullets.live.clear()

	shot = EnemyShot.new()
	shot.bounces = 0
	shot.bursts = 8
	shot.shape = Bullets.Shape.SHELL
	arena.bullets.fire_shot(enemy, Vector3.RIGHT, shot, Vector3(9, 0, 0))
	await _steps(30)
	_check(arena.bullets.live.size() == 8 and arena.bullets.live.all(func(bullet: Bullets.Bullet) -> bool:
			return bullet.direction.x < 0.0), "a shell bursts back into the room from a wall")
	arena.bullets.live.clear()

	# A plate in front stops everyone's shots but its carrier's.
	var plate := Shield.new()
	plate.position = Vector3(0, 1, -1)
	var struck: Array[int] = []
	plate.struck.connect(func(damage: int) -> void: struck.append(damage))
	enemy.add_child(plate)
	await _steps(2)
	arena.bullets.fire(enemy, Vector3.FORWARD, 9.0, 1)
	await _steps(20)
	_check(arena.bullets.live.size() == 1 and arena.bullets.live[0].bounces == 0 and struck.is_empty(),
			"an enemy shoots through its own shield")
	arena.bullets.live.clear()
	_shoot_from(arena, Vector3(0, 0, -6), Vector3.BACK)
	await _steps(25)
	_check(struck == ([1] as Array[int]) and enemy.health == 50, "and the player's shots bounce off it")


func _test_lobbing() -> void:
	var arena := await _practice()
	var places: Array[Vector3] = []
	var lob := Lob.throw(load("res://scenes/lobbed_shell.tscn"), arena, Vector3(-5, 1, 0), Vector3(3, 0, 2))
	lob.landed.connect(func(at: Vector3) -> void: places.append(at))
	await _steps(roundi(60 * lob.flies_for) - 5)
	_check(places.is_empty() and is_instance_valid(lob), "a lobbed shell takes its time")
	await _steps(10)
	_check(places == ([Vector3(3, 0, 2)] as Array[Vector3]) and not is_instance_valid(lob), "and lands where it was aimed")


func _test_calling_in() -> void:
	var arena := await _start(4)
	arena.player.health = 100000
	while arena.enemies().is_empty():
		await _steps(1)
	arena.call_in(CHASER, 2)
	await _steps(roundi(60 * Arena.WARNING) + 20)
	_check(arena.enemies().size() == 3, "a boss can call in helpers")
	for enemy in arena.enemies():
		if enemy.boss:
			enemy.take_damage(enemy.health)
	await _steps(3)
	_check(arena.enemies().is_empty() and arena.stage != Arena.Stage.FIGHT, "and they go when it does")


func _test_turret() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(-6, 0, 0)
	var turret: Turret = arena.add_enemy(TURRET, Vector3(2, 0, 0))
	await _steps(300)
	_check(arena.player.health < arena.player.max_health, "turret hits the player")
	_check(turret.global_position == Vector3(2, 0, 0), "turret stays put")
	_check((-turret._head.global_basis.z).dot(Vector3.LEFT) > 0.95, "turret faces the player")
	turret.take_damage(99)
	await _steps(5)
	_check(not is_instance_valid(turret) and arena.kills == 1, "turret can be destroyed")


func _test_raiders() -> void:
	for type in ["gunhand", "scatter", "shieldbearer", "longshot", "lobber", "spinner"]:
		var arena := await _practice()
		arena.player.global_position = Vector3(0, 0, 3)
		var raider: Enemy = arena.add_enemy(load("res://scenes/enemies/%s.tscn" % type), Vector3(0, 0, -5))
		var most := 0
		for i in 60 * 20:
			await _steps(1)
			most = maxi(most, arena.bullets.live.size())
			if arena.player.health < 10 and most > 0:
				break
		_check(arena.player.health < 10 and raider.is_alive(), "%s hurts the player" % type)
		raider.take_damage(raider.health)
		await _steps(2)
		_check(get_nodes_in_group("warning").is_empty(), "and stops when killed")

	var arena := await _practice()
	arena.player.global_position = Vector3(9, 0, 9)
	var bearer: Enemy = arena.add_enemy(load("res://scenes/enemies/shieldbearer.tscn"), Vector3.ZERO)
	bearer.set_physics_process(false)
	await _steps(3)
	_shoot_from(arena, Vector3(0, 0, -6), Vector3.BACK)
	await _steps(25)
	_check(bearer.health == bearer.full_health, "a shieldbearer is safe from the front")
	arena.bullets.live.clear()
	_shoot_from(arena, Vector3(0, 0, 6), Vector3.FORWARD)
	await _steps(25)
	_check(bearer.health == bearer.full_health - 1, "but not from behind")


func _test_broadside() -> void:
	var arena := await _start(8)
	arena.player.health = 100000
	while arena.enemies().is_empty():
		await _steps(1)
	var boss: Broadside = arena.enemies()[0]
	for wanted in Broadside.Stage.values():
		if wanted > 0:
			boss.health = floori(boss.full_health * [1.0, 0.6, 0.25][wanted])
		var most := 0
		var from := boss.global_position
		for i in 60 * 10:
			await _steps(1)
			most = maxi(most, arena.bullets.live.size())
		_check(boss.stage == wanted and most > 10, "the Broadside fires in stage %d" % (wanted + 1))
		_check(boss.global_position.distance_to(from) > 0.5 or boss.velocity.length() > 0.5, "and keeps driving")
	_check(boss.get_node("Visual").find_child("Captain", true, false) == null, "the captain is thrown off")
	for i in 60 * 90:
		await _steps(1)
		if arena.cover().size() < 4:
			break
	_check(arena.cover().size() < 4, "it flattens cover")

	# However hard it is hit, it lasts a while.
	boss.health = boss.full_health
	for i in 300:
		boss.take_bullet(5, boss.global_position - boss.global_basis.z)
		await _steps(1)
	_check(boss.health < boss.full_health and boss.is_alive(), "a very strong gun can't end it at once")


func _test_walking_round_cover() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(-5, 0, 2)
	arena.player.set_physics_process(false)
	var chaser: Enemy = arena.add_enemy(CHASER, Vector3(-5, 0, 8))
	await _steps(60 * 8)
	_check(chaser.global_position.distance_to(arena.player.global_position) < 2.0,
			"chaser gets round cover")


func _test_robots() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(-6, 0, 0)
	var mite: Enemy = arena.add_enemy(load("res://scenes/enemies/mite.tscn"), Vector3(2, 0, 0))
	await _steps(180)
	_check(arena.player.health < 10 and mite.is_alive(), "mite bites")

	arena = await _practice()
	arena.player.global_position = Vector3(0, 0, 0)
	arena.add_enemy(load("res://scenes/enemies/minelayer.tscn"), Vector3(6, 0, 0))
	var most := 0
	for i in 60 * 11:
		await _steps(1)
		most = maxi(most, get_nodes_in_group("bombs").size())
	_check(most >= 3 and most <= 4, "minelayer drops up to four bombs")

	for dodges in [false, true]:
		arena = await _practice()
		arena.player.global_position = Vector3(-6, 0, 0)
		var rammer: Rammer = arena.add_enemy(load("res://scenes/enemies/rammer.tscn"), Vector3(6, 0, 0))
		while rammer.state != Rammer.State.WARN:
			await _steps(1)
		await _steps(5)
		if dodges:
			arena.player.global_position = Vector3(-6, 0, 2.5)
		while rammer.state != Rammer.State.STUNNED:
			await _steps(1)
		_check((arena.player.health == 8) != dodges and (arena.player.health == 10) == dodges,
				"rammer %s" % ("can be dodged" if dodges else "hits"))
		_check(rammer.global_position.x < -9.0, "rammer charges to the wall")


func _test_breaking_apart() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(9, 0, 9)
	for type in ["mite", "scrubber", "minelayer", "rammer", "guard", "turret", "hauler"]:
		var enemy: Enemy = arena.add_enemy(load("res://scenes/enemies/%s.tscn" % type), Vector3.ZERO)
		enemy.set_physics_process(false)
		var body: Node3D = enemy.get_node("Visual")
		await _steps(2)
		enemy.take_damage(enemy.health)
		await _steps(120 if enemy.boss else 3)
		_check(not is_instance_valid(body) and _broken(arena) == 2, "%s breaks into pieces" % type)
		await _steps(400)
		_check(_broken(arena) == 0, "the pieces of a %s are cleared away" % type)


## Sets of pieces, and bursts, on show. A boss lets off some small bursts first, which don't count.
func _broken(arena: Arena) -> int:
	var count := 0
	for batch: Wreckage.Batch in Wreckage.of(arena)._batches.values():
		count += mini(batch.places.size(), 1)
	return count


func _test_bombs() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(8, 0, 0)
	var enemy := _dummy(arena, Vector3(-1.5, 0, 0))
	var bombs: Array[Bomb] = []
	for x in [0.0, 2.0, 4.0]:
		bombs.append(Bomb.create(Vector3(x, 0, 0)))
		arena.add_child(bombs[-1])
	await _steps(30)
	_check(get_nodes_in_group("bombs").size() == 3, "bombs wait")
	_shoot_from(arena, Vector3(0, 0, 4), Vector3.FORWARD)
	await _steps(80)
	_check(get_nodes_in_group("bombs").is_empty() and enemy.health == 48, "a bullet sets off a chain, which hurts enemies")
	_check(arena.player.health == 10, "a blast has a limited reach")
	var bomb := Bomb.create(Vector3(8, 0, 0.5))
	arena.add_child(bomb)
	await _steps(50)
	_check(arena.player.health == 8, "coming close sets one off")

	arena = await _practice()
	arena.player.global_position = Vector3(8, 0, 0)
	enemy = _dummy(arena, Vector3(1, 0, 0))
	var walker: Enemy = arena.add_enemy(load("res://scenes/enemies/walking_bomb.tscn"), Vector3(0, 0, 0))
	walker.take_damage(99)
	await _steps(50)
	_check(enemy.health == 48 and arena.kills == 1, "a killed walking bomb blows up")


func _test_hauler() -> void:
	var arena := await _practice()
	arena.player.global_position = Vector3(9, 0, 9)
	var hauler: Hauler = arena.add_enemy(load("res://scenes/enemies/hauler.tscn"), Vector3.ZERO)
	hauler.set_physics_process(false)
	await _steps(3)
	_shoot_from(arena, Vector3(0, 0, -7), Vector3.BACK) # it faces -Z
	await _steps(25)
	_check(hauler.health == hauler.full_health and arena.bullets.live.size() == 1
			and arena.bullets.live[0].direction.z < 0.0, "bullets bounce off the plough")
	arena.bullets.live.clear()
	_shoot_from(arena, Vector3(7, 0, 0), Vector3.LEFT)
	await _steps(30)
	_check(hauler.health == hauler.full_health - 1, "its sides take normal damage")
	_shoot_from(arena, Vector3(0, 0, 7), Vector3.FORWARD)
	await _steps(30)
	_check(hauler.health == hauler.full_health - 3, "its engine takes double")

	hauler.set_physics_process(true)
	hauler.health = 90
	await _steps(120)
	_check(arena.enemies().size() == 7, "it lets out mites once it is hurt")

	# Behind a piece of cover: it drives round at first, then smashes through.
	arena = await _start(4)
	DebugOptions.no_damage = true
	while arena.enemies().is_empty():
		await _steps(1)
	hauler = arena.enemies()[0]
	hauler.global_position = Vector3(-8, 0, -8)
	arena.player.global_position = Vector3(8, 0, 8)
	var held_up := 0
	var last := hauler.global_position
	var turned := hauler.rotation.y
	for i in 60 * 40:
		await _steps(1)
		if hauler.state in [Rammer.State.ROAM, Rammer.State.AIM] and hauler.start_delay <= 0.0 \
				and hauler.global_position.distance_to(last) < 0.01 and is_equal_approx(hauler.rotation.y, turned):
			held_up += 1
		last = hauler.global_position
		turned = hauler.rotation.y
	_check(held_up < 60, "it never gets stuck while driving")
	_check(arena.cover().size() == 4, "it leaves the cover alone at first")
	hauler.health = floori(hauler.full_health * 0.45)
	for i in 60 * 60:
		await _steps(1)
		if arena.cover().size() < 4:
			break
	_check(arena.cover().size() < 4, "it smashes cover once it is half dead")
	DebugOptions.no_damage = false
	arena.go_to_wave(5)
	await _steps(5)
	_check(arena.cover().size() == 4 and arena._broken.is_empty(), "the cover comes back when the wave starts again")

	arena = await _start(4)
	await _steps(300)
	arena.player.health = 1
	hauler = arena.enemies()[0]
	hauler.health = 90
	await _steps(60)
	_check(arena.get_node("HUD/BossBar").visible, "a boss has a health bar")
	hauler.take_damage(999)
	await _steps(5)
	_check(arena.enemies().is_empty() and arena.stage != Arena.Stage.FIGHT, "killing it ends the wave")
	_check(arena.player.health == arena.player.max_health, "and heals the player")


func _test_characters() -> void:
	for id in Characters.ALL:
		var arena := await _practice(id)
		var character := Character.create(id)
		_check(arena.player.health == character.health, "%s has the right health" % id)
		arena.player._shoot()
		_check(arena.bullets.live.size() == arena.player.gun.bullets_per_shot
				and arena.bullets.live.any(func(bullet: Bullets.Bullet) -> bool:
					return bullet.bounces_allowed == arena.player.gun.bounces), "%s fires" % id)


func _test_gun_items() -> void:
	var arena := await _practice("standard", ["rubber", "slug", "rubber", "slug"])
	var gun := arena.player.gun
	_check(gun.bounces == 5 and gun.damage == 9, "items stack")
	_check(is_equal_approx(gun.fire_interval, 0.22 * 1.5 * 1.5), "multiplying items stack")
	_check(not arena.player.can_take(Item.create("slug")), "an item's limit is kept")

	# Fired up from the bottom row, coming straight back down onto an enemy.
	for banked in [false, true]:
		arena = await _practice("standard", ["banked"] if banked else [])
		arena.player.global_position = Vector3(8, 0, 0)
		var enemy := _dummy(arena, Vector3(0, 0, 4))
		_shoot_from(arena, Vector3(0, 0, -4), Vector3.FORWARD)
		await _steps(120)
		_check(enemy.health == (47 if banked else 49), "bounced shots do %s" % (
				"more damage with Banked shots" if banked else "normal damage without it"))

	arena = await _practice("standard", ["splitter", "splitter"])
	arena.player.global_position = Vector3(8, 0, 0)
	_shoot_from(arena, Vector3(0, 0, -7), Vector3.FORWARD)
	await _steps(30)
	_check(arena.bullets.live.size() == 3, "bullets split once at the first bounce")
	_check(arena.bullets.live.all(func(bullet: Bullets.Bullet) -> bool:
			return bullet.direction.z > 0.0 and bullet.bounces == 1), "split bullets head away from the wall")

	_check(arena.bullets.live.filter(arena.bullets._can_hit_shooter).size() == 1, "only the main one is dangerous")
	arena = await _practice("standard", ["scatter", "backfire"])
	arena.player._shoot()
	await _steps(80)
	_check(arena.bullets.live.size() == 1 and arena.bullets.live[0].bounces > 0, "only one bullet of a shot bounces")

	for homing in [false, true]:
		arena = await _practice("standard", ["seeker"] if homing else [])
		arena.player.global_position = Vector3(0, 0, 9)
		var enemy := _dummy(arena, Vector3(6, 0, 1.5))
		_shoot_from(arena, Vector3(0, 0, 0), Vector3.RIGHT)
		await _steps(32)
		_check((enemy.health < 50) == homing, "bullets %s towards enemies" % ("curve" if homing else "don't curve"))

	for piercing in [false, true]:
		arena = await _practice("standard", ["piercing"] if piercing else [])
		arena.player.global_position = Vector3(0, 0, 9)
		var row: Array[Enemy] = []
		for i in 3:
			row.append(_dummy(arena, Vector3(2 + i * 2, 0, 0)))
		_shoot_from(arena, Vector3.ZERO, Vector3.RIGHT)
		await _steps(40)
		_check(row.map(func(enemy: Enemy) -> int: return enemy.health)
				== ([48, 48, 50] if piercing else [49, 50, 50]),
				"bullets stop at the %s enemy" % ("second" if piercing else "first"))


func _test_strange_gun_items() -> void:
	for id in ["", "pinball", "pinball,splitter"]:
		var arena := await _practice("standard", Array(id.split(",", false)))
		arena.player.global_position = Vector3(0, 0, 9)
		var enemy := _dummy(arena, Vector3(5, 0, 0))
		_shoot_from(arena, Vector3.ZERO, Vector3.RIGHT)
		await _steps(30)
		var live := arena.bullets.live
		_check(enemy.health < 50 and live.size() == id.split(",", false).size() and live.all(
				func(bullet: Bullets.Bullet) -> bool: return bullet.bounces == 1 and bullet.position.x < 4.5),
				"bullets %s enemies" % ("stop at" if id == "" else "bounce off with %s" % id))

	var arena := await _practice("standard", ["superball"])
	arena.player.global_position = Vector3(8, 0, 0)
	_shoot_from(arena, Vector3(0, 0, -7), Vector3.FORWARD)
	await _steps(30)
	_check(arena.bullets.live[0].bounces == 1 and is_equal_approx(arena.bullets.live[0].speed, 14.0),
			"Superball bullets keep their speed")

	for bounced in [false, true]:
		arena = await _practice("standard", ["shrapnel"])
		arena.player.global_position = Vector3(8, 0, 0)
		_dummy(arena, Vector3(0, 0, 4)).health = 1
		_shoot_from(arena, Vector3(0, 0, -4 if bounced else 0), Vector3.FORWARD if bounced else Vector3.BACK)
		var most := 0
		for i in 180:
			await _steps(1)
			most = maxi(most, arena.bullets.live.size())
		_check(most == (3 if bounced else 1), "%s kills %s" % [
				"bounced" if bounced else "direct", "throw fragments" if bounced else "don't throw any"])
		_check(arena.bullets.live.is_empty(), "nothing is left flying afterwards")

	arena = await _practice("standard", ["backfire"])
	_shoot_from(arena, Vector3.ZERO, Vector3.RIGHT)
	_check(arena.bullets.live.size() == 2 and arena.bullets.live[1].direction.dot(Vector3.LEFT) > 0.99,
			"Backfire shoots backwards too")

	for gap: float in [0.9, 3.0]:
		arena = await _practice("standard", ["close_call"])
		arena.player.global_position = Vector3.ZERO
		_bounced_shot(arena, Vector3(-3, 0, gap), Vector3.RIGHT)
		await _steps(30)
		_check(arena.player.health == 10, "a near miss doesn't hurt")
		arena.bullets.live.clear()
		_shoot_from(arena, Vector3.ZERO, Vector3.FORWARD)
		_shoot_from(arena, Vector3.ZERO, Vector3.FORWARD)
		var damage := arena.bullets.live.map(func(bullet: Bullets.Bullet) -> int: return bullet.damage)
		_check(damage == ([6, 1] if gap < 1.0 else [1, 1]),
				"a bullet %.1f m away %s the next shot" % [gap, "strengthens" if gap < 1.0 else "doesn't change"])


func _test_projectiles() -> void:
	var arena := await _practice("standard", ["saw"])
	arena.player.global_position = Vector3(0, 0, 9)
	var row: Array[Enemy] = []
	for i in 3:
		row.append(_dummy(arena, Vector3(2 + i * 2, 0, 0)))
	_shoot_from(arena, Vector3.ZERO, Vector3.RIGHT)
	await _steps(70)
	_check(row.all(func(enemy: Enemy) -> bool: return enemy.health < 50) and arena.bullets.live.size() == 1,
			"a saw blade cuts through everyone")

	arena = await _practice("standard", ["scatter", "saw", "shell"])
	arena.player._shoot()
	_check(arena.bullets.live.size() == 3 and arena.bullets.live.all(func(bullet: Bullets.Bullet) -> bool:
			return bullet.cutting > 0.0 and bullet.blast > 0.0), "kinds of shot combine")

	# Straight at an enemy with another beside it and the player close by, then the same after a bounce.
	for bounced in [false, true]:
		arena = await _practice("standard", ["shell"])
		arena.player.global_position = Vector3(1.5, 0, 0)
		var enemy := _dummy(arena, Vector3.ZERO)
		var beside := _dummy(arena, Vector3(-1.5, 0, 0))
		if bounced:
			_bounced_shot(arena, Vector3(0, 0, 3), Vector3.FORWARD)
			arena.bullets.live[-1].damage = 3
			arena.bullets.live[-1].blast = 1.6
		else:
			_shoot_from(arena, Vector3(0, 0, 3), Vector3.FORWARD)
		await _steps(40)
		_check(enemy.health == beside.health and enemy.health < 50, "a shell also hurts whoever is beside its target")
		_check(arena.player.health == (9 if bounced else 10),
				"a %s explosion %s the player" % ["yellow" if bounced else "blue", "hurts" if bounced else "spares"])

	var player := arena.player
	player.remove_items()
	var after_boss := Wave.create(4)
	_check(after_boss.has_boss() and Arena._choices_for(player, 3, after_boss).all(
			func(item: Item) -> bool: return item.projectile), "a boss gives a choice of new shots")
	for held: Array in [["scatter"], ["saw", "shell"], ["scatter", "saw", "shell"]]:
		player.remove_items()
		for id: String in held:
			player.take(Item.create(id))
		var ids := Arena._choices_for(player, 3, after_boss).map(func(item: Item) -> String: return item.id)
		_check(ids.size() == 3 and ["scatter", "saw", "shell"].all(func(id: String) -> bool:
				return (id in ids) == (player.count_of(id) == 0)),
				"there are still three choices after a boss, holding %s" % [held])
	player.remove_items()
	var usual := true
	for i in 20:
		usual = usual and Arena._choices_for(player, 3, Wave.create(2)).all(
				func(item: Item) -> bool: return not item.projectile)
	_check(usual, "other waves don't")


func _test_limits() -> void:
	_check(Items.ALL.keys().all(func(id: String) -> bool:
			var item := Item.create(id)
			return not item.offered or item.most > 0), "every upgrade has a limit")
	var arena := await _practice("standard", ["scatter", "twin", "backfire"])
	var player := arena.player
	player._shoot()
	_check(arena.bullets.live.size() == Gun.MOST_BULLETS and player.gun.damage > 1,
			"one shot never fires more than three bullets, and the rest become damage")
	player.remove_items()
	player.take(Item.create("scatter"))
	var spread := player.gun.spread_degrees
	_check(player.describe(Item.create("twin")) == "You already fire 3 bullets, the most you can. +1 damage"
			and player.is_worth_offering(Item.create("twin")), "Twin barrel's card says when there is no room for a bullet")
	player.take(Item.create("twin"))
	_check(player.gun.damage == 2 and player.gun.spread_degrees < spread + 0.1, "and it adds damage instead")
	_check(not player.is_worth_offering(Item.create("backfire")), "an item that would add nothing isn't offered")
	player.remove_items()
	_check(player.describe(Item.create("twin")) == Item.create("twin").text, "with room, the card is the usual one")
	for i in arena.bullets.most_armed + 20:
		_bounced_shot(arena, Vector3(0, 0, -6), Vector3.RIGHT)
	await _steps(2)
	_check(arena.bullets.live.filter(func(bullet: Bullets.Bullet) -> bool: return bullet.bounces > 0).size()
			== arena.bullets.most_armed, "the oldest yellow bullets fizzle out when there are too many")
	for id in Items.ALL:
		var item := Item.create(id)
		while item.offered and player.can_take(item):
			player.take(item)
	for number in [2, 5]:
		var choices := Arena._choices_for(player, 3, Wave.create(number))
		_check(not choices.is_empty() and choices.all(func(item: Item) -> bool: return item.filler),
				"health and armour are offered once every upgrade is at its limit")


func _test_health_items() -> void:
	var arena := await _practice()
	var player: Player = arena.player
	var at := Vector3(4, 0, 0)
	arena.add_pickup("medkit", at)
	player.global_position = at
	await _steps(5)
	_check(get_nodes_in_group("players").size() == 1 and _pickups(arena).size() == 1,
			"a medkit is left alone at full health")
	player.take_damage(6)
	await _steps(5)
	_check(player.health == 7 and _pickups(arena).is_empty(), "a medkit heals")
	var medkit := arena.add_pickup("medkit", at + Vector3(4, 0, 0))
	var plating := arena.add_pickup("plating", at + Vector3(-4, 0, 0))
	await _steps(roundi(60 * (medkit.item.lasts - 0.5)))
	_check(_pickups(arena).size() == 2, "a medkit waits a while")
	await _steps(60)
	_check(_pickups(arena) == ([plating] as Array[Node]), "a medkit expires, and armour doesn't")
	plating.free()
	arena.add_pickup("heart", at)
	await _steps(5)
	_check(player.health == 10 and player.max_health == 13, "a spare heart adds health")
	arena.add_pickup("plating", at)
	await _steps(5)
	player._immunity_left = 0.0
	player.take_damage(4)
	_check(player.armor == 0 and player.health == 9, "armour takes damage first")

	arena = await _practice()
	for i in 6:
		arena.add_enemy(CHASER, Vector3(1.6, 0, 0).rotated(Vector3.UP, i * TAU / 6.0)).start_delay = 0.0
	await _steps(60 * 3)
	_check(arena.player.health >= 2 and arena.player.health < 8, "six enemies at once hurt no faster than two health a second")


func _test_abilities() -> void:
	# The shield: nothing hurts, and a bounced shot comes back off it.
	var arena := await _practice("standard", ["shield"])
	var player: Player = arena.player
	_check(player.ability != null and player.count_of("shield") == 1, "an item can give an ability")
	player.global_position = Vector3(6, 0, 0)
	_bounced_shot(arena, Vector3(9, 0, 0), Vector3.LEFT)
	await _press_button(JOY_BUTTON_LEFT_SHOULDER)
	player.take_damage(5)
	await _steps(16)
	_check(player.health == 10, "the shield blocks damage")
	_check(arena.bullets.live.size() == 1 and arena.bullets.live[0].direction.x > 0.9, "bullets bounce off the shield")
	await _steps(90)
	arena.bullets.live.clear()
	player._immunity_left = 0.0
	player.take_damage(1)
	_check(player.health == 9, "the shield runs out")
	_check(player.ability.charge() > 0.0 and player.ability.charge() < 0.5, "and takes a while to recharge")
	await _press_key(KEY_E)
	_check(not player.ability.protects(), "it can't be used until then")
	await _steps(60 * 9)
	await _press_key(KEY_E)
	_check(player.ability.protects(), "then it can")

	# The warp: past enemies and cover, and never into a wall.
	arena = await _practice("standard", ["warp"])
	player = arena.player
	_dummy(arena, Vector3(2, 0, 0))
	Input.action_press("move_right")
	await _press_button(JOY_BUTTON_LEFT_SHOULDER)
	Input.action_release("move_right")
	_check(player.global_position.x > 7.4 and player.global_position.x < 8.5, "the warp goes past an enemy")
	player.take_damage(1)
	_check(player.health == 10, "nothing hurts just after a warp")
	await _steps(30)
	player.take_damage(1)
	_check(player.health == 9, "but only for a moment")
	var kept := true
	var used := 0
	for i in 300:
		player.global_position = arena.inside(Vector3(randf_range(-11, 11), 0, randf_range(-11, 11)), 0.5)
		if not player.ability._is_clear(player.global_position):
			continue
		player.rotation.y = randf() * TAU
		var from := player.global_position
		if not player.ability._use():
			continue
		used += 1
		var at := player.global_position
		kept = kept and player.ability._is_clear(at) and at == arena.inside(at, 0.5) \
				and at.distance_to(from) >= 1.5 and at.distance_to(from) < 7.51
	_check(kept and used > 200, "the warp always lands somewhere clear inside the arena")

	# The pulse: near bullets become safe, near enemies are pushed away, and poison goes.
	arena = await _practice("standard", ["pulse"])
	player = arena.player
	player.global_position = Vector3.ZERO
	await _press_button(JOY_BUTTON_LEFT_SHOULDER)
	_check(player.ability.charge() == 1.0, "the pulse isn't wasted when there is nothing to catch")
	await _steps(10)
	var near := _dummy(arena, Vector3(0, 0, 2))
	var post := arena.add_enemy(TURRET, Vector3(0, 0, -3))
	var red := arena.bullets.fire(near, Vector3.FORWARD, 6.0, 1, -1, Vector3(-3, 0, 0))
	_bounced_shot(arena, Vector3(3, 0, 0), Vector3.LEFT)
	_bounced_shot(arena, Vector3(8, 0, 0), Vector3.LEFT)
	Poison.of(arena).add_pool(Vector3(2, 0, 2))
	await _press_button(JOY_BUTTON_LEFT_SHOULDER)
	var yellow := arena.bullets.live[1]
	_check(yellow.safe and yellow.direction.x > 0.9, "the pulse makes a near bullet safe and throws it away")
	_check(red.safe and red.from_player and red.direction.x < -0.9, "an enemy's bullet too")
	_check(not arena.bullets.live[2].safe and arena.bullets.live[2].direction.x < -0.9, "and leaves a far one alone")
	await _steps(30)
	_check(near.global_position.z > 5.0 and near.start_delay > 0.0, "it pushes enemies away and holds them up")
	_check(post.global_position == Vector3(0, 0, -3), "but not one that is fixed in place")
	_check(not Poison.of(arena).pools[0].hurts(), "it dries up poison")
	await _steps(60)
	_check(not red in arena.bullets.live and not yellow in arena.bullets.live, "its bullets stop at the first wall")

	player.take(Item.create("rubber"))
	player.take(Item.create("warp"))
	_check(player.ability.item.id == "warp" and player.items.size() == 2, "a new ability replaces the old one")
	player.change_character(Character.create("heavy"))
	_check(player.ability.item.id == "warp", "changing character keeps it")
	player.remove_items()
	_check(player.ability == null, "removing all items takes it away")


## One of the player's bullets that has already bounced once.
func _bounced_shot(arena: Arena, at: Vector3, direction: Vector3) -> void:
	var bullet := arena.bullets.fire(arena.player, direction, 10.0, 1)
	bullet.position = Vector3(at.x, Bullets.HEIGHT, at.z)
	bullet.previous = bullet.position
	bullet.bounces = 1


## Every wave sends exactly the enemies it lists, plus any they bring themselves, and ends.
func _test_every_wave() -> void:
	for number in range(1, Waves.ALL.size() + 1):
		var arena := await _start(number)
		arena.player.health = 100000
		var wanted := 0
		var brings_more := false
		for group in arena.wave.groups:
			wanted += group.count
			var enemy: Enemy = group.scene().instantiate()
			brings_more = brings_more or not enemy.brings.is_empty()
			enemy.free()
		var inside := true
		for i in 60 * 120:
			await _steps(1)
			for enemy in arena.enemies():
				inside = inside and absf(enemy.position.x) < 11.0 and absf(enemy.position.z) < 11.0
				if i % 30 == 0:
					enemy.take_damage(999)
			if arena.stage != Arena.Stage.BREAK and arena.stage != Arena.Stage.FIGHT:
				break
		_check((arena.kills == wanted or (brings_more and arena.kills > wanted)) and arena.stage in [Arena.Stage.CHOOSE, Arena.Stage.OVER],
				"wave %d sends %d enemies and ends" % [number, wanted])
		_check(inside, "wave %d keeps its enemies in the arena" % number)


func _test_hurry() -> void:
	var arena := await _start(1)
	arena.player.health = 100000
	var first := Wave.Group.new()
	first.type = "chaser"
	first.count = 3
	var second := Wave.Group.new()
	second.type = "chaser"
	second.after = 60.0
	arena.wave.groups = [first, second] as Array[Wave.Group]
	arena.wave.hurry = 2
	await _steps(roundi(60 * (Arena.BREAK + Arena.WARNING)) + 30)
	_check(arena.enemies().size() == 3, "the next group waits while the first is alive")
	arena.enemies()[0].take_damage(999)
	await _steps(roundi(60 * Arena.WARNING) + 30)
	_check(arena.enemies().size() == 3, "the next group comes early when few are left")


func _test_whole_game() -> void:
	Arena.set_up()
	var arena: Arena = await _open(Arena.SCENE)
	_check(arena.wave_number == 1 and not Arena.playtesting, "a new game starts at wave 1")
	await _press_key(KEY_R)
	await _press_key(KEY_TAB)
	_check(current_scene == arena, "R and Tab can't end a real run by accident")
	arena.player.health = 100000
	arena.player.max_health = 100000
	var choices := 0
	for i in 60 * 900:
		await _steps(1)
		if i % 20 == 0:
			for enemy in arena.enemies():
				enemy.take_damage(999)
		if arena.stage == Arena.Stage.CHOOSE:
			choices += 1
			var before := arena.wave_number
			if before == 1:
				_check(arena._choices.size() == 3 and arena._choices.all(func(item: Item) -> bool:
						return not item.ability.is_empty()), "the first wave unlocks an ability")
				while not arena.upgrades.visible:
					await _steps(1)
				await _guard(arena)
				await _press_key(KEY_2)
				_check(arena.player.ability != null and arena.wave_number == 1, "and an upgrade comes after it")
			var items := arena.player.items.size()
			if before == 1:
				_check(arena._choices.any(func(item: Item) -> bool: return item.id in ["banked", "splitter"]),
						"the first choice has a bounce item")
			_check(arena._choices.size() == 3 and arena.bullets.live.is_empty(), "wave %d offers three items" % before)
			while not arena.upgrades.visible:
				await _steps(1)
			_check(paused, "the game waits for a choice")
			await _press_button(JOY_BUTTON_A)
			_check(arena.upgrades.visible, "a press as it opens is ignored")
			await _guard(arena)
			var wanted := arena._choices[2 if before > 1 else 1]
			if before == 1:
				await _press_button(JOY_BUTTON_DPAD_RIGHT)
				await _press_start()
				_check(arena.get_node("PauseScreen").visible and not arena.upgrades.visible, "it can be paused")
				await _press_start()
				_check(paused and arena.upgrades.visible, "and is still there afterwards")
				await _guard(arena)
				await _press_button(JOY_BUTTON_A)
			else:
				await _press_key(KEY_3)
			_check(not paused and arena.wave_number == before + 1 and arena.player.items.size() == items + 1
					and arena.player.items[-1].id == wanted.id, "choosing one starts the next wave")
		if arena.ended:
			break
	_check(choices == Waves.ALL.size() - 1, "there is a choice after every wave but the last")
	_check(arena.ended and arena.player.is_alive() and arena.get_node("HUD/Message").text.begins_with("You won"),
			"clearing the last wave wins")
	await _press_key(KEY_R)
	_check(current_scene != arena and current_scene.wave_number == 1 and current_scene.player.items.is_empty(),
			"R starts a new run after winning")


func _test_dying() -> void:
	var arena := await _start(2, "heavy")
	await _steps(200)
	arena.player.take_damage(999)
	await _steps(120)
	_check(arena.ended and arena.get_node("HUD/Message").text.begins_with("You died on wave 2"), "dying loses")
	await _press_key(KEY_R)
	_check(current_scene.wave_number == 2 and current_scene.player.gun.damage == 4,
			"restarting a playtest keeps the wave and character")
	Arena.set_up()
	arena = await _open(Arena.SCENE)
	arena.player.take_damage(999)
	await _steps(3)
	await _press_key(KEY_TAB)
	_check(current_scene.name == "TitleScreen", "Tab goes to the title after a real run")


func _test_pausing() -> void:
	var arena := await _practice()
	var chaser: Enemy = arena.add_enemy(CHASER, Vector3(4, 0, 0))
	chaser.start_delay = 0.0
	arena.bullets.fire(arena.player, Vector3.LEFT, 14.0, 1)
	await _steps(5)
	await _press_start()
	_check(paused and arena.get_node("PauseScreen").visible, "Start pauses")
	var chaser_at := chaser.global_position
	var bullet_at: Vector3 = arena.bullets.live[0].position
	await _steps(30)
	_check(chaser.global_position == chaser_at and arena.bullets.live[0].position == bullet_at,
			"enemies and bullets stop while paused")
	await _press_start()
	await _steps(5)
	_check(not paused and not arena.get_node("PauseScreen").visible, "Start resumes")
	_check(current_scene == arena, "Start doesn't restart while playing")
	_check(chaser.global_position != chaser_at, "enemies move again after resuming")

	arena = await _start(1)
	await _press_key(KEY_P)
	await _steps(200)
	_check(paused and arena.stage == Arena.Stage.BREAK, "the next wave waits while paused")
	await _press_key(KEY_P)
	await _steps(200)
	_check(arena.stage == Arena.Stage.FIGHT, "the wave starts after resuming")

	Arena.set_up()
	await _open(Arena.SCENE)
	await _press_key(KEY_ESCAPE)
	_check(paused, "Esc pauses")
	await _press_key(KEY_TAB)
	_check(not paused and current_scene.name == "TitleScreen", "Tab leaves from pause")

	arena = await _practice()
	arena.player.take_damage(99)
	await _steps(3)
	await _press_start()
	_check(not paused and current_scene.player.is_alive(), "Start restarts after dying")


func _test_screenshot_mode() -> void:
	var arena := await _practice()
	var menu: CanvasLayer = arena.get_node("PauseScreen")
	var hud: CanvasLayer = arena.get_node("HUD")
	var mode: ScreenshotMode = arena.get_node("ScreenshotMode")
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START]:
		await _press_start()
		menu.get_node("Menu/screenshot").grab_focus()
		await _press_button(JOY_BUTTON_A)
		_check(paused and mode.visible and not menu.visible and not hud.visible,
				"screenshot mode clears the screen")
		await _steps(150)
		_check(mode.get_node("Hint").modulate.a == 0.0, "the line on how to leave fades away")
		await _press_button(button)
		_check(paused and menu.visible and hud.visible and not mode.visible, "a button brings the menu back")
		await _press_start()
		_check(not paused, "and the game carries on from there")
	await _press_start()
	mode.open()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	Input.parse_input_event(click)
	await _steps(3)
	_check(menu.visible and not mode.visible, "so does a click")
	click = click.duplicate()
	click.pressed = false
	Input.parse_input_event(click)
	await _steps(3)
	_check(menu.visible, "without pressing anything in it")


func _test_display() -> void:
	for id in Items.ALL:
		_check(ResourceLoader.exists(Icon.FILE % id), "%s has a picture" % id)
	var arena := await _practice("standard", ["rubber", "rubber", "slug"])
	await _steps(2)
	_check(arena.get_node("HUD/Row/Upgrades").get_child_count() == 2, "each kind of upgrade is shown once")
	var changes := arena.player.gun.changes_to(arena.player.gun_with(Item.create("rubber")))
	_check(changes == PackedStringArray(["Damage: 7 (now 6)", "Bounces: 6 (now 5)"]), "a card says what will change")


func _test_wizard_mode() -> void:
	var title := await _open(TITLE)
	var entry: Button = title.get_node("Menu").get_child(2)
	entry.pressed.emit()
	_check(DebugOptions.wizard_mode and entry.text.ends_with("on"), "wizard mode can be turned on from the title")

	Arena.set_up()
	var arena: Arena = await _open(Arena.SCENE)
	arena.player.take(Item.create("rubber"))
	await _steps(200)
	arena.player.global_position = Vector3(3, 0, 0)
	arena.player.take_damage(999)
	await _steps(90)
	_check(paused and arena.get_node("PauseScreen").visible and not arena.ended, "dying opens the menu instead")
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_DPAD_RIGHT) # character
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_DPAD_DOWN) # items
	await _press_button(JOY_BUTTON_START)
	await _steps(5)
	var player := arena.player
	_check(not paused and player.is_alive() and player.is_inside_tree()
			and player.global_position.distance_to(Vector3(3, 0, 0)) < 0.5, "you carry on where you fell")
	_check(player.gun.bullets_per_shot == 3 and player.count_of("rubber") == 1 and player.gun.bounces == 3,
			"with the new character and the same items")
	_check(get_nodes_in_group("players").size() == 1 and arena.wave_number == 1, "in the same wave")
	Input.action_press("shoot")
	await _steps(5)
	Input.action_release("shoot")
	_check(not arena.bullets.live.is_empty(), "and can shoot")

	await _press_start()
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_DPAD_RIGHT)
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_DPAD_DOWN)
	await _press_button(JOY_BUTTON_A)
	_check(player.items.is_empty() and player.gun.bounces == 2, "items can be removed")
	await _press_key(KEY_ESCAPE)
	_check(arena.wave_number == 2 and arena.enemies().is_empty(), "the wave can be changed")

	var line: Node3D = player.get_node("AimLine")
	_check(not line.visible, "bullet path is off by default")
	await _press_start()
	arena.get_node("PauseScreen/Menu/bullet_path").button_pressed = true
	arena.get_node("PauseScreen/Menu/no_damage").button_pressed = true
	await _press_start()
	_check(line.visible, "bullet path can be turned on")
	player._immunity_left = 0.0
	player.take_damage(5)
	_check(player.health == player.max_health, "damage can be turned off")
	await _press_start()
	arena.get_node("PauseScreen/Menu/wizard_mode").button_pressed = false
	await _steps(3)
	_check(not arena.has_node("PauseScreen/Menu/no_damage") and not DebugOptions.no_damage,
			"turning wizard mode off puts everything back")
	await _press_start()
	player._immunity_left = 0.0
	player.take_damage(999)
	await _steps(90)
	_check(arena.ended and not paused, "dying is final without wizard mode")


## Takes items out of the game and changes them, first with a gamepad and then directly.
func _test_item_editor() -> void:
	const FILE := "user://test_item_changes.cfg"
	DirAccess.remove_absolute(FILE)
	ItemChanges.use_file(FILE)
	for id in Items.ALL:
		_check(ItemChanges.entry(id) == Items.ALL[id], "%s is as listed until it is changed" % id)
	DebugOptions.set_wizard_mode(true)
	var arena := await _practice("standard", ["rubber", "saw", "warp"])
	var player := arena.player
	await _press_start()
	var menu: CanvasLayer = arena.get_node("PauseScreen")
	var editor: ItemEditor = menu._editor
	menu.get_node("Menu/item_editor").grab_focus()
	await _press_button(JOY_BUTTON_A)
	_check(editor.visible and not menu.get_node("Menu").visible, "the item editor opens from the pause screen")
	_check(root.gui_get_focus_owner() == editor._list.get_node("rubber"), "on the first item")
	await _press_button(JOY_BUTTON_A)
	await _press_button(JOY_BUTTON_DPAD_DOWN) # how many you have
	await _press_button(JOY_BUTTON_DPAD_RIGHT)
	_check(player.count_of("rubber") == 2 and player.gun.bounces == 5, "items can be added")
	await _press_button(JOY_BUTTON_DPAD_LEFT)
	_check(player.count_of("rubber") == 1 and player.gun.bounces == 4, "and removed one at a time")
	await _press_button(JOY_BUTTON_DPAD_DOWN) # bounces
	await _press_button(JOY_BUTTON_DPAD_RIGHT)
	_check(player.gun.bounces == 5, "a changed number works at once")
	await _press_button(JOY_BUTTON_B)
	_check(editor.visible and root.gui_get_focus_owner() == editor._list.get_node("rubber"), "B goes back to the list")
	await _click(editor._list.get_node("splitter"))
	await _click(editor._details.get_node("Have/More"))
	_check(player.count_of("splitter") == 1, "the mouse can add an item")
	await _click(editor._details.get_node("Have/Less"))
	_check(player.count_of("splitter") == 0, "and remove it")
	editor._list.get_node("saw").grab_focus()
	await _press_button(JOY_BUTTON_A)
	await _press_button(JOY_BUTTON_A) # in the game
	_check(player.count_of("saw") == 0 and player.gun.cutting == 0.0, "an item out of the game is taken from the player")
	await _press_button(JOY_BUTTON_B)
	await _press_button(JOY_BUTTON_B)
	_check(not editor.visible and menu.get_node("Menu").visible and paused, "B again goes back to the menu")
	ItemChanges.set_number("warp", "settings/distance", 8.0)
	arena.update_items()
	_check(player.ability.distance == 8.0, "an ability in use changes too")

	ItemChanges.use_file(FILE)
	_check(not ItemChanges.is_on("saw") and Item.create("rubber").add.bounces == 2, "changes are kept for next time")
	for i in 40:
		if Arena._choices_for(player, 99, Wave.create(4)).any(func(item: Item) -> bool: return item.id == "saw"):
			_check(false, "an item out of the game is never offered")
			break
	root.get_node("Launcher").set_up("0", "", "saw", "warp")
	_check(Arena.start_items == (["saw", "warp"] as Array[String]), "but can still be asked for when starting")
	for id in ["slug", "seeker", "shell", "medkit", "plating", "pulse"]:
		for path in ItemChanges.numbers(id):
			var usual: float = ItemChanges.original(id, path)
			editor._step_number(1, id, path)
			var stepped: float = ItemChanges.number(id, path)
			editor._step_number(-1, id, path)
			_check(stepped > usual and is_equal_approx(ItemChanges.number(id, path), usual)
					and not ItemChanges.has_new_numbers(id), "%s of %s goes up and back down" % [path, id])
	ItemChanges.reset_numbers("rubber")
	_check(Item.create("rubber").add.bounces == 1, "numbers can be put back")
	await _press_start()

	# The choice after a wave, while items disappear from it.
	arena = await _start(2)
	arena.player.health = 100000
	arena.player.take(Item.create("shield"))
	arena._begin_wave()
	arena._queue.clear()
	while not arena.upgrades.visible:
		await _steps(1)
	await _press_start()
	var gone := arena._choices[0].id
	ItemChanges.set_on(gone, false)
	arena.get_node("PauseScreen")._editor.edited.emit()
	await _press_start()
	_check(arena.upgrades.visible and arena._choices.size() == 3
			and arena._choices.all(func(item: Item) -> bool: return item.id != gone), "an open choice loses it as well")
	for left: int in [1, 0]:
		await _press_start()
		var offered := Items.ALL.keys().filter(func(id: String) -> bool: return Item.create(id).offered)
		for id in ["heart", "plating"]:
			ItemChanges.set_on(id, false)
		for i in offered.size():
			ItemChanges.set_on(offered[i], i < left)
		arena.get_node("PauseScreen")._editor.edited.emit()
		await _press_start()
		if left > 0:
			_check(arena.upgrades.visible and arena._choices.size() == left
					and arena.upgrades.get_node("Cards").get_child_count() == left, "it works with one item left")
	_check(not paused and not arena.upgrades.visible and arena.wave_number == 3, "with none left the next wave starts")
	for id in ["shield", "warp", "pulse", "medkit"]:
		ItemChanges.set_on(id, false)
	arena.player.remove_items()
	arena._begin_wave()
	_check(not "medkit" in arena._drops, "an item out of the game never drops")
	arena._queue.clear()
	await _steps(5)
	_check(arena.wave_number == 4 and arena.stage == Arena.Stage.BREAK, "nor does a wave wait for a choice of nothing")

	DebugOptions.set_wizard_mode(false)
	DirAccess.remove_absolute(FILE)
	ItemChanges.use_file("")


## Nothing is heard, since tests run without a sound device.
func _test_sounds() -> void:
	var quoted := RegEx.create_from_string('"([^"]*)"')
	var folders := ["res://scripts/"]
	for folder in DirAccess.get_directories_at("res://scripts/"):
		folders.append("res://scripts/%s/" % folder)
	for folder: String in folders:
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd") or file == "sounds.gd":
				continue
			for line in FileAccess.get_file_as_string(folder + file).split("\n"):
				if "Sounds.play(" in line:
					for found in quoted.search_all(line.get_slice("Sounds.play(", 1)):
						_check(Sounds.ALL.has(found.get_string(1)), "%s plays a real sound, %s" % [file, found.get_string(1)])

	var arena := await _practice()
	arena.player.global_position = Vector3(5, 0, 0)
	var sounds: Dictionary[String, Sounds.Sound] = root.get_node("SoundPlayer")._sounds
	for id in sounds:
		sounds[id].last = -1000.0
	arena.bullets.fire(arena.player, Vector3.RIGHT, 14.0, 1)
	await _steps(60)
	for id in ["player_shot", "player_hit"]:
		_check(sounds[id].last > 0.0, "a shot that comes back plays %s" % id)

	await _press_start()
	var before := Sounds.volume
	var entry: Button = arena.get_node("PauseScreen/Menu/volume")
	entry.grab_focus()
	await _press_button(JOY_BUTTON_DPAD_LEFT)
	_check(is_equal_approx(Sounds.volume, before - 0.1), "the pause screen changes the volume")
	arena.get_node("PauseScreen/Menu/mute").button_pressed = true
	_check(AudioServer.is_bus_mute(0), "and mutes")
	arena.get_node("PauseScreen/Menu/mute").button_pressed = false
	_check(not AudioServer.is_bus_mute(0), "and unmutes")
	Sounds.set_volume(before)

	var music: Music = root.get_node("MusicPlayer")
	var player := music._player
	_check(player.playing and not player.stream_paused, "music plays, even while paused")
	before = Music.volume
	var level := player.volume_db
	arena.get_node("PauseScreen/Menu/music").grab_focus()
	await _press_button(JOY_BUTTON_DPAD_LEFT)
	_check(is_equal_approx(Music.volume, before - 0.1) and player.volume_db < level,
			"the pause screen changes the music's volume")
	Music.set_volume(0.0)
	_check(player.stream_paused, "the music can be turned off")
	Music.set_volume(before)
	for i in Music.ALL.size():
		var song := music._song
		player.finished.emit()
		_check(player.playing and music._song == (song + 1) % Music.ALL.size(), "another song follows %s" % Music.ALL[song].title)
		_check(not player.stream.loop, "%s doesn't repeat" % Music.ALL[music._song].title)
	await _press_start()


## Lets the moment pass in which the upgrade menu ignores presses. It uses real time.
func _guard(arena: Arena) -> void:
	arena.upgrades._opened_at -= roundi(UpgradeScreen.GUARD * 1000.0)
	await _steps(1)


## The arena with no waves.
func _practice(character := "standard", items: Array = []) -> Arena:
	return await _start(0, character, items)


func _start(wave: int, character := "standard", items: Array = []) -> Arena:
	var chosen: Array[String] = []
	chosen.assign(items)
	Arena.set_up(wave, character, chosen, true)
	return await _open(Arena.SCENE)


## An enemy that stands still.
func _dummy(arena: Arena, at: Vector3) -> Enemy:
	var enemy := arena.add_enemy(CHASER, at)
	enemy.set_physics_process(false)
	enemy.health = 50
	return enemy


## Fires the player's gun as if they stood somewhere else.
func _shoot_from(arena: Arena, at: Vector3, direction: Vector3) -> void:
	var stood := arena.player.global_position
	arena.player.global_position = at
	arena.player.rotation.y = atan2(-direction.x, -direction.z)
	arena.player._shoot()
	arena.player.global_position = stood


func _pickups(arena: Arena) -> Array[Node]:
	return arena.get_children().filter(func(node: Node) -> bool:
			return node is Pickup and not node.is_queued_for_deletion())


func _press_start() -> void:
	await _press_button(JOY_BUTTON_START)


func _press_button(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await _steps(3)


func _click(control: Control) -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = root.get_final_transform() * control.get_global_rect().get_center()
		click.pressed = down
		Input.parse_input_event(click)
		await _steps(3)


func _press_key(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await _steps(3)


func _open(scene: String) -> Node:
	change_scene_to_file(scene)
	await _steps(3)
	return current_scene


func _steps(count: int) -> void:
	for i in count:
		await physics_frame


func _check(passed: bool, what: String) -> void:
	print(("PASS  " if passed else "FAIL  ") + what)
	if not passed:
		failures += 1
