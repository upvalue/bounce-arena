extends Node
## Goes straight into the arena when any of these are given:
##   desktop: godot --path . -- --wave=3 --character=heavy --items=rubber,splitter --ability=warp
##   web:     index.html?wave=3&character=heavy&items=rubber,splitter&ability=warp
## --paused (or &paused) opens on the pause screen, and is enough on its own.
## --wizard (or &wizard) turns on wizard mode. Without it, players never see that there is one.
## Wave 0 has no enemies. --items=random gives one random item for each wave skipped.


func _ready() -> void:
	var wave := LaunchOptions.read("wave")
	var character := LaunchOptions.read("character")
	var items := LaunchOptions.read("items")
	var ability := LaunchOptions.read("ability")
	if LaunchOptions.has("wizard"):
		DebugOptions.allow_wizard_mode()
	Arena.starts_paused = LaunchOptions.has("paused")
	if Arena.starts_paused or not (wave + character + items + ability).is_empty():
		set_up(wave, character, items, ability)
		get_tree().change_scene_to_file.call_deferred(Arena.SCENE)


## Uses the usual start for anything missing or unknown, with a warning.
func set_up(wave: String, character: String, items: String, ability := "") -> void:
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
	if not ability.is_empty():
		var ids := Arena.abilities(true).map(func(item: Item) -> String: return item.id)
		if ability in ids:
			chosen.append(ability)
		else:
			push_warning("No ability '%s'. There are: %s" % [ability, ", ".join(ids)])
	Arena.set_up(number, character, chosen, true)
