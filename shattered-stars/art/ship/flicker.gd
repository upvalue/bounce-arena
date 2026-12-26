extends OmniLight3D
## A lamp that is failing. Dips at random, never flashes fully on and off.

@export_range(0.0, 1.0) var unsteady := 0.5

var _full := 0.0
var _wanted := 1.0
var _left := 0.0


func _ready() -> void:
	_full = light_energy


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = randf_range(0.04, 0.12) if randf() < 0.4 else randf_range(0.4, 2.5)
		_wanted = 1.0 - unsteady * randf() if _left < 0.13 else 1.0
	light_energy = lerpf(light_energy, _full * _wanted, minf(1.0, delta * 30.0))
