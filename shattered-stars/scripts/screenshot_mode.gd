class_name ScreenshotMode
extends CanvasLayer
## Opened from the pause screen: the game stays frozen with nothing drawn over it, for taking a
## screenshot. A line saying how to go back shows first, then fades out of the way.
## It has to stay last in the arena, so it gets the pause button before the pause screen does.

## How long the line stays, and then how long it takes to fade.
const HINT := 1.5
const FADE := 0.5

var _mouse_mode := Input.MOUSE_MODE_VISIBLE
var _fading: Tween

@onready var _arena: Arena = get_parent()
@onready var _hud: CanvasLayer = $"../HUD"
@onready var _pause_screen: CanvasLayer = $"../PauseScreen"
@onready var _hint: Label = $Hint


func _unhandled_input(event: InputEvent) -> void:
	# Only these, because other keys may be what takes the screenshot.
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")
			or event.is_action_pressed("ui_accept")
			or (event is InputEventMouseButton and event.pressed)):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	_pause_screen.hide()
	_hud.hide()
	show()
	_arena.player.get_node("Visual").show() # it may have been caught mid-blink
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_hint.modulate.a = 1.0
	_fading = create_tween()
	_fading.tween_property(_hint, "modulate:a", 0.0, FADE).set_delay(HINT)


func close() -> void:
	_fading.kill()
	hide()
	_hud.show()
	Input.mouse_mode = _mouse_mode
	_pause_screen.resume()
