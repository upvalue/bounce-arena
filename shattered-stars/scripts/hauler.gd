class_name Hauler
extends Rammer
## The robots' boss. Bullets bounce off its plough, and its engine at the back takes double.
## It drives about dropping bombs, then charges. Later it lets out mites and charges more often.

const ENGINE_DAMAGE := 2
const BLAST_DAMAGE := 5
## Drives between the middle and these, which keeps it clear of the cover.
const STOPS: Array[Vector3] = [Vector3(7, 0, 0), Vector3(-7, 0, 0), Vector3(0, 0, 7), Vector3(0, 0, -7)]

@export var bomb_every := 1.5
@export var mites_at_once := 6
@export var mites_every := 15.0

var _bomb_left := 0.0
var _mites_left := 0.0
var _hatches_open := false
var _goal := Vector3.ZERO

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
	super(target, delta)


func _roam(_target: Player, delta: float) -> void:
	if global_position.distance_to(_goal) < 1.0:
		_goal = STOPS.pick_random() if _goal == Vector3.ZERO else Vector3.ZERO
	var way := _goal - global_position
	way.y = 0.0
	if _turn_towards(way, delta) or absf(way.normalized().dot(global_basis.z)) > 0.8:
		_walk(way, delta)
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
