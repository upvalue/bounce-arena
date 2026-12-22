extends "res://art/goblins/scene.gd"
## The goblin arena as the game's fixed camera sees it, with enemies, poison and bullets placed for judging.
##   godot --path . res://art/goblins/arena_view.tscn -- [--view=game] [--shots=/some/folder]
## Views: game (the arena's camera), chief, crowd, pools. Without --view, --shots saves all of them.


func _init() -> void:
	views = {
		"game": [Vector3(0, 36, 17), Vector3(0, 0, 0), 34.0],
		"chief": [Vector3(-1.5, 5.0, 4.5), Vector3(-2.5, 1.2, -2.0), 45.0],
		"crowd": [Vector3(4.0, 5.0, 8.5), Vector3(3.5, 0.5, 2.5), 45.0],
		"pools": [Vector3(-4.5, 6.5, 10.0), Vector3(-4.5, 0, 5.0), 45.0],
	}
	places = [
		["chief", -2.5, -2.0, 165], ["runt", 2.4, 2.2, 150], ["runt", 3.4, 3.0, 130], ["runt", 4.2, 1.8, 170], ["runt", 5.0, 3.2, 200],
		["bilger", 5.8, 0.6, 140], ["bilger", 7.6, 2.4, 330], ["grunt", 1.2, 0.6, 170], ["grunt", -8.5, -4.0, 120], ["grunt", 8.4, -5.0, 210],
		["sporeback", -8.0, 2.6, 110], ["sporeback", 2.0, -8.0, 180], ["puffcap", 9.0, 0.0, 90], ["puffcap", -9.0, -9.0, 220],
		["spore_pot", 0.4, 4.0, 0],
	]
	pools = [[-3.0, 5.0, 1.0, 1.0, 0.0], [-7.5, 5.2, 1.0, 0.4, 0.0], [-7.5, 8.2, 1.0, 1.0, 0.6], [5.0, 8.0, 2.0, 1.0, 0.0],
		[-5.5, -1.0, 1.0, 1.0, 0.0], [-6.8, -1.6, 1.0, 1.0, 0.0], [-8.1, -2.2, 1.0, 1.0, 0.3], [1.5, -5.0, 1.0, 1.0, 0.0]]
	player_at = Vector3(-1.0, 0, 6.5)


## The arena scene brings its lights; the background light is the one in scenes/arena.tscn.
func _room() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.012, 0.012, 0.018)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.66, 0.74, 0.88)
	environment.ambient_light_energy = 0.5
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	add_child(load(SET + "arena/arena.tscn").instantiate())
	var mark: MeshInstance3D = load(SET + "landing_mark/landing_mark.tscn").instantiate()
	add_child(mark)
	mark.position = player_at + Vector3(0.4, mark.position.y, -2.5)
	mark.set_instance_shader_parameter("progress", 0.5)
	var spray: MeshInstance3D = load(SET + "poison_spray/poison_spray.tscn").instantiate()
	add_child(spray)
	spray.position = Vector3(5.4, 1.0, 1.4) # at the first Bilger's nozzle
	spray.rotation.y = deg_to_rad(140)
	spray.set_instance_shader_parameter("strength", 1.0)
