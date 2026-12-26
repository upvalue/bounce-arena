class_name ItemEditor
extends Control
## Wizard mode, from the pause screen: every item in the game, to add or remove, take out of the
## game, or change the numbers of. scripts/item_changes.gd keeps what is changed.
## Choosing an item on the left moves to its settings on the right. Back returns to the list.

signal closed
## Something about an item is different now, so what the player holds needs to match.
signal edited

const COLUMNS := 2
const FADED := Color(1, 1, 1, 0.4)
const TITLE_COLOR := Color("ffcc80")
const NOTE_COLOR := Color(0.78, 0.81, 0.84)
## Names for numbers that scripts/gun.gd has no name for, or names differently.
const NAMES: Dictionary[String, String] = {
	"add/fire_interval": "Seconds between shots",
	"times/fire_interval": "Time between shots",
	"size": "Bullet size",
	"cutting": "Cuts a second",
	"spread_degrees": "Width of the fan",
	"bounce_boost": "Speed gained at each bounce",
	"most": "Most you can have",
	"lasts": "Seconds on the floor",
	"heal": "Health given back",
	"max_health": "Extra health",
	"cooldown": "Seconds to recharge",
	"seconds": "Seconds it lasts",
	"distance": "Distance in metres",
	"radius": "Reach in metres",
}

var _player: Player
var _id := ""
var _list := GridContainer.new()
var _details := VBoxContainer.new()


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	scroll.offset_left = 40.0
	scroll.offset_right = 640.0
	scroll.offset_top = 104.0
	scroll.offset_bottom = -30.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	_list.columns = COLUMNS
	_list.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_details.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	_details.anchor_left = 0.0
	_details.offset_left = 690.0
	_details.offset_right = -40.0
	_details.offset_top = 104.0
	_details.add_theme_constant_override("separation", 6)
	add_child(_details)


## These go to the newest node first, so the pause screen underneath doesn't see them.
func _input(event: InputEvent) -> void:
	# Tab would leave the game, which is too easy to do by mistake here.
	if is_visible_in_tree() and event.is_action_pressed("leave"):
		get_viewport().set_input_as_handled()
		close()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _details.is_ancestor_of(get_viewport().gui_get_focus_owner()):
			_list.get_node(_id).grab_focus()
		else:
			close()


func open(player: Player) -> void:
	_player = player
	show()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for id in Items.ALL:
		var button := Button.new()
		button.name = id
		button.icon = load(Icon.FILE % id) if ResourceLoader.exists(Icon.FILE % id) else null
		button.expand_icon = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		button.custom_minimum_size.y = 46.0
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.add_theme_constant_override("icon_max_width", 30)
		button.add_theme_constant_override("h_separation", 10)
		button.add_theme_font_size_override("font_size", 20)
		button.focus_entered.connect(_show_details.bind(id))
		button.pressed.connect(func() -> void: _first_setting().grab_focus())
		_list.add_child(button)
	_update_list()
	_list.get_node(_id if _list.has_node(_id) else String(Items.ALL.keys()[0])).grab_focus()


func close() -> void:
	hide()
	closed.emit()


## How many you have, and whether each is in the game.
func _update_list() -> void:
	for id in Items.ALL:
		var button: Button = _list.get_node(id)
		var count := _player.count_of(id)
		button.text = Items.ALL[id].title + (" x%d" % count if count > 0 else "") \
				+ (" *" if ItemChanges.has_new_numbers(id) else "") \
				+ ("" if ItemChanges.is_on(id) else " (off)")
		button.modulate = Color.WHITE if ItemChanges.is_on(id) else FADED


func _show_details(id: String) -> void:
	_id = id
	for child in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	var item := Item.create(id)
	_details.add_child(_note(item.title, 28, TITLE_COLOR))
	_details.add_child(_note(item.text, 18, NOTE_COLOR))
	var in_game := CheckButton.new()
	in_game.name = "InGame"
	in_game.text = "In the game"
	in_game.button_pressed = ItemChanges.is_on(id)
	in_game.toggled.connect(_set_in_game)
	in_game.add_theme_font_size_override("font_size", 22)
	_details.add_child(in_game)
	if not item.only_heals(): # those are used up at once, so nobody has one
		_add_row("Have", func(by: int) -> String:
			if by > 0:
				_player.take(Item.create(id))
			elif by < 0:
				_player.remove_item(id)
			return "You have %d" % _player.count_of(id))
	for path in ItemChanges.numbers(id):
		_add_row(path.replace("/", "_"), _step_number.bind(id, path))
	_add_button("Reset", "Put the numbers back", func() -> void:
		ItemChanges.reset_numbers(id)
		edited.emit()
		_update_list()
		_show_details(id)
		_details.get_node("Reset").grab_focus())
	_add_button("Back", "Back to the menu", close)


