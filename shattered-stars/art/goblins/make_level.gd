extends SceneTree
## Turns assets/factions/goblins/source/level_plan.json into the sample level art/goblins/warren.tscn, which can then
## be opened and painted on in the editor. Also gathers the goblin and ship tiles into one tile set for GridMap.
## Running this again overwrites both.
##   godot --headless --path . --script res://art/goblins/make_level.gd

const FACTIONS := "res://assets/factions/"
const PLAN := FACTIONS + "goblins/source/level_plan.json"
const TILES := FACTIONS + "goblins/materials/warren_tiles.meshlib"

var plan_file := PLAN
var level_file := "res://art/goblins/warren.tscn"
var level_name := "Warren"
## Turn off when something else already stops bullets at the walls.
var solid_tiles := true

var plan: Array = []
var level := Node3D.new()
var map := GridMap.new()
var dice := RandomNumberGenerator.new()


func _init() -> void:
	dice.seed = 7
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(plan_file))
	plan = data.plan
	var tiles := MeshLibrary.new()
	_gather(tiles, "goblins", "", FACTIONS + "goblins/materials/warren.tres")
	_gather(tiles, "ship", "ship/", FACTIONS + "ship/materials/ship_structure.tres")
	if solid_tiles: # the sample level owns the tile set
		print("TILES ", tiles.get_item_list().size(), " ", error_string(ResourceSaver.save(tiles, TILES, ResourceSaver.FLAG_COMPRESS)))

	level.name = level_name
	map.mesh_library = load(TILES)
	map.cell_size = Vector3(2, 2, 2)
	map.cell_center_y = false
	map.cell_octant_size = 3 # small, so that each part is lit by no more than eight lamps
	map.collision_mask = 0
	if not solid_tiles:
		map.collision_layer = 0
	var wide := 0
	for row: String in plan:
		wide = maxi(wide, row.length())
	_add(map, "Map", Vector3(-wide, 0, -plan.size()))
	var special := {}
	for w: Array in data.get("wall_at", []):
		special[Vector2i(int(w[0]), int(w[1]))] = w[2]
	var dealt := 0
	for y in plan.size():
		for x in wide:
			var letter := _at(x, y)
			if letter == "d":
				var right := _floor(x + 1, y)
				var up := _floor(x, y - 1)
				_tile(_side(x, y) + "wall_diagonal", x, y, 0 if right and up else 1 if up else 2 if not right else 3)
			elif letter != " ":
				var kinds: Array = data.letters[letter]
				_tile(kinds[dice.randi() % kinds.size()], x, y, dice.randi() % 4)
			else:
				var open := [_floor(x, y - 1), _floor(x - 1, y), _floor(x, y + 1), _floor(x + 1, y)] # front, left, back, right
				match open.count(true):
					1:
						var kind: String = data.walls[dealt % data.walls.size()]
						dealt += 1
						if _side(x, y) == "ship/":
							kind = "ship/wall_panel" if dealt % 3 else "ship/wall_pipes"
						_tile(special.get(Vector2i(x, y), kind), x, y, open.find(true))
					2:
						_tile(_side(x, y) + "corner_out", x, y, 0 if open[0] and open[3] else 1 if open[0] and open[1] else 2 if open[1] and open[2] else 3)
					0:
						var corners := [_floor(x + 1, y - 1), _floor(x - 1, y - 1), _floor(x - 1, y + 1), _floor(x + 1, y + 1)]
						if corners.has(true) and not "d" in [_at(x, y - 1), _at(x - 1, y), _at(x, y + 1), _at(x + 1, y)]:
							_tile(_side(x, y) + "corner_in", x, y, corners.find(true))
	for p: Array in data.props:
		var parts: PackedStringArray = ("goblins/" + p[0] if not "/" in p[0] else p[0]).split("/")
		var prop: Node3D = load(FACTIONS + "%s/%s/%s.tscn" % [parts[0], parts[1], parts[1]]).instantiate()
		_add(prop, parts[1].to_pascal_case(), Vector3(p[1], 0, p[2]))
		prop.rotation.y = deg_to_rad(p[3])
	for l: Array in data.lamps:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(l[3])
		lamp.light_energy = l[4]
		lamp.omni_range = l[5]
		lamp.omni_attenuation = 1.3
		lamp.light_specular = 0.4
		_add(lamp, "Lamp", Vector3(l[0], l[1], l[2]))
	_extras()
	var file := PackedScene.new()
	file.pack(level)
	print("LEVEL ", map.get_used_cells().size(), " tiles ", error_string(ResourceSaver.save(file, level_file)))
	level.free()
	quit()


func _gather(tiles: MeshLibrary, faction: String, prefix: String, material: String) -> void:
	for folder in DirAccess.get_directories_at(FACTIONS + faction):
		if folder == "wall_growth" or folder == "floor_growth" or not (folder.begins_with("floor_") or folder.begins_with("wall_") or folder.begins_with("corner_")):
			continue
		var scene: Node = load(FACTIONS + "%s/%s/%s.tscn" % [faction, folder, folder]).instantiate()
		var id := tiles.get_last_unused_item_id()
		tiles.create_item(id)
		tiles.set_item_name(id, prefix + folder)
		var mesh: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		var copy: ArrayMesh = mesh.mesh.duplicate()
		for i in copy.get_surface_count():
			copy.surface_set_material(i, load(material))
		tiles.set_item_mesh(id, copy)
		var shapes := []
		for shape: CollisionShape3D in scene.find_children("*", "CollisionShape3D", true, false):
			shapes.append(shape.shape)
			shapes.append(shape.transform)
		tiles.set_item_shapes(id, shapes)
		scene.free()


func _at(x: int, y: int) -> String:
	return plan[y][x] if y >= 0 and y < plan.size() and x >= 0 and x < plan[y].length() else " "


func _floor(x: int, y: int) -> bool:
	return _at(x, y) not in [" ", "d"]


## Clean ship walls go round clean ship floor.
func _side(x: int, y: int) -> String:
	var ship := 0
	var goblin := 0
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if _floor(x + dx, y + dy):
				if _at(x + dx, y + dy) == "s":
					ship += 1
				else:
					goblin += 1
	return "ship/" if ship > goblin else ""


func _tile(kind: String, x: int, y: int, quarter_turns: int) -> void:
	var id := map.mesh_library.find_item_by_name(kind)
	if id < 0:
		push_error("No tile called " + kind)
		return
	map.set_cell_item(Vector3i(x, 0, y), id, map.get_orthogonal_index_from_basis(Basis(Vector3.UP, quarter_turns * PI / 2.0)))


func _add(node: Node3D, name_: String, where: Vector3) -> void:
	node.name = name_
	node.position = where
	level.add_child(node, true)
	node.owner = level


## For levels that need something the plan cannot say.
func _extras() -> void:
	pass
