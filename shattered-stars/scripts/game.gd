extends Node
## The full game: plays the rooms in order. Health carries over; dying starts a new run.

const ROOM_PAUSE := 1.5

@export var rooms: Array[PackedScene] = []

var room: Room
var room_index := -1
var _run_over := false


func _ready() -> void:
	_next_room()


func _process(_delta: float) -> void:
	if _run_over and Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()


func _next_room() -> void:
	var health := -1
	if room != null:
		health = room.player.health
		remove_child(room)
		room.queue_free()
	room_index += 1
	room = rooms[room_index].instantiate()
	add_child(room)
	if health > 0:
		room.player.set_health(health)
	room.cleared.connect(_on_room_cleared)
	room.failed.connect(_on_room_failed)


func _on_room_cleared() -> void:
	if room_index + 1 >= rooms.size():
		_end_run("You made it\n\nR or Start: new run")
		return
	room.show_message("Room cleared")
	await get_tree().create_timer(ROOM_PAUSE, false).timeout
	if is_inside_tree() and room.player.is_alive():
		_next_room()
	elif is_inside_tree():
		_on_room_failed()


func _on_room_failed() -> void:
	_end_run("You died in room %d of %d\n\nR or Start: new run" % [room_index + 1, rooms.size()])


func _end_run(message: String) -> void:
	_run_over = true
	room.ended = true
	room.show_message(message)
