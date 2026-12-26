class_name Arena
extends Node3D
## The game: one square room, where waves of enemies arrive until the last one is cleared.
## Waves, items and characters are listed in content/.

enum Stage { PRACTICE, BREAK, FIGHT, CHOOSE, OVER }

const SCENE := "res://scenes/arena.tscn"
const TITLE := "res://scenes/title_screen.tscn"
const PLAYTEST := "res://scenes/playtest.tscn"
## Each faction can have a scene that replaces the look of the arena and its cover.
const DECORATION := "res://assets/factions/%s/arena/arena.tscn"
const RUBBLE := "res://scenes/cover_rubble.tscn"
const CROSSHAIR := preload("res://assets/ui/crosshair.svg")
## Between waves, while the next one's name is shown.
const BREAK := 2.0
## After a wave is cleared, before the choice of upgrades opens.
const CLEARED_PAUSE := 1.2
## How long the floor glows before an enemy appears there.
const WARNING := 0.9
const WARNING_COLOR := Color(1.0, 0.35, 0.12)
## In wizard mode, how long you see yourself fall before the menu opens.
const DEATH_PAUSE := 1.0
const ABILITY_HEADING := "Choose an ability\nRight click, E or the left trigger uses it"
## Enemies keep at least this far from the player when they arrive.
const CLEARANCE := 5.0
## A boss arrives at whichever of these is furthest from the player.
const BOSS_SPOTS: Array[Vector3] = [
		Vector3(7, 0, 0), Vector3(-7, 0, 0), Vector3(0, 0, 7), Vector3(0, 0, -7)]

## How to start, set with set_up() and kept when restarting. Wave 0 has no enemies.
static var start_wave := 1
static var start_character := "standard"
static var start_items: Array[String] = []
## Restarting and leaving work at any time while playtesting, but not in a real run.
static var playtesting := false
## Opens on the pause screen, only the first time.
static var starts_paused := false


class Arrival:
	var scene: PackedScene
	var time: float
	var from: String
	var starts_group: bool
	var at: Vector3
	var post: Node3D


var stage := Stage.BREAK
var wave_number := 0
var wave: Wave
var kills := 0
var run_time := 0.0
## True once there is nothing left to play, so Start restarts rather than pauses.
var ended: bool:
	get:
		return stage == Stage.OVER

var _break_left := 0.0
var _wave_time := 0.0
var _wave_began := 0.0
var _killed_since_group := false
var _queue: Array[Arrival] = []
var _coming: Array[Arrival] = []
## Posts with an enemy on the way or standing there.
var _taken_posts: Array[Node3D] = []
var _drops: Array[String] = []
var _choices: Array[Item] = []
var _faction := ""
var _decoration: Node3D
## Smashed cover, and the rubble in its place.
var _broken: Dictionary[Node3D, Node3D] = {}

@onready var player: Player = $Player
@onready var bullets: Bullets = $Bullets
@onready var upgrades: UpgradeScreen = $UpgradeScreen
@onready var _walls: Walls = $Walls


static func set_up(first_wave := 1, character := "standard", items: Array[String] = [],
		playtest := false) -> void:
	start_wave = first_wave
	start_character = character
	start_items = items
	playtesting = playtest


## One random item for each wave skipped, for a fair try at a later wave.
static func random_items(first_wave: int) -> Array[String]:
	var player_so_far := Player.new()
	for i in first_wave - 1:
		var choices := _choices_for(player_so_far, 1, Wave.create(i + 1))
		if not choices.is_empty():
			player_so_far.take(choices[0])
	var found: Array[String] = []
	for item in player_so_far.items:
		found.append(item.id)
	player_so_far.free()
	return found


## After a boss the new kinds of shot come first, and other items make up the number.
static func _choices_for(who: Player, count: int, after: Wave) -> Array[Item]:
	var choices: Array[Item] = []
	var others: Array[Item] = []
	for id in Items.ALL:
		var item := Item.create(id)
		if item.offered and ItemChanges.is_on(id) and who.is_worth_offering(item):
			(choices if item.projectile == after.has_boss() else others).append(item)
	choices.shuffle()
	if after.has_boss():
		others.shuffle()
		choices.append_array(others)
	if choices.size() < count:
		var fillers := Items.ALL.keys().filter(ItemChanges.is_on).map(Item.create).filter(
				func(item: Item) -> bool: return item.filler)
		fillers.shuffle()
		choices.append_array(fillers)
	# Something from the list goes first, unless the player can't take any of it.
	for item in choices:
		if item.id in after.include:
			choices.erase(item)
			choices.push_front(item)
			break
	choices = choices.slice(0, count)
	choices.shuffle()
	return choices


