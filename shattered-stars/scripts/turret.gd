class_name Turret
extends Enemy
## Stays put, turns to follow the nearest player and fires short bursts.
## Its aim is fixed once it starts to warn, so moving away beats it.
## The model under Visual needs a part named Head, which turns. It should face -Z.
## Guns named Barrels inside Head slide back with each shot.

@export var damage := 1
## In degrees a second.
@export var turn_speed := 110.0
@export var fire_interval := 1.8
## Warning time between aiming and the first shot.
@export var windup := 0.45
@export var burst := 3
@export var burst_gap := 0.14
@export var bullet_speed := 8.5
@export var bullet_bounces := 1

var _cooldown := 0.0
var _windup_left := 0.0
var _shots_left := 0
var _aim := 0.0

@onready var _head: Node3D = $Visual.find_child("*Head", true, false)
@onready var _barrels: Node3D = _head.find_child("*Barrels", true, false)
@onready var _barrels_at := _barrels.position.z if _barrels != null else 0.0


func _ready() -> void:
	_aim = _head.global_rotation.y
	killed.connect(_leave_wreck)


func _act(target: Player, delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_shots_left = burst
			_cooldown = 0.0
		return
	if _shots_left > 0:
		if _cooldown == 0.0:
			_shoot()
		return

	var offset := target.global_position - global_position
	var wanted := atan2(-offset.x, -offset.z)
	_aim = rotate_toward(_aim, wanted, deg_to_rad(turn_speed) * delta)
	_head.global_rotation.y = _aim
	if _cooldown == 0.0 and absf(angle_difference(_aim, wanted)) < 0.05 and _can_see(target):
		_windup_left = windup
		_pulse(1.35, windup)


func _shoot() -> void:
	_shots_left -= 1
	_cooldown = burst_gap if _shots_left > 0 else fire_interval
	var bullets: Bullets = get_tree().get_first_node_in_group("bullets")
	bullets.fire(self, Vector3(-sin(_aim), 0.0, -cos(_aim)), bullet_speed, damage, bullet_bounces)
	if _barrels != null:
		_barrels.position.z = _barrels_at + 0.15
		create_tween().tween_property(_barrels, "position:z", _barrels_at, 0.1)


## Leaves the broken turret in the room for a few seconds, since the enemy itself is removed.
func _leave_wreck() -> void:
	var wreck: Node3D = $Visual
	wreck.scale = Vector3.ONE
	var tween := wreck.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_head, "rotation:x", -0.5, 0.25)
	tween.parallel().tween_property(_head, "rotation:z", 0.35, 0.25)
	tween.tween_interval(3.0)
	tween.tween_property(wreck, "position:y", -2.0, 1.5)
	tween.tween_callback(wreck.queue_free)
	wreck.reparent.call_deferred(get_parent())
