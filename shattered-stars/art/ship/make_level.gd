extends SceneTree
## Lays out the sample "failing spaceship" level from the plan below and saves it as failing_ship.tscn,
## which can then be opened and painted on in the editor. Running this again overwrites it.
##   godot --headless --path . --script res://art/ship/make_level.gd

const SHIP := "res://assets/factions/ship/"
## One letter per 2 m square. Space: nothing. d: corner cut at 45 degrees. Floors: . any, g grate, h hatch, x torn, e warning edge
const PLAN := [
	"                         ",
	"        ......           ",
	"        ......           ",
	"        .g..g.           ",
	"     d...g..g...d        ",
	"     ....g..g....        ",
	" ........gggg........... ",
	" ...h.............h..... ",
	"     ....x.......        ",
	"     ............        ",
	"     d....h.....d        ",
	"         ..              ",
	"         ..              ",
	"                         ",
]
const WALLS := ["wall_panel", "wall_light", "wall_pipes", "wall_panel", "wall_vent", "wall_light", "wall_panel", "wall_pipes", "wall_amber", "wall_vent"]
const COOL := Color(0.90, 0.95, 0.92)
const AMBER := Color(1.0, 0.55, 0.20)
const GREEN := Color(0.50, 0.82, 0.68)

var level := Node3D.new()
var map := GridMap.new()
var dice := RandomNumberGenerator.new()


func at(x: int, y: int) -> String:
	return PLAN[y][x] if y >= 0 and y < PLAN.size() and x >= 0 and x < PLAN[y].length() else " "


func floor_at(x: int, y: int) -> bool:
	return at(x, y) not in [" ", "d"]


func _init() -> void:
	dice.seed = 11
	level.name = "FailingShip"
	map.name = "Ship"
	map.mesh_library = load(SHIP + "materials/ship_tiles.meshlib")
	map.cell_size = Vector3(2, 2, 2)
	map.cell_center_y = false
	map.cell_octant_size = 3 # small, so that each part is lit by no more than eight lamps
	map.collision_mask = 0
	add(map, "Ship", Vector3.ZERO)
	var walls := 0
	for y in PLAN.size():
		for x in PLAN[y].length():
			if at(x, y) == "d":
				# the room is towards the front right of this piece
				var right := floor_at(x + 1, y)
				var up := floor_at(x, y - 1)
				tile("wall_diagonal", x, y, 0 if right and up else 1 if up else 2 if not right else 3)
			elif floor_at(x, y):
				var kind: String = {"g": "floor_grate", "h": "floor_hatch", "x": "floor_torn"}.get(at(x, y), ["floor_plate", "floor_panels", "floor_split", "floor_plate", "floor_split"][dice.randi() % 5])
				tile(kind, x, y, dice.randi() % 4 if kind != "floor_grate" else 1)
			else:
				var open := [floor_at(x, y - 1), floor_at(x - 1, y), floor_at(x, y + 1), floor_at(x + 1, y)] # front, left, back, right
				var count := open.count(true)
				if count == 1:
					var turn := open.find(true)
					walls += 1
					var kind: String = WALLS[(walls * 7) % WALLS.size()]
					if turn == 0: # seen from behind, so no detail is needed and its lamp would hardly show
						kind = "wall_panel"
					if x == 15 and y == 3 or x == 7 and y == 5:
						kind = "wall_broken"
					elif [x, y] in [[5, 5], [19, 5], [4, 8], [17, 9], [17, 8]]:
						kind = "wall_amber"
					tile(kind, x, y, turn)
					var out: Vector3 = [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)][turn]
					if kind == "wall_light":
						lamp(place(x, y) + out * 1.7 + Vector3.UP * 1.9, COOL, 1.5, 6.0, walls % 3 == 0)
					elif kind == "wall_amber":
						lamp(place(x, y) + out * 1.7 + Vector3.UP * 1.7, AMBER, 2.0, 6.0, false)
					elif kind == "wall_broken":
						sparks(place(x, y) + out * 1.05 + Vector3.UP * 1.5, out)
				elif count == 2:
					tile("corner_out", x, y, 0 if open[0] and open[3] else 1 if open[0] and open[1] else 2 if open[1] and open[2] else 3)
				elif count == 0 and not "d" in [at(x, y - 1), at(x - 1, y), at(x, y + 1), at(x + 1, y)]:
					var corners := [floor_at(x + 1, y - 1), floor_at(x - 1, y - 1), floor_at(x - 1, y + 1), floor_at(x + 1, y + 1)]
					if corners.has(true):
						tile("corner_in", x, y, corners.find(true))
	# what stands in it: name, position, turn in degrees
	for p: Array in [
			["core", 0, -9.6, 0], ["server_rack", -4.4, -11.2, 180], ["server_rack", -3.3, -11.2, 180], ["server_rack", 3.3, -11.2, 180], ["server_rack", 4.4, -11.2, 180],
			["console_bank", 0, -4.2, 0], ["chart_table", -4.4, 1.4, 10],
			["cryo_pod", 10.2, -3.2, 180], ["cryo_pod", 8.6, -3.2, 180], ["cryo_pod", 7.0, -3.2, 180],
			["specimen_tank", -9.9, -2.9, 200], ["specimen_tank_broken", -8.2, -3.6, 170], ["specimen_tank", -6.6, -3.9, 180],
			["lab_bench", -8.6, 6.0, 0], ["terminal", -5.6, 6.6, 20], ["console", 6.4, 6.1, 0], ["terminal", 11.0, 2.4, 90],
			["generator", 9.2, 5.2, 90], ["crate", 3.8, 2.6, 12], ["crate", 5.1, 3.2, -20], ["crate", -11.2, 4.4, 5], ["canister", 2.8, 3.6, 0], ["canister", 11.4, -.6, 0], ["canister", 11.0, 6.6, 0], ["canister", -11.6, 2.9, 0],
			["girder_fallen", 5.2, -2.0, 24], ["rubble", 3.2, -0.2, 40], ["rubble", -7.4, -1.6, 0], ["rubble", 6.6, 1.0, 200], ["rubble", -2.0, 4.6, 90],
			["cables", -1.2, -7.2, 4], ["cables", -1.3, -5.6, -3], ["cables", 1.4, -7.0, -8], ["cables", 13.6, 0.4, 85], ["cables", 15.6, 0.2, 94], ["cables", -14.4, -0.4, 90],
			["sliding_door", -19.6, 0, 90], ["sliding_door", 23.6, 0, 90], ["sliding_door", -2.0, 11.6, 0],
			]:
		var scene: Node3D = load(SHIP + "%s/%s.tscn" % [p[0], p[0]]).instantiate()
		add(scene, str(p[0]).to_pascal_case(), Vector3(p[1], 0, p[2]))
		scene.rotation.y = deg_to_rad(p[3])
	lamp(Vector3(0, 2.6, -9.6), Color(0.86, 0.9, 0.78), 1.6, 6.5, false)
	lamp(Vector3(0, 1.9, -3.2), GREEN, 0.4, 3.5, false)
	lamp(Vector3(-8.2, 1.7, -2.4), GREEN, 0.6, 4.0, false)
	lamp(Vector3(8.6, 1.6, -2.6), GREEN, 0.5, 3.8, false)
	lamp(Vector3(-4.4, 1.9, 1.4), GREEN, 0.3, 3.0, false)
	var file := PackedScene.new()
	file.pack(level)
	print("LEVEL ", map.get_used_cells().size(), " tiles ", error_string(ResourceSaver.save(file, "res://art/ship/failing_ship.tscn")))
	quit()