func _ready() -> void:
	Input.set_custom_mouse_cursor(CROSSHAIR, Input.CURSOR_ARROW, CROSSHAIR.get_size() / 2.0)
	player.use_character(Character.create(start_character))
	for id in start_items:
		player.take(Item.create(id))
	player.died.connect(_on_player_died)
	upgrades.chosen.connect(_on_upgrade_chosen)
	if start_wave == 0:
		stage = Stage.PRACTICE
	else:
		for number in start_wave - 1: # whose turn it is may have been set by an earlier wave
			_decorate(Wave.create(number + 1).faction, false)
		_announce(start_wave)
	WarmUp.run(self, _scenes_to_warm_up())
	if starts_paused:
		starts_paused = false
		for i in WarmUp.FRAMES + 1:
			await get_tree().process_frame
		$PauseScreen.open()


## The abilities to choose between, which are the items that give one.
static func abilities(even_if_off := false) -> Array[Item]:
	var found: Array[Item] = []
	for id in Items.ALL:
		var item := Item.create(id)
		if not item.ability.is_empty() and (even_if_off or ItemChanges.is_on(id)):
			found.append(item)
	return found


func _exit_tree() -> void:
	Input.set_custom_mouse_cursor(null) # menus use the normal pointer


func _physics_process(delta: float) -> void:
	if stage != Stage.OVER:
		run_time += delta
	_keep_inside(player)
	for enemy in enemies():
		_keep_inside(enemy)
	match stage:
		Stage.BREAK:
			_break_left -= delta
			if _break_left <= 0.0:
				_begin_wave()
		Stage.CHOOSE:
			_break_left -= delta
			if _break_left <= 0.0 and not _choices.is_empty() and not upgrades.visible:
				_open_choices()
		Stage.FIGHT:
			_wave_time += delta
			_hurry()
			_send_arrivals()
			if _queue.is_empty() and _coming.is_empty() and enemies().is_empty():
				_on_wave_cleared()


func _process(_delta: float) -> void:
	if not Input.is_action_just_pressed("restart"):
		return
	# Start is both pause and restart. It only restarts once the game is over.
	if ended or (playtesting and not Input.is_action_just_pressed("pause")):
		get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("leave") and (ended or playtesting):
		get_viewport().set_input_as_handled()
		leave()


func leave() -> void:
	get_tree().change_scene_to_file(PLAYTEST if playtesting else TITLE)


## Wizard mode: a new body with the same character and items, where the old one fell.
func revive_player() -> void:
	var fallen := player
	player = load(fallen.scene_file_path).instantiate()
	player.position = fallen.position
	player.rotation = fallen.rotation
	fallen.name = "Fallen"
	fallen.queue_free()
	player.name = "Player"
	add_child(player)
	player.use_character(Character.create(start_character))
	for item in fallen.items:
		player.take(item)
	player.heal_fully()
	player.protect(2.0)
	player.died.connect(_on_player_died)


## Wizard mode. Restarting keeps the new character too.
func change_character(id: String) -> void:
	start_character = id
	if player.is_alive():
		player.change_character(Character.create(id))


## Wizard mode: drops everything and starts another wave.
func go_to_wave(number: int) -> void:
	_clear_arena()
	if number == 0:
		wave_number = 0
		stage = Stage.PRACTICE
		_restore_cover()
		$HUD/Message.hide()
	else:
		_announce(number)


func _clear_arena() -> void:
	_queue.clear()
	_coming.clear()
	_taken_posts.clear()
	_choices.clear()
	bullets.live.clear()
	for child in get_children():
		if child is Enemy or child is Pickup or child is Bomb or child is Lob:
			child.process_mode = Node.PROCESS_MODE_DISABLED # or it acts once more this frame
			child.queue_free()


## Living enemies.
func enemies() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if is_ancestor_of(enemy) and enemy.is_alive():
			found.append(enemy)
	return found


func has_room() -> bool:
	return enemies().size() + _coming.size() < (wave.most if wave != null else 25)


func add_enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.position = at
	enemy.killed.connect(_on_enemy_killed.bind(enemy))
	add_child(enemy)
	return enemy


