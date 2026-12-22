class_name Pickup
extends Node3D
## An item dropped by an enemy. Walk over it to take it. Some disappear after a while: the ring
## under them runs down, and they blink before they go.

const REACH := 1.1
const SCENE := "res://scenes/pickup.tscn"

const GUN_COLOR := Color("b48cff")
const HEALTH_COLOR := Color("5dff8a")
## How long it blinks before it disappears, in seconds.
const BLINKS_FOR := 4.0

var item: Item
## Seconds until it disappears, if it does.
var time_left := 0.0
var _age := 0.0
var _blink := 0.0


static func create(of_item: Item) -> Pickup:
	var pickup: Pickup = load(SCENE).instantiate()
	pickup.item = of_item
	return pickup


func _ready() -> void:
	if item == null: # only being drawn ahead of time, so show everything
		return
	time_left = item.lasts
	# The medkit is recognisable without its name.
	var is_medkit := item.only_heals()
	$Visual/Medkit.visible = is_medkit
	$Visual/Gem.visible = not is_medkit
	$Label.visible = not is_medkit
	$Label.text = "%s\n%s" % [item.title, item.text]
	var for_gun := not item.add.is_empty() or not item.times.is_empty()
	var color := GUN_COLOR if for_gun else HEALTH_COLOR
	var material: StandardMaterial3D = $Visual/Gem.material_override.duplicate()
	material.albedo_color = color
	$Visual/Gem.material_override = material
	var ring: ShaderMaterial = $Ring.material_override.duplicate()
	ring.set_shader_parameter("tint", color)
	$Ring.material_override = ring


func _process(delta: float) -> void:
	_age += delta
	$Visual/Gem.rotate_y(delta * 2.0)
	$Visual/Medkit.position.y = 0.45 + 0.08 * sin(_age * 3.0)
	$Visual/Medkit.rotation.y = 0.3 * sin(_age * 1.7)
	if item != null and item.lasts > 0.0:
		$Ring.set_instance_shader_parameter("left", time_left / item.lasts)
		if time_left < BLINKS_FOR:
			_blink += delta * lerpf(7.0, 2.0, time_left / BLINKS_FOR) # faster and faster
			$Visual.visible = fmod(_blink, 1.0) < 0.6


func _physics_process(delta: float) -> void:
	for player: Player in get_tree().get_nodes_in_group("players"):
		var offset := player.global_position - global_position
		offset.y = 0.0
		if offset.length() <= REACH and player.is_alive() and player.can_take(item):
			player.take(item)
			Sounds.play("pickup")
			queue_free()
			return
	if item.lasts > 0.0:
		time_left -= delta
		if time_left <= 0.0:
			queue_free()
