class_name Matriarch
extends Rammer
## The aliens' boss. Bullets bounce off her three plates and wear them down; her head and the two
## sacs between them take normal damage. She lays eggs all the time. Each plate that comes off
## becomes three trines, and she lets out ink and hides in it. After the first she also charges.
## `brings` is an egg, a trine, then a hatchling. Packs of those also run in from the walls.

const WALKING_RADIUS := 1.8
const PLATES := 3
## Gives up lining up a charge after this long.
const MOST_AIMING := 4.0

@export var plate_health := 100
## The most she can lose to bullets and blasts in a second, however strong the gun. By this late
## in the game the best guns do ten times what the weakest do, so without it the fight could be
## over in ten seconds.
@export var most_damage_a_second := 250.0
@export var lays_every := 5.0
@export var egg_hatches_after := 4.5
## She waits while there are this many eggs about.
@export var most_eggs := 8
@export var trines_a_plate := 3
@export var touch_damage := 1
@export var pack_every := 8.0
## Hatchlings in a pack, and how many more for each plate lost.
@export var pack := 8
@export var pack_grows := 3
## No pack comes while there are this many others alive, so a weak gun is never swamped for good.
@export var pack_waits_at := 12
## Each plate lost makes her this much faster.
@export var speeds_up := 0.5
## Once the plates are gone, everything that hatches runs this many times as fast.
@export var last_young_speed := 1.25

@export_group("Hiding")
## Seconds out of sight after losing a plate. 0 for never.
@export var hides_for := 3.0
@export var hidden_speed := 5.0
@export var ink_size := 1.5

var plates_lost := 0
var _can_lose := 0.0
var _plate_health: Array[int] = []
var _lay_left := 2.0
var _pack_left := 6.0
var _goal := Vector3.INF
var _aiming_for := 0.0
var _paths: WidePaths

@onready var _hiding: Hiding = get_node_or_null("Hiding")
@onready var _shields: Array[Shield] = [$Plate1, $Plate2, $Plate3]
@onready var _vents: Array[Node3D] = [
		$Visual.find_child("VentL", true, false), $Visual.find_child("VentR", true, false)]


func _ready() -> void:
	state = State.ROAM
	_left = rest
	_can_lose = most_damage_a_second
	for i in PLATES:
		_plate_health.append(plate_health)
		_shields[i].struck.connect(_on_plate_struck.bind(i))


func _physics_process(delta: float) -> void:
	_can_lose = minf(_can_lose + most_damage_a_second * delta, most_damage_a_second)
	super(delta)


func take_bullet(amount: int, at: Vector3) -> void:
	super(_limited(amount), at)


func take_blast(amount: int) -> void:
	super(_limited(amount))


func _limited(amount: int) -> int:
	var taken := mini(amount, floori(_can_lose))
	_can_lose -= taken
	return taken


## A plate also comes off at each quarter of her health, however she was hurt.
func take_damage(amount: int) -> void:
	super(amount)
	while is_alive() and plates_lost < PLATES and health <= full_health * (PLATES - plates_lost) / 4.0:
		_lose_plate(_weakest_plate())


func _act(target: Player, delta: float) -> void:
	if _paths == null:
		_paths = WidePaths.new(get_world_3d().direct_space_state, WALKING_RADIUS)
	charges = 2 if plates_lost == PLATES else 1
	_lay(delta)
	_call_pack(delta)
	# She never starts a charge out of sight.
	if state == State.ROAM and (plates_lost == 0 or _is_unseen()):
		_left = maxf(_left, 0.5)
	_aiming_for = _aiming_for + delta if state == State.AIM else 0.0
	super(target, delta)
	if state in [State.ROAM, State.AIM] and not _is_unseen() and _touches(target):
		target.take_damage(touch_damage)


func _is_unseen() -> bool:
	return _hiding != null and (not _hiding.can_attack() or (not _hiding.shows_through_ink
			and InkCloud.covers(get_tree(), global_position)))


## Walks at the player, or slips away while hidden.
func _roam(target: Player, delta: float) -> void:
	if _hiding != null and _hiding.is_hidden():
		_creep(_goal, hidden_speed, delta)
	else:
		_creep(target.global_position, speed, delta)


func _creep(to: Vector3, how_fast: float, delta: float) -> void:
	var way := _paths.way(global_position, to)
	if way.length() < 0.2:
		return
	_turn_towards(way, turn_speed, delta)
	velocity = way.normalized() * minf(how_fast, way.length() / delta)
	move_and_slide()


