extends Enemy
## Never attacks. Wanders at a distance and fills the floor with bombs.

@export var keeps_away := 6.0
@export var drop_every := 3.0
## At most this many of its own bombs at once.
@export var most_bombs := 4

var _drop_left := 1.0
var _turn_left := 0.0
var _around := 1.0
var _bombs: Array[Bomb] = []

@onready var _drum: Node3D = $Visual.find_child("Drum*", true, false)
@onready var _drop_at: Node3D = $Visual.find_child("Drop*", true, false)


func _act(target: Player, delta: float) -> void:
	_turn_left -= delta
	if _turn_left <= 0.0:
		_turn_left = randf_range(1.5, 3.5)
		_around = -_around
	var offset := target.global_position - global_position
	offset.y = 0.0
	# Circles the player, drifting back towards the right distance.
	var way := offset.normalized().rotated(Vector3.UP, _around * PI / 2.0)
	way += offset.normalized() * clampf((offset.length() - keeps_away) / 2.0, -1.5, 1.5)
	var from := global_position
	_walk(way, delta)
	var moved := global_position - from
	if moved.length() > speed * delta * 0.3:
		rotation.y = rotate_toward(rotation.y, atan2(-moved.x, -moved.z), delta * 6.0)

	_drop_left -= delta
	if _drop_left <= 0.0:
		_bombs = _bombs.filter(func(bomb: Variant) -> bool: return is_instance_valid(bomb))
		if _bombs.size() < most_bombs:
			_drop_left = drop_every
			_drop_bomb()


func _drop_bomb() -> void:
	var bomb := Bomb.create(_drop_at.global_position)
	get_parent().add_child(bomb)
	_bombs.append(bomb)
	if _drum != null:
		create_tween().tween_property(_drum, "rotation:y", TAU / 6.0, 0.4).as_relative()
