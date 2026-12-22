extends CanvasLayer
## Freezes the room and shows that it is paused, with the debug options.
## Keeps running while everything else is stopped.

@onready var _room: Room = get_parent()
@onready var _options: VBoxContainer = $Options


func _ready() -> void:
	# A static variable can only be reached by name through its script.
	var values: Script = DebugOptions
	for option in DebugOptions.LABELS:
		var button := CheckButton.new()
		button.name = option
		button.text = DebugOptions.LABELS[option]
		button.add_theme_font_size_override("font_size", 26)
		button.button_pressed = values.get(option)
		button.toggled.connect(func(on: bool) -> void: values.set(option, on))
		_options.add_child(button)


func _input(event: InputEvent) -> void:
	# Tab would otherwise move between the options.
	if visible and event.is_action_pressed("test_menu"):
		get_viewport().set_input_as_handled()
		Launcher.open_room_list()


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
	if value:
		_options.get_child(1).grab_focus() # the first option, after the heading
