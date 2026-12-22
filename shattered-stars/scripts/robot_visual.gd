extends Node3D
## Moves a robot's legs or wheels as it goes, and leaves its wreck behind for a moment.
## Parts are found by name, and any that a model doesn't have are skipped.

@export var stride := 5.0
@export var wheel_radius := 0.41
## Seconds the wreck stays.
@export var wreck_stays := 2.0

var _distance := 0.0
var _last := Vector3.ZERO
var _owner: Node3D

@onready var _scuttlers := _parts(["LegsA", "LegsB"])
@onready var _legs := _parts(["LegL", "LegR"])
@onready var _wheels := _parts(["WheelL", "WheelR"])


func _ready() -> void:
	_owner = get_parent()
	_last = _owner.global_position
	if _owner.has_signal("killed"):
		_owner.killed.connect(_leave_wreck)


func _physics_process(_delta: float) -> void:
	var moved := _owner.global_position - _last
	_last = _owner.global_position
	var forward := -moved.dot(_owner.global_basis.z)
	_distance += moved.length()
	var swing := sin(_distance * stride)
	for i in _scuttlers.size():
		_scuttlers[i].rotation.y = swing * 0.35 * (1.0 if i == 0 else -1.0)
	for i in _legs.size():
		_legs[i].rotation.x = swing * 0.6 * (1.0 if i == 0 else -1.0)
	for wheel in _wheels:
		wheel.rotate_x(-forward / wheel_radius)
	if _scuttlers.is_empty() and _legs.is_empty() and _wheels.is_empty():
		position.y = absf(swing) * 0.08


## Call when it bites.
func attack() -> void:
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position:z", -0.25, 0.08)
	tween.tween_property(self, "position:z", 0.0, 0.15)


func _leave_wreck() -> void:
	set_physics_process(false)
	scale = Vector3.ONE
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "rotation:z", 0.5 if randf() < 0.5 else -0.5, 0.15).as_relative()
	tween.tween_interval(wreck_stays)
	tween.tween_property(self, "position:y", -1.5, 1.0)
	tween.tween_callback(queue_free)
	reparent.call_deferred(_owner.get_parent())
	reset_physics_interpolation.call_deferred()


func _parts(names: Array) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for part: String in names:
		var node := find_child(part + "*", true, false) as Node3D
		if node != null:
			found.append(node)
	return found
