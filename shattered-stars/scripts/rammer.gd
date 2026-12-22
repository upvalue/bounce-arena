class_name Rammer
extends Enemy
## Turns to face the player, warns, then charges in a straight line until it hits a wall,
## which stuns it. Its direction is fixed once it starts to warn, so stepping aside beats it.

enum State { ROAM, AIM, WARN, CHARGE, STUNNED }

@export var damage := 2
## In degrees a second.
@export var turn_speed := 150.0
@export var windup := 0.6
@export var charge_speed := 14.0
@export var stunned_for := 1.2
## Charges in a row before it rests.
@export var charges := 1
@export var rest := 0.8
## Half its width and length. Touching this while it charges hurts.
@export var half_size := Vector2(0.65, 0.9)

var state := State.AIM
var _left := 0.0
var _charges_left := 0
var _has_hit := false
var _walks_through := 0

@onready var _ram: Node3D = $Visual.find_child("Ram*", true, false)
@onready var _ram_at := _ram.position.z if _ram != null else 0.0


func _act(target: Player, delta: float) -> void:
	if not is_alive():
		return
	_left -= delta
	match state:
		State.ROAM:
			_roam(target, delta)
			if _left <= 0.0:
				state = State.AIM
		State.AIM:
			_aim(target, delta)
		State.WARN:
			$Visual.position.x = randf_range(-0.04, 0.04)
			if _left <= 0.0:
				_start_charge()
		State.CHARGE:
			_charge(target, delta)
		State.STUNNED:
			$Visual.rotation.y = sin(_left * 30.0) * 0.04
			if _left <= 0.0:
				_recover()


## What it does while resting.
func _roam(target: Player, delta: float) -> void:
	_turn_towards(target.global_position - global_position, delta)
	_walk(_way_to(target), delta)


func _aim(target: Player, delta: float) -> void:
	var offset := target.global_position - global_position
	var facing := _turn_towards(offset, delta)
	if not _can_see(target):
		_walk(_way_to(target), delta)
	elif facing:
		_warn()


## Holds still for a moment, with its direction fixed.
func _warn() -> void:
	if _charges_left == 0:
		_charges_left = charges
	state = State.WARN
	Sounds.play("enemy_warn", 0.8)
	_left = windup
	_pulse(1.0 + (hit_pulse - 1.0) * 1.4, windup)
	_slide_ram(0.35, windup * 0.8)


func _start_charge() -> void:
	$Visual.position.x = 0.0
	state = State.CHARGE
	_left = 3.0
	_has_hit = false
	_walks_through = collision_mask
	collision_mask = Bullets.WORLD_LAYER # knocks past everyone else
	_slide_ram(-0.15, 0.08)


func _charge(target: Player, delta: float) -> void:
	var from := global_position
	velocity = -global_basis.z * charge_speed
	move_and_slide()
	if not _has_hit and _touches(target):
		_has_hit = true
		target.take_damage(damage)
		var side := signf((global_transform.affine_inverse() * target.global_position).x)
		target.push(global_basis.x * (side if side != 0.0 else 1.0) * 12.0)
	if _is_stopped(from.distance_to(global_position) < charge_speed * delta * 0.5) or _left <= 0.0:
		state = State.STUNNED
		_charges_left -= 1
		_left = stunned_for if _charges_left == 0 else 0.35
		_slide_ram(0.0, 0.2)


## Whether the charge ends here. `held_up` means it barely moved.
func _is_stopped(held_up: bool) -> bool:
	return held_up


func _recover() -> void:
	$Visual.rotation.y = 0.0
	collision_mask = _walks_through
	if _charges_left > 0:
		state = State.AIM
	else:
		state = State.ROAM
		_left = rest


func _touches(target: Player) -> bool:
	var local := global_transform.affine_inverse() * target.global_position
	return absf(local.x) < half_size.x + target.hit_radius \
			and absf(local.z) < half_size.y + target.hit_radius


## Returns true once it faces that way.
func _turn_towards(way: Vector3, delta: float) -> bool:
	var wanted := atan2(-way.x, -way.z)
	rotation.y = rotate_toward(rotation.y, wanted, deg_to_rad(turn_speed) * delta)
	return absf(angle_difference(rotation.y, wanted)) < 0.06


func _slide_ram(by: float, seconds: float) -> void:
	if _ram != null:
		create_tween().tween_property(_ram, "position:z", _ram_at + by, seconds)
