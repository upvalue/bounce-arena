extends Control
## A quick look at generated levels, with a slider for every number in LevelRules.
##   godot --path . res://levelgen/viewer.tscn
## To save a picture and close: add `-- --picture=/some/file.png`. Other options: --rules=goblins,
## --seed=5, --count=1, --shots, --screen

const COUNTS: Array[int] = [1, 4, 10]
const PANEL_WIDTH := 330
const HELP := "Left / Right: other seeds   G: one or many\nB: test shots   V: screen size\nWith many shown, click one to open it."

var _files: Dictionary[String, LevelRules] = {}
var _file := ""
var _rules: LevelRules
var _seed := 1
var _count := 10
var _show_route := true
var _show_shots := false
var _show_screen := false
## The next map to redo. One is made each frame, so dragging a slider stays smooth.
var _next_map := 0
var _time_spent := 0

var _maps := GridContainer.new()
var _settings := VBoxContainer.new()
var _file_list := OptionButton.new()
var _seed_box := SpinBox.new()
var _count_list := OptionButton.new()
var _about := Label.new()
var _status := Label.new()
var _toggles: Dictionary[String, CheckBox] = {}


func _ready() -> void:
	get_window().title = "Level generator"
	_files = LevelRules.find()
	_file = _files.keys()[0]
	var picture := ""
	for argument in OS.get_cmdline_user_args():
		var value := argument.get_slice("=", 1)
		match argument.get_slice("=", 0):
			"--picture": picture = value
			"--rules": _file = value if _files.has(value) else _file
			"--seed": _seed = value.to_int()
			"--count": _count = value.to_int()
			"--shots": _show_shots = true
			"--screen": _show_screen = true
	_build_window()
	_open_rules(_file)
	if picture != "":
		await _save_picture(picture)
		get_tree().quit()


func _build_window() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color("1b2025")
	backdrop.set_anchors_preset(PRESET_FULL_RECT)
	add_child(backdrop)
	var columns := HBoxContainer.new()
	columns.set_anchors_preset(PRESET_FULL_RECT)
	add_child(columns)

	var edge := MarginContainer.new()
	edge.custom_minimum_size.x = PANEL_WIDTH
	for side: String in ["left", "right", "top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 10)
	columns.add_child(edge)
	var panel := VBoxContainer.new()
	edge.add_child(panel)
	_maps.size_flags_horizontal = SIZE_EXPAND_FILL
	_maps.size_flags_vertical = SIZE_EXPAND_FILL
	columns.add_child(_maps)

	for file in _files:
		_file_list.add_item(_files[file].title)
	_file_list.select(_files.keys().find(_file))
	_file_list.item_selected.connect(func(i: int) -> void: _open_rules(_files.keys()[i]))
	panel.add_child(_row("Level type", _file_list))

	_seed_box.min_value = 0
	_seed_box.max_value = 999999
	_seed_box.value = _seed
	_seed_box.value_changed.connect(func(value: float) -> void:
		_seed = int(value)
		_seed_box.get_line_edit().release_focus()
		_refresh())
	panel.add_child(_row("Seed", _seed_box))

	for count in COUNTS:
		_count_list.add_item("%d at a time" % count if count > 1 else "One level")
	_count_list.select(COUNTS.find(_count))
	_count_list.item_selected.connect(func(i: int) -> void:
		_count = COUNTS[i]
		_refresh())
	panel.add_child(_row("Show", _count_list))

	_add_toggle(panel, "Way to the exit", _show_route, func(on: bool) -> void: _show_route = on)
	_add_toggle(panel, "Test shots from the mouse", _show_shots, func(on: bool) -> void: _show_shots = on)
	_add_toggle(panel, "What one screen shows", _show_screen, func(on: bool) -> void: _show_screen = on)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_settings)
	panel.add_child(scroll)

	var buttons := HBoxContainer.new()
	buttons.add_child(_button("Save settings", _save_rules))
	buttons.add_child(_button("Undo changes", func() -> void: _open_rules(_file)))
	buttons.add_child(_button("Picture", func() -> void:
		var file := "user://levels_%s_%d.png" % [_file, _seed]
		await _save_picture(file)
		_status.text = "Saved " + ProjectSettings.globalize_path(file)))
	panel.add_child(buttons)
	for label: Label in [_about, _status]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 13)
		panel.add_child(label)
	_status.text = HELP


func _row(text: String, control: Control) -> Control:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 13)
	row.add_child(label)
	row.add_child(control)
	control.focus_mode = FOCUS_NONE # so the arrow keys always change the seed
	return row


