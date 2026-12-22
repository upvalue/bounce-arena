class_name LevelRules
extends Resource
## Settings for one kind of generated level. Files in levelgen/rules/ are picked up automatically.
## Sizes are in squares of 2 m, the size of the wall and floor pieces.
## Every number here gets a slider in the viewer, using the range given to it.

const FOLDER := "res://levelgen/rules"

@export var title := "Level"

@export_group("Level")
## The most space a level can take up. It runs from the left end to the right.
@export_range(30, 120, 1) var width := 60
@export_range(14, 60, 1) var height := 24
## How much the main path goes up and down on its way across. 0 is nearly straight.
@export_range(0, 1, 0.05) var wander := 0.45

@export_group("Rooms")
## The main path comes first, and the rest are side rooms around it.
@export_range(3, 40, 1) var rooms := 12
## Shortest and longest side a room can have.
@export_range(3, 10, 1) var smallest := 4
@export_range(6, 20, 1) var largest := 13
## 0 is mostly small rooms, 1 is mostly large ones.
@export_range(0, 1, 0.05) var big_rooms := 0.45

@export_group("Connections")
## Share of connections that are a hallway. The rest are doorways straight into the next room.
@export_range(0, 1, 0.05) var hallways := 0.15
@export_range(3, 12, 1) var longest_hallway := 4
## Share of doorways that are 3 or 4 squares wide instead of 2.
@export_range(0, 1, 0.05) var wide_doorways := 0.25
## Extra connections that make circuits, as a share of the number of rooms.
@export_range(0, 1, 0.05) var circuits := 0.3

@export_group("Room outlines")
## How often each outline is picked, relative to the others.
@export_range(0, 5, 0.25) var plain := 1.5
@export_range(0, 5, 0.25) var cut_corners := 2.0
@export_range(0, 5, 0.25) var octagon := 1.0
@export_range(0, 5, 0.25) var l_shape := 1.5
@export_range(0, 5, 0.25) var t_shape := 1.0
@export_range(0, 5, 0.25) var cross_shape := 1.0
@export_range(0, 5, 0.25) var z_shape := 1.0

@export_group("Inside rooms")
## How often each arrangement is picked, relative to the others.
@export_range(0, 5, 0.25) var open := 0.5
@export_range(0, 5, 0.25) var pillars := 1.0
@export_range(0, 5, 0.25) var dividers := 1.5
@export_range(0, 5, 0.25) var baffles := 1.5
@export_range(0, 5, 0.25) var bays := 1.5
@export_range(0, 5, 0.25) var inner_room := 1.0
@export_range(0, 5, 0.25) var corner_screens := 1.0
@export_range(0, 5, 0.25) var pinwheel := 1.0
## Loose cover, such as crates and machines, as a share of the floor.
@export_range(0, 0.2, 0.01) var cover := 0.05
## How often loose cover is mirrored across the room rather than scattered.
@export_range(0, 1, 0.05) var tidiness := 0.7


## Every settings file, by file name.
static func find() -> Dictionary[String, LevelRules]:
	var files := Array(ResourceLoader.list_directory(FOLDER))
	files.sort()
	var found: Dictionary[String, LevelRules] = {}
	for file: String in files:
		if file.ends_with(".tres"):
			found[file.get_basename()] = load(FOLDER.path_join(file))
	return found
