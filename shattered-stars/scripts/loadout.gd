class_name Loadout
extends Resource
## One set of gun numbers to try in the arena. A stand-in until equipment is designed.
## Files in loadouts/ are picked up automatically, in name order.

const FOLDER := "res://loadouts"

@export var title := "Loadout"
@export var description := ""
## Seconds between shots.
@export var fire_interval := 0.22
@export var bullet_speed := 14.0
@export var bullet_damage := 1
@export var bullets_per_shot := 1
## Several bullets fan out evenly across this angle. A single one strays at random within it.
@export var spread_degrees := 0.0
@export var bounces := 3


static func find() -> Array[Loadout]:
	var files := Array(ResourceLoader.list_directory(FOLDER))
	files.sort()
	var found: Array[Loadout] = []
	for file: String in files:
		if file.ends_with(".tres"):
			found.append(load(FOLDER.path_join(file)))
	return found
