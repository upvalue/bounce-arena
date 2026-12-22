extends Node
## Goes straight into the arena when any of these are given:
##   desktop: godot --path . -- --wave=3 --character=heavy --items=rubber,splitter
##   web:     index.html?wave=3&character=heavy&items=rubber,splitter
## Wave 0 has no enemies. --items=random gives one random item for each wave skipped.


func _ready() -> void:
	var wave := LaunchOptions.read("wave")
	var character := LaunchOptions.read("character")
	var items := LaunchOptions.read("items")
	if not (wave + character + items).is_empty():
		set_up(wave, character, items)
		get_tree().change_scene_to_file.call_deferred(Arena.SCENE)


## Uses the usual start for anything missing or unknown, with a warning.
func set_up(wave: String, character: String, items: String) -> void:
	var number := 1
	if wave.is_valid_int() and int(wave) >= 0 and int(wave) <= Waves.ALL.size():
		number = int(wave)
	elif not wave.is_empty():
		push_warning("No wave '%s'. They go from 0 to %d" % [wave, Waves.ALL.size()])
	if not Characters.ALL.has(character):
		if not character.is_empty():
			push_warning("No character '%s'. There are: %s" % [character, ", ".join(Characters.ALL.keys())])
		character = Characters.ALL.keys()[0]
	var chosen: Array[String] = []
	if items == "random":
		chosen = Arena.random_items(number)
	else:
		for id in items.split(",", false):
			if Items.ALL.has(id):
				chosen.append(id)
			else:
				push_warning("No item '%s'. There are: %s" % [id, ", ".join(Items.ALL.keys())])
	Arena.set_up(number, character, chosen, true)
