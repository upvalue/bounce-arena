extends Enemy
## A mushroom rooted to the spot, which lobs pots of spores at wherever the player is standing.
## They fly over cover, so hiding doesn't help but moving does.

@export var fire_interval := 3.0
## Warning time before it lets go.
@export var windup := 0.45

var _cooldown := randf_range(0.5, 2.0)
var _windup_left := 0.0

@onready var _head: Node3D = $Visual.find_child("*Head", true, false)


func _act(target: Player, delta: float) -> void:
	var way := _way_to(target)
	_head.global_rotation.y = rotate_toward(_head.global_rotation.y, atan2(-way.x, -way.z), delta * 2.5)
	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_cooldown = fire_interval
			Poison.of(get_parent()).throw_pot(global_position + Vector3.UP * 1.4, target.global_position)
		return
	_cooldown -= delta
	if _cooldown <= 0.0:
		_windup_left = windup
		Sounds.play("enemy_warn")
		_pulse(1.3, windup)
