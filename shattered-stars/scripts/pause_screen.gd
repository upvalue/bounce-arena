extends CanvasLayer
## Freezes the room and shows that it is paused. Keeps running while everything else is stopped.

@onready var _room: Room = get_parent()


func _unhandled_input(event: InputEvent) -> void:
	# Once the run is over, Start means restart instead.
	if event.is_action_pressed("pause") and not _room.ended:
		get_viewport().set_input_as_handled()
		_set_paused(not get_tree().paused)


func _exit_tree() -> void:
	# Leaving for the room list must not leave the next scene frozen.
	get_tree().paused = false


func _set_paused(value: bool) -> void:
	get_tree().paused = value
	visible = value
