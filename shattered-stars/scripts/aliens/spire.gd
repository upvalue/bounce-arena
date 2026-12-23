class_name Spire
extends Enemy
## Stands still. Now and then it opens, then lobs an egg over the cover to land near the player.
## While it is open it takes double damage.

const OPEN_DAMAGE := 2

@export var opens_every := 5.0
@export var opens_for := 0.6
## How far from the player the egg lands.
@export var lands_within := 3.0
@export var egg_hatches_after := 3.0
## Then it only stands there, so that a wave always ends.
@export var lobs_in_all := 6

var _left := 1.5
var _is_open := false
var _opened := 0.0
var _lobbed := 0

@onready var _blades: Array[Node3D] = [
		$Visual.find_child("Blade1", true, false), $Visual.find_child("Blade2", true, false),
		$Visual.find_child("Blade3", true, false)]
@onready var _throat: Node3D = $Visual.find_child("Throat", true, false)
@onready var _muzzle: Node3D = $Visual.find_child("Muzzle", true, false)


func take_bullet(amount: int, at: Vector3) -> void:
	super(amount * OPEN_DAMAGE if _is_open else amount, at)


func _act(target: Player, delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		if _is_open:
			_lob(target)
			_is_open = false
			_left = opens_every
		elif _lobbed < lobs_in_all and _has_room():
			_is_open = true
			_left = opens_for
	_opened = move_toward(_opened, 1.0 if _is_open else 0.0, delta / 0.25)
	for blade in _blades:
		blade.rotation.x = -0.35 * _opened
	_throat.scale.y = 1.0 + 0.25 * _opened


func _has_room() -> bool:
	var arena := get_parent() as Arena
	return arena != null and arena.has_room()


func _lob(target: Player) -> void:
	_lobbed += 1
	_pulse(1.1, 0.2)
	var arena := get_parent() as Arena
	var at := target.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * lands_within
	var spot := Brood.free_spot(arena, at, target.global_position, 0.7)
	if spot == Vector3.INF:
		return
	Lob.throw(brings[0], arena, _muzzle.global_position, spot).landed.connect(
			_land.bind(arena, brings[1], egg_hatches_after))


## The spire may be gone by now.
static func _land(at: Vector3, arena: Arena, egg_scene: PackedScene, hatches_after: float) -> void:
	var egg := Brood.add(arena, egg_scene, at, at) as Egg
	if egg != null:
		egg.hatches_after = hatches_after
