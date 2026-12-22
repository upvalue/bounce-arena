extends SceneTree
## Builds assets/factions/ship/arena/arena.tscn, which turns the arena into a robot factory.
## Running this again overwrites it. Bullets and people only ever meet the four pieces of cover;
## everything past the walls is scenery.
##   godot --headless --path . --script res://art/ship/make_arena.gd

const SHIP := "res://assets/factions/ship/"
const COOL := Color(0.90, 0.95, 0.92)
const AMBER := Color(1.0, 0.55, 0.20)
const PALE := Color(0.86, 0.86, 0.74)
## The 22 x 22 m floor, a letter for each 2 m square. E: the AI's mark, which is one large piece.
## c charging pad, g grate, h hatch, . any plate
const FLOOR := [
	"c....g....c",
	"....hg.....",
	".....g.....",
	"...........",
	"....EEE....",
	"ggg.EEE.ggg",
	"....EEE....",
	"...........",
	".....g.....",
	".....gh....",
	"c....g....c",
]
## Along each wall, from left to right as seen from inside. D dock, L lamp, P panel, I pipes, V vent, A amber lamp, B broken
const WALLS := {
	"back": "PDLDVIVDLDP",
	"left": "VDLPAIPLDDP",
	"right": "PDDLPIABLDV",
	"front": "PPPPPPPPPPP",
}
const PIECES := {"L": "wall_light", "P": "wall_panel", "I": "wall_pipes", "V": "wall_vent", "A": "wall_amber", "B": "wall_broken"}

var arena := Node3D.new()
var map := GridMap.new()
var dice := RandomNumberGenerator.new()


func _init() -> void:
	dice.seed = 5
	arena.name = "RobotArena"
	var under := GridMap.new() # floor behind the walls, which are thinner than a square
	for grid: GridMap in [map, under]:
		grid.mesh_library = load(SHIP + "materials/ship_tiles.meshlib")
		grid.cell_size = Vector3(2, 2, 2)
		grid.cell_center_y = false
		grid.cell_octant_size = 3 # small, so that each part is lit by no more than eight lamps
		grid.collision_layer = 0
		grid.collision_mask = 0
		add(grid, "Tiles", Vector3(-1, 0, -1)) # puts a square's middle at the centre of the arena
	for i in range(-6, 7):
		for square: Vector3i in [Vector3i(i, 0, -6), Vector3i(i, 0, 6), Vector3i(-6, 0, i), Vector3i(6, 0, i)]:
			under.set_cell_item(square, under.mesh_library.find_item_by_name("floor_plate"))
	for y in 11:
		for x in 11:
			var letter: String = FLOOR[y][x]
			if letter == "E":
				continue
			if letter == "c":
				look("floor_charger", Vector3((x - 5) * 2, 0, (y - 5) * 2), 0)
				continue
			var kind: String = {"g": "floor_grate", "h": "floor_hatch"}.get(letter, ["floor_plate", "floor_panels", "floor_split"][dice.randi() % 3])
			tile(kind, x - 5, y - 5, (0 if x == 5 else 1) if letter == "g" else dice.randi() % 4)
	look("floor_eye", Vector3.ZERO, 0)
	for i in 11:
		wall(WALLS.back[i], i - 5, -6, 2)
		wall(WALLS.front[i], 5 - i, 6, 0)
		wall(WALLS.left[i], -6, 5 - i, 3)
		wall(WALLS.right[i], 6, i - 5, 1)
	tile("corner_in", -6, 6, 0)
	tile("corner_in", 6, 6, 1)
	tile("corner_in", 6, -6, 2)
	tile("corner_in", -6, -6, 3)
	# cover, in the same places as the plain arena's
	solid("assembler", Vector3(-5, 0, -5), 0)
	solid("assembler", Vector3(5, 0, 5), 180)
	solid("conveyor", Vector3(5, 0, -5), 0)
	solid("conveyor", Vector3(-5, 0, 5), 180)
	_outside()
	_lights()
	DirAccess.make_dir_recursive_absolute(SHIP + "arena")
	var file := PackedScene.new()
	file.pack(arena)
	print("ARENA ", error_string(ResourceSaver.save(file, SHIP + "arena/arena.tscn")))
	quit()


