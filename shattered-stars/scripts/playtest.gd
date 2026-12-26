extends CenterContainer
## Picks a wave, character, items and ability to start in the arena with. Left and right change an entry.

const NO_ITEMS := "None"
const NO_ABILITY := "Choose one after the first wave"
const RANDOM_ITEMS := "One random item for each wave skipped"

static var _wave := 1
static var _character := 0
static var _random_items := false
## 0 is none.
static var _ability := 0


func _ready() -> void:
	var characters := Characters.ALL.keys()
	_add(ChoiceButton.create(func(by: int) -> String:
		_wave = wrapi(_wave + by, 0, Waves.ALL.size() + 1)
		return "Wave: %s" % Waves.name_of(_wave))).grab_focus()
	_add(ChoiceButton.create(func(by: int) -> String:
		_character = wrapi(_character + by, 0, characters.size())
		return "Character: %s" % Characters.ALL[characters[_character]].title))
	_add(ChoiceButton.create(func(by: int) -> String:
		_random_items = _random_items != (by != 0)
		return "Items: %s" % (RANDOM_ITEMS if _random_items else NO_ITEMS)))
	var abilities := Arena.abilities()
	_add(ChoiceButton.create(func(by: int) -> String:
		_ability = wrapi(_ability + by, 0, abilities.size() + 1)
		return "Ability: %s" % (NO_ABILITY if _ability == 0 else abilities[_ability - 1].title)))
	var start := _add(Button.new())
	start.text = "Start"
	start.pressed.connect(func() -> void:
		var items: Array[String] = []
		if _random_items:
			items = Arena.random_items(_wave)
		if _ability > 0:
			items.append(abilities[_ability - 1].id)
		Arena.set_up(_wave, characters[_character], items, true)
		get_tree().change_scene_to_file(Arena.SCENE))
	var back := _add(Button.new())
	back.text = "Back to title"
	back.pressed.connect(_go_back)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func _go_back() -> void:
	get_tree().change_scene_to_file(Arena.TITLE)


func _add(button: Button) -> Button:
	button.custom_minimum_size = Vector2(760, 60)
	button.add_theme_font_size_override("font_size", 28)
	$List.add_child(button)
	return button
