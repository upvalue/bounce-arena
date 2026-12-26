class_name Enemy
extends CharacterBody3D
## Shared enemy behaviour. Each enemy type extends this and fills in _act().

signal killed

## The longest it steps sideways before trying the straight way again.
const SIDESTEP := 2.5
## Only this many can be about to shoot at the same moment, so there is always time to read them.
const MOST_WARNING := 4

## For `tough_above`: how many seconds of damage it looks at, and how strongly it cuts it, 0 to 1.
const TOUGH_OVER := 2.0
const TOUGHNESS := 0.4
## For `shows_damage`: how long it lights up, the soonest it does so again, and how many bits blow off.
const FLASH_LASTS := 0.05
const FLASH_EVERY := 0.12
const BITS := 10

@export var speed := 3.5
@export var health := 3
## How close a bullet must pass to hit.
@export var hit_radius := 0.6
## How much the model swells when hit.
@export var hit_pulse := 1.25
## Killing a boss ends the wave, and it has a health bar.
@export var boss := false
## For a boss: damage faster than this many a second counts for less and less, so that the strongest
## guns still win sooner but not at once. 0 for no such limit.
@export var tough_above := 0.0
## For a boss: lights up at each hit, and bits blow off it as its health goes down.
@export var shows_damage := false
## Breaks into pieces when killed; see scripts/wreckage.gd. Turn it off for one that dies another way.
@export var breaks_apart := true
## Stays where it is, so nothing can push it either.
@export var rooted := false
## Other scenes this one lets loose, such as helpers or lobbed shells, so they can be drawn once
## before play starts.
@export var brings: Array[PackedScene] = []
## Seconds before this enemy starts to act.
@export var start_delay := 0.8

var full_health := 0

## Any plates it carries, which its own shots pass through. They add themselves; see scripts/shield.gd.
var shields: Array[RID] = []

## Which way the last bullet pushed it, so its pieces fly that way.
var _push := Vector3.ZERO

## Damage a second lately, and the part of a point still owed. See `tough_above`.
var _damage_rate := 0.0
var _damage_owed := 0.0

var _flash_left := 0.0
var _flash_meshes: Array[MeshInstance3D] = []
static var _flash_material: StandardMaterial3D

var _stuck_for := 0.0
var _sidestep_left := 0.0
var _side := 1.0 if randf() < 0.5 else -1.0


func _enter_tree() -> void:
	full_health = maxi(full_health, health)


func _physics_process(delta: float) -> void:
	if not is_alive():
		return # killed this frame, and about to be removed
	_damage_rate *= exp(-delta / TOUGH_OVER)
	_fade_flash(delta)
	if start_delay > 0.0:
		start_delay -= delta
		return
	var target := _nearest_player()
	if target != null:
		_act(target, delta)


func is_alive() -> bool:
	return health > 0


func take_damage(amount: int) -> void:
	if not is_alive():
		return
	if shows_damage:
		_show_damage(amount)
	health -= amount
	if not is_alive():
		Sounds.play("boss_death" if boss else "enemy_death", _pitch())
		if breaks_apart:
			_break_apart()
		killed.emit()
		queue_free()
		return
	_pulse(hit_pulse, 0.12)


func _show_damage(amount: int) -> void:
	if ceili(BITS * health / float(full_health)) > ceili(BITS * (health - amount) / float(full_health)):
		var side := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * hit_radius * 0.7
		Wreckage.of(get_parent()).burst(global_position + side + Vector3.UP, 1.2)
	if _flash_left > 0.0:
		return
	_flash_left = FLASH_EVERY
	if _flash_material == null:
		_flash_material = StandardMaterial3D.new()
		_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flash_material.albedo_color = Color(1.0, 0.95, 0.85, 0.35)
	_flash_meshes.assign($Visual.find_children("*", "MeshInstance3D", true, false))
	for mesh in _flash_meshes:
		mesh.material_overlay = _flash_material


func _fade_flash(delta: float) -> void:
	_flash_left -= delta
	if _flash_left > FLASH_EVERY - FLASH_LASTS or _flash_meshes.is_empty():
		return
	for mesh: Variant in _flash_meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = null
	_flash_meshes.clear()


