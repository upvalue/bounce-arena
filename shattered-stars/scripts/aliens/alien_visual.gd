extends Node3D
## Moves an alien's model: legs, breathing sacs, and a bob for those without legs.
## Parts are found by name, and any that a model doesn't have are skipped.

@export var stride := 5.0
## Turns all the time, in turns a second. Only for show.
@export var spin := 0.0

var _walked := 0.0
var _time := randf() * 10.0
var _last := Vector3.ZERO
var _lunge := 0.0

@onready var _legs := _parts(["LegsA", "LegsB"])
@onready var _sacs := _parts(["Sac", "SacL", "SacR"])


func _ready() -> void:
	_last = global_position


func _process(delta: float) -> void:
	_time += delta
	_walked += _last.distance_to(global_position)
	_last = global_position
	var step := _walked * stride
	for i in _legs.size():
		_legs[i].rotation.y = sin(step + i * PI) * 0.12
		_legs[i].rotation.x = maxf(0.0, cos(step + i * PI)) * 0.06
	for i in _sacs.size():
		_sacs[i].scale = Vector3.ONE * (1.0 + 0.04 * sin(_time * 2.5 + i * PI))
	if spin != 0.0:
		rotation.y += spin * TAU * delta
	elif _legs.is_empty():
		position.y = absf(sin(step)) * 0.06
		rotation.z = sin(step) * 0.12
	_lunge = move_toward(_lunge, 0.0, delta * 2.0)
	position.z = -_lunge


## Call when it bites.
func attack() -> void:
	_lunge = 0.3


func _parts(names: Array) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for part: String in names:
		var node := find_child(part, true, false) as Node3D
		if node != null:
			found.append(node)
	return found
