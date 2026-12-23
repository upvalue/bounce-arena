extends CanvasLayer
## Freezes the game and shows a menu. In wizard mode this can also change the character, items
## and wave, and it opens on dying so you can carry on.
## Keeps running while everything else is stopped.

var _wave_chosen := 0
var _covers_upgrades := false
## Whether the item editor has changed anything since this opened.
var _items_edited := false
var _editor := ItemEditor.new()

@onready var _arena: Arena = get_parent()
@onready var _menu: VBoxContainer = $Menu
@onready var _upgrades: VBoxContainer = $Upgrades


func _ready() -> void:
	add_child(_editor)
	_editor.closed.connect(_close_editor)
	_editor.edited.connect(func() -> void:
		_items_edited = true
		_arena.update_items())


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
	_items_edited = false
	_arena.upgrades.hide()
	show()
	_wave_chosen = _arena.wave_number
	_fill_menu()
	_list_upgrades()
	if not _arena.player.changed.is_connected(_list_upgrades):
		_arena.player.changed.connect(_list_upgrades)


## Shows it again after screenshot mode has covered it.
func resume() -> void:
	show()
	_menu.get_node("screenshot").grab_focus()


func _open_editor() -> void:
	for part: Control in [$Heading, _menu, _upgrades]:
		part.hide()
	_editor.open(_arena.player)


func _close_editor() -> void:
	for part: Control in [$Heading, _menu, _upgrades]:
		part.show()
	_menu.get_node("item_editor").grab_focus()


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
	elif _items_edited:
		_arena.update_choices(_covers_upgrades)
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
	_add_volume()
	_add_music()
	_add_switch("mute", "Mute", Sounds.muted, Sounds.set_muted)
	if DebugOptions.wizard_allowed:
		_add_switch("wizard_mode", "Wizard mode", DebugOptions.wizard_mode, func(on: bool) -> void:
			DebugOptions.set_wizard_mode(on)
			_wave_chosen = _arena.wave_number
			_fill_menu()
			_menu.get_node("wizard_mode").grab_focus())
	_add_button("Screenshot mode", _arena.get_node("ScreenshotMode").open).name = "screenshot"
	_add_button("Leave (Tab or View)", _arena.leave)


func _add_wizard_entries() -> void:
	var characters := Characters.ALL.keys()
	_add(ChoiceButton.create(func(by: int) -> String:
		var index := wrapi(characters.find(Arena.start_character) + by, 0, characters.size())
		if by != 0:
			_arena.change_character(characters[index])
		return "Character: %s" % Characters.ALL[characters[index]].title))
	_add(ChoiceButton.create(func(by: int) -> String:
		_wave_chosen = wrapi(_wave_chosen + by, 0, Waves.ALL.size() + 1)
		return "Wave: %s" % Waves.name_of(_wave_chosen)))
	_add_button("Items: add, remove and change", _open_editor).name = "item_editor"
	_add_button("Remove all items", _arena.player.remove_items)
	_add_button("Heal fully", _arena.player.heal_fully)
	# A static variable can only be reached by name through its script.
	var values: Script = DebugOptions
	for option in DebugOptions.LABELS:
		_add_switch(option, DebugOptions.LABELS[option], values.get(option),
				func(on: bool) -> void: values.set(option, on))


## In steps of a tenth. Plays a shot at the new volume, to judge it by.
func _add_volume() -> void:
	_add(ChoiceButton.create(func(by: int) -> String:
		if by != 0:
			var tenths := roundi(Sounds.volume * 10.0) + by
			Sounds.set_volume(wrapi(tenths, 1, 11) / 10.0)
			Sounds.play("player_shot")
		return "Volume: %d%%" % roundi(Sounds.volume * 100.0))).name = "volume"


## The music's own volume, on top of the one for everything.
func _add_music() -> void:
	_add(ChoiceButton.create(func(by: int) -> String:
		if by != 0:
			Music.set_volume(wrapi(roundi(Music.volume * 10.0) + by, 0, 11) / 10.0)
		return "Music: %s" % ("off" if Music.volume == 0.0 else "%d%%" % roundi(Music.volume * 100.0))
		)).name = "music"


## The upgrades you have and what each does, down the left side.
func _list_upgrades() -> void:
	if not visible:
		return
	for child in _upgrades.get_children():
		_upgrades.remove_child(child)
		child.queue_free()
	for item in _arena.player.different_items():
		var count := _arena.player.count_of(item.id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(Icon.create(item.id, 36))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", -2)
		words.add_child(_note(item.title + (" x%d" % count if count > 1 else ""), 20, Color("ffcc80")))
		words.add_child(_note(item.text, 16, Color(0.78, 0.81, 0.84)))
		row.add_child(words)
		_upgrades.add_child(row)


func _note(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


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
