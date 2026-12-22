extends Enemy
## Keeps its distance and fires at the nearest player when it can see them.

@export var damage := 2
@export var preferred_distance := 7.0
@export var fire_interval := 1.6
## Warning time between stopping to aim and firing.
@export var windup := 0.35
@export var bullet_speed := 9.0
@export var bullet_bounces := 1

var _cooldown := 0.0
var _windup_left := 0.0


func _act(target: Player, delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	var offset := target.global_position - global_position
	offset.y = 0.0
	_face(offset)

	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0:
			var bullets: Bullets = get_tree().get_first_node_in_group("bullets")
			bullets.fire(self, offset, bullet_speed, damage, bullet_bounces)
			$Visual.attack()
			_cooldown = fire_interval
		return

	var can_see := _can_see(target)
	if can_see and _cooldown == 0.0:
		_windup_left = windup
		_pulse(1.35, windup)
		return

	var gap := offset.length() - preferred_distance
	if can_see and absf(gap) < 1.0:
		return
	var toward := 1.0 if gap > 0.0 or not can_see else -1.0
	velocity = offset.normalized() * speed * toward
	move_and_slide()


func _can_see(target: Player) -> bool:
	var up := Vector3.UP * Bullets.HEIGHT
	var query := PhysicsRayQueryParameters3D.create(
			global_position + up, target.global_position + up, Bullets.WORLD_LAYER)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()