func _button(text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = FOCUS_NONE
	button.add_theme_font_size_override("font_size", 13)
	button.pressed.connect(pressed)
	return button


func _add_toggle(panel: Control, text: String, on: bool, changed: Callable) -> void:
	var box := CheckBox.new()
	box.text = text
	box.button_pressed = on
	box.focus_mode = FOCUS_NONE
	box.add_theme_font_size_override("font_size", 13)
	box.toggled.connect(func(value: bool) -> void:
		changed.call(value)
		_refresh())
	panel.add_child(box)
	_toggles[text] = box


## Starts again from a saved settings file. Changes are made to a copy until they are saved.
func _open_rules(file: String) -> void:
	_file = file
	_rules = _files[file].duplicate()
	for child in _settings.get_children():
		child.queue_free()
	for property in _rules.get_property_list():
		if property.usage & PROPERTY_USAGE_GROUP and property.name != "Resource":
			var heading := Label.new()
			heading.text = property.name
			heading.add_theme_color_override("font_color", Color("e0b169"))
			_settings.add_child(heading)
		elif property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.hint == PROPERTY_HINT_RANGE:
			_add_slider(property)
	_refresh()


func _add_slider(property: Dictionary) -> void:
	var limits: PackedStringArray = property.hint_string.split(",")
	var slider := HSlider.new()
	slider.min_value = limits[0].to_float()
	slider.max_value = limits[1].to_float()
	slider.step = limits[2].to_float()
	slider.value = _rules.get(property.name)
	slider.custom_minimum_size.x = 130
	slider.scrollable = false # so the wheel moves the list, not the slider under the mouse
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	var number := Label.new()
	number.custom_minimum_size.x = 36
	number.text = str(_rules.get(property.name))
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.add_theme_font_size_override("font_size", 13)
	slider.value_changed.connect(func(value: float) -> void:
		_rules.set(property.name, int(value) if property.type == TYPE_INT else value)
		number.text = str(_rules.get(property.name))
		_refresh())
	var row := _row(String(property.name).capitalize(), slider)
	row.add_child(number)
	_settings.add_child(row)


func _save_rules() -> void:
	var path := LevelRules.FOLDER.path_join(_file + ".tres")
	var result := ResourceSaver.save(_rules, path)
	if result == OK:
		_files[_file] = _rules.duplicate()
	_status.text = "Saved to " + path if result == OK else "Couldn't save: " + error_string(result)


## Before the controls get them, as they use the arrow keys to move between each other.
func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or _seed_box.get_line_edit().has_focus():
		return
	match event.keycode:
		KEY_RIGHT: _seed_box.value += _count
		KEY_LEFT: _seed_box.value -= _count
		KEY_G: _set_count(10 if _count == 1 else 1)
		KEY_B: _flip("Test shots from the mouse")
		KEY_V: _flip("What one screen shows")
		_: return
	get_viewport().set_input_as_handled()


func _flip(toggle: String) -> void:
	_toggles[toggle].button_pressed = not _toggles[toggle].button_pressed


func _set_count(count: int) -> void:
	_count = count
	_count_list.select(COUNTS.find(count))
	_refresh()


func _refresh() -> void:
	_next_map = 0
	_time_spent = 0
	_maps.columns = 1 if _count <= 4 else 2 # levels are much wider than they are tall
	while _maps.get_child_count() > _count:
		var extra := _maps.get_child(-1)
		_maps.remove_child(extra)
		extra.queue_free()
	while _maps.get_child_count() < _count:
		var added := LevelMapView.new()
		added.size_flags_horizontal = SIZE_EXPAND_FILL
		added.size_flags_vertical = SIZE_EXPAND_FILL
		added.picked.connect(_open_one.bind(added))
		_maps.add_child(added)


func _process(_delta: float) -> void:
	if _next_map >= _count:
		return
	var began := Time.get_ticks_msec()
	var level := LevelGenerator.generate(_rules, _seed + _next_map)
	_time_spent += Time.get_ticks_msec() - began
	_show_level(level, _maps.get_child(_next_map))
	_next_map += 1
	if _count > 1 and _next_map == _count:
		_about.text = "%d levels, %d ms each to make" % [_count, _time_spent / _count]


func _show_level(level: LevelLayout, map: LevelMapView) -> void:
	map.show_route = _show_route
	map.show_shots = _show_shots
	map.show_screen = _show_screen
	map.level = level
	var facts := "%d rooms, %d from start to exit" % [level.rooms.size(), level.route.size()]
	map.caption = "Seed %d: %s" % [level.seed_used, facts]
	var problems := level.problems()
	if not problems.is_empty():
		map.caption = "Seed %d is broken: %s" % [level.seed_used, problems[0]]
	if _count == 1:
		_about.text = "%s\n%d x %d m. Longest hallway %d m (a doorway alone is 4 m). Longest straight line of open floor %d m." % [
				facts, level.size.x * 2, level.size.y * 2, level.longest_hallway(), level.longest_clear_line()]
	var biggest := level.rooms[0]
	for room in level.rooms:
		if room.cells.size() > biggest.cells.size():
			biggest = room
	map.aim_from(Vector2(biggest.area.get_center()) + Vector2(0.3, 0.6)) # until the mouse moves


func _open_one(map: LevelMapView) -> void:
	if _count == 1:
		return
	_seed_box.set_value_no_signal(map.level.seed_used)
	_seed = map.level.seed_used
	_set_count(1)


## Saves the maps without the settings, at the same size whatever the window is.
func _save_picture(file: String) -> void:
	while _next_map < _count:
		await get_tree().process_frame
	var home := _maps.get_parent()
	var paper := SubViewport.new()
	paper.size_2d_override = Vector2i(1200, 600 if _count == 1 else 270 * ceili(float(_count) / _maps.columns))
	paper.size = paper.size_2d_override * 2
	paper.size_2d_override_stretch = true
	paper.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(paper)
	_maps.reparent(paper, false)
	_maps.position = Vector2.ZERO
	_maps.size = paper.size_2d_override
	for frame in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	paper.get_texture().get_image().save_png(file)
	_maps.reparent(home, false)
	paper.queue_free()
