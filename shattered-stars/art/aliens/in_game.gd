extends Node
## Saves pictures of the real arena scene with the alien look loaded, to check it fits. Used with art/shoot.sh.


func _ready() -> void:
	var out := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			out = argument.trim_prefix("--shots=")
	Arena.set_up(0)
	var arena: Arena = load(Arena.SCENE).instantiate()
	add_child(arena)
	arena._decorate("aliens")
	for i in 90:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/in_game.png")
	# the game's own bullets over an ink cloud with the player inside it, and two brooders hidden further in
	var cloud: MeshInstance3D = load("res://assets/factions/aliens/ink_cloud/ink_cloud.tscn").instantiate()
	arena.add_child(cloud)
	cloud.position = Vector3(1.4, 0, 0.6)
	cloud.set_instance_shader_parameter("player_at", arena.player.global_position)
	for at: Vector3 in [Vector3(3.4, 0, 1.2), Vector3(2.0, 0, -2.0)]:
		var brooder: Node3D = load("res://assets/factions/aliens/brooder/brooder.tscn").instantiate()
		arena.add_child(brooder)
		brooder.position = at
	for i in 14:
		arena.bullets.fire(arena.player, Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 14 + 0.1), 14.0, 1)
	for i in 75:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/in_game_ink.png")
	# every direction from the middle must reach a wall, and the posts must be clear
	var space := arena.get_world_3d().direct_space_state
	for post: Node3D in arena.get_node("Posts").get_children():
		var query := PhysicsPointQueryParameters3D.new()
		query.position = post.global_position + Vector3.UP
		query.collision_mask = 1
		print("POST ", post.global_position, " clear: ", space.intersect_point(query).is_empty())
	var hit_cover := 0
	for i in 72:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 72)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3.UP * 1.2, way * 20 + Vector3.UP * 1.2, 1))
		assert(not hit.is_empty())
		if "Cover" in str(hit.collider.name):
			hit_cover += 1
	print("RAYS 72, stopped by cover: ", hit_cover)
	get_tree().quit()
