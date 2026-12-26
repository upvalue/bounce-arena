class_name AbilityEffect
extends Node3D
## A flat shape on the fight that shows an ability at work, and removes itself. How each kind
## looks is in assets/effects/ability.gdshader. All pale violet: blue, yellow and red are bullets.

## The shader has the same list.
enum Kind { CHARGE, SHIELD, PULSE, LEAVE, ARRIVE, TRAIL }

const SCENE := "res://scenes/ability_effect.tscn"
const HEIGHT := 1.0

var _lasts := 1.0
var _age := 0.0
var _flash := 0.0
var _material: ShaderMaterial


## `radius` is in metres. A trail is that wide on each side, and goes to `to`.
static func add(parent: Node3D, kind: Kind, at: Vector3, radius: float, lasts: float,
		to := Vector3.INF) -> AbilityEffect:
	var effect: AbilityEffect = load(SCENE).instantiate()
	effect._lasts = lasts
	parent.add_child(effect)
	effect.global_position = Vector3(at.x, 0.05 if kind == Kind.CHARGE else HEIGHT, at.z)
	var visual: MeshInstance3D = effect.get_node("Visual")
	effect._material = visual.material_override.duplicate()
	visual.material_override = effect._material
	var reach := Vector2.ZERO if to == Vector3.INF else Vector2(to.x - at.x, to.z - at.z)
	effect._material.set_shader_parameter("kind", kind)
	effect._material.set_shader_parameter("radius", radius)
	effect._material.set_shader_parameter("reach", reach)
	effect._material.set_shader_parameter("seed", randf())
	effect.reset_physics_interpolation()
	return effect


func _process(delta: float) -> void:
	_age += delta
	if _age >= _lasts:
		queue_free()
		return
	_flash = maxf(_flash - delta * 6.0, 0.0)
	_material.set_shader_parameter("age", _age / _lasts)
	_material.set_shader_parameter("seconds", _age)
	_material.set_shader_parameter("flash", _flash)


## Lights up for a moment.
func flash() -> void:
	_flash = 1.0


## How much of the ring is filled, for one that shows waiting.
func set_amount(amount: float) -> void:
	_material.set_shader_parameter("amount", amount)
