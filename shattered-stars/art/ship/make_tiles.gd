extends SceneTree
## Gathers the ship's floor and wall pieces into the tile set used by GridMap. Run after build_structure.py:
##   godot --headless --path . --script res://art/ship/make_tiles.gd

const SHIP := "res://assets/factions/ship/"


func _init() -> void:
	var tiles := MeshLibrary.new()
	for folder in DirAccess.get_directories_at(SHIP):
		if not (folder.begins_with("floor_") or folder.begins_with("wall_") or folder.begins_with("corner_")):
			continue
		var scene: Node = load(SHIP + "%s/%s.tscn" % [folder, folder]).instantiate()
		var id := tiles.get_last_unused_item_id()
		tiles.create_item(id)
		tiles.set_item_name(id, folder)
		var mesh: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		var copy: ArrayMesh = mesh.mesh.duplicate()
		copy.surface_set_material(0, load(SHIP + "materials/ship_structure.tres"))
		tiles.set_item_mesh(id, copy)
		var shapes := []
		for shape: CollisionShape3D in scene.find_children("*", "CollisionShape3D", true, false):
			shapes.append(shape.shape)
			shapes.append(shape.transform)
		tiles.set_item_shapes(id, shapes)
		scene.free()
	print("TILES ", tiles.get_item_list().size(), " ", error_string(ResourceSaver.save(tiles, SHIP + "materials/ship_tiles.meshlib", ResourceSaver.FLAG_COMPRESS)))
	quit()