func _aim(target: Player, delta: float) -> void:
	if _aiming_for > MOST_AIMING:
		state = State.ROAM
		_left = rest * 0.5
	elif not _paths.is_clear(global_position, target.global_position):
		_creep(target.global_position, speed, delta)
	elif _turn_towards(target.global_position - global_position, turn_speed, delta):
		_warn()


func _lay(delta: float) -> void:
	_lay_left -= delta
	var arena := get_parent() as Arena
	if _lay_left > 0.0 or arena == null:
		return
	_lay_left = lays_every
	var spots: Array[Vector3] = [_vents[0].global_position, _vents[1].global_position]
	if plates_lost == PLATES:
		spots.append(global_transform * Vector3(0.0, 0.0, 2.2))
	var eggs := arena.enemies().filter(func(enemy: Enemy) -> bool: return enemy is Egg).size()
	for spot in spots:
		if eggs >= most_eggs or not arena.has_room():
			return
		var egg := Brood.let_loose(self, brings[0], spot) as Egg
		if egg != null:
			eggs += 1
			egg.hatches_after = egg_hatches_after
			egg.young_speed = last_young_speed if plates_lost == PLATES else 1.0


func _call_pack(delta: float) -> void:
	_pack_left -= delta
	var arena := get_parent() as Arena
	if _pack_left > 0.0 or arena == null or arena.enemies().size() > pack_waits_at:
		return
	_pack_left = pack_every
	arena.call_in(brings[2], pack + pack_grows * plates_lost)


func _on_plate_struck(damage_done: int, plate: int) -> void:
	if not is_alive() or _plate_health[plate] <= 0:
		return
	_plate_health[plate] -= damage_done
	if _plate_health[plate] <= 0:
		_lose_plate(plate)
		return
	var part := _plate_part(plate)
	part.scale = Vector3.ONE * 1.06
	create_tween().tween_property(part, "scale", Vector3.ONE, 0.12)


func _weakest_plate() -> int:
	var weakest := -1
	for i in PLATES:
		if _plate_health[i] > 0 and (weakest < 0 or _plate_health[i] < _plate_health[weakest]):
			weakest = i
	return weakest


func _plate_part(plate: int) -> Node3D:
	return $Visual.find_child("Plate%d" % (plate + 1), true, false)


## A bullet may be bouncing off it right now, so the changes wait until that is over.
func _lose_plate(plate: int) -> void:
	_plate_health[plate] = 0
	plates_lost += 1
	speed += speeds_up
	_fall_off.call_deferred(plate)


func _fall_off(plate: int) -> void:
	_shields[plate].queue_free()
	var part := _plate_part(plate)
	var way := -_shields[plate].global_basis.z
	Wreckage.of(get_parent()).burst(global_position + way * 1.8, 1.4, way)
	if not is_alive():
		return
	_calm_down()
	part.scale = Vector3.ONE
	part.reparent(get_parent())
	var tween := part.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(part, "global_position", part.global_position + way * 2.0 + Vector3.DOWN * 0.8, 0.35)
	tween.parallel().tween_property(part, "rotation:x", part.rotation.x + 0.5, 0.35)
	tween.tween_interval(1.0)
	tween.tween_property(part, "scale", Vector3.ONE * 0.01, 0.4)
	tween.tween_callback(part.queue_free)
	for i in trines_a_plate:
		var trine := Brood.let_loose(self, brings[1],
				global_position + way.rotated(Vector3.UP, (i - (trines_a_plate - 1) / 2.0) * 1.2) * 3.2)
		if trine != null:
			trine.start_delay = 0.6
	if _hiding != null and hides_for > 0.0:
		_goal = _far_from_player()
		_hiding.let_out_ink(ink_size)
		_hiding.hide_for(hides_for)


## Stops whatever she was doing.
func _calm_down() -> void:
	if state in [State.CHARGE, State.STUNNED]:
		_charges_left = 0
		_recover()
	$Visual.position.x = 0.0
	_charges_left = 0
	state = State.ROAM
	_left = rest


func _far_from_player() -> Vector3:
	var player := _nearest_player()
	var best := global_position
	for i in 8:
		var spot := _paths.random_free() if _paths != null else Vector3.ZERO
		if player != null and spot.distance_to(player.global_position) > best.distance_to(player.global_position):
			best = spot
	return best


## Everything else dies with her, and leaves nothing behind.
func _break_apart() -> void:
	if _hiding != null:
		_hiding.show_now()
	var arena := get_parent() as Arena
	for enemy in arena.enemies() if arena != null else ([] as Array[Enemy]):
		if enemy is AlienRunner:
			enemy.splits_into = 0
		elif enemy is Brooder:
			enemy.spills = 0
	super()
