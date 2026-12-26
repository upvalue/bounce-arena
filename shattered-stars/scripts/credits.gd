extends CenterContainer
## Who made the music. Its licence, CC BY 4.0, asks for the songs, author, source and licence to
## be named and for changes to be mentioned, so keep all of them. The title screen has a short
## version.

const SOURCE := "https://ericskiff.com/music/"
const LICENCE := "https://creativecommons.org/licenses/by/4.0/"


func _ready() -> void:
	_add_text("Music by Eric Skiff", 36, Color("ffcc80"))
	_add_text("From the album Resistor Anthems", 24)
	_add_text("\n".join(Music.ALL.map(func(song: Dictionary) -> String: return song.title)), 22)
	_add_text("Used under the Creative Commons Attribution 4.0 licence (CC BY 4.0).\nConverted from MP3 to OGG and played more quietly.", 18)
	_add_button("ericskiff.com/music", OS.shell_open.bind(SOURCE))
	_add_button("creativecommons.org/licenses/by/4.0", OS.shell_open.bind(LICENCE))
	_add_button("Back to title", _go_back).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func _go_back() -> void:
	get_tree().change_scene_to_file(Arena.TITLE)


func _add_text(text: String, font_size: int, color := Color(0.78, 0.81, 0.84)) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	$List.add_child(label)


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(560, 52)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(action)
	$List.add_child(button)
	return button
