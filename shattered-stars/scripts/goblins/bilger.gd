extends Enemy
## Walks up with a hose and sprays a cone that poisons the player. The tank on its back is its weak
## spot: hits from behind do three times the damage, which a bounced shot can manage from the front.

const TANK_DAMAGE := 3

@export var sprays_within := 3.6
## Warning time, standing still, before it sprays.
@export var windup := 0.6
@export var sprays_for := 1.1
@export var rests_for := 1.4
## How fast the spray follows the player, in degrees a second.
@export var turn_speed := 45.0

var _windup_left := 0.0
var _spray_left := 0.0
var _rest_left := 0.0

@onready var _spray: PoisonSpray = $Spray
@onready var _tank: Node3D = $Visual.find_child("*Tank", true, false)


func _ready() -> void:
	killed.connect(func() -> void: Poison.of(get_parent()).add_pool(global_position))


func take_bullet(amount: int, at: Vector3) -> void:
	var from_behind := (global_transform.affine_inverse() * at).z > 0.2
	if from_behind and _tank != null:
		_tank.scale = Vector3.ONE * 1.35
		create_tween().tween_property(_tank, "scale", Vector3.ONE, 0.15)
	super(amount * TANK_DAMAGE if from_behind else amount, at)


## Cuts off the spray, or the warning of one.
func hold_up(seconds: float) -> void:
	super(seconds)
	if _windup_left > 0.0 or _spray_left > 0.0:
		_windup_left = 0.0
		_spray_left = 0.0
		_rest_left = rests_for
		$Visual.position.x = 0.0
		_spray.stop()


func _act(target: Player, delta: float) -> void:
	var offset := _way_to(target)
	if _windup_left > 0.0:
		_windup_left -= delta
		$Visual.position.x = randf_range(-0.04, 0.04)
		if _windup_left <= 0.0:
			$Visual.position.x = 0.0
			_spray_left = sprays_for
			_spray.start()
		return
	if _spray_left > 0.0:
		_spray_left -= delta
		_turn_towards(offset, turn_speed, delta)
		if _spray_left <= 0.0:
			_spray.stop()
			_rest_left = rests_for
		return
	_rest_left = maxf(_rest_left - delta, 0.0)
	_turn_towards(offset, 230.0, delta)
	if offset.length() > sprays_within * 0.8 or not _can_see(target):
		_walk(offset, delta)
	if _rest_left == 0.0 and offset.length() < sprays_within and _can_see(target) \
			and offset.angle_to(-global_basis.z) < 0.3:
		_windup_left = windup
		Sounds.play("enemy_warn")
		_pulse(1.25, windup)