func place(x: int, y: int) -> Vector3:
	return Vector3((x - 11) * 2 + 1, 0, (y - 7) * 2 + 1)


func tile(kind: String, x: int, y: int, quarter_turns: int) -> void:
	var turn := Basis(Vector3.UP, quarter_turns * PI / 2.0)
	map.set_cell_item(Vector3i(x - 11, 0, y - 7), map.mesh_library.find_item_by_name(kind), map.get_orthogonal_index_from_basis(turn))


func lamp(where: Vector3, colour: Color, energy: float, reach: float, failing: bool) -> void:
	var light := OmniLight3D.new()
	light.light_color = colour
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.3
	light.light_specular = 0.4
	if failing:
		light.set_script(load("res://art/ship/flicker.gd"))
	add(light, "Lamp", where)


## Short bursts from torn wiring. Small and thin, so they are never taken for a bullet.
func sparks(where: Vector3, out: Vector3) -> void:
	var bits := CPUParticles3D.new()
	bits.amount = 14
	bits.lifetime = 0.7
	bits.explosiveness = 0.85
	bits.direction = out + Vector3.UP * 0.4
	bits.spread = 35.0
	bits.initial_velocity_min = 1.0
	bits.initial_velocity_max = 3.2
	bits.gravity = Vector3(0, -7, 0)
	var speck := BoxMesh.new()
	speck.size = Vector3(0.022, 0.022, 0.022)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.72, 0.42)
	speck.material = glow
	bits.mesh = speck
	add(bits, "Sparks", where)


func add(node: Node3D, name_: String, where: Vector3) -> void:
	node.name = name_
	node.position = where
	level.add_child(node, true)
	node.owner = level
