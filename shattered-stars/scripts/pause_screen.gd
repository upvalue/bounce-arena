extends CanvasLayer
## Freezes the game and shows a menu. In wizard mode this can also change the character, items
## and wave, and it opens on dying so you can carry on.
## Keeps running while everything else is stopped.

static var _item := 0

var _wave_chosen := 0
var _covers_upgrades := false

@onready var _arena: Arena = get_parent()
@onready var _menu: VBoxContainer = $Menu


func _input(event: InputEvent) -> void:
	# Tab would otherwise move between the entries.
	if visible and event.is_action_pressed("leave"):
		get_viewport().set_input_as_handled()
		_arena.leave()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
	# Once the run is over, Start means restart instead.
	elif not visible and event.is_action_pressed("pause") and not _arena.ended:
		get_viewport().set_input_as_handled()
		open()


func _exit_tree() -> void:
	# Leaving must not leave the next scene frozen.
	get_tree().paused = false


func open() -> void:
	get_tree().paused = true
	_covers_upgrades = _arena.upgrades.visible
	_arena.upgrades.hide()
	show()
	_wave_chosen = _arena.wave_number
	_fill_menu()


func close() -> void:
	hide()
	get_tree().paused = false
	if not _arena.player.is_alive():
		if DebugOptions.wizard_mode:
			_arena.revive_player()
		else:
			_arena.lose()
			return
	if _wave_chosen != _arena.wave_number:
		_arena.go_to_wave(_wave_chosen)
	elif _covers_upgrades:
		_arena.upgrades.resume()


func _fill_menu() -> void:
	for child in _menu.get_children():
		_menu.remove_child(child)
		child.queue_free()
	var alive := _arena.player.is_alive()
	$Heading.text = "Paused" if alive else "You died"
	_add_button("Resume" if alive else "Keep playing" if DebugOptions.wizard_mode else "End the run",
			close).grab_focus()
	if DebugOptions.wizard_mode:
		_add_wizard_entries()
	_add_switch("wizard_mode", "Wizard mode", DebugOptions.wizard_mode, func(on: bool) -> void:
		DebugOptions.set_wizard_mode(on)
		_wave_chosen = _arena.wave_number
		_fill_menu()
		_menu.get_node("wizard_mode").grab_focus())
	_add_button("Leave (Tab or View)", _arena.leave)


func _add_wizard_entries() -> void:
	var characters := Characters.ALL.keys()
	var items := Items.ALL.keys()
	_add(ChoiceButton.create(func(by: int) -> String:
		var index := wrapi(characters.find(Arena.start_character) + by, 0, characters.size())
		if by != 0:
			_arena.change_character(characters[index])
		return "Character: %s" % Characters.ALL[characters[index]].title))
	_add(ChoiceButton.create(func(by: int) -> String:
		_wave_chosen = wrapi(_wave_chosen + by, 0, Waves.ALL.size() + 1)
		return "Wave: %s" % Waves.name_of(_wave_chosen)))
	_add(ChoiceButton.create(func(by: int) -> String:
		_item = wrapi(_item + by, 0, items.size())
		return "Add %s (have %d)" % [Items.ALL[items[_item]].title, _arena.player.count_of(items[_item])],
		func() -> void: _arena.player.take(Item.create(items[_item]))))
	_add_button("Remove all items", func() -> void:
		_arena.player.remove_items()
		_menu.get_child(3).step(0))
	_add_button("Heal fully", _arena.player.heal_fully)
	# A static variable can only be reached by name through its script.
	var values: Script = DebugOptions
	for option in DebugOptions.LABELS:
		_add_switch(option, DebugOptions.LABELS[option], values.get(option),
				func(on: bool) -> void: values.set(option, on))


func _add_switch(id: String, text: String, on: bool, action: Callable) -> void:
	var button := CheckButton.new()
	button.name = id
	button.text = text
	button.button_pressed = on
	button.toggled.connect(action)
	_add(button)


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return _add(button)


func _add(button: Button) -> Button:
	button.add_theme_font_size_override("font_size", 24)
	_menu.add_child(button)
	return button