## Sends for more enemies during a wave, such as a boss's helpers. They arrive with the usual
## warning. `from` is the same as in content/waves.gd. Any that there is no room for wait.
func call_in(scene: PackedScene, count := 1, from := "edge") -> void:
	if stage != Stage.FIGHT:
		return
	for i in count:
		var arrival := Arrival.new()
		arrival.scene = scene
		arrival.time = _wave_time
		arrival.from = from
		_queue.push_front(arrival)


func add_pickup(item_id: String, at: Vector3) -> Pickup:
	var pickup := Pickup.create(Item.create(item_id))
	pickup.position = Vector3(at.x, 0.0, at.z)
	add_child(pickup)
	return pickup


func show_message(text: String) -> void:
	$HUD/Message.text = text
	$HUD/Message.show()


## Everything that can appear, so it can be drawn once before play starts.
func _scenes_to_warm_up() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = [
			load(player.scene_file_path), load(Pickup.SCENE), load(Bomb.SCENE), load(Bomb.BLAST), load(RUBBLE),
			load(AbilityEffect.SCENE)]
	for number in range(maxi(start_wave, 1), Waves.ALL.size() + 1):
		for group in Wave.create(number).groups:
			_add_with_brought(group.scene(), scenes)
	return scenes


## Adds an enemy, and whatever it lets loose itself, from its `brings` setting.
func _add_with_brought(scene: PackedScene, to: Array[PackedScene]) -> void:
	if scene in to:
		return
	to.append(scene)
	var thing := scene.instantiate()
	var brings: Array[PackedScene] = []
	if thing is Enemy:
		brings = thing.brings
	thing.free()
	for other in brings:
		_add_with_brought(other, to)


func _announce(number: int) -> void:
	wave_number = number
	wave = Wave.create(number)
	_restore_cover()
	_decorate(wave.faction)
	stage = Stage.BREAK
	_break_left = BREAK
	show_message("Wave %d\n%s" % [wave_number, wave.title])


## Swaps in a faction's floor, walls, lights and cover. The outer walls still do the collisions.
func _decorate(faction: String, now := true) -> void:
	if not faction.is_empty() and faction != _faction:
		_faction = faction
		if _decoration != null:
			_decoration.queue_free()
			remove_child(_decoration)
			_decoration = null
	if not now or _decoration != null or not ResourceLoader.exists(DECORATION % _faction):
		_use_plain_look(_decoration == null)
		return
	_decoration = load(DECORATION % _faction).instantiate()
	add_child(_decoration)
	_use_plain_look(false)
	_free_player()


## The pieces of cover still standing. In a faction's arena these are the bodies named Cover.
func cover() -> Array[Node3D]:
	var pieces: Array[Node3D] = []
	for child in (_decoration if _decoration != null else $Cover).get_children():
		if child is StaticBody3D and child.name.begins_with("Cover") and child.visible:
			pieces.append(child)
	return pieces


## Smashes a piece of cover. It is back at the start of the next wave.
func break_cover(piece: Node3D) -> void:
	Sounds.play("bomb_blast", 0.8)
	piece.hide()
	piece.process_mode = Node.PROCESS_MODE_DISABLED # which also takes it out of the way
	var rubble: Node3D = load(RUBBLE).instantiate()
	rubble.position = Vector3(piece.global_position.x, 0.0, piece.global_position.z)
	rubble.rotation.y = randf() * TAU
	add_child(rubble)
	_broken[piece] = rubble


func _restore_cover() -> void:
	for piece: Variant in _broken:
		if is_instance_valid(piece):
			piece.show()
			piece.process_mode = Node.PROCESS_MODE_INHERIT
		_broken[piece].queue_free()
	if _broken.is_empty():
		return
	_broken.clear()
	_free_player()


## Moves the player to the middle, which is always clear, if cover has appeared on top of them.
func _free_player() -> void:
	await get_tree().physics_frame
	if is_inside_tree() and not _is_clear(player.global_position, 0.0):
		player.global_position = Vector3.ZERO


func _use_plain_look(plain: bool) -> void:
	_walls.visible = plain
	$Cover.visible = plain
	$Cover.process_mode = Node.PROCESS_MODE_INHERIT if plain else Node.PROCESS_MODE_DISABLED
	$Sun.visible = plain or _decoration.find_children("*", "DirectionalLight3D", true, false).is_empty()


