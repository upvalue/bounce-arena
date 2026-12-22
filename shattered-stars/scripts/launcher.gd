extends Node
## Opens the room list, and can start the game directly in one room:
##   desktop: godot --path . -- --room=bounce_room
##   web:     index.html?room=bounce_room

const MENU := "res://scenes/room_menu.tscn"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # the room list also opens while paused
	var wanted := LaunchOptions.read("room")
	if wanted.is_empty():
		return
	var rooms := RoomList.find()
	if rooms.has(wanted):
		get_tree().change_scene_to_file.call_deferred(rooms[wanted])
	else:
		push_warning("No room called '%s'. Rooms: %s" % [wanted, ", ".join(rooms.keys())])
		get_tree().change_scene_to_file.call_deferred(MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("test_menu"):
		get_viewport().set_input_as_handled()
		open_room_list()


func open_room_list() -> void:
	get_tree().change_scene_to_file(MENU)
