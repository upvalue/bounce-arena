extends Node3D
## Spins the floor scrubber's saws, and leaves its wreck behind for a few seconds.

## In turns a second.
const SPIN := 1.5
const ATTACK_SPIN := 6.0

var _spin := SPIN

@onready var _saws: Array[Node] = find_children("Saw?", "Node3D", true, false)


func _ready() -> void:
	get_parent().killed.connect(_leave_wreck)


func _process(delta: float) -> void:
	_spin = move_toward(_spin, SPIN, delta * 8.0)
	for i in _saws.size():
		_saws[i].rotate_y(_spin * TAU * delta * (1.0 if i == 0 else -1.0))


## Call when it hits someone.
func attack() -> void:
	_spin = ATTACK_SPIN


func _leave_wreck() -> void:
	set_process(false)
	scale = Vector3.ONE
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "rotation:z", 0.35, 0.2).as_relative()
	tween.tween_interval(3.0)
	tween.tween_property(self, "position:y", -1.5, 1.5)
	tween.tween_callback(queue_free)
	reparent.call_deferred(get_parent().get_parent())
	reset_physics_interpolation.call_deferred()
