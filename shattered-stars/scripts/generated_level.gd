class_name GeneratedLevel
extends Room
## Plays a level from levelgen/. Reach the exit at the right end to finish.
## Enemies wait until you enter their room, or one of them is hit.
##   godot --path . -- --room=generated --seed=5 --rules=goblins

const HEAL := 4
## Squares of floor for each enemy.
const FLOOR_PER_ENEMY := 26.0
const EXIT_COLOR := Color(1.0, 0.36, 0.28)
const HEALTH_COLOR := Color(0.72, 0.55, 1.0)

# Kept when the level restarts.
static var _seed := 1
static var _rules := "ship"
static var _read_options := false

@export var turret_scene: PackedScene

var layout: LevelLayout
var _paths: LevelPaths
var _dice := RandomNumberGenerator.new()
## Enemies by the room they wait in.
var _waiting: Dictionary[int, Array] = {}
var _room_at: Dictionary[Vector2i, int] = {}
var _pickups: Array[Node3D] = []
var _exit_at := Vector3.ZERO

@onready var _level_walls: LevelWalls = $Walls


## Runs before the walls and camera set themselves up, so the layout is there for them.
func _enter_tree() -> void:
	var all_rules := LevelRules.find()
	if not _read_options:
		_read_options = true
		_seed = maxi(0, LaunchOptions.read("seed", str(_seed)).to_int())
		_rules = LaunchOptions.read("rules", _rules)
		if not all_rules.has(_rules):
			push_warning("No level type called '%s'. Types: %s" % [_rules, ", ".join(all_rules.keys())])
			_rules = all_rules.keys()[0]
	layout = LevelGenerator.generate(all_rules[_rules], _seed)
	title = "%s, seed %d" % [all_rules[_rules].title, _seed]
	var walls: LevelWalls = $Walls
	walls.layout = layout
	walls.size = Vector2(layout.size - Vector2i(2, 2)) * LevelLayout.METRES
	$Player.position = walls.place(layout.start)


func _ready() -> void:
	_paths = LevelPaths.new(_level_walls)
	_dice.seed = hash([_seed, "enemies"])
	for i in layout.rooms.size():
		for cell in layout.rooms[i].cells:
			_room_at[cell] = i
		_fill_room(i)
	for item in layout.items:
		_pickups.append(_add_marker(_level_walls.place(item), HEALTH_COLOR, 0.5))
	_exit_at = _level_walls.place(layout.exit)
	_add_marker(_exit_at, EXIT_COLOR, 0.95)
	super()


func _physics_process(_delta: float) -> void:
	if finished:
		return
	var here: int = _room_at.get(_level_walls.square_at(player.global_position), -1)
	if _waiting.has(here):
		_wake_room(here)
	for pickup in _pickups.duplicate():
		if player.health < player.max_health and _is_player_at(pickup.position):
			player.set_health(player.health + HEAL)
			_pickups.erase(pickup)
			pickup.queue_free()
	if _is_player_at(_exit_at):
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("next_level"):
		_go_to(_seed + 1, _rules)
	elif event.is_action_pressed("previous_level"):
		_go_to(maxi(0, _seed - 1), _rules)
	elif event.is_action_pressed("level_type"):
		var names := LevelRules.find().keys()
		_go_to(_seed, names[(names.find(_rules) + 1) % names.size()])


func _go_to(level_seed: int, rules: String) -> void:
	if not is_standalone():
		return
	_seed = level_seed
	_rules = rules
	get_tree().reload_current_scene()


func _finish() -> void:
	finished = true
	player.set_physics_process(false)
	bullets.live.clear()
	for enemy in enemies():
		enemy.set_physics_process(false)
	if is_standalone():
		ended = true
		_seed += 1 # so that restarting moves on
		show_message("You reached the exit\n\nR or Start: next level\nTab or View: room list")
	cleared.emit()


func _is_player_at(point: Vector3) -> bool:
	return player.is_alive() and player.global_position.distance_to(point) < 1.1


## Killing everything doesn't end the level. Only the exit does.
func _on_enemy_killed() -> void:
	kills += 1
	_update_stats()


func _update_stats() -> void:
	super()
	$HUD/Stats.text += " of %d\nHead right to the exit" % _enemies_placed()


func _enemies_placed() -> int:
	return kills + enemies().size()


func _scenes_to_warm_up() -> Array[PackedScene]:
	return super() + ([turret_scene] as Array[PackedScene])


# --- Enemies ---------------------------------------------------------------------------------------


func _fill_room(index: int) -> void:
	var room := layout.rooms[index]
	if room.role == LevelLayout.Role.START:
		return
	var open := room.cells.filter(func(cell: Vector2i) -> bool: return _can_wait_at(index, cell))
	var wanted := clampi(roundi(room.cells.size() / FLOOR_PER_ENEMY), 1, 5)
	if room.role == LevelLayout.Role.EXIT:
		wanted += 1
	var used: Array[Vector2i] = []
	for i in wanted:
		var scene: PackedScene = spawn_scenes[_dice.randi() % spawn_scenes.size()]
		if i == 0 and room.cells.size() >= 60 and _dice.randf() < 0.4:
			scene = turret_scene
		for attempt in 12:
			if open.is_empty():
				return
			var cell: Vector2i = open[_dice.randi() % open.size()]
			if used.any(func(other: Vector2i) -> bool: return (other - cell).length_squared() < 5):
				continue
			used.append(cell)
			_add_waiting(scene, cell, index)
			break


## Away from the doorways and with space on every side.
func _can_wait_at(index: int, cell: Vector2i) -> bool:
	for side in LevelLayout.SIDES:
		if not layout.can_step(cell, side):
			return false
	for link in layout.links:
		if index in [link.from, link.to] and link.area.grow(2).has_point(cell):
			return false
	return cell != layout.exit


func _add_waiting(scene: PackedScene, cell: Vector2i, index: int) -> void:
	var enemy: Enemy = scene.instantiate()
	enemy.position = _level_walls.place(cell)
	enemy.asleep = true
	enemy.paths = _paths
	enemy.woken.connect(_wake_room.bind(index))
	add_child(enemy) # Room connects `killed` for every enemy that is already there
	_waiting.get_or_add(index, []).append(enemy)


func _wake_room(index: int) -> void:
	var group: Array = _waiting.get(index, [])
	_waiting.erase(index)
	for enemy: Variant in group:
		if is_instance_valid(enemy):
			enemy.asleep = false


# --- Markers ---------------------------------------------------------------------------------------


## A glowing disc on the floor.
func _add_marker(at: Vector3, colour: Color, radius: float) -> Node3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.08
	disc.material = material
	var marker := MeshInstance3D.new()
	marker.mesh = disc
	marker.position = at
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	return marker
