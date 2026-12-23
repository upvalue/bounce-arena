class_name HowToPlay
extends VBoxContainer
## The few lines on the title screen for someone who has never played: what the three colours of
## bullet mean, then the controls. The controls are for whichever was touched last, a gamepad or
## the mouse and keyboard. They must match project.godot; the smoke test checks them.

## Everything here is this big at the title picture's own size.
const FONT_SIZE := 18
const BULLET_ROW := 34.0
const PICTURE_WIDTH := 92.0
const KEY_WIDTH := 112.0
const GAP := 8.0

const BULLETS: Array[Dictionary] = [
	{"text": "Your shots", "color": Bullets.PLAYER_COLOR},
	{"text": "After a bounce: hurts you too", "color": Bullets.ARMED_COLOR},
	{"text": "Enemy shots", "color": Bullets.ENEMY_COLOR},
]
const ACTIONS: Array[String] = ["Move", "Aim", "Shoot", "Ability, after wave 1"]
const KEYS: Array[String] = ["WASD", "Mouse", "Left click", "Right click"]
const GAMEPAD: Array[String] = ["Left stick", "Right stick", "Right trigger", "Left trigger"]
const GOAL := "Clear each wave, pick an upgrade"

const PLAIN := Color(0.78, 0.81, 0.84)
const FAINT := Color(0.62, 0.67, 0.7)

var using_gamepad := false

var _texts: Array[Label] = []
var _keys: Array[Label] = []
var _pictures: BulletPictures
var _rows: Array[Label] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var bullets := HBoxContainer.new()
	_pictures = BulletPictures.new()
	bullets.add_child(_pictures)
	var meanings := VBoxContainer.new()
	meanings.add_theme_constant_override("separation", 0)
	for bullet in BULLETS:
		var label := _text(bullet.text, bullet.color.lerp(Color.WHITE, 0.35))
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		meanings.add_child(label)
		_rows.append(label)
	bullets.add_child(meanings)
	add_child(bullets)
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation", 0)
	for action in ACTIONS:
		var row := HBoxContainer.new()
		var key := _text("", PLAIN)
		_keys.append(key)
		row.add_child(key)
		row.add_child(_text(action, FAINT))
		controls.add_child(row)
	add_child(controls)
	add_child(_text(GOAL, PLAIN))
	using_gamepad = not Input.get_connected_joypads().is_empty() # such as on a Steam Deck
	_show_keys()


func _input(event: InputEvent) -> void:
	var gamepad := using_gamepad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.3):
		gamepad = true
	elif event is InputEventKey or event is InputEventMouseButton \
			or (event is InputEventMouseMotion and not event.relative.is_zero_approx()):
		gamepad = false
	if gamepad != using_gamepad:
		using_gamepad = gamepad
		_show_keys()


## Sizes everything to go with the title picture.
func fit(zoom: float) -> void:
	add_theme_constant_override("separation", roundi(GAP * zoom))
	for label in _texts:
		label.add_theme_font_size_override("font_size", roundi(FONT_SIZE * zoom))
		label.add_theme_constant_override("outline_size", roundi(6 * zoom))
	for label in _rows:
		label.custom_minimum_size.y = BULLET_ROW * zoom
	for label in _keys:
		label.custom_minimum_size.x = KEY_WIDTH * zoom
	_pictures.custom_minimum_size = Vector2(PICTURE_WIDTH, BULLET_ROW * BULLETS.size()) * zoom
	reset_size()


func _show_keys() -> void:
	for i in _keys.size():
		_keys[i].text = GAMEPAD[i] if using_gamepad else KEYS[i]


func _text(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	_texts.append(label)
	return label
