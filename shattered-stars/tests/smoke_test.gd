extends SceneTree
## Plays rooms and the full game with simulated input and checks the basics work.
## See "Testing" in the README for how to run it.

const TITLE := "res://scenes/title_screen.tscn"
const PRACTICE := "res://scenes/test_rooms/target_practice.tscn"
const CHASER := preload("res://scenes/chaser.tscn")
const SHOOTER := preload("res://scenes/shooter.tscn")
const TURRET := preload("res://scenes/turret.tscn")
const ARENA := "res://scenes/test_rooms/arena.tscn"
const GENERATED := "res://scenes/test_rooms/generated.tscn"

var failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await _test_title_screen()
	await _test_every_room_runs()
	await _test_moving_and_shooting()
	await _test_bodies()
	await _test_bouncing()
	await _test_enemy_bullets()
	await _test_turret()
	await _test_walking_round_cover()
	await _test_arena()
	await _test_generated_level()
	await _test_full_game()
	await _test_pausing()
	await _test_debug_options()
	print("%d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


func _test_title_screen() -> void:
	var choices := {"Start game": "Game", "Arena": "Arena", "Generated level": "Generated",
			"Room list": "RoomMenu"}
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
	_check(current_scene.name == "TitleScreen", "B goes from the room list to the title")
	await _open("res://scenes/room_menu.tscn")
	await _press_key(KEY_ESCAPE)
	_check(current_scene.name == "TitleScreen", "so does Esc")

	var shape := root.size
	for window: Vector2i in [Vector2i(1280, 800), Vector2i(960, 1400), Vector2i(2560, 1080)]:
		root.size = window
		var title := await _open(TITLE)
		var menu: Control = title.get_node("Menu")
		_check(Rect2(Vector2.ZERO, title.size).encloses(menu.get_rect()), "title menu fits a window of %s" % window)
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

	var arena: Button = menu.get_child(1)
	var at := root.get_final_transform() * arena.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	Input.parse_input_event(move)
	await _steps(3)
	_check(arena.has_focus(), "pointing at an entry chooses it")
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.pressed = down
		Input.parse_input_event(click)
		await _steps(3)
	_check(current_scene.name == "Arena", "clicking an entry opens it")


func _test_every_room_runs() -> void:
	var rooms := RoomList.find()
	_check(rooms.has("bounce_room") and rooms.has("room_1"), "room list finds both folders")
	for room_name in rooms:
		var room := await _open(rooms[room_name])
		await _steps(120)
		_check(is_instance_valid(room) and room.player != null, "%s runs" % room_name)


func _test_moving_and_shooting() -> void:
	var room := await _open(PRACTICE)
	var start: Vector3 = room.player.global_position
	Input.action_press("move_right")
	await _steps(20)
	Input.action_release("move_right")
	_check(room.player.global_position.x > start.x + 1.0, "player moves right")
	await _steps(15)

	room.player.global_position = Vector3(-6, 0, 3)
	var chaser: Enemy = room.add_enemy(CHASER, Vector3(4, 0, 3))
	await _steps(75)
	_check(chaser.global_position.x < 3.5, "chaser moves toward player")
	Input.action_press("aim_right")
	Input.action_press("shoot")
	await _steps(80)
	Input.action_release("shoot")
	Input.action_release("aim_right")
	_check(room.kills == 1, "shooting kills an enemy")
	_check(room.finished, "killing every enemy clears the room")

	room = await _open(PRACTICE)
	room.add_enemy(CHASER, room.player.global_position + Vector3(1.5, 0, 0))
	await _steps(600)
	_check(not room.player.is_alive() and room.finished, "chaser can kill the player")
	Input.action_press("restart")
	await _steps(3)
	Input.action_release("restart")
	await _steps(3)
	_check(current_scene.player.is_alive(), "restart works in a single room")


func _test_bodies() -> void:
	var room := await _open(PRACTICE)
	for scene: PackedScene in [CHASER, SHOOTER]:
		var enemy: Enemy = room.add_enemy(scene, Vector3(4, 0, 3))
		enemy.set_physics_process(false)
		var body: Node3D = enemy.get_node("Visual")
		_check(body.find_child("*Hips") != null, "%s has a jointed model" % enemy.name)
		await _steps(3)
		enemy.take_damage(99)
		await _steps(60)
		_check(is_instance_valid(body) and body.get_parent() == room and body.rotation.x > 1.0,
				"killed enemy falls over")
		await _steps(400)
		_check(not is_instance_valid(body), "body is cleared away")


func _test_bouncing() -> void:
	# The player stands 6 m from the right wall, so a straight shot comes back at them.
	for rule: Bullets.SelfHit in [Bullets.SelfHit.AFTER_BOUNCE, Bullets.SelfHit.NEVER]:
		var room := await _open(PRACTICE)
		var player: Player = room.player
		player.global_position = Vector3(3, 0, 3)
		await _steps(2)
		room.bullets.self_hit = rule
		room.bullets.fire(player, Vector3.RIGHT, 14.0, 5)
		await _steps(15)
		_check(player.health == player.max_health, "own bullet is safe before it bounces")
		await _steps(45)
		if rule == Bullets.SelfHit.NEVER:
			_check(player.health == player.max_health, "self-damage can be turned off")
		else:
			_check(player.health == player.max_health - room.bullets.self_damage,
					"own bullet does self-damage after a bounce")

	var room := await _open(PRACTICE)
	room.player.global_position = Vector3(0, 0, -4)
	room.bullets.fire(room.player, Vector3.RIGHT, 14.0, 1)
	room.player.global_position = Vector3(0, 0, 4)
	var most_bounces := 0
	for i in 360:
		await _steps(1)
		if not room.bullets.live.is_empty():
			most_bounces = maxi(most_bounces, room.bullets.live[0].bounces)
	_check(most_bounces == room.bullets.max_bounces, "bullet bounces up to the limit")
	_check(room.bullets.live.is_empty(), "bullet disappears at the end")


func _test_enemy_bullets() -> void:
	var room := await _open(PRACTICE)
	room.player.global_position = Vector3(-6, 0, 3)
	var shooter: Enemy = room.add_enemy(SHOOTER, Vector3(2, 0, 3))
	await _steps(240)
	_check(room.player.health < room.player.max_health, "shooter hits the player")
	_check(shooter.health == 3, "shooter isn't hurt by its own direct shot")

	room = await _open(PRACTICE)
	room.player.global_position = Vector3(0, 0, -5)
	var first: Enemy = room.add_enemy(SHOOTER, Vector3(-5, 0, 4))
	var second: Enemy = room.add_enemy(SHOOTER, Vector3(0, 0, 4))
	first.set_physics_process(false)
	second.set_physics_process(false)
	room.bullets.fire(first, Vector3.RIGHT, 9.0, 1)
	await _steps(60)
	_check(second.health == 2, "enemies can shoot each other")


func _test_turret() -> void:
	var room := await _open(PRACTICE)
	room.player.global_position = Vector3(-6, 0, 3)
	var turret: Turret = room.add_enemy(TURRET, Vector3(2, 0, 3))
	await _steps(300)
	_check(room.player.health < room.player.max_health, "turret hits the player")
	_check(turret.global_position == Vector3(2, 0, 3), "turret stays put")
	_check((-turret._head.global_basis.z).dot(Vector3.LEFT) > 0.95, "turret faces the player")
	turret.take_damage(99)
	await _steps(5)
	_check(not is_instance_valid(turret) and room.kills == 1, "turret can be destroyed")


func _test_walking_round_cover() -> void:
	var room := await _open(ARENA)
	room.spawn_every = 0.0
	room.player.global_position = Vector3(-6, 0, 0)
	room.player.set_physics_process(false)
	var chaser: Enemy = room.add_enemy(CHASER, Vector3(-6, 0, 7))
	await _steps(60 * 8)
	_check(chaser.global_position.distance_to(room.player.global_position) < 2.0,
			"chaser gets round cover")


func _test_arena() -> void:
	var room: Arena = await _open(ARENA)
	room.player.max_health = 10000
	room.player.set_health(10000)
	await _steps(60 * 25)
	var turrets := room.turrets().size()
	var walkers := room.enemies().size() - turrets
	_check(turrets > 0 and turrets <= room.max_turrets, "turrets appear in the arena")
	_check(walkers > 0 and walkers <= room.max_enemies, "other enemies appear in the arena")

	_check(room.loadouts.size() >= 2, "loadouts are found")
	room.spawn_every = 0.0
	for enemy in room.enemies():
		enemy.queue_free()
	await _steps(400)
	for i in room.loadouts.size():
		await _press_key(KEY_1 + i)
		var loadout := room.loadouts[i]
		_check(room.player.fire_interval == loadout.fire_interval, "%s can be chosen" % loadout.title)
		room.bullets.live.clear()
		room.player._fire_cooldown = 0.0
		room.player._shoot()
		_check(room.bullets.live.size() == loadout.bullets_per_shot
				and room.bullets.live[0].bounces_allowed == loadout.bounces, "%s fires" % loadout.title)
	await _press_key(KEY_E)
	_check(room.player.fire_interval == room.loadouts[0].fire_interval, "next loadout wraps round")
	await _press_key(KEY_Q)
	await _press_key(KEY_R)
	_check(current_scene.player.fire_interval == current_scene.loadouts[-1].fire_interval,
			"restarting keeps the loadout")


func _test_generated_level() -> void:
	for rules: String in LevelRules.find():
		GeneratedLevel._rules = rules
		GeneratedLevel._seed = 3
		var level: GeneratedLevel = await _open(GENERATED)
		var name := "%s level" % rules
		await _steps(60)
		_check(not level.enemies().is_empty() and level.enemies().all(func(enemy: Enemy) -> bool:
				return enemy.asleep), "%s has enemies, waiting" % name)
		level.player.health = 10000

		# an enemy at the far end has to find its way through every room to the player
		var chaser: Enemy = level.add_enemy(CHASER, level._exit_at)
		chaser.paths = level._paths
		chaser.speed = 9.0
		for i in 60 * 60:
			await _steps(1)
			if chaser.global_position.distance_to(level.player.global_position) < 2.0:
				break
		_check(chaser.global_position.distance_to(level.player.global_position) < 2.0,
				"%s: enemy walks from the exit to the start" % name)
		chaser.queue_free()

		# walk the player to the exit the same way an enemy would
		var paths := LevelPaths.new(level._level_walls)
		level.player.set_physics_process(false)
		var woke := false
		for i in 60 * 60:
			var way := paths.way(level.player, level._exit_at)
			level.player.velocity = way.normalized() * 9.0
			level.player.move_and_slide()
			await _steps(1)
			for enemy in level.enemies():
				if not enemy.asleep:
					woke = true
					enemy.take_damage(99) # out of the way, since bodies block the path
			if level.finished:
				break
		_check(woke, "%s: enemies wake when their room is entered" % name)
		_check(level.finished and level.player.is_alive(), "%s: reaching the exit ends it" % name)
		await _press_key(KEY_R)
		_check(current_scene.layout.seed_used == 4, "%s: restarting afterwards moves on to the next" % name)
		await _press_key(KEY_B)
		_check(current_scene.layout.seed_used == 3, "%s: B goes back a level" % name)


func _test_full_game() -> void:
	var game := await _open("res://scenes/game.tscn")
	game.room.player.set_health(7)
	for enemy: Enemy in game.room.enemies():
		enemy.take_damage(99)
	await _steps(100)
	_check(game.room_index == 1, "clearing a room starts the next one")
	_check(game.room.player.health == 7, "health carries over")
	_check(not game.room.is_standalone(), "room knows it is part of the full game")
	game.room.player.take_damage(99)
	await _steps(5)
	Input.action_press("restart")
	await _steps(3)
	Input.action_release("restart")
	await _steps(3)
	_check(current_scene.room_index == 0, "dying starts a new run")


func _test_pausing() -> void:
	var room := await _open(PRACTICE)
	var chaser: Enemy = room.add_enemy(CHASER, Vector3(4, 0, 3))
	chaser.start_delay = 0.0
	room.bullets.fire(room.player, Vector3.RIGHT, 14.0, 1)
	await _steps(5)
	await _press_start()
	_check(paused and room.get_node("PauseScreen").visible, "Start pauses")
	var chaser_at := chaser.global_position
	var bullet_at: Vector3 = room.bullets.live[0].position
	await _steps(30)
	_check(chaser.global_position == chaser_at and room.bullets.live[0].position == bullet_at,
			"enemies and bullets stop while paused")
	await _press_start()
	await _steps(5)
	_check(not paused and not room.get_node("PauseScreen").visible, "Start resumes")
	_check(current_scene == room, "Start doesn't restart mid-room")
	_check(chaser.global_position != chaser_at, "enemies move again after resuming")

	await _press_key(KEY_ESCAPE)
	_check(paused, "Esc pauses")
	await _press_key(KEY_TAB)
	_check(not paused and current_scene.name == "RoomMenu", "room list opens from pause")

	room = await _open(PRACTICE)
	room.player.take_damage(99)
	await _steps(3)
	await _press_start()
	_check(not paused and current_scene.player.is_alive(), "Start restarts after dying")

	var game := await _open("res://scenes/game.tscn")
	for enemy: Enemy in game.room.enemies():
		enemy.take_damage(99)
	await _steps(5)
	await _press_key(KEY_P)
	await _steps(120)
	_check(paused and game.room_index == 0, "next room waits while paused")
	await _press_key(KEY_P)
	await _steps(100)
	_check(game.room_index == 1, "next room starts after resuming")
	game.room.player.take_damage(99)
	await _steps(3)
	await _press_start()
	_check(not paused and current_scene.room_index == 0, "Start begins a new run after dying")


func _test_debug_options() -> void:
	var room := await _open(PRACTICE)
	var line: Node3D = room.player.get_node("AimLine")
	_check(not line.visible, "bullet path is off by default")
	await _press_start()
	await _press_key(KEY_ENTER)
	await _press_key(KEY_DOWN)
	await _press_key(KEY_ENTER)
	await _press_start()
	_check(line.visible, "bullet path can be turned on from the pause screen")
	room.player.take_damage(5)
	_check(room.player.health == room.player.max_health, "damage can be turned off")
	room = await _open(PRACTICE)
	_check(room.player.get_node("AimLine").visible
			and room.get_node("PauseScreen/Options/bullet_path").button_pressed,
			"debug options carry over to the next room")
	DebugOptions.bullet_path = false
	DebugOptions.no_damage = false


func _press_start() -> void:
	await _press_button(JOY_BUTTON_START)


func _press_button(button: JoyButton) -> void:
	for down in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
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
