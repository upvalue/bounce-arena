extends Shooter
## Stays at the back and lobs shells over cover at where the player is standing. Each bursts into
## a ring of pellets where it lands.

## `brings` holds the shell.
@export var pellets := 12

@onready var _tube: Node3D = $Visual.find_child("Tube*", true, false)
@onready var _tube_at := _tube.position.y
@onready var _muzzle: Node3D = $Visual.find_child("Muzzle*", true, false)


## It shoots over things, so it doesn't need to see.
func _can_see(_target: Player) -> bool:
	return true


func _shoot() -> void:
	var target := _nearest_player()
	if target == null:
		return
	var bullets := _bullets()
	var ring := shot
	var count := pellets
	var shell := Lob.throw(brings[0], get_parent(), _muzzle.global_position, target.global_position)
	# It may be dead by the time the shell lands.
	shell.landed.connect(func(at: Vector3) -> void:
		Sounds.play("bomb_blast", 1.4)
		bullets.fire_ring(null, count, ring, at, randf() * TAU))
	_tube.position.y = _tube_at - 0.25
	create_tween().tween_property(_tube, "position:y", _tube_at, 0.4)
	$Visual.attack()
