class_name Lob
extends Node3D
## Something thrown over cover, such as a mortar shell or a pot. A mark on the floor shows where it
## will land and closes in as it falls. What happens then is up to whoever threw it: connect to
## `landed`. It can't be shot, and it is gone if the wave ends first.
##
## Each kind is a scene with this script, the thing itself under Visual, and a Mark lying flat.
## If the Mark's shader has an instance value called `progress`, it goes from 0 to 1.

signal landed(at: Vector3)

## Seconds in the air, which is also the warning.
@export var flies_for := 1.1
@export var height := 5.0
## Turns a second.
@export var spin := 1.0

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _age := 0.0

@onready var _mark: GeometryInstance3D = $Mark


## Throws one. `into` is usually the arena.
static func throw(scene: PackedScene, into: Node, from: Vector3, to: Vector3) -> Lob:
	var lob: Lob = scene.instantiate()
	lob._from = from
	lob._to = Vector3(to.x, 0.0, to.z)
	lob.position = lob._to
	into.add_child(lob)
	return lob


func _ready() -> void:
	add_to_group("lobs")
	_place()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= flies_for:
		landed.emit(global_position)
		queue_free()
		return
	_place()


func _place() -> void:
	var done := minf(_age / flies_for, 1.0)
	_mark.set_instance_shader_parameter("progress", done)
	$Visual.position = (_from - _to).lerp(Vector3.ZERO, done) + Vector3.UP * height * 4.0 * done * (1.0 - done)
	$Visual.rotation = Vector3(_age * spin * TAU, 0.0, _age * spin * 2.0)
