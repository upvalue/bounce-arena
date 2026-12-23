class_name Broadside
extends Enemy
## The raiders' boss: a gun wagon that never stops driving. Six guns on a ring fire all round it,
## and two cannons on top follow the player. Its engine at the back takes double.
##   Rings       the guns fire together, and the ring turns a little between volleys
##   Spiral      the ring spins and fires all the time, changing direction now and then. From here
##               on it drives straight over the cover
##   Everything  the captain is thrown off, half the guns jam, the rest go faster, and the cannons'
##               shells burst against walls

enum Stage { RINGS, SPIRAL, EVERYTHING }

const ENGINE_DAMAGE := 2
const BLAST_DAMAGE := 5
## Room it keeps around its middle when driving.
const DRIVING_RADIUS := 2.2
## Its guns fall silent for this long between stages.
const LULL := 1.5
## The fewest helpers it wants before sending for more.
const ENOUGH_HELPERS := 6

## In degrees a second.
@export var turn_speed := 35.0

@export_group("Ring")
@export var ring_shot: EnemyShot
@export var volley_every := 1.5
## How far the ring turns between volleys, in degrees.
@export var volley_turn := 15.0
@export var spiral_shot: EnemyShot
@export var spiral_every := 0.26
## In degrees a second. Twice as fast in the last stage.
@export var spiral_speed := 35.0
## It changes direction this often, and stops firing for a moment as a warning.
@export var turns_back_every := 8.0
@export var turn_back_pause := 0.6

@export_group("Cannons")
@export var shell: EnemyShot
@export var shells_every := 4.5
@export var shell_warning := 0.7
@export var shell_bursts := 6

@export_group("Helpers")
## `brings` holds the helper for the first stage, then the one for the rest.
@export var helpers_every := 20.0
@export var helpers_at_once := 2

var stage := Stage.RINGS
var _ring_left := 1.0
var _ring_way := 1.0
var _turn_back_left := 0.0
var _cannons_left := 3.0
var _helpers_left := 8.0
var _goal := Vector3.INF
var _paths: WidePaths
var _line: WarningLine

@onready var _ring: Node3D = $Visual.find_child("Ring", true, false)
@onready var _cannons: Node3D = $Visual.find_child("Cannons", true, false)
@onready var _engine: Node3D = $Visual.find_child("Engine", true, false)
@onready var _guns: Array[Node] = _ring.find_children("Muzzle*", "", true, false)
@onready var _cannon_ends: Array[Node] = _cannons.find_children("Muzzle*", "", true, false)


func _ready() -> void:
	_line = WarningLine.new()
	add_child(_line)


func take_bullet(amount: int, at: Vector3) -> void:
	var from_behind := (global_transform.affine_inverse() * at).z > 1.0
	if from_behind:
		_engine.scale = Vector3.ONE * 1.3
		create_tween().tween_property(_engine, "scale", Vector3.ONE, 0.15)
	super(amount * ENGINE_DAMAGE if from_behind else amount, at)


func take_blast(_amount: int) -> void:
	take_damage(BLAST_DAMAGE)


func _act(target: Player, delta: float) -> void:
	_change_stage()
	_drive(delta)
	_ring_left -= delta
	if stage == Stage.RINGS:
		_fire_volleys()
	else:
		_fire_spiral(delta)
	_use_cannons(target, delta)
	_send_for_helpers(delta)


func _change_stage() -> void:
	var left := health / float(full_health)
	var next := Stage.EVERYTHING if left < 0.3 else Stage.SPIRAL if left < 0.65 else Stage.RINGS
	if next == stage:
		return
	stage = next
	_ring_left = LULL
	_turn_back_left = turns_back_every
	_pulse(1.08, 0.4)
	Wreckage.of(get_parent()).burst(_ring.global_position, 1.5)
	if stage == Stage.EVERYTHING:
		_throw_captain()


