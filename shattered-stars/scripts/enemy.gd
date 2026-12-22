class_name Enemy
extends CharacterBody3D
## Shared enemy behaviour. Each enemy type extends this and fills in _act().

signal killed

const HIT_RADIUS := 0.6

@export var speed := 3.5
@export var health := 3
## Seconds before this enemy starts to act.
@export var start_delay := 0.8


func _physics_process(delta: float) -> void:
	if start_delay > 0.0:
		start_delay -= delta
		return
	var target := _nearest_player()
	if target != null:
		_act(target, delta)


func is_alive() -> bool:
	return health > 0


func take_damage(amount: int) -> void:
	if not is_alive():
		return
	health -= amount
	if not is_alive():
		killed.emit()
		queue_free()
		return
	_pulse(1.25, 0.12)


func _act(_target: Player, _delta: float) -> void:
	pass


func _nearest_player() -> Player:
	var nearest: Player = null
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_alive() and (nearest == null
				or global_position.distance_squared_to(player.global_position)
				< global_position.distance_squared_to(nearest.global_position)):
			nearest = player
	return nearest


func _face(direction: Vector3) -> void:
	rotation.y = atan2(-direction.x, -direction.z)


func _pulse(size: float, duration: float) -> void:
	$Visual.scale = Vector3.ONE * size
	create_tween().tween_property($Visual, "scale", Vector3.ONE, duration)
