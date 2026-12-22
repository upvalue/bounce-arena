class_name ScreenshotMode
extends Node
## Freezes the game with no menu on screen, for taking a screenshot. The same button again hides
## the display along the top as well, and brings it back. Pause or cancel goes back.
## It has to stay last in the arena, so it gets the pause button before the pause screen does.

var active := false
## The menu that was open, which comes back afterwards.
var _menu: CanvasLayer
var _mouse_mode := Input.MOUSE_MODE_VISIBLE

@onready var _arena: Arena = get_parent()
@onready var _hud: CanvasLayer = $"../HUD"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("screenshot"):
		get_viewport().set_input_as_handled()
		if active:
			_hud.visible = not _hud.visible
		else:
			open()
	elif active and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	active = true
	_menu = null
	for menu: CanvasLayer in [$"../PauseScreen", _arena.upgrades]:
		if menu.visible:
			_menu = menu
			menu.hide()
	get_tree().paused = true
	_arena.player.get_node("Visual").show() # it may have been caught mid-blink
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func close() -> void:
	active = false
	_hud.show()
	Input.mouse_mode = _mouse_mode
	if _menu != null:
		_menu.resume()
		return
	# A frame later, or Start would also count as "play again" once a run is over.
	await get_tree().create_timer(0.02).timeout
	if not active:
		get_tree().paused = false