## Works out how much of some damage counts, for an enemy that is `tough_above` some rate.
func _toughen(amount: int) -> int:
	if tough_above <= 0.0:
		return amount
	_damage_rate += amount / TOUGH_OVER
	_damage_owed += amount * minf(pow(tough_above / _damage_rate, TOUGHNESS), 1.0)
	var counts := floori(_damage_owed)
	_damage_owed -= counts
	return counts


## A bullet hit at this spot.
func take_bullet(amount: int, at: Vector3) -> void:
	_push = global_position - at
	_push.y = 0.0
	_push = _push.normalized()
	take_damage(_toughen(amount))
	_push = Vector3.ZERO


## A bomb went off nearby.
func take_blast(amount: int) -> void:
	take_damage(amount)


## Big enemies sound deeper than small ones.
func _pitch() -> float:
	return 1.0 if boss else clampf(sqrt(0.6 / hit_radius), 0.75, 1.3)


func _break_apart() -> void:
	var wreckage := Wreckage.of(get_parent())
	var size := Wreckage.size_for(hit_radius)
	if boss:
		wreckage.shatter_slowly($Visual, size, Vector2(hit_radius * 0.8, hit_radius))
	else:
		wreckage.shatter($Visual, size, _push)


## Stops it doing anything for a moment.
func hold_up(seconds: float) -> void:
	start_delay = maxf(start_delay, seconds)


func _act(_target: Player, _delta: float) -> void:
	pass


## Which way to walk to reach someone.
func _way_to(target: Player) -> Vector3:
	var offset := target.global_position - global_position
	offset.y = 0.0
	return offset


## Walks in a direction, and steps sideways when something is in the way until it's past it.
func _walk(direction: Vector3, delta: float) -> void:
	var way := direction.normalized()
	if _sidestep_left > 0.0:
		_sidestep_left -= delta
		if _sidestep_left < SIDESTEP - 0.3 and not test_move(global_transform, way * 0.8):
			_sidestep_left = 0.0
		way = way.rotated(Vector3.UP, _side * PI / 2.0)
	var from := global_position
	velocity = way * speed
	move_and_slide()
	if from.distance_to(global_position) > speed * delta * 0.3:
		_stuck_for = 0.0
		return
	_stuck_for += delta
	if _stuck_for > 0.3:
		_stuck_for = 0.0
		if _sidestep_left > 0.0:
			_side = -_side # that side is blocked too
		_sidestep_left = SIDESTEP


func _nearest_player() -> Player:
	var nearest: Player = null
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_alive() and (nearest == null
				or global_position.distance_squared_to(player.global_position)
				< global_position.distance_squared_to(nearest.global_position)):
			nearest = player
	return nearest


func _can_see(target: Player) -> bool:
	var up := Vector3.UP * Bullets.HEIGHT
	var query := PhysicsRayQueryParameters3D.create(
			global_position + up, target.global_position + up, Bullets.WORLD_LAYER)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _bullets() -> Bullets:
	return get_tree().get_first_node_in_group("bullets")


## For gunmen: asks to start warning, and is refused while enough others are.
## Call _stop_warning() once it fires.
func _start_warning() -> bool:
	if get_tree().get_nodes_in_group("warning").size() >= MOST_WARNING:
		return false
	add_to_group("warning")
	Sounds.play("enemy_warn")
	return true


func _stop_warning() -> void:
	remove_from_group("warning")


func _face(direction: Vector3) -> void:
	rotation.y = atan2(-direction.x, -direction.z)


## Returns true once it faces that way, or nearly. The speed is in degrees a second.
func _turn_towards(way: Vector3, degrees: float, delta: float, nearly := 0.06) -> bool:
	var wanted := atan2(-way.x, -way.z)
	rotation.y = rotate_toward(rotation.y, wanted, deg_to_rad(degrees) * delta)
	return absf(angle_difference(rotation.y, wanted)) < nearly


func _pulse(size: float, duration: float) -> void:
	$Visual.scale = Vector3.ONE * size
	create_tween().tween_property($Visual, "scale", Vector3.ONE, duration)
