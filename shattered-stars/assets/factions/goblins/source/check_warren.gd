extends SceneTree
# Copy into the temporary project root and run after art/goblins/make_level.gd.
func _init():
    var root_path = "res://assets/factions/goblins/"
    var level = load("res://art/goblins/warren.tscn").instantiate()
    var grid = level.get_node("Map")
    var placements = []
    var plan = JSON.parse_string(FileAccess.get_file_as_string(root_path+"source/level_plan.json"))
    for cell in grid.get_used_cells():
        var name_ = grid.mesh_library.get_item_name(grid.get_cell_item(cell))
        var p = grid.position + grid.map_to_local(cell)
        var angle = grid.get_basis_with_orthogonal_index(grid.get_cell_item_orientation(cell)).get_euler().y
        placements.append([name_,p.x,p.z,roundi(rad_to_deg(angle))])
    for w in plan.wall_at:
        assert(grid.mesh_library.get_item_name(grid.get_cell_item(Vector3i(w[0],0,w[1])))==w[2])
    for dir in DirAccess.get_directories_at(root_path):
        if dir in ["materials","source"]: continue
        var obj = load(root_path+dir+"/"+dir+".tscn").instantiate()
        var meshes = obj.find_children("*","MeshInstance3D",true,false)
        assert(meshes.size()>0)
        for mesh in meshes:
            assert(mesh.material_override != null,dir)
        if dir=="gate":
            assert(obj.find_child("LeafL",true,false) and obj.find_child("LeafR",true,false))
        var counterpart = {"wall_diagonal":"wall_diagonal", "corner_in":"corner_in", "corner_out":"corner_out", "gate":"sliding_door"}.get(dir, "")
        if dir.begins_with("wall_") and dir!="wall_growth" and counterpart=="": counterpart="wall_panel"
        if counterpart!="":
            var ship = load("res://assets/factions/ship/"+counterpart+"/"+counterpart+".tscn").instantiate()
            var originals = ship.find_children("*","CollisionShape3D",true,false)
            var copies = obj.find_children("*","CollisionShape3D",true,false)
            assert(originals.size()==copies.size())
            for i in originals.size():
                assert(originals[i].transform.is_equal_approx(copies[i].transform))
                assert(originals[i].shape.size.is_equal_approx(copies[i].shape.size))
            ship.free()
        if grid.mesh_library.find_item_by_name(dir)>=0:
            assert(meshes.size()==1 and meshes[0].mesh.get_surface_count()==1)
            assert(meshes[0].transform.is_equal_approx(Transform3D.IDENTITY))
            assert(meshes[0].material_override.resource_path==root_path+"materials/warren.tres")
        obj.free()
    FileAccess.open("/tmp/warren_cells.json",FileAccess.WRITE).store_string(JSON.stringify(placements))
    print("CHECKED ",placements.size()," cells and all scenes")
    level.free()
    quit()
