extends Shooter
## Plants its feet and fires a long stream, turning slowly after the player as it goes.

## In degrees a second, while firing.
@export var sweep_speed := 28.0

var _spinning := 0.0

@onready var _barrels: Node3D = $Visual.find_child("Barrels*", true, false)


func _act(target: Player, delta: float) -> void:
	super(target, delta)
	var busy := _windup_left > 0.0 or _shots_left > 0
	if _shots_left > 0:
		_turn_towards(_way_to(target), sweep_speed, delta)
	_spinning = move_toward(_spinning, 26.0 if busy else 0.0, delta * 30.0)
	_barrels.rotate_z(_spinning * delta)
