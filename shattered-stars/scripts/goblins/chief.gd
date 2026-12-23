class_name Chief
extends Rammer
## The goblins' boss. Its front is armoured and takes half damage, so shots into its back are
## worth more. Hitting a wall stuns it, and then everything does double.
## It lobs poison bombs at anyone who keeps their distance, and:
##   Full health    charges, leaving a trail of poison, and throws out runts
##   Two thirds     also slams the ground, which throws out a ring of bombs, and breathes poison
##   One third      the cauldron cracks and leaks wherever it goes, and it charges twice

enum Move { CHARGE, SLAM, BREATHE, BOMB }

const ARMOUR := 0.5
const STUNNED_DAMAGE := 2.0
const DRIVING_RADIUS := 1.2
## Metres between the pools of a charge's trail.
const TRAIL_GAP := 1.7
const LEAK_EVERY := 1.5
const SLAM_WARNING := 0.8
const SLAM_RADIUS := 2.6
const RING := 4.6
const BREATH_WARNING := 0.8
const BREATH_LASTS := 2.3
## In degrees a second.
const BREATH_TURN := 32.0
## One bomb after another, each at where the player is standing by then, so moving beats them all.
const BOMBS := 3
const BOMB_WARNING := 0.7
const BOMB_EVERY := 0.6
## Gives up lining up a charge after this long, and walks about some more.
const MOST_AIMING := 4.0

@export var runt: PackedScene
@export var grunt: PackedScene
@export var puffcap: PackedScene
@export var helpers_every := 13.0

## 1 to 3.
var stage := 1

var _move := Move.CHARGE
var _last_move := Move.CHARGE
var _move_left := 0.0
var _slammed := false
var _bombs_left := 0
var _helpers_left := 5.0
var _leak_left := 0.0
var _since_pool := 0.0
var _aiming_for := 0.0
## Part of a point of damage, kept until it adds up to a whole one.
var _part_damage := 0.0
var _goal := Vector3.INF
var _paths: WidePaths

@onready var _spray: PoisonSpray = $Spray
@onready var _lid: Node3D = $Visual.find_child("*Lid", true, false)


func _ready() -> void:
	state = State.ROAM
	_left = 1.5


func take_bullet(amount: int, at: Vector3) -> void:
	var from_front := (global_transform.affine_inverse() * at).z < 0.0
	var times := STUNNED_DAMAGE if state == State.STUNNED else ARMOUR if from_front else 1.0
	_part_damage += amount * times
	var whole := floori(_part_damage)
	_part_damage -= whole
	if whole > 0:
		super(whole, at)


func _act(target: Player, delta: float) -> void:
	if _paths == null:
		_paths = WidePaths.new(get_world_3d().direct_space_state, DRIVING_RADIUS)
	_check_stage()
	_send_helpers(target, delta)
	if stage == 3:
		_leak_left -= delta
		if _leak_left <= 0.0:
			_leak_left = LEAK_EVERY
			Poison.of(get_parent()).add_pool(global_position + global_basis.z * 1.2)
	match _move:
		Move.SLAM:
			_slam(target, delta)
			return
		Move.BREATHE:
			_breathe(target, delta)
			return
		Move.BOMB:
			_throw_bombs(target, delta)
			return
	if state == State.ROAM and _left <= delta and _charges_left == 0:
		_choose_move(target)
		if _move != Move.CHARGE:
			return
	_aiming_for = _aiming_for + delta if state == State.AIM else 0.0
	if _aiming_for > MOST_AIMING:
		_aiming_for = 0.0
		_charges_left = 0
		_rest()
	super(target, delta)


func _check_stage() -> void:
	var now := 1 if health > full_health * 2.0 / 3.0 else 2 if health > full_health / 3.0 else 3
	if now <= stage:
		return
	stage = now
	if stage == 2:
		_grow_puffcaps()
	else:
		charges = 2
		rest *= 0.7
		_lid.hide()
		Sounds.play("bomb_blast", 0.7)
		Wreckage.of(get_parent()).burst(_lid.global_position, 1.6)


func _rest() -> void:
	state = State.ROAM
	_left = rest


## Never the same twice running. It breathes on a player who is near, and bombs one who isn't.
func _choose_move(target: Player) -> void:
	var near := _way_to(target).length() < _spray.reach
	var moves: Array[Move] = [Move.CHARGE]
	if stage > 1:
		moves.append(Move.SLAM)
	if not near:
		moves.append(Move.BOMB)
	elif stage > 1:
		moves.append(Move.BREATHE)
	if moves.size() > 1:
		moves.erase(_last_move)
	_move = moves.pick_random()
	_last_move = _move
	_slammed = false
	if _move != Move.CHARGE:
		Sounds.play("enemy_warn", 0.7)
	match _move:
		Move.SLAM:
			_move_left = SLAM_WARNING
			var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			tween.tween_property($Visual, "scale", Vector3(1.12, 0.82, 1.12), SLAM_WARNING * 0.5)
			tween.tween_property($Visual, "scale", Vector3.ONE, 0.1)
			tween.parallel().tween_property($Visual, "position:y", 1.6, SLAM_WARNING * 0.28) \
					.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tween.tween_property($Visual, "position:y", 0.0, SLAM_WARNING * 0.22) \
					.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		Move.BREATHE:
			_move_left = BREATH_WARNING + BREATH_LASTS
		Move.BOMB:
			_move_left = BOMB_WARNING
			_bombs_left = BOMBS


