extends Node3D
## Moves a character's model: walking, aiming, recoil and falling over when killed.
## Finds the joints by name, so any model from assets/source/room/export_models.py works.
## A model without those joints, such as a plain shape, is left alone.

const MATERIAL := preload("res://assets/models/characters/characters.tres")
## Materials for the newer models, one file for each surface name.
const NEW_MATERIALS := "res://assets/materials/%s.tres"
const FLASH_TIME := 0.06
const FALL_TIME := 0.6
const BODY_STAYS := 5.0

## Replaces the usual model with a newer one. The joints must have the same names.
@export var model: PackedScene
## How far the body leans forward, in radians.
@export var lean := 0.1
## How fast the legs move for a given walking speed.
@export var stride := 4.2
## Where the muzzle flash appears, relative to the torso. Leave at zero for no gun.
@export var muzzle := Vector3.ZERO
@export var flash_color := Color.WHITE

var _owner: Node3D
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _thighs: Array[Node3D] = []
var _shins: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _forearms: Array[Node3D] = []
var _flash: MeshInstance3D
var _hip_height := 0.0
var _last_position := Vector3.ZERO
var _body_yaw := 0.0
var _step := randf() * TAU
var _moving := 0.0
var _action := 0.0
var _flash_left := 0.0
var _dead_for := -1.0


func _ready() -> void:
	_owner = get_parent()
	if model != null:
		_swap_model()
	_hips = _joint("*Hips")
	if _hips == null:
		set_physics_process(false)
		return
	_torso = _joint("*Torso")
	_head = _joint("*Head")
	_thighs = [_joint("*LThigh"), _joint("*RThigh")]
	_shins = [_joint("*LShin"), _joint("*RShin")]
	if _joint("*UpperArm") != null:
		_arms = [_joint("*UpperArm"), _joint("*UpperArm_001")]
		_forearms = [_joint("*Forearm"), _joint("*Forearm_001")]
	if model == null:
		for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = MATERIAL
	_hip_height = _hips.position.y
	_last_position = _owner.global_position
	_body_yaw = _owner.global_rotation.y
	if muzzle != Vector3.ZERO:
		_add_flash()
	for death in ["killed", "died"]:
		if _owner.has_signal(death) and not _owner.get("breaks_apart"):
			_owner.connect(death, _fall)


## Call when the character shoots or swipes.
func attack() -> void:
	_action = 1.0
	if _flash != null:
		_flash.show()
		_flash.rotation.z = randf() * TAU
		_flash_left = FLASH_TIME


func _physics_process(delta: float) -> void:
	_action = move_toward(_action, 0.0, delta * 5.0)
	_flash_left -= delta
	if _flash != null and _flash_left <= 0.0:
		_flash.hide()
	if _dead_for >= 0.0:
		_animate_fall(delta)
	else:
		_animate_walk(delta)


func _animate_walk(delta: float) -> void:
	var velocity := (_owner.global_position - _last_position) / delta
	velocity.y = 0.0
	_last_position = _owner.global_position
	var speed := minf(velocity.length(), 10.0)
	_moving = move_toward(_moving, minf(speed / 2.2, 1.0), delta * 8.0)

	# The legs follow the direction of travel while the chest keeps aiming.
	var aim := _owner.global_rotation.y
	var wanted := aim
	var forwards := 1.0
	if speed > 0.4:
		wanted = atan2(-velocity.x, -velocity.z)
		if absf(angle_difference(aim, wanted)) > 1.75:
			wanted += PI
			forwards = -1.0
	_body_yaw = lerp_angle(_body_yaw, wanted, 1.0 - exp(-12.0 * delta))
	var twist := clampf(angle_difference(_body_yaw, aim), -1.3, 1.3)
	_body_yaw = aim - twist
	rotation.y = -twist
	_step = fmod(_step + speed * delta * stride * forwards * 0.6, TAU)

	var bob := absf(cos(_step)) * 0.05 * _moving - 0.05
	_hips.position.y = _hip_height + bob
	_torso.rotation = Vector3(-lean * (0.6 + 0.5 * _moving) + _action * 0.08,
			twist, -sin(_step) * 0.05 * _moving)
	_head.rotation.x = lean * 0.7
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var swing := sin(_step + i * PI)
		var lift := cos(_step + i * PI)
		_thighs[i].rotation.x = swing * 0.78 * _moving + 0.12 * _moving - side * 0.13 * (1.0 - _moving)
		_shins[i].rotation.x = -maxf(0.0, lift) * 1.15 * _moving - 0.22 * _moving - 0.08
		if not _arms.is_empty():
			_arms[i].rotation = Vector3(0.75 - swing * 0.55 * _moving + _action * 0.9, 0.0, side * 0.22)
			_forearms[i].rotation.x = 0.75 - swing * 0.25 * _moving - _action * 0.5


## Leaves the body behind in the room, since the character itself is removed.
func _fall() -> void:
	_dead_for = 0.0
	scale = Vector3.ONE
	if _flash != null:
		_flash.hide()
	reparent.call_deferred(_owner.get_parent())
	reset_physics_interpolation.call_deferred()


func _animate_fall(delta: float) -> void:
	_dead_for += delta
	var fall := 1.0 - pow(1.0 - minf(_dead_for / FALL_TIME, 1.0), 3.0)
	rotation.x = fall * 1.5
	position.y = sin(fall * PI) * 0.18 + fall * 0.2 - maxf(_dead_for - BODY_STAYS, 0.0) * 0.5
	_torso.rotation = _torso.rotation.lerp(Vector3.ZERO, fall)
	_head.rotation = Vector3(-0.3, 0.5, 0.0) * fall
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_thighs[i].rotation = Vector3([0.5, 0.12][i], 0.0, side * 0.24) * fall
		_shins[i].rotation.x = [-0.9, -0.2][i] * fall
		if not _arms.is_empty():
			_arms[i].rotation = Vector3(0.3, 0.0, side * 1.3) * fall
			_forearms[i].rotation.x = 0.3 * fall
	if _dead_for > BODY_STAYS + 2.0:
		queue_free()


func _swap_model() -> void:
	if has_node("Model"):
		$Model.free()
	add_child(model.instantiate())
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var path := NEW_MATERIALS % mesh.mesh.surface_get_material(i).resource_name
			if ResourceLoader.exists(path):
				mesh.set_surface_override_material(i, load(path))


func _add_flash() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = flash_color
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	mesh.radial_segments = 4
	mesh.rings = 1
	mesh.material = material
	_flash = MeshInstance3D.new()
	_flash.mesh = mesh
	_flash.scale.z = 2.4
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash.position = muzzle
	_flash.hide()
	_torso.add_child(_flash)


func _joint(pattern: String) -> Node3D:
	return find_child(pattern, true, false) as Node3D
