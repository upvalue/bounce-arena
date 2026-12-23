class_name Brooder
extends Enemy
## Never attacks. Keeps away from the player and lays eggs, and spills its last few when killed.

@export var keeps_away := 7.0
@export var lays_every := 4.0
## At most this many of its own eggs at once.
@export var most_eggs := 4
## Then it stops laying, so that a wave always ends.
@export var lays_in_all := 6
@export var spills := 3
@export var spilt_hatch_after := 3.0

var _lay_left := 1.5
var _laid := 0
var _turn_left := 0.0
var _around := 1.0
var _eggs: Array[Egg] = []

@onready var _vent: Node3D = $Visual.find_child("Vent", true, false)


func _act(target: Player, delta: float) -> void:
	_turn_left -= delta
	if _turn_left <= 0.0:
		_turn_left = randf_range(1.5, 3.5)
		_around = -_around
	# Circles the player, drifting back towards the right distance.
	var offset := _way_to(target)
	var way := offset.normalized().rotated(Vector3.UP, _around * PI / 2.0)
	way += offset.normalized() * clampf((offset.length() - keeps_away) / 2.0, -1.5, 1.5)
	var from := global_position
	_walk(way, delta)
	Brood.keep_inside(self)
	var moved := global_position - from
	if moved.length() > speed * delta * 0.3:
		rotation.y = rotate_toward(rotation.y, atan2(-moved.x, -moved.z), delta * 5.0)

	_lay_left -= delta
	if _lay_left <= 0.0 and _laid < lays_in_all:
		_eggs = _eggs.filter(func(egg: Variant) -> bool: return is_instance_valid(egg) and egg.is_alive())
		var arena := get_parent() as Arena
		if _eggs.size() < most_eggs and arena != null and arena.has_room():
			_lay()


func _lay() -> void:
	_lay_left = lays_every
	_laid += 1
	_pulse(1.12, 0.3)
	var egg := Brood.let_loose(self, brings[0], _vent.global_position) as Egg
	if egg != null:
		_eggs.append(egg)


func _break_apart() -> void:
	super()
	for i in spills:
		var way := Vector3.BACK.rotated(Vector3.UP, rotation.y + TAU * i / spills)
		var egg := Brood.let_loose(self, brings[0], global_position + way * 1.1) as Egg
		if egg != null:
			egg.hatches_after = spilt_hatch_after