func _begin_wave() -> void:
	$HUD/Message.hide()
	stage = Stage.FIGHT
	_wave_time = 0.0
	_wave_began = run_time
	_killed_since_group = false
	_drops = wave.drops.filter(ItemChanges.is_on)
	for group in wave.groups:
		for i in group.count:
			var arrival := Arrival.new()
			arrival.scene = group.scene()
			arrival.time = group.after + i * group.every
			arrival.from = group.from
			arrival.starts_group = i == 0
			_queue.append(arrival)
	_queue.sort_custom(func(a: Arrival, b: Arrival) -> bool: return a.time < b.time)


## Being shoved by something big must never push anyone into a wall. The wave could never end with an
## enemy in there.
func _keep_inside(who: Node3D) -> void:
	who.position = inside(who.position)


## The nearest place that is at least this far inside the outer walls.
func inside(at: Vector3, gap := 0.4) -> Vector3:
	var edge := _walls.size / 2.0 - Vector2.ONE * gap
	return Vector3(clampf(at.x, -edge.x, edge.x), at.y, clampf(at.z, -edge.y, edge.y))


## Skips the wait for the next group once most of the enemies here are dead.
func _hurry() -> void:
	if _queue.is_empty() or not _killed_since_group:
		return
	var next := _queue[0]
	if next.starts_group and next.time > _wave_time \
			and enemies().size() + _coming.size() <= wave.hurry:
		_wave_time = next.time


func _send_arrivals() -> void:
	for arrival: Arrival in _queue.duplicate():
		if arrival.time > _wave_time or not has_room():
			break
		# With nowhere to go, such as every post being taken, it waits.
		if _choose_place(arrival):
			_queue.erase(arrival)
			if arrival.starts_group:
				_killed_since_group = false
			_arrive(arrival)


func _choose_place(arrival: Arrival) -> bool:
	if arrival.from == "post":
		var free := $Posts.get_children().filter(func(post: Node3D) -> bool:
			return not post in _taken_posts and _is_clear(post.global_position))
		if free.is_empty():
			return false
		arrival.post = free.pick_random()
		arrival.at = arrival.post.global_position
		_taken_posts.append(arrival.post)
		return true
	if arrival.from == "boss":
		for spot: Vector3 in BOSS_SPOTS:
			if spot.distance_to(player.global_position) > arrival.at.distance_to(player.global_position):
				arrival.at = spot
		return true
	var edge := _walls.size / 2.0 - Vector2.ONE
	for attempt in 20:
		var point := Vector3(randf_range(-edge.x, edge.x), 0.0, randf_range(-edge.y, edge.y))
		if arrival.from == "edge":
			if randf() < 0.5:
				point.x = edge.x * signf(point.x)
			else:
				point.z = edge.y * signf(point.z)
		if _is_clear(point):
			arrival.at = point
			return true
	return false


## Away from the player, and not inside cover or on top of another enemy.
func _is_clear(point: Vector3, clearance := CLEARANCE) -> bool:
	if point.distance_to(player.global_position) < clearance:
		return false
	for other in _coming:
		if point.distance_to(other.at) < 1.3:
			return false
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = point + Vector3.UP
	query.collision_mask = 5 # walls and enemies
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## Warns, then adds the enemy. Tries somewhere else if the player is standing there.
func _arrive(arrival: Arrival) -> void:
	_coming.append(arrival)
	await _add_warning(arrival.at).tree_exited
	if not is_inside_tree() or stage != Stage.FIGHT:
		return
	_coming.erase(arrival)
	if arrival.at.distance_to(player.global_position) < 1.5:
		_taken_posts.erase(arrival.post)
		arrival.starts_group = false
		_queue.push_front(arrival)
		return
	var enemy := add_enemy(arrival.scene, arrival.at)
	if arrival.post != null:
		enemy.killed.connect(func() -> void: _taken_posts.erase(arrival.post))


func _add_warning(at: Vector3) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(WARNING_COLOR, 0.15)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.75
	ring.outer_radius = 0.9
	ring.rings = 24
	ring.ring_segments = 4
	ring.material = material
	var marker := MeshInstance3D.new()
	marker.mesh = ring
	marker.position = at + Vector3.UP * 0.05
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	var tween := marker.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(material, "albedo_color:a", 0.8, WARNING)
	tween.parallel().tween_property(marker, "scale", Vector3(0.6, 1.0, 0.6), WARNING)
	tween.tween_callback(marker.queue_free)
	return marker


