extends Node
## Kills robots in the real arena and saves pictures as it happens.
##   SCENE=res://art/ship/deaths.tscn sh art/shoot.sh <folder> [--who=hauler] [--seconds=2] [--every=2]

const CROWD := [
	["scrubber", -4, -1], ["scrubber", 3, 1], ["scrubber", -1, 4], ["scrubber", 7, -1], ["minelayer", -8, 3], ["rammer", 1, -4], ["rammer", 8, 8],
	["mite", -3, 8], ["mite", -2, 8.6], ["mite", -1.2, 7.8], ["mite", -2.6, 7.2], ["mite", -8, -8], ["mite", -7, -8.5], ["mite", -7.4, -7.4],
	["walking_bomb", 7.5, -8], ["scrubber", 8.4, -6.6], ["scrubber", -8, 0], ["scrubber", 0, -8],
]


func _ready() -> void:
	var wanted := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() == 2:
			wanted[parts[0]] = parts[1]
	Arena.set_up(0, "standard", [], true)
	var arena: Arena = load("res://scenes/arena.tscn").instantiate()
	add_child(arena)
	arena._decorate("ship")
	arena.player.position = Vector3(3, 0, 9)
	arena.player.set_physics_process(false)
	var crowd: Array = CROWD if not wanted.has("who") else [[wanted.who, 0, 0]]
	var robots: Array[Enemy] = []
	for r: Array in crowd:
		var robot := arena.add_enemy(load("res://scenes/enemies/%s.tscn" % r[0]), Vector3(r[1], 0, r[2]))
		robot.rotation.y = randf() * TAU
		robot.set_physics_process(false)
		robots.append(robot)
	for i in 90:
		await get_tree().process_frame
	# Every bullet type flies over it all, to see that none gets lost.
	for i in 9:
		arena.bullets.fire(arena.player, Vector3.FORWARD.rotated(Vector3.UP, i * 0.7 + 0.3), 9.0, 1, 3)
		arena.bullets.fire(robots[-1], Vector3.FORWARD.rotated(Vector3.UP, i * 0.7), 6.0, 1, 3)
	var every := int(wanted.get("every", "2"))
	for i in int(float(wanted.get("seconds", "2")) * 60.0):
		# Every other robot dies, a few frames apart; the rest are there to compare.
		if i % 6 == 0 and i / 6 < robots.size() and (i / 6 % 2 == 0 or crowd.size() == 1):
			robots[i / 6].take_bullet(9999, robots[i / 6].global_position + Vector3(-0.5, 0, 0.3))
		await RenderingServer.frame_post_draw
		if wanted.has("shots") and i % every == 0:
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [wanted.shots, i / every], 0.95)
	if wanted.has("shots"):
		get_tree().quit()
