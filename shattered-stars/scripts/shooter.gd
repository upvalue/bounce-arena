class_name Shooter
extends Enemy
## Keeps its distance and shoots at the nearest player when it can see them. It stops to warn first,
## and its aim is fixed from then on, so stepping aside beats it.
## Most gunmen only need different numbers here, and a shot; see scripts/enemy_shot.gd.

@export var shot: EnemyShot
@export var preferred_distance := 7.0
## Between the last shot and the next warning.
@export var fire_interval := 1.6
## Warning time between stopping to aim and firing.
@export var windup := 0.35
## Shots one after another, along the same line.
@export var burst := 1
@export var burst_gap := 0.12
## Up to this far off target to either side, in degrees. Each shot is off by a different amount.
@export var wildness := 0.0
## In degrees a second. 0 always faces the player.
@export var turn_speed := 0.0

var _cooldown := randf_range(0.0, 0.8)
var _windup_left := 0.0
var _shots_left := 0


func _act(target: Player, delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_stop_warning()
			_shots_left = burst
			_cooldown = 0.0
		return
	if _shots_left > 0:
		if _cooldown == 0.0:
			_shots_left -= 1
			_cooldown = burst_gap if _shots_left > 0 else fire_interval
			_shoot()
		return

	var offset := _way_to(target)
	var facing := _turn_to(offset, delta)
	var can_see := _can_see(target)
	if can_see and facing and _cooldown == 0.0 and offset.length() < preferred_distance + 3.0 \
			and _start_warning():
		_windup_left = windup
		_pulse(1.0 + (hit_pulse - 1.0) * 1.4, windup)
		return

	var gap := offset.length() - preferred_distance
	if can_see and absf(gap) < 1.0:
		return
	_walk(offset if gap > 0.0 or not can_see else -offset, delta)


func _shoot() -> void:
	var off := deg_to_rad(randf_range(-wildness, wildness))
	_bullets().fire_shot(self, (-global_basis.z).rotated(Vector3.UP, off), shot)
	$Visual.attack()


## Returns true once it faces that way.
func _turn_to(way: Vector3, delta: float) -> bool:
	if turn_speed == 0.0:
		_face(way)
		return true
	return _turn_towards(way, turn_speed, delta, 0.2)
