extends SceneTree
## Lays out assets/factions/aliens/arena/arena.tscn: the alien floor, walls, lights and cover for the 22 x 22 m arena.
## Running this again overwrites the scene, so change the numbers here rather than in the editor.
##   godot --headless --path . --script res://art/aliens/make_arena.gd

const SET := "res://assets/factions/aliens/"
const HALF := 11.0
## One letter for each 2 m of wall, seen from inside, left to right: ribs, veins, clutch.
const WALLS := {"North": "rvrrcvrcrrv", "East": "vrcrrvrrvcr", "South": "rrvrvrrvrrv", "West": "rvrcrrvrrcv"}
const WALL_TYPES := {"r": "wall_ribs", "v": "wall_veins", "c": "wall_clutch"}
## Cover stands in threes. The turret posts and the middle stay clear.
const COVER := [["cover_pod", 0, -5.0, 0], ["cover_pod", -4.6, 2.8, 120], ["cover_pod", 4.6, 2.8, 240],
		["cover_ridge", 6.6, -4.2, -60], ["cover_ridge", -6.6, -4.2, 60], ["cover_ridge", 0, 6.4, 0]]
# asset, x, z, turn in degrees, scale
const GROWTH := [["floor_crust", -5.6, -6.4, 20, 1.2], ["floor_crust", 6.8, 6.6, 75, 1.3], ["floor_crust", -7.6, 6.6, 200, 1.1],
		["floor_veins", 0, 0, 180, 1.35], ["floor_veins", 7.4, -7.6, 40, 1.0], ["floor_veins", 2.4, 8.6, 100, 0.8],
		["floor_veins", -8.6, 2.6, 60, 0.8], ["husks", -3.2, -9.2, 15, 0.8], ["husks", 8.8, 3.8, 130, 0.8], ["husks", -5.6, 9.2, 250, 0.75],
		["husks", 3.4, -8.9, 200, 0.7], ["spines", 10.4, -2.6, 0, 1.0], ["spines", -10.4, 4.8, 90, 1.0], ["spines", 5.2, 10.4, 40, 0.8],
		["spines", -3.8, -10.4, 150, 1.1]]
const PALE := Color(0.84, 0.92, 0.96)
const VIOLET := Color(0.80, 0.34, 0.74)
const TEAL := Color(0.36, 0.78, 0.72)
# x, height, z, colour, energy, reach
const LAMPS := [[-6.5, 4.2, -6.5, PALE, 2.2, 10.0], [6.5, 4.2, 6.5, PALE, 2.2, 10.0], [6.5, 4.2, -6.5, PALE, 1.8, 10.0], [-6.5, 4.2, 6.5, PALE, 1.8, 10.0],
		[-1.0, 1.7, -9.7, VIOLET, 1.1, 5.0], [9.7, 1.7, -5.4, VIOLET, 1.1, 5.0], [-9.7, 1.7, 5.2, VIOLET, 1.1, 5.0],
		[9.8, 1.4, 5.6, TEAL, 0.7, 5.0], [-9.8, 1.4, -5.4, TEAL, 0.7, 5.0]]

var _root := Node3D.new()
var _places := {}


func _init() -> void:
	_root.name = "AlienArena"
	_floor()
	_walls()
	for i in COVER.size():
		var cover := _place(COVER[i][0], Vector3(COVER[i][1], 0, COVER[i][2]), COVER[i][3])
		cover.name = "Cover%d" % (i + 1)
	for item: Array in GROWTH:
		var growth := _place(item[0], Vector3(item[1], 0, item[2]), item[3])
		growth.scale = Vector3.ONE * item[4]
		for mesh: MeshInstance3D in growth.find_children("*", "MeshInstance3D", true, false):
			if item[0] in ["floor_crust", "floor_veins"]:
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root_editable(growth)
	for i in LAMPS.size():
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(LAMPS[i][0], LAMPS[i][1], LAMPS[i][2])
		lamp.light_color = LAMPS[i][3]
		lamp.light_energy = LAMPS[i][4]
		lamp.omni_range = LAMPS[i][5]
		_add(lamp, "Lamp%d" % (i + 1))
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-1.05, 0.6, 0)
	sun.light_color = Color(0.86, 0.93, 1.0)
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	_add(sun, "Sun")
	var scene := PackedScene.new()
	scene.pack(_root)
	DirAccess.make_dir_recursive_absolute(SET + "arena")
	var error := ResourceSaver.save(scene, SET + "arena/arena.tscn")
	_write_places()
	print("Saved arena.tscn" if error == OK else "Could not save: %d" % error)
	_root.free()
	quit(error)


