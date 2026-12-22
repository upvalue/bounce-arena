class_name Room
extends Node3D
## One playable room. Works by itself, or as part of a full game (see game.gd).
## To make a new one, see "Test rooms" in the README.

signal cleared
signal failed

const CROSSHAIR := preload("res://assets/ui/crosshair.svg")

@export var title := "Room"
@export_group("Endless spawning")
## Seconds between new enemies. 0 means only the enemies placed in the scene.
@export var spawn_every := 0.0
@export var spawn_scenes: Array[PackedScene] = []
@export var max_enemies := 25

var kills := 0
var finished := false
## True once there is nothing left to play, so Start restarts rather than pauses.
var ended := false
var _spawn_left := 0.0

@onready var player: Player = $Player
@onready var bullets: Bullets = $Bullets
@onready var _walls: Walls = $Walls


func _ready() -> void:
	Input.set_custom_mouse_cursor(CROSSHAIR, Input.CURSOR_ARROW, CROSSHAIR.get_size() / 2.0)
	player.health_changed.connect(func(_health: int) -> void: _update_stats())
	player.died.connect(_on_player_died)
	for enemy in enemies():
		enemy.killed.connect(_on_enemy_killed)
	_spawn_left = spawn_every
	_update_stats()
	WarmUp.run(self, _scenes_to_warm_up())


func _exit_tree() -> void:
	Input.set_custom_mouse_cursor(null) # menus use the normal pointer


func _physics_process(delta: float) -> void:
	if spawn_every <= 0.0 or finished:
		return
	_spawn_left -= delta
	if _spawn_left <= 0.0:
		_spawn_left = spawn_every
		_spawn()


func _process(_delta: float) -> void:
	if not is_standalone() or not Input.is_action_just_pressed("restart"):
		return
	# Start is both pause and restart. It only restarts once the room is over.
	if ended or not Input.is_action_just_pressed("pause"):
		get_tree().reload_current_scene()


## True when this room was launched directly rather than by the full game.
func is_standalone() -> bool:
	return get_tree().current_scene == self


## Living enemies in this room.
func enemies() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if is_ancestor_of(enemy) and enemy.is_alive():
			found.append(enemy)
	return found


func add_enemy(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.position = at
	enemy.killed.connect(_on_enemy_killed)
	add_child(enemy)
	_update_stats()
	return enemy


func show_message(text: String) -> void:
	$HUD/Message.text = text
	$HUD/Message.show()


## Everything that can appear in this room, so it can be drawn once before play starts.
func _scenes_to_warm_up() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = [load(player.scene_file_path)]
	scenes.append_array(spawn_scenes)
	for enemy in enemies():
		scenes.append(load(enemy.scene_file_path))
	return scenes


## Called every `spawn_every` seconds.
func _spawn() -> void:
	if enemies().size() < max_enemies and not spawn_scenes.is_empty():
		add_enemy(spawn_scenes.pick_random(), _pick_spawn_point())


## A random point just inside the walls, away from the player where possible.
func _pick_spawn_point() -> Vector3:
	var edge := _walls.size / 2.0 - Vector2.ONE
	var point := Vector3.ZERO
	for attempt in 10:
		point = Vector3(randf_range(-edge.x, edge.x), 0.0, randf_range(-edge.y, edge.y))
		if randf() < 0.5:
			point.x = edge.x * signf(point.x)
		else:
			point.z = edge.y * signf(point.z)
		if point.distance_to(player.global_position) >= 8.0:
			break
	return point


func _on_enemy_killed() -> void:
	kills += 1
	_update_stats()
	if spawn_every <= 0.0 and enemies().is_empty() and not finished:
		finished = true
		if is_standalone():
			ended = true
			show_message("Room cleared\n\nR or Start: play again\nTab or View: room list")
		cleared.emit()


func _on_player_died() -> void:
	if finished:
		return
	finished = true
	if is_standalone():
		ended = true
		show_message("You died\n\nR or Start: try again\nTab or View: room list")
	failed.emit()


func _update_stats() -> void:
	$HUD/Stats.text = "%s\nHealth: %d\nKills: %d" % [title, player.health, kills]
