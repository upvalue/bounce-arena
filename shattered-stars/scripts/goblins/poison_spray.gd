class_name PoisonSpray
extends Node3D
## A cone of poison from a nozzle, pointing the same way as this node. It poisons the player.
## Cover stops it.

## The model is this long at scale 1.
const LENGTH := 4.0
## Half its width, in radians.
const HALF_ANGLE := 0.44

@export var reach := LENGTH

var _strength := 0.0
var _on := false

@onready var _mist: MeshInstance3D = $Visual/Model


func _ready() -> void:
	scale = Vector3(reach / LENGTH, 1.0, reach / LENGTH)
	_show()


func start() -> void:
	_on = true


func stop() -> void:
	_on = false


func _physics_process(delta: float) -> void:
	var was := _strength
	_strength = move_toward(_strength, 1.0 if _on else 0.0, delta * 5.0)
	if was != _strength:
		_show()
	if _strength < 1.0:
		return
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_alive() and _covers(player):
			var enemy := owner as Enemy
			Poison.of(enemy.get_parent()).infect(player)


func _show() -> void:
	_mist.visible = _strength > 0.0
	_mist.set_instance_shader_parameter("strength", _strength)


func _covers(player: Player) -> bool:
	var offset := player.global_position - global_position
	offset.y = 0.0
	var ahead := -global_basis.z.normalized()
	if offset.length() > reach + player.hit_radius * 0.5:
		return false
	return ahead.angle_to(offset) < HALF_ANGLE and (owner as Enemy)._can_see(player)
