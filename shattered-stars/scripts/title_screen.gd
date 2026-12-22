extends Control
## The first thing shown when the game starts: the title picture with a menu on its dark left side.

const GAME := "res://scenes/game.tscn"
const PICTURE_SIZE := Vector2(1280, 800)
## Where the menu goes and how big its text is, when the picture is shown at PICTURE_SIZE.
const MENU_AT := Vector2(56, 250)
const FONT_SIZE := 30

@onready var _picture: TextureRect = $Picture
@onready var _menu: VBoxContainer = $Menu


func _ready() -> void:
	var rooms := RoomList.find()
	_add_button("Start game", _open.bind(GAME)).grab_focus()
	_add_button("Arena", _open.bind(rooms["arena"]))
	_add_button("Generated level", _open.bind(rooms["generated"]))
	_add_button("Room list", Launcher.open_room_list)
	if not OS.has_feature("web"):
		_add_button("Quit", get_tree().quit)
	resized.connect(_fit)
	_menu.minimum_size_changed.connect(_menu.reset_size) # shrinks again with the text
	_fit()


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(action)
	button.mouse_entered.connect(button.grab_focus) # so only one entry is ever lit up
	_menu.add_child(button)
	return button


func _open(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


## The picture always fills the height. A wide window gets more black on the left, where the
## picture is black already. A tall one loses the right side, never the name or the menu.
func _fit() -> void:
	var zoom := size.y / PICTURE_SIZE.y
	_picture.size = PICTURE_SIZE * zoom
	_picture.position = Vector2(maxf(size.x - _picture.size.x, 0.0), 0.0)
	theme.default_font_size = roundi(FONT_SIZE * zoom)
	_menu.position = _picture.position + MENU_AT * zoom
