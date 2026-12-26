extends SceneTree
## Puts the raiders' arena together: assets/factions/raiders/arena/arena.tscn. Run after build_props.py and an import:
##   godot --headless --path . --script res://art/raiders/make_arena.gd
## The room is 22 x 22 m, centred on the origin. The game keeps its own outer walls for collisions, so only the cover here is solid.

const RAIDERS := "res://assets/factions/raiders/"
const TILES := RAIDERS + "materials/raider_tiles.meshlib"
## Floor, one letter for each 2 m square: a plain, b patched, c grating.
const FLOOR := [
	"abaaaaabaab",
	"aabacacabaa",
	"baaabaaaaca",
	"aacaaaaabaa",
	"abaaaaaaaab",
	"aaabaaaaaaa",
	"caaaaaaabaa",
	"aabaaaaaaac",
	"aaaacabaaba",
	"baabaaacaaa",
	"aaaaabaaaba",
]
## Walls clockwise from the top left: s scrap, k spikes, b banner, t trophies, g guns, - left for the boarding pod.
const WALLS := {"north": "sbtg---gtbs", "east": "kgsbkstskbs", "south": "skbskskskbk", "west": "sbkstsksbgk"}
## Model, x, z, turn in degrees. The cover stands where the plain arena's does, clear of the turret posts and the middle.
const THINGS := [
	["cover_loot", -5, -5, 0], ["cover_loot", 5, 5, 180], ["cover_barricade", 5, -5, 0], ["cover_barricade", -5, 5, 0],
	["floor_mark", 0, 0, 0], ["boarding_pod", 0, -12, 180],
	["ammo_pile", -9.9, -5.4, -90], ["ammo_pile", 10.0, 3.4, 90],
	["shell_casings", 3.4, -2.6, 20], ["shell_casings", -7.4, 2.6, 110], ["shell_casings", 7.6, -8.2, 60], ["shell_casings", -2.2, 8.4, 200], ["shell_casings", 8.4, 8.2, 0],
	["oil_stain", -2.8, -7.0, 0], ["oil_stain", 7.6, 1.6, 90], ["oil_stain", -8.0, 8.0, 40],
]
const LAMP := Color(1.0, 0.86, 0.68)

var _root := Node3D.new()


func _init() -> void:
	_root.name = "RaiderArena"
	get_root().add_child(_root)
	_tiles()
	for thing: Array in THINGS:
		# Only cover is solid. Everything else is the bare model.
		var solid: bool = thing[0].begins_with("cover_")
		_place(thing[0], Vector3(thing[1], 0, thing[2]), deg_to_rad(thing[3]), solid)
	for x: float in [-11.5, 11.5]:
		for z: float in [-11.5, 11.5]:
			_place("wall_corner", Vector3(x, 0, z), atan2(x, z), false)
			_lamp(Vector3(x * 0.74, 3.4, z * 0.74), 2.0, 9.0)
	_lamp(Vector3(0, 2.6, -8.6), 1.3, 6.0)
	var scene := PackedScene.new()
	scene.pack(_root)
	DirAccess.make_dir_recursive_absolute(RAIDERS + "arena")
	print("ARENA ", error_string(ResourceSaver.save(scene, RAIDERS + "arena/arena.tscn")))
	quit()


func _tiles() -> void:
	var library := MeshLibrary.new()
	var ids := {}
	for piece: String in ["floor_scrap_a", "floor_scrap_b", "floor_scrap_c", "wall_scrap", "wall_spikes", "wall_banner", "wall_trophies", "wall_guns"]:
		var model: Node = load(RAIDERS + "%s/%s.glb" % [piece, piece]).instantiate()
		var mesh: ArrayMesh = model.find_children("*", "MeshInstance3D", true, false)[0].mesh.duplicate()
		mesh.surface_set_material(0, load(RAIDERS + "materials/raider_props.tres"))
		ids[piece] = library.get_last_unused_item_id()
		library.create_item(ids[piece])
		library.set_item_name(ids[piece], piece)
		library.set_item_mesh(ids[piece], mesh)
		model.free()
	print("TILES ", error_string(ResourceSaver.save(library, TILES, ResourceSaver.FLAG_COMPRESS)))
	var map := GridMap.new()
	map.name = "Tiles"
	map.mesh_library = ResourceLoader.load(TILES, "", ResourceLoader.CACHE_MODE_REPLACE)
	map.cell_size = Vector3(2, 2, 2)
	map.cell_octant_size = 3 # at most eight lamps may reach one block of squares
	map.cell_center_y = false
	map.position = Vector3(-1, 0, -1)
	map.collision_layer = 0
	map.collision_mask = 0
	_own(map)
	var turns: Array[int] = []
	for i in 4:
		turns.append(map.get_orthogonal_index_from_basis(Basis(Vector3.UP, i * PI / 2.0)))
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for z in 11:
		for x in 11:
			map.set_cell_item(Vector3i(x - 5, 0, z - 5), ids["floor_scrap_" + FLOOR[z][x]], turns[dice.randi() % 4])
	var kinds := {"s": "wall_scrap", "k": "wall_spikes", "b": "wall_banner", "t": "wall_trophies", "g": "wall_guns"}
	for i in 11:
		for side: Array in [["north", Vector3i(i - 5, 0, -6), 2], ["east", Vector3i(6, 0, i - 5), 1], ["south", Vector3i(5 - i, 0, 6), 0], ["west", Vector3i(-6, 0, 5 - i), 3]]:
			var letter: String = WALLS[side[0]][i]
			if letter != "-":
				map.set_cell_item(side[1], ids[kinds[letter]], turns[side[2]])


func _place(piece: String, at: Vector3, turn: float, solid: bool) -> void:
	var thing: Node3D = load(RAIDERS + "%s/%s.%s" % [piece, piece, "tscn" if solid else "glb"]).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	thing.name = piece.to_pascal_case()
	thing.position = at
	thing.rotation.y = turn
	_own(thing)


func _lamp(at: Vector3, energy: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.position = at
	lamp.light_color = LAMP
	lamp.light_energy = energy
	lamp.omni_range = reach
	_own(lamp)


func _own(node: Node) -> void:
	_root.add_child(node, true)
	node.owner = _root
