class_name Enemy
extends CharacterBody3D
## Shared enemy behaviour. Each enemy type extends this and fills in _act().

signal killed

@export var speed := 3.5
@export var health := 3
## How close a bullet must pass to hit.
@export var hit_radius := 0.6
## Seconds before this enemy starts to act.
@export var start_delay := 0.8

var _stuck_for := 0.0
var _sidestep_left := 0.0
var _side := 1.0 if randf() < 0.5 else -1.0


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


## Which way to walk to reach someone.
func _way_to(target: Player) -> Vector3:
	var offset := target.global_position - global_position
	offset.y = 0.0
	return offset


## Walks in a direction, and steps sideways for a moment when something is in the way.
func _walk(direction: Vector3, delta: float) -> void:
	var way := direction.normalized()
	if _sidestep_left > 0.0:
		_sidestep_left -= delta
		way = way.rotated(Vector3.UP, _side * PI / 2.0)
	var from := global_position
	velocity = way * speed
	move_and_slide()
	if from.distance_to(global_position) > speed * delta * 0.3:
		_stuck_for = 0.0
		return
	_stuck_for += delta
	if _stuck_for > 0.3:
		_stuck_for = 0.0
		if _sidestep_left > 0.0:
			_side = -_side # that side is blocked too
		_sidestep_left = 0.7


func _nearest_player() -> Player:
	var nearest: Player = null
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_alive() and (nearest == null
				or global_position.distance_squared_to(player.global_position)
				< global_position.distance_squared_to(nearest.global_position)):
			nearest = player
	return nearest


func _can_see(target: Player) -> bool:
	var up := Vector3.UP * Bullets.HEIGHT
	var query := PhysicsRayQueryParameters3D.create(
			global_position + up, target.global_position + up, Bullets.WORLD_LAYER)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _face(direction: Vector3) -> void:
	rotation.y = atan2(-direction.x, -direction.z)


func _pulse(size: float, duration: float) -> void:
	$Visual.scale = Vector3.ONE * size
	create_tween().tween_property($Visual, "scale", Vector3.ONE, duration)
