class_name ChoiceButton
extends Button
## A menu entry that steps through several values with left and right, or by pressing it.

## Moves along by a number of steps, wrapping round, and returns what to show.
var change: Callable
## Pressing does this instead of moving along, when set.
var on_press: Callable


static func create(change_by: Callable, press := Callable()) -> ChoiceButton:
	var button := ChoiceButton.new()
	button.change = change_by
	button.on_press = press
	button.step(0)
	return button


func step(by: int) -> void:
	text = "<  %s  >" % change.call(by)


func _pressed() -> void:
	if on_press.is_valid():
		on_press.call()
		step(0)
	else:
		step(1)


func _gui_input(event: InputEvent) -> void:
	for action: String in ["ui_left", "ui_right"]:
		if event.is_action_pressed(action, true):
			accept_event()
			step(-1 if action == "ui_left" else 1)
