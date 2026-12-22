extends Node3D
## Spins the floor scrubber's saws.

## In turns a second.
const SPIN := 1.5
const ATTACK_SPIN := 6.0

var _spin := SPIN

@onready var _saws: Array[Node] = find_children("Saw?", "Node3D", true, false)


func _process(delta: float) -> void:
	_spin = move_toward(_spin, SPIN, delta * 8.0)
	for i in _saws.size():
		_saws[i].rotate_y(_spin * TAU * delta * (1.0 if i == 0 else -1.0))


## Call when it hits someone.
func attack() -> void:
	_spin = ATTACK_SPIN
