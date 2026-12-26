class_name Wave
## One wave of enemies. They are listed in content/waves.gd, which explains the settings.

const ENEMIES := "res://scenes/enemies/%s.tscn"


class Group:
	var type := ""
	var count := 1
	var after := 0.0
	var every := 0.0
	var from := "anywhere"

	func scene() -> PackedScene:
		return load(ENEMIES % type)


var title := ""
var offers := 3
var include: Array[String] = []
var faction := ""
var drops: Array[String] = []
var seconds := 0
var hurry := 2
var most := 25
var hides := true
var groups: Array[Group] = []


func has_boss() -> bool:
	return groups.any(func(group: Group) -> bool: return group.from == "boss")


## Waves count from 1.
static func create(number: int) -> Wave:
	var settings := Waves.ALL[number - 1].duplicate()
	var wave := Wave.new()
	for group_settings: Dictionary in settings.enemies:
		var group := Group.new()
		Content.fill(group, group_settings)
		wave.groups.append(group)
	settings.erase("enemies")
	Content.fill(wave, settings)
	return wave
