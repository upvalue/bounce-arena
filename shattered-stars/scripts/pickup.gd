class_name Pickup
extends Node3D
## An item dropped by an enemy. Walk over it to take it.

const REACH := 1.1
const SCENE := "res://scenes/pickup.tscn"

const GUN_COLOR := Color("b48cff")
const HEALTH_COLOR := Color("5dff8a")

var item: Item


static func create(of_item: Item) -> Pickup:
	var pickup: Pickup = load(SCENE).instantiate()
	pickup.item = of_item
	return pickup


func _ready() -> void:
	if item == null:
		return
	$Label.text = "%s\n%s" % [item.title, item.text]
	var material: StandardMaterial3D = $Visual/Gem.material_override.duplicate()
	var for_gun := not item.add.is_empty() or not item.times.is_empty()
	material.albedo_color = GUN_COLOR if for_gun else HEALTH_COLOR
	$Visual/Gem.material_override = material
	$Visual/Ring.material_override = material


func _process(delta: float) -> void:
	$Visual/Gem.rotate_y(delta * 2.0)


func _physics_process(_delta: float) -> void:
	for player: Player in get_tree().get_nodes_in_group("players"):
		var offset := player.global_position - global_position
		offset.y = 0.0
		if offset.length() <= REACH and player.is_alive() and player.can_take(item):
			player.take(item)
			Sounds.play("pickup")
			queue_free()
			return
