extends Node
## Takes a picture of the robot arena as the game shows it, with one of each robot standing around and some bullets.
##   SCENE=res://art/ship/in_arena.tscn sh art/shoot.sh <folder> [--name=x] [--empty=1] [--wait=seconds]

const SHIP := "res://assets/factions/ship/"
const ROBOTS := [
	["hauler", -1.5, -8, 160], ["mite", 1.5, 4, 20], ["mite", 2.4, 4.8, 40], ["mite", 0.6, 5.0, 0], ["mite", 1.6, 5.9, 10], ["mite", 2.7, 6.2, 30],
	["scrubber", -8, 0, -90], ["scrubber", 8, 1, 90], ["minelayer", 8.4, -8, 130], ["bomb", 7.2, -2, 0], ["bomb", 3.2, -2.4, 0], ["bomb", -3, 2, 0], ["bomb", -8.6, 8.5, 0],
	["walking_bomb", -3.4, -1.6, -110], ["walking_bomb", -8, -8.6, 200], ["rammer", 8.4, 8.6, 45], ["rammer", -1.6, 8.6, 10],
]


func _ready() -> void:
	var wanted := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() == 2:
			wanted[parts[0]] = parts[1]
	Arena.set_up(1, "standard", [], true)
	var arena: Node = load("res://scenes/arena.tscn").instantiate()
	add_child(arena)
	await get_tree().create_timer(1.0).timeout
	if not wanted.has("empty"):
		for r: Array in ROBOTS:
			var model: Node3D = load(SHIP + "%s/%s.tscn" % [r[0], r[0]]).instantiate()
			model.position = Vector3(r[1], 0, r[2])
			model.rotation.y = deg_to_rad(r[3])
			arena.add_child(model)
		for i in 9:
			arena.bullets.fire(arena.player, Vector3.FORWARD.rotated(Vector3.UP, i * 0.7 + 0.3), 14.0, 1, 3)
	await get_tree().create_timer(float(wanted.get("wait", "0.75"))).timeout
	await RenderingServer.frame_post_draw
	if wanted.has("shots"):
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [wanted.shots, wanted.get("name", "arena")])
		print("DRAWS %d TRIANGLES %d FPS %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Engine.get_frames_per_second()])
		get_tree().quit()