## Taking an item out of the game takes it away from the player as well.
func _set_in_game(on: bool) -> void:
	ItemChanges.set_on(_id, on)
	while not on and _player.count_of(_id) > 0:
		_player.remove_item(_id)
	edited.emit()
	_update_list()
	if _details.has_node("Have"):
		_details.get_node("Have").step(0)


func _step_number(by: int, id: String, path: String) -> String:
	var usual: Variant = ItemChanges.original(id, path)
	var now: Variant = ItemChanges.number(id, path)
	var step := step_for(path, usual)
	if by != 0:
		# Nothing can be multiplied by nothing, or recharge in no time.
		var least := step if path.begins_with("times/") or path == "settings/cooldown" else 0.0
		ItemChanges.set_number(id, path, maxf(snappedf(now + by * step, step / 100.0), least))
		now = ItemChanges.number(id, path)
		edited.emit()
	var text := "%s: %s" % [name_of(path), _in_words(path, now)]
	if not is_equal_approx(now, usual):
		text += "  (was %s)" % _in_words(path, usual)
	return text


static func name_of(path: String) -> String:
	var setting := path.get_slice("/", path.get_slice_count("/") - 1)
	return NAMES.get(path, NAMES.get(setting, Gun.LABELS.get(setting, setting.capitalize())))


func _in_words(path: String, value: float) -> String:
	if value == 0.0 and path in ["most", "lasts"]:
		return "no limit"
	var number := String.num(value, 3).trim_suffix(".0")
	if path.begins_with("times/"):
		return "x" + number
	return "+" + number if path.begins_with("add/") else number


## About a tenth of the usual number, in round figures.
static func step_for(path: String, usual: Variant) -> float:
	if usual is int:
		return 1.0
	if path.begins_with("times/"):
		return 0.05
	if usual == 0.0:
		return 0.1
	var tenth := absf(usual) / 10.0 * 1.001 # the extra makes up for rounding
	var power := pow(10.0, floorf(log(tenth) / log(10.0)))
	return power * (5.0 if tenth >= power * 5.0 else 2.0 if tenth >= power * 2.0 else 1.0)


func _first_setting() -> Control:
	return _details.get_node("InGame")


func _add_button(id: String, text: String, action: Callable) -> void:
	var button := Button.new()
	button.name = id
	button.text = text
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	_details.add_child(button)


func _add_row(row_name: String, change: Callable) -> void:
	var row := StepRow.create(func(by: int) -> String:
		var text: String = change.call(by)
		if by != 0:
			_update_list()
		return text)
	row.name = row_name
	_details.add_child(row)


func _note(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## A number with a button at each end for the mouse. Left and right change it too.
class StepRow extends Button:
	var change: Callable

	static func create(change_by: Callable) -> StepRow:
		var row := StepRow.new()
		row.change = change_by
		row.custom_minimum_size.y = 40.0
		row.add_theme_font_size_override("font_size", 20)
		row._add_end("-", -1, PRESET_LEFT_WIDE)
		row._add_end("+", 1, PRESET_RIGHT_WIDE)
		row.step(0)
		return row

	func step(by: int) -> void:
		text = change.call(by)

	func _add_end(sign: String, by: int, side: LayoutPreset) -> void:
		var button := Button.new()
		button.name = "Less" if by < 0 else "More"
		button.text = sign
		button.focus_mode = FOCUS_NONE
		button.custom_minimum_size.x = 48.0
		button.add_theme_font_size_override("font_size", 22)
		button.pressed.connect(func() -> void:
			grab_focus()
			step(by))
		add_child(button)
		button.set_anchors_and_offsets_preset(side, PRESET_MODE_MINSIZE)

	func _gui_input(event: InputEvent) -> void:
		for action: String in ["ui_left", "ui_right"]:
			if event.is_action_pressed(action, true):
				accept_event()
				step(-1 if action == "ui_left" else 1)
