class_name ItemChanges
## What has been changed with the item editor: items taken out of the game, and different numbers.
## They sit on top of content/items.gd and are kept in a file of their own, so they last between
## games and work in every copy of the game on this computer:
##   Linux: ~/.local/share/godot/app_userdata/Shattered Stars/item_changes.cfg
## To make them permanent, copy them into content/items.gd and delete the file. Each section is an
## item, with `off=true` if it is out of the game, and lines like `add/bounces=3`.

const SAVED := "user://item_changes.cfg"

## Anything that changes the gun can be given these as well, even if content/items.gd leaves them
## out, with the number that does nothing.
const GUN_EXTRAS: Dictionary[String, Variant] = {"add/damage": 0, "times/size": 1.0}

## Where to keep them. Nowhere in tests, which run without a display and must not touch the
## player's own.
static var _file_name := "" if DisplayServer.get_name() == "headless" else SAVED
static var _changes := _load()


## Whether an item is in the game. Ones that are not are never offered or dropped.
static func is_on(id: String) -> bool:
	return not _changes.get_value(id, "off", false)


static func set_on(id: String, on: bool) -> void:
	_change(id, "off", null if on else true)


## The entry in content/items.gd with any changes made to it.
static func entry(id: String) -> Dictionary:
	var settings: Dictionary = Items.ALL[id].duplicate(true)
	for path in numbers(id):
		if _changes.has_section_key(id, path):
			_put(settings, path, number(id, path))
	return settings


## Every number an item has, such as "most" or "add/bounces".
static func numbers(id: String) -> Array[String]:
	var found: Array[String] = []
	for key: String in Items.ALL[id]:
		var value: Variant = Items.ALL[id][key]
		if value is Dictionary:
			for setting: String in value:
				found.append("%s/%s" % [key, setting])
		elif value is int or value is float:
			found.append(key)
	if Items.ALL[id].has("add") or Items.ALL[id].has("times"):
		for path in GUN_EXTRAS:
			var setting := path.get_slice("/", 1)
			if not found.has("add/" + setting) and not found.has("times/" + setting):
				found.append(path)
	return found


## The number in use now.
static func number(id: String, path: String) -> Variant:
	var usual: Variant = original(id, path)
	var changed: Variant = _changes.get_value(id, path, usual)
	return roundi(changed) if usual is int else float(changed)


## The number in content/items.gd.
static func original(id: String, path: String) -> Variant:
	var value: Variant = Items.ALL[id]
	for key in path.split("/"):
		if not value.has(key):
			return GUN_EXTRAS[path]
		value = value[key]
	return value


static func set_number(id: String, path: String, to: float) -> void:
	_change(id, path, null if is_equal_approx(to, original(id, path)) else to)


static func has_new_numbers(id: String) -> bool:
	return numbers(id).any(func(path: String) -> bool: return _changes.has_section_key(id, path))


static func reset_numbers(id: String) -> void:
	for path in numbers(id):
		_change(id, path, null)


## Reads them from a file, and saves to it from now on. An empty name starts afresh and saves nothing.
static func use_file(path: String) -> void:
	_file_name = path
	_changes = _load()


static func _put(settings: Dictionary, path: String, value: Variant) -> void:
	var keys := path.split("/")
	if keys.size() > 1:
		if not settings.has(keys[0]):
			settings[keys[0]] = {}
		settings[keys[0]][keys[1]] = value
	else:
		settings[path] = value


## Null goes back to what content/items.gd says.
static func _change(id: String, key: String, value: Variant) -> void:
	if value == null and not _changes.has_section_key(id, key):
		return
	_changes.set_value(id, key, value) # null removes it
	if not _file_name.is_empty():
		_changes.save(_file_name)


static func _load() -> ConfigFile:
	var file := ConfigFile.new()
	if not _file_name.is_empty():
		file.load(_file_name) # there is no file until something is changed
	return file
