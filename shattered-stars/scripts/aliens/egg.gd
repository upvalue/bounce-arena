class_name Egg
extends Enemy
## Sits still, beating faster and faster, then opens and lets out hatchlings. Killed first, it lets
## out none. When the arena is full it waits.

@export var hatches_after := 6.0
@export var holds := 3
## How long it stands open before anything comes out.
@export var opens_for := 0.5
## Times the usual speed of what comes out.
@export var young_speed := 1.0

var _age := 0.0
var _beat := randf() * TAU

@onready var _petals: Array[Node3D] = [
		$Visual.find_child("Petal1", true, false), $Visual.find_child("Petal2", true, false),
		$Visual.find_child("Petal3", true, false)]
@onready var _yolk: Node3D = $Visual.find_child("Yolk", true, false)


func _ready() -> void:
	rotation.y = randf() * TAU


## It hatches whether or not there is anyone to chase.
func _physics_process(delta: float) -> void:
	if not is_alive():
		return
	_age += delta
	var arena := get_parent() as Arena
	if _age > hatches_after - opens_for and arena != null and not arena.has_room():
		_age = hatches_after - opens_for
	if _age >= hatches_after:
		_hatch()
		return
	var ripe := clampf(_age / hatches_after, 0.0, 1.0)
	_beat += delta * lerpf(4.0, 22.0, ripe * ripe)
	_yolk.scale = Vector3.ONE * (1.0 + 0.09 * sin(_beat))
	var opening := clampf((_age - hatches_after + opens_for) / opens_for, 0.0, 1.0)
	_open(0.05 * ripe * (1.0 + sin(_beat)) + opening * 0.85)


func _hatch() -> void:
	health = 0 # nothing can hit the empty shell
	var turned := randf() * TAU
	for i in holds:
		var way := Vector3.FORWARD.rotated(Vector3.UP, turned + TAU * i / holds)
		var young := Brood.let_loose(self, brings[0], global_position + way * 0.7)
		if young != null:
			young.start_delay = 0.4
			young.speed *= young_speed
			young.rotation.y = atan2(-way.x, -way.z)
	_yolk.hide()
	var tween := create_tween()
	tween.tween_interval(0.6)
	tween.tween_property($Visual, "scale", Vector3(1.0, 0.02, 1.0), 0.5)
	tween.tween_callback(queue_free)


func _open(amount: float) -> void:
	for petal in _petals:
		petal.rotation.x = -1.3 * amount
