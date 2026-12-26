extends "res://art/goblins/make_level.gd"
## Turns assets/factions/goblins/source/arena_plan.json into assets/factions/goblins/arena/arena.tscn, the goblin look of
## the wave arena: floor, walls, lights, and cover with its own collision. The game keeps the outer walls' collision.
## Running this again overwrites the scene.
##   godot --headless --path . --script res://art/goblins/make_arena.gd


func _init() -> void:
	plan_file = FACTIONS + "goblins/source/arena_plan.json"
	level_file = FACTIONS + "goblins/arena/arena.tscn"
	level_name = "GoblinArena"
	solid_tiles = false
	super()


## Takes the place of the arena's own sun, which is too bright for a warren.
func _extras() -> void:
	var glow := DirectionalLight3D.new()
	glow.rotation = Vector3(-1.05, 0.6, 0)
	glow.light_color = Color(1.0, 0.93, 0.8)
	glow.light_energy = 0.38
	glow.shadow_enabled = true
	_add(glow, "Glow", Vector3.ZERO)
