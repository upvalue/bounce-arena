class_name RoomList
## Finds every room scene. New scenes in these folders are picked up automatically.

const FOLDERS: Array[String] = ["res://scenes/test_rooms", "res://scenes/rooms"]


## Maps short names, such as "bounce_room", to scene paths.
static func find() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for folder in FOLDERS:
		for file in ResourceLoader.list_directory(folder):
			if file.ends_with(".tscn"):
				found[file.get_basename()] = folder.path_join(file)
	return found
