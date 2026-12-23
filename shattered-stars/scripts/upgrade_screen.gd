class_name UpgradeScreen
extends CanvasLayer
## The choice of items after a wave. The game is frozen while it is open.
## Works with the mouse, arrow keys and Enter, the number keys, or a gamepad.

signal chosen(item: Item)

## Presses are ignored for this long, so shooting as it opens doesn't choose anything.
const GUARD := 0.4

var _items: Array[Item] = []
var _opened_at := 0
var _focused := 0

@onready var _cards: HBoxContainer = $Cards


func open(heading: String, items: Array[Item], player: Player) -> void:
	_items = items
	_focused = 0
	$Heading.text = heading
	for card in _cards.get_children():
		_cards.remove_child(card)
		card.queue_free()
	for i in items.size():
		_add_card(i, player)
	resume()


## Shows it again after the pause screen has covered it.
func resume() -> void:
	get_tree().paused = true
	_opened_at = Time.get_ticks_msec()
	show()
	_cards.get_child(_focused).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < _items.size():
			get_viewport().set_input_as_handled()
			_choose(number)


func _choose(index: int) -> void:
	if not visible or Time.get_ticks_msec() - _opened_at < GUARD * 1000.0:
		return
	hide()
	get_tree().paused = false
	chosen.emit(_items[index])


func _add_card(index: int, player: Player) -> void:
	var item := _items[index]
	var card := Button.new()
	card.custom_minimum_size = Vector2(330, 390)
	card.pressed.connect(_choose.bind(index))
	card.mouse_entered.connect(card.grab_focus) # so only one card is ever lit up
	card.focus_entered.connect(func() -> void: _focused = index)
	var lines := VBoxContainer.new()
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 10)
	lines.add_child(Icon.create(item.id, 84))
	lines.add_child(_label(item.title, 30, Color("ffcc80")))
	lines.add_child(_label(player.describe(item), 22, Color.WHITE))
	# What it does to the gun you have now.
	var changes := player.gun.changes_to(player.gun_with(item))
	var owned := player.count_of(item.id)
	if item.most > 0:
		changes.append("Limit %d" % item.most + (", you have %d" % owned if owned > 0 else ""))
	elif owned > 0:
		changes.append("You have %d" % owned)
	lines.add_child(_label("\n".join(changes), 18, Color(0.62, 0.67, 0.7)))
	card.add_child(lines)
	_cards.add_child(card)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
