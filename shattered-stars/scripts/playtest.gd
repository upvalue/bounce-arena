extends CenterContainer
## Picks a wave and character to start in the arena with. Left and right change an entry.

const NO_ITEMS := "None"
const RANDOM_ITEMS := "One random item for each wave skipped"

static var _wave := 1
static var _character := 0
static var _random_items := false


func _ready() -> void:
	var characters := Characters.ALL.keys()
	_add_choice(func(step: int) -> String:
		_wave = wrapi(_wave + step, 0, Waves.ALL.size() + 1)
		return "Wave: practice, no enemies" if _wave == 0 \
				else "Wave: %d, %s" % [_wave, Waves.ALL[_wave - 1].title])
	_add_choice(func(step: int) -> String:
		_character = wrapi(_character + step, 0, characters.size())
		return "Character: %s" % Characters.ALL[characters[_character]].title)
	_add_choice(func(step: int) -> String:
		_random_items = _random_items != (step != 0)
		return "Items: %s" % (RANDOM_ITEMS if _random_items else NO_ITEMS))
	_add_button("Start").pressed.connect(func() -> void:
		var items: Array[String] = []
		if _random_items:
			items = Arena.random_items(_wave)
		Arena.set_up(_wave, characters[_character], items, true)
		get_tree().change_scene_to_file(Arena.SCENE))
	_add_button("Back to title").pressed.connect(_go_back)
	$List.get_child(0).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func _go_back() -> void:
	get_tree().change_scene_to_file(Arena.TITLE)


## `change` moves the choice along by a number of steps and returns what to show.
func _add_choice(change: Callable) -> void:
	var button := _add_button(change.call(0))
	button.pressed.connect(func() -> void: button.text = change.call(1))
	button.gui_input.connect(func(event: InputEvent) -> void:
		for action: String in ["ui_left", "ui_right"]:
			if event.is_action_pressed(action, true):
				button.accept_event()
				button.text = change.call(-1 if action == "ui_left" else 1))


func _add_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(700, 60)
	button.add_theme_font_size_override("font_size", 28)
	$List.add_child(button)
	return button
