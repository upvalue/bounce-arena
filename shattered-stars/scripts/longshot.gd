extends Enemy
## Goes to a place by the wall and stays there. Shows a line for where its shot will go, which
## stops following the player just before it fires.

enum State { WALK, AIM, LOCKED, REST }

const EDGE := 9.6
## Moves somewhere else after this long without seeing the player.
const PATIENCE := 1.5
## Gives up on reaching a place after this long, or this long held up by something in the way.
const LONGEST_WALK := 8.0
const LONGEST_STUCK := 0.5
## Goes to the nearest of this many good places.
const SPOTS_TO_WEIGH := 3
const LINE_BOUNCES := 1

@export var shot: EnemyShot
@export var aims_for := 0.6
@export var locked_for := 0.3
@export var rests_for := 2.2
## It picks somewhere at least this far from the player.
@export var keeps_away := 9.0

var state := State.WALK
var _left := 0.0
var _spot := Vector3.INF
var _waited := 0.0
var _stuck := 0.0
var _line: WarningLine


func _ready() -> void:
	_line = WarningLine.new()
	add_child(_line)


func _act(target: Player, delta: float) -> void:
	_left -= delta
	var way := _way_to(target)
	match state:
		State.WALK:
			_go_to_spot(target, delta)
		State.REST:
			_face(way)
			_waited = 0.0 if _can_see(target) else _waited + delta
			if _waited > PATIENCE or way.length() < 4.0:
				_pick_spot(target)
			elif _left <= 0.0 and _can_see(target) and _start_warning():
				state = State.AIM
				_left = aims_for
		State.AIM:
			_face(way)
			_line.show_path(global_position, way, LINE_BOUNCES, 0.35)
			if _left <= 0.0:
				state = State.LOCKED
				_left = locked_for
				_pulse(hit_pulse, locked_for)
		State.LOCKED:
			_line.show_path(global_position, -global_basis.z, LINE_BOUNCES, 0.9)
			if _left <= 0.0:
				_line.hide()
				_stop_warning()
				_bullets().fire_shot(self, -global_basis.z, shot)
				$Visual.attack()
				state = State.REST
				_left = rests_for


func _go_to_spot(target: Player, delta: float) -> void:
	if _spot == Vector3.INF:
		_pick_spot(target)
	_waited += delta
	var way := _spot - global_position
	way.y = 0.0
	if _stuck > LONGEST_STUCK and not _can_see(target):
		_pick_spot(target)
		return
	if way.length() < 0.5 or _waited > LONGEST_WALK or _stuck > LONGEST_STUCK:
		state = State.REST
		_left = 0.4
		_waited = 0.0
		return
	_face(way)
	var from := global_position
	_walk(way, delta)
	_stuck = 0.0 if from.distance_to(global_position) > speed * delta * 0.3 else _stuck + delta


func _pick_spot(target: Player) -> void:
	state = State.WALK
	_waited = 0.0
	_stuck = 0.0
	_spot = Vector3.INF
	var found := 0
	for attempt in 30:
		var along := randf_range(-EDGE, EDGE)
		var side := EDGE * (1.0 if randf() < 0.5 else -1.0)
		var spot := Vector3(along, 0.0, side) if randf() < 0.5 else Vector3(side, 0.0, along)
		if spot.distance_to(target.global_position) > keeps_away and _sees(spot, target):
			found += 1
			if _spot == Vector3.INF or global_position.distance_to(spot) < global_position.distance_to(_spot):
				_spot = spot
			if found == SPOTS_TO_WEIGH:
				return
	if found == 0:
		_spot = Vector3(randf_range(-EDGE, EDGE), 0.0, EDGE * (1.0 if randf() < 0.5 else -1.0))


func _sees(from: Vector3, target: Player) -> bool:
	var up := Vector3.UP * Bullets.HEIGHT
	var query := PhysicsRayQueryParameters3D.create(from + up, target.global_position + up, Bullets.WORLD_LAYER)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()
