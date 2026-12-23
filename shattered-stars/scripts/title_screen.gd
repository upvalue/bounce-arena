extends Control
## The first thing shown when the game starts: the title picture with a menu on its dark left side.

const PICTURE_SIZE := Vector2(1280, 800)
## Where the menu goes and how big its text is, when the picture is shown at PICTURE_SIZE.
const MENU_AT := Vector2(56, 250)
const FONT_SIZE := 30
## Wizard mode adds entries, so the menu is smaller to leave room for how to play.
const WIZARD_MENU_AT := Vector2(56, 208)
const WIZARD_FONT_SIZE := 22
const HOW_TO_PLAY_AT := Vector2(76, 472)
## The music's credit, which its licence requires. It goes at the bottom, in line with the menu.
const CREDIT := "Music: Resistor Anthems by Eric Skiff (CC BY 4.0)"
const CREDIT_AT := Vector2(56, 742)
const CREDIT_FONT_SIZE := 20
const CREDITS := "res://scenes/credits.tscn"

@onready var _picture: TextureRect = $Picture
@onready var _menu: VBoxContainer = $Menu
@onready var _credit: Button = $Credit
@onready var _how_to_play: HowToPlay = $HowToPlay


func _ready() -> void:
	_add_button("Start game", _start_game).grab_focus()
	if DebugOptions.wizard_allowed:
		_add_button("Playtest", _open.bind(Arena.PLAYTEST))
		var wizard := _add_button(_wizard_label(), Callable())
		wizard.pressed.connect(func() -> void:
			DebugOptions.set_wizard_mode(not DebugOptions.wizard_mode)
			wizard.text = _wizard_label())
	_add_button("Credits", _open.bind(CREDITS))
	if not OS.has_feature("web"):
		_add_button("Quit", get_tree().quit)
	_credit.text = CREDIT
	_credit.pressed.connect(_open.bind(CREDITS))
	resized.connect(_fit)
	_menu.minimum_size_changed.connect(_menu.reset_size) # shrinks again with the text
	_fit()


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if action.is_valid():
		button.pressed.connect(action)
	button.mouse_entered.connect(button.grab_focus) # so only one entry is ever lit up
	_menu.add_child(button)
	return button


func _wizard_label() -> String:
	return "Wizard mode: %s" % ("on" if DebugOptions.wizard_mode else "off")


func _start_game() -> void:
	Arena.set_up()
	_open(Arena.SCENE)


func _open(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


## The picture always fills the height. A wide window gets more black on the left, where the
## picture is black already. A tall one loses the right side, never the name or the menu.
func _fit() -> void:
	var zoom := size.y / PICTURE_SIZE.y
	_picture.size = PICTURE_SIZE * zoom
	_picture.position = Vector2(maxf(size.x - _picture.size.x, 0.0), 0.0)
	theme.default_font_size = roundi((WIZARD_FONT_SIZE if DebugOptions.wizard_allowed else FONT_SIZE) * zoom)
	_menu.position = _picture.position + (WIZARD_MENU_AT if DebugOptions.wizard_allowed else MENU_AT) * zoom
	_how_to_play.fit(zoom)
	_how_to_play.position = _picture.position + HOW_TO_PLAY_AT * zoom
	_credit.add_theme_font_size_override("font_size", roundi(CREDIT_FONT_SIZE * zoom))
	_credit.reset_size()
	_credit.position = _picture.position + CREDIT_AT * zoom