## Without a window Godot forgets where a MultiMesh's copies stand, so they are written into the file here.
func _write_places() -> void:
	var text := FileAccess.get_file_as_string(SET + "arena/arena.tscn")
	for title: String in _places:
		var numbers := PackedStringArray()
		for place: Transform3D in _places[title]:
			for row in 3:
				for value: float in [place.basis.x[row], place.basis.y[row], place.basis.z[row], place.origin[row]]:
					numbers.append(str(snappedf(value, 0.0001)))
		var start := text.find('resource_name = "%s"' % title)
		var line := text.find("instance_count = ", start)
		var after := text.find("\n", line)
		assert(start > 0 and line > 0)
		var rest := text.substr(after)
		if rest.begins_with("\nbuffer"):
			rest = rest.substr(rest.find("\n", 1))
		text = text.substr(0, after) + "\nbuffer = PackedFloat32Array(%s)" % ", ".join(numbers) + rest
	FileAccess.open(SET + "arena/arena.tscn", FileAccess.WRITE).store_string(text)


## Keeps the shadow setting when the scene is saved.
func root_editable(node: Node) -> void:
	_root.set_editable_instance(node, true)


## Four pieces, because only eight lamps can reach any one mesh.
func _floor() -> void:
	var tile := PlaneMesh.new()
	tile.size = Vector2.ONE * HALF
	tile.material = load(SET + "materials/alien_floor.tres")
	for i in 4:
		var piece := MeshInstance3D.new()
		piece.mesh = tile
		piece.position = Vector3(HALF / 2 * (1 if i % 2 else -1), 0, HALF / 2 * (1 if i > 1 else -1))
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add(piece, "Floor%d" % (i + 1))


## Each kind of piece along each wall is drawn in one go.
func _walls() -> void:
	var turns := {"North": PI, "East": PI / 2, "South": 0.0, "West": -PI / 2}
	for side: String in WALLS:
		var turn := Basis(Vector3.UP, turns[side])
		for letter: String in WALL_TYPES:
			var places: Array[Transform3D] = []
			for i in WALLS[side].length():
				if WALLS[side][i] == letter:
					places.append(Transform3D(turn, turn * Vector3(-HALF + 1 + i * 2, 0, HALF)))
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = _mesh(WALL_TYPES[letter])
			many.instance_count = places.size()
			many.resource_name = side + WALL_TYPES[letter].to_pascal_case()
			_places[many.resource_name] = places
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			_add(node, side + WALL_TYPES[letter].to_pascal_case())
	for i in 4:
		var corner := _place("wall_corner", Vector3.ZERO, 0)
		corner.basis = Basis(Vector3.UP, i * PI / 2)
		corner.position = corner.basis * Vector3(-HALF, 0, HALF)
		corner.name = "Corner%d" % (i + 1)


func _mesh(asset: String) -> Mesh:
	var scene: Node = load(SET + "%s/%s.glb" % [asset, asset]).instantiate()
	var found: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh := found.mesh
	scene.free()
	return mesh


func _place(asset: String, at: Vector3, degrees: float) -> Node3D:
	var node: Node3D = load(SET + "%s/%s.tscn" % [asset, asset]).instantiate()
	node.position = at
	node.rotation.y = deg_to_rad(degrees)
	_add(node, asset.to_pascal_case())
	return node


func _add(node: Node, title: String) -> void:
	node.name = title
	_root.add_child(node, true)
	node.owner = _root