## Jumps, and throws a ring of bombs with gaps to stand in, and one more at the player.
func _slam(target: Player, delta: float) -> void:
	_move_left -= delta
	if _slammed:
		if _move_left <= 0.0:
			_move = Move.CHARGE
			_rest()
		return
	if _move_left > 0.0:
		return
	_slammed = true
	_move_left = 0.6
	$Visual.position.y = 0.0
	$Visual.scale = Vector3.ONE
	Wreckage.of(get_parent()).burst(global_position, 1.8)
	Sounds.play("bomb_blast", 0.8)
	Poison.of(get_parent()).add_pool(global_position, true)
	var offset := _way_to(target)
	if offset.length() < SLAM_RADIUS + target.hit_radius:
		target.take_damage(damage)
		target.push(offset.normalized() * 12.0)
	var turn := randf() * TAU
	for i in 6:
		_bomb(global_position + Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / 6.0) * RING)
	_bomb(target.global_position)


func _breathe(target: Player, delta: float) -> void:
	_move_left -= delta
	var way := _way_to(target)
	if _move_left > BREATH_LASTS:
		_turn_towards(way, turn_speed, delta)
		$Visual.position.x = randf_range(-0.05, 0.05)
		return
	$Visual.position.x = 0.0
	_spray.start()
	_turn_towards(way, BREATH_TURN, delta)
	if _move_left <= 0.0:
		_spray.stop()
		_move = Move.CHARGE
		_rest()


func _throw_bombs(target: Player, delta: float) -> void:
	_move_left -= delta
	_turn_towards(_way_to(target), turn_speed, delta)
	if _bombs_left == BOMBS:
		$Visual.position.x = randf_range(-0.05, 0.05)
	if _move_left > 0.0:
		return
	$Visual.position.x = 0.0
	if _bombs_left == 0:
		_move = Move.CHARGE
		_rest()
		return
	_bombs_left -= 1
	_move_left = BOMB_EVERY
	_pulse(1.08, 0.3)
	_bomb(target.global_position)


func _bomb(at: Vector3) -> void:
	Poison.of(get_parent()).throw_bomb(_cauldron(), at)


func _start_charge() -> void:
	super()
	_since_pool = 0.0


func _charge(target: Player, delta: float) -> void:
	var from := global_position
	super(target, delta)
	_since_pool += from.distance_to(global_position)
	if _since_pool >= TRAIL_GAP:
		_since_pool = 0.0
		Poison.of(get_parent()).add_pool(global_position + global_basis.z * 0.8)
	if state == State.STUNNED:
		Wreckage.of(get_parent()).burst(global_position - global_basis.z * 1.2, 1.2)


## Walks about, never through a gap that is too small for it.
func _roam(_target: Player, delta: float) -> void:
	while _goal == Vector3.INF or global_position.distance_to(_goal) < 1.0:
		_goal = _paths.random_free()
	_go_to(_goal, delta)


## Lines up a charge once nothing is in the way of the first few metres. Cover beyond that is the
## player's way of stopping it.
func _aim(target: Player, delta: float) -> void:
	var way := _way_to(target)
	var sees := _can_see(target)
	if (not sees or not _paths.is_clear(global_position, global_position + way.limit_length(3.0))) \
			and _go_to(target.global_position, delta):
		return
	# Either the way is clear, or this is as close as it can get.
	if not sees:
		_charges_left = 0
		_rest()
	elif _turn_towards(way, turn_speed, delta):
		_warn()


## Returns false if it is as close as it can get.
func _go_to(to: Vector3, delta: float) -> bool:
	var way := _paths.way(global_position, to)
	if way.length() < 0.2:
		_goal = Vector3.INF
		return false
	_turn_towards(way, turn_speed, delta)
	velocity = way.normalized() * minf(speed, way.length() / delta)
	move_and_slide()
	return true


func _send_helpers(target: Player, delta: float) -> void:
	_helpers_left -= delta
	if _helpers_left > 0.0 or state in [State.CHARGE, State.STUNNED]:
		return
	_helpers_left = helpers_every
	for i in 5:
		_let_out(runt, _spot_away_from(target))
	if stage == 3:
		for i in 3:
			_let_out(grunt, _spot_away_from(target))


func _grow_puffcaps() -> void:
	var side := 1.0 if randf() < 0.5 else -1.0
	for corner: Vector3 in [Vector3(9 * side, 0, -9), Vector3(-9 * side, 0, 9)]:
		_let_out(puffcap, corner)


func _spot_away_from(target: Player) -> Vector3:
	var spot := _paths.random_free()
	for attempt in 20:
		if spot.distance_to(target.global_position) > 5.0:
			break
		spot = _paths.random_free()
	return spot


## Helpers arrive in pots from the cauldron, so the mark on the floor shows where.
func _let_out(what: PackedScene, at: Vector3) -> void:
	_throw(at, func(landed: Vector3) -> void:
		var arena := get_parent() as Arena
		if is_alive() and arena != null and arena.has_room():
			arena.add_enemy(what, landed).start_delay = 0.4)


func _throw(to: Vector3, lets_out := Callable()) -> void:
	Poison.of(get_parent()).throw_pot(_cauldron(), to, lets_out)


func _cauldron() -> Vector3:
	return global_position + global_basis.z + Vector3.UP * 2.8
