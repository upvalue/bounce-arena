class_name Hauler
extends Rammer
## The robots' boss. Bullets bounce off its plough, and its engine at the back takes double.
## It drives about dropping bombs, then charges. Later it lets out mites and charges more often.
## From half health it also drives straight through the cover, starting with the nearest piece.

const ENGINE_DAMAGE := 2
const BLAST_DAMAGE := 5
## Room it keeps around its middle when driving. Its plough reaches a little further.
const DRIVING_RADIUS := 1.9
const PLOUGH_REACH := 2.6
## Gives up lining up a charge after this long, and drives about some more.
const MOST_AIMING := 5.0

@export var bomb_every := 1.5
@export var mites_at_once := 6
@export var mites_every := 15.0

var _bomb_left := 0.0
var _mites_left := 0.0
var _hatches_open := false
var _goal := Vector3.INF
var _paths: WidePaths
var _aiming_for := 0.0
var _smashes := false
## The first piece of cover it goes for.
var _cover: Node3D

@onready var _drop_at: Node3D = $Visual.find_child("Drop*", true, false)
@onready var _engine: Node3D = $Visual.find_child("Engine*", true, false)
@onready var _hatches: Array[Node3D] = [
		$Visual.find_child("HatchL*", true, false), $Visual.find_child("HatchR*", true, false)]


func _ready() -> void:
	state = State.ROAM
	_left = rest


func take_bullet(amount: int, at: Vector3) -> void:
	var from_behind := (global_transform.affine_inverse() * at).z > 0.8
	if from_behind:
		_engine.scale = Vector3.ONE * 1.3
		create_tween().tween_property(_engine, "scale", Vector3.ONE, 0.15)
	take_damage(amount * ENGINE_DAMAGE if from_behind else amount)


func take_blast(_amount: int) -> void:
	take_damage(BLAST_DAMAGE)


func _act(target: Player, delta: float) -> void:
	charges = 3 if health < full_health / 3.0 else 1
	if health < full_health * 2.0 / 3.0:
		_let_out_mites(delta)
	if _paths == null:
		_paths = WidePaths.new(get_world_3d().direct_space_state, DRIVING_RADIUS)
	if not _smashes and health < full_health / 2.0 and state in [State.ROAM, State.AIM]:
		_smashes = true
		_cover = _nearest_cover()
		state = State.AIM
	_aiming_for = _aiming_for + delta if state == State.AIM else 0.0
	super(target, delta)


func _roam(_target: Player, delta: float) -> void:
	while _goal == Vector3.INF or global_position.distance_to(_goal) < 1.0:
		_goal = _paths.random_free()
	_drive(_goal, delta)
	_bomb_left -= delta
	if _bomb_left <= 0.0:
		_bomb_left = bomb_every
		get_parent().add_child(Bomb.create(_drop_at.global_position))


func _let_out_mites(delta: float) -> void:
	if not _hatches_open:
		_hatches_open = true
		for i in 2:
			create_tween().tween_property(_hatches[i], "rotation:z", 1.9 if i == 0 else -1.9, 0.5)
	_mites_left -= delta
	var arena := get_parent() as Arena
	if _mites_left > 0.0 or arena == null:
		return
	_mites_left = mites_every
	for i in mites_at_once:
		if not arena.has_room():
			return
		var side := -1.0 if i % 2 == 0 else 1.0
		arena.add_enemy(brings[0], global_transform * Vector3(side * 2.3, 0.0, i * 0.5 - 1.0))


## Turns first when it has to, so it never slides sideways.
func _drive(to: Vector3, delta: float) -> void:
	var way := _paths.way(global_position, to)
	if way.length() < 0.2:
		return
	_turn_towards(way, turn_speed, delta)
	if way.normalized().dot(-global_basis.z) > 0.8:
		velocity = way.normalized() * minf(speed, way.length() / delta)
		move_and_slide()


## Lines up a charge once there is room to reach the player, or something to smash on the way.
func _aim(target: Player, delta: float) -> void:
	var goal := target.global_position
	if is_instance_valid(_cover):
		goal = _cover.global_position
	var offset := goal - global_position
	offset.y = 0.0
	var short_of := global_position + offset.normalized() * maxf(offset.length() - PLOUGH_REACH, 0.0)
	if _aiming_for > MOST_AIMING:
		_aiming_for = 0.0
		state = State.ROAM
		_left = rest * 0.5
	elif not _smashes and not _paths.is_clear(global_position, short_of):
		_drive(goal, delta)
	elif _turn_towards(offset, turn_speed, delta):
		_warn()


## Stops when its plough reaches a wall. Cover stops it too, until it starts smashing.
func _is_stopped(held_up: bool) -> bool:
	var space := get_world_3d().direct_space_state
	for across: float in [-1.6, 0.0, 1.6]:
		var from := global_transform * Vector3(across, 1.0, 0.0)
		var query := PhysicsRayQueryParameters3D.create(
				from, from - global_basis.z * PLOUGH_REACH, Bullets.WORLD_LAYER)
		var found := space.intersect_ray(query)
		if found.is_empty():
			continue
		var arena := get_parent() as Arena
		if not _smashes or arena == null or not found.collider in arena.cover():
			return true
		arena.break_cover(found.collider)
		_cover = null
		_paths = null # look again, now there is more room
	return held_up and _paths != null


func _nearest_cover() -> Node3D:
	var nearest: Node3D = null
	var arena := get_parent() as Arena
	for piece in arena.cover() if arena != null else ([] as Array[Node3D]):
		if nearest == null or global_position.distance_to(piece.global_position) \
				< global_position.distance_to(nearest.global_position):
			nearest = piece
	return nearest
