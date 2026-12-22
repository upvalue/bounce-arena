class_name Player
extends CharacterBody3D

signal health_changed(health: int)
signal died

const HIT_RADIUS := 0.45

@export var speed := 7.0
@export var acceleration := 60.0
@export var fire_interval := 0.22
@export var bullet_speed := 14.0
@export var bullet_damage := 1
@export var bullets_per_shot := 1
## Several bullets fan out evenly across this angle. A single one strays at random within it.
@export var spread_degrees := 0.0
## Below 0 uses the room's own limit.
@export var bullet_bounces := -1
@export var max_health := 10
@export var hit_immunity := 0.5

var health: int
var _fire_cooldown := 0.0
var _immunity_left := 0.0
# Whichever device was touched last decides how aiming works.
var _using_mouse := true


func _ready() -> void:
	health = max_health


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_set_using_mouse(true)
	elif event is InputEventMouseMotion and not event.relative.is_zero_approx():
		_set_using_mouse(true)
	elif event is InputEventJoypadButton:
		_set_using_mouse(false)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.3:
		_set_using_mouse(false)


func _physics_process(delta: float) -> void:
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	_immunity_left = maxf(_immunity_left - delta, 0.0)

	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var wanted := Vector3(move.x, 0.0, move.y) * speed
	velocity = velocity.move_toward(wanted, acceleration * delta)
	move_and_slide()

	var aim := _aim_direction(wanted)
	if not aim.is_zero_approx():
		rotation.y = atan2(-aim.x, -aim.z)

	if Input.is_action_pressed("shoot") and _fire_cooldown == 0.0:
		_shoot()


func use_loadout(loadout: Loadout) -> void:
	fire_interval = loadout.fire_interval
	bullet_speed = loadout.bullet_speed
	bullet_damage = loadout.bullet_damage
	bullets_per_shot = loadout.bullets_per_shot
	spread_degrees = loadout.spread_degrees
	bullet_bounces = loadout.bounces
	_fire_cooldown = minf(_fire_cooldown, fire_interval)


func set_health(value: int) -> void:
	health = clampi(value, 0, max_health)
	health_changed.emit(health)


func is_alive() -> bool:
	return health > 0


func take_damage(amount: int) -> void:
	if not is_alive() or _immunity_left > 0.0 or DebugOptions.no_damage:
		return
	_immunity_left = hit_immunity
	set_health(health - amount)
	if health == 0:
		hide()
		$AimLine.set_physics_process(false)
		$AimLine.hide()
		set_physics_process(false)
		$Shape.set_deferred("disabled", true)
		died.emit()


## Right stick first, then the mouse, then (on a gamepad) the direction of travel.
func _aim_direction(move_direction: Vector3) -> Vector3:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if not stick.is_zero_approx():
		return Vector3(stick.x, 0.0, stick.y)
	if not _using_mouse:
		return move_direction

	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector3.ZERO
	var mouse := get_viewport().get_mouse_position()
	var gun_plane := Plane(Vector3.UP, global_position.y + Bullets.HEIGHT)
	var point: Variant = gun_plane.intersects_ray(
			camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if point == null:
		return Vector3.ZERO
	var direction: Vector3 = point - global_position
	direction.y = 0.0
	return direction


func _shoot() -> void:
	_fire_cooldown = fire_interval
	var bullets: Bullets = get_tree().get_first_node_in_group("bullets")
	for i in bullets_per_shot:
		var across := randf() if bullets_per_shot == 1 else i / float(bullets_per_shot - 1)
		var angle := deg_to_rad(spread_degrees) * (across - 0.5)
		bullets.fire(self, (-global_basis.z).rotated(Vector3.UP, angle),
				bullet_speed, bullet_damage, bullet_bounces)
	$Visual.attack()


func _set_using_mouse(value: bool) -> void:
	if value == _using_mouse:
		return
	_using_mouse = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_HIDDEN