func _throw_captain() -> void:
	var captain: Node3D = $Visual.find_child("Captain", true, false)
	if captain == null:
		return
	var arena := get_parent()
	captain.reparent(arena)
	var lands := captain.global_position + global_basis.z * 3.5
	if arena is Arena:
		lands = arena.inside(lands, 1.0)
	lands.y = 0.3
	var tween := captain.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(captain, "global_position:y", 3.5, 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(captain, "global_position:y", lands.y, 0.4).set_ease(Tween.EASE_IN)
	var across := captain.create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	across.tween_property(captain, "global_position:x", lands.x, 0.7)
	across.tween_property(captain, "global_position:z", lands.z, 0.7)
	across.tween_property(captain, "rotation:x", TAU * 1.25, 0.7)
	across.chain().tween_callback(func() -> void:
		Wreckage.of(arena).burst(captain.global_position, 1.0)
		captain.queue_free())


## Wanders about. At first it goes round the cover, and later it flattens it.
func _drive(delta: float) -> void:
	if _paths == null:
		_paths = WidePaths.new(get_world_3d().direct_space_state, DRIVING_RADIUS)
	while _goal == Vector3.INF or global_position.distance_to(_goal) < 1.0:
		_goal = _somewhere()
	var way := _goal - global_position if stage != Stage.RINGS else _paths.way(global_position, _goal)
	way.y = 0.0
	if stage != Stage.RINGS:
		_flatten_cover()
	if _turn_towards(way, turn_speed, delta, 0.5):
		velocity = way.normalized() * minf(speed, way.length() / delta)
		move_and_slide()


func _somewhere() -> Vector3:
	if stage == Stage.RINGS:
		return _paths.random_free()
	var arena := get_parent() as Arena
	if arena != null and not arena.cover().is_empty() and randf() < 0.5:
		var at: Vector3 = arena.cover().pick_random().global_position
		return Vector3(at.x, 0.0, at.z)
	return Vector3(randf_range(-8.0, 8.0), 0.0, randf_range(-8.0, 8.0))


func _flatten_cover() -> void:
	var arena := get_parent() as Arena
	if arena == null:
		return
	var shape := CylinderShape3D.new()
	shape.radius = DRIVING_RADIUS
	shape.height = 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = global_position + Vector3.UP
	query.collision_mask = Bullets.WORLD_LAYER
	var pieces := arena.cover()
	for found in get_world_3d().direct_space_state.intersect_shape(query):
		if found.collider in pieces:
			arena.break_cover(found.collider)


func _fire_volleys() -> void:
	if _ring_left > 0.0:
		return
	_ring_left = volley_every
	for gun: Node3D in _guns:
		_fire_gun(gun, ring_shot)
	create_tween().tween_property(_ring, "rotation:y", deg_to_rad(volley_turn), volley_every * 0.6) \
			.as_relative().set_delay(volley_every * 0.2)


func _fire_spiral(delta: float) -> void:
	_turn_back_left -= delta
	if _turn_back_left <= 0.0:
		_turn_back_left = turns_back_every
		_ring_way = -_ring_way
		_ring_left = turn_back_pause
	var last := stage == Stage.EVERYTHING
	if _ring_left <= turn_back_pause * 0.5:
		_ring.rotate_y(deg_to_rad(spiral_speed) * (2.0 if last else 1.0) * _ring_way * delta)
	if _ring_left > 0.0:
		return
	_ring_left = spiral_every * (0.72 if last else 1.0)
	for i in range(0, _guns.size(), 2 if last else 1):
		_fire_gun(_guns[i], spiral_shot)


func _fire_gun(gun: Node3D, shot: EnemyShot) -> void:
	_bullets().fire_shot(self, gun.global_position - _ring.global_position, shot, gun.global_position)


func _use_cannons(target: Player, delta: float) -> void:
	var warned := _cannons_left <= shell_warning
	_cannons_left -= delta
	if _cannons_left <= shell_warning and not warned:
		Sounds.play("enemy_warn", 0.8)
	if _cannons_left > shell_warning:
		var way := _way_to(target)
		_cannons.global_rotation.y = rotate_toward(_cannons.global_rotation.y, atan2(-way.x, -way.z), delta * 2.5)
		return
	# The aim is fixed from here on, though the wagon itself still moves.
	var ahead := -_cannons.global_basis.z
	_line.show_path(_cannons.global_position, ahead, 0, 0.4)
	if _cannons_left > 0.0:
		return
	_cannons_left = shells_every
	_line.hide()
	var shot: EnemyShot = shell.duplicate()
	if stage == Stage.EVERYTHING:
		shot.bursts = shell_bursts
	for end: Node3D in _cannon_ends:
		# A little apart, so the two don't fly as one.
		var side := signf(end.position.x)
		_bullets().fire_shot(self, ahead.rotated(Vector3.UP, -side * 0.06), shot, end.global_position)
	var home := _cannons.position.z
	_cannons.position.z += 0.25
	create_tween().tween_property(_cannons, "position:z", home, 0.3)


func _send_for_helpers(delta: float) -> void:
	_helpers_left -= delta
	var arena := get_parent() as Arena
	if _helpers_left > 0.0 or arena == null:
		return
	_helpers_left = helpers_every
	if arena.enemies().size() - 1 < ENOUGH_HELPERS:
		arena.call_in(brings[0 if stage == Stage.RINGS else 1], helpers_at_once)