func _on_enemy_killed(enemy: Enemy) -> void:
	kills += 1
	_killed_since_group = true
	if enemy.boss:
		_on_boss_killed()
		return
	if _drops.is_empty():
		return
	# Evens the drops out over the wave, and is certain by the last enemy.
	var left := enemies().size() + _coming.size() + _queue.size() + 1
	if randf() < _drops.size() / float(left):
		add_pickup(_drops.pop_front(), enemy.global_position)


## Everything else goes with it, and the player gets their health back.
func _on_boss_killed() -> void:
	_queue.clear()
	_coming.clear()
	for enemy in enemies():
		enemy.take_damage(enemy.health)
	if player.is_alive():
		player.heal_fully()


func _on_wave_cleared() -> void:
	print("Wave %d took %d s (aim: %d) with %s" % [wave_number, roundi(run_time - _wave_began), wave.seconds,
			", ".join(player.items.map(func(item: Item) -> String: return item.id))])
	bullets.live.clear()
	for bomb: Bomb in get_tree().get_nodes_in_group("bombs"):
		bomb.fizzle()
	for lob in get_tree().get_nodes_in_group("lobs"):
		lob.queue_free()
	if wave_number == Waves.ALL.size():
		_finish("You won\n\n%d kills in %s" % [kills, clock()])
		return
	stage = Stage.CHOOSE
	# The first wave unlocks an ability. Someone who started later gets the choice after their first.
	if player.ability == null:
		_choices = abilities()
	if _choices.is_empty() and not _offer_upgrades():
		return
	_break_left = CLEARED_PAUSE
	show_message("Wave %d cleared" % wave_number)


## Goes straight to the next wave, and returns false, when there is nothing to choose.
func _offer_upgrades() -> bool:
	_choices = _choices_for(player, wave.offers, wave)
	if _choices.is_empty():
		_announce(wave_number + 1)
	return not _choices.is_empty()


func _open_choices() -> void:
	$HUD/Message.hide()
	var heading := "Choose an upgrade"
	if not _choices[0].ability.is_empty():
		heading = ABILITY_HEADING
	elif _choices.all(func(item: Item) -> bool: return item.projectile):
		heading = "Choose a new kind of shot"
	upgrades.open(heading, _choices, player)


## Matches everything to the item editor: what the player holds, what is lying on the floor, and
## what is still to drop.
func update_items() -> void:
	player.update_items()
	_drops = _drops.filter(ItemChanges.is_on)
	for child in get_children():
		if child is Pickup:
			if ItemChanges.is_on(child.item.id):
				child.item = Item.create(child.item.id)
			else:
				child.queue_free()


## Does the same for a choice that is waiting, and opens it again if it was open. If something in
## it has gone there is a new choice, or the next wave if nothing is left.
func update_choices(open_again: bool) -> void:
	if _choices.is_empty():
		return
	if _choices.all(func(item: Item) -> bool: return ItemChanges.is_on(item.id) and player.can_take(item)):
		for i in _choices.size():
			_choices[i] = Item.create(_choices[i].id)
	else:
		if not _choices[0].ability.is_empty():
			_choices = abilities()
		else:
			_choices.clear()
		if _choices.is_empty() and not _offer_upgrades():
			return
	if open_again:
		_open_choices()


func _on_upgrade_chosen(item: Item) -> void:
	player.take(item)
	_choices.clear()
	if item.ability.is_empty():
		_announce(wave_number + 1)
	else:
		_offer_upgrades()


func _on_player_died() -> void:
	if stage == Stage.OVER:
		return
	if not DebugOptions.wizard_mode:
		lose()
		return
	await get_tree().create_timer(DEATH_PAUSE, false).timeout
	if is_inside_tree() and not player.is_alive() and not $PauseScreen.visible:
		$PauseScreen.open()


func lose() -> void:
	if stage == Stage.PRACTICE:
		_finish("You died")
	else:
		_finish("You died on wave %d of %d\n\n%d kills in %s" % [
				wave_number, Waves.ALL.size(), kills, clock()])


func _finish(message: String) -> void:
	stage = Stage.OVER
	show_message("%s\n\nR or Start: play again\nTab or View: leave" % message)


## How long the run has taken.
func clock() -> String:
	return "%d:%02d" % [floori(run_time / 60.0), int(run_time) % 60]
