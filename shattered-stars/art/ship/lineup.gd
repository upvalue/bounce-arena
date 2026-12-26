extends Node3D
## Every model in the ship set side by side, under ordinary Godot lights.
##   godot --path . res://art/ship/lineup.tscn -- [--only=turret,guard] [--shots=/some/folder]

const SHIP := "res://assets/factions/ship/"

@export var columns := 5
@export var gap := 3.2


func _ready() -> void:
	var wanted := {}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.trim_prefix("--").split("=")
		if parts.size() == 2:
			wanted[parts[0]] = parts[1]
	var names: Array[String] = []
	for folder in DirAccess.get_directories_at(SHIP):
		if ResourceLoader.exists(SHIP + "%s/%s.glb" % [folder, folder]):
			names.append(folder)
	if wanted.has("only"):
		names.assign(Array(wanted.only.split(",")))
	var spacing := float(wanted.get("gap", str(gap)))
	var across := mini(columns, names.size())
	for i in names.size():
		var model: Node3D = load(SHIP + "%s/%s.glb" % [names[i], names[i]]).instantiate()
		add_child(model)
		model.position = Vector3((i % across - (across - 1) / 2.0) * spacing, 0, (i / across) * spacing)
		model.rotation.y = PI + 0.5
		var label := Label3D.new()
		label.text = names[i]
		label.font_size = 40
		label.position = model.position + Vector3(0, 0.05, spacing * 0.42)
		label.rotation.x = -PI / 2
		add_child(label)
	var rows := ceili(names.size() / float(across))
	var middle := Vector3(0, 0.5, (rows - 1) * spacing / 2.0)
	var away := maxf(across * spacing / 1.32, rows * spacing + 1.5)
	$Camera.look_at_from_position(middle + Vector3(0, 0.78, 0.62) * away, middle)
	if not wanted.has("shots"):
		return
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [wanted.shots, wanted.get("name", "lineup")])
	get_tree().quit()
