extends CenterContainer
## Lists the full game and every room, for mouse, keyboard or gamepad.

const GAME := "res://scenes/game.tscn"
const ARENA := "arena"
const TITLE := "res://scenes/title_screen.tscn"


func _ready() -> void:
	_add_button("Full game", GAME).grab_focus()
	var rooms := RoomList.find()
	_add_button("Arena", rooms[ARENA])
	rooms.erase(ARENA)
	for room_name in rooms:
		_add_button(room_name.capitalize(), rooms[room_name])
	_add_button("Back to title", TITLE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(TITLE)


func _add_button(text: String, scene: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(420, 60)
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(func() -> void: get_tree().change_scene_to_file(scene))
	$List.add_child(button)
	return button