## The rest of the factory, on both sides and behind. Kept dim so the fight stands out.
func _outside() -> void:
	for y in range(-9, 8):
		for x in range(-13, 14):
			if absi(x) <= 6 and absi(y) <= 6:
				continue
			var kind: String = "floor_grate" if absi(x) == 10 else ["floor_plate", "floor_panels", "floor_split"][dice.randi() % 3]
			tile(kind, x, y, 0 if absi(x) == 10 else dice.randi() % 4)
	# left: the assembly line
	for z in [-12.0, -7.6, -3.2, 1.2, 5.6, 10.0]:
		look("conveyor", Vector3(-15.6, 0, z), 90)
	for z in [-9.0, -4.0, 1.0, 6.0]:
		look("assembler", Vector3(-22.6, 0, z), 90)
	for z in [-14.5, -11.6, 9.4, 12.4]:
		look("generator", Vector3(-22.8, 0, z), 90)
	look("crate", Vector3(-18.6, 0, 11.6), 12)
	look("crate", Vector3(-17.4, 0, 13.0), -20)
	# right: finished robots switched off in rows, with the AI watching over them
	asleep("hauler", Vector3(16.6, 0, -9.5), 90)
	asleep("hauler", Vector3(16.6, 0, 9.6), 90)
	for z in [-4.0, -2.2, 2.2, 4.0]:
		asleep("rammer", Vector3(15.2, 0, z), 90)
		asleep("minelayer", Vector3(17.4, 0, z), 90)
	look("core", Vector3(22.4, 0, 0), 0)
	for z in [-3.2, -4.4, 3.2, 4.4]:
		look("server_rack", Vector3(22.6, 0, z), 90)
	for z in [-12.0, -9.6, -7.2, 7.2, 9.6, 12.0]:
		look("wall_dock", Vector3(23.4, 0, z), 90)
	# behind
	for x in [-9.0, -7.8, -6.6, 6.6, 7.8, 9.0]:
		look("server_rack", Vector3(x, 0, -15.4), 180)
	look("console_bank", Vector3(0, 0, -15.6), 180)
	look("generator", Vector3(-3.6, 0, -15.6), 0)
	look("generator", Vector3(3.6, 0, -15.6), 0)
	for p: Array in [[-19.5, -13, 30], [19.6, -13.5, 80], [19.8, 5.8, 10], [-19.4, 3.4, 95]]:
		look("cables", Vector3(p[0], 0, p[1]), p[2])


func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.93, 0.96, 1.0)
	sun.light_energy = 0.36
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	sun.rotation = Vector3(-1.05, 0.55, 0)
	add(sun, "Sun", Vector3(0, 10, 0))
	for x in [-6.0, 6.0]:
		for z in [-6.0, 6.0]:
			lamp(Vector3(x, 4.6, z), COOL, 2.4, 9.5)
	lamp(Vector3(0, 4.6, 0), PALE, 2.0, 8.0)
	lamp(Vector3(-15.6, 3.2, -6), AMBER, 1.3, 8.0)
	lamp(Vector3(-15.6, 3.2, 6), AMBER, 1.1, 8.0)
	lamp(Vector3(16.4, 3.4, -7), COOL, 0.8, 8.0)
	lamp(Vector3(16.4, 3.4, 7), COOL, 0.8, 8.0)
	lamp(Vector3(21.6, 3.2, 0), PALE, 1.4, 6.5)


func wall(letter: String, x: int, y: int, quarter_turns: int) -> void:
	if letter == "D":
		look("wall_dock", Vector3(x * 2, 0, y * 2), quarter_turns * 90)
		return
	tile(PIECES[letter], x, y, quarter_turns)


func tile(kind: String, x: int, y: int, quarter_turns: int) -> void:
	var turn := Basis(Vector3.UP, quarter_turns * PI / 2.0)
	map.set_cell_item(Vector3i(x, 0, y), map.mesh_library.find_item_by_name(kind), map.get_orthogonal_index_from_basis(turn))


## Something to look at only.
func look(kind: String, where: Vector3, degrees: float) -> void:
	_place(SHIP + "%s/%s.glb" % [kind, kind], kind, where, degrees)


## A robot that is switched off: darker and without its lights, so it is never taken for a live one.
func asleep(kind: String, where: Vector3, degrees: float) -> void:
	var node := _place(SHIP + "%s/%s.glb" % [kind, kind], "Parked" + kind.to_pascal_case(), where, degrees)
	arena.set_editable_instance(node, true)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mesh.set_surface_override_material(0, load(SHIP + "materials/ship_robots_asleep.tres"))


## Something that stops people and bullets as well.
func solid(kind: String, where: Vector3, degrees: float) -> void:
	_place(SHIP + "%s/%s.tscn" % [kind, kind], "Cover" + kind.to_pascal_case(), where, degrees)


func _place(path: String, title: String, where: Vector3, degrees: float) -> Node3D:
	var node: Node3D = load(path).instantiate()
	node.rotation.y = deg_to_rad(degrees)
	add(node, title.to_pascal_case(), where)
	return node


func lamp(where: Vector3, colour: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.0
	light.light_specular = 0.3
	add(light, "Lamp", where)


func add(node: Node3D, title: String, where: Vector3) -> void:
	node.name = title
	node.position = where
	arena.add_child(node, true)
	node.owner = arena
