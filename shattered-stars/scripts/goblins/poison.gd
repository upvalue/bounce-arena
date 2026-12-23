class_name Poison
extends Node3D
## All the goblins' poison in an arena: the pools on the floor, and who has been poisoned.
## Goblins are immune. Everyone else is hurt by standing in a pool. Only a spray poisons the
## player, which goes on hurting for a while wherever they go. The rules are in art/goblins/ENEMIES.md.

const POOL := "res://scenes/goblins/poison_pool.tscn"
const POT := "res://scenes/goblins/spore_pot.tscn"
const BOMB := "res://scenes/goblins/poison_bomb.tscn"
## The size that hurts. A large pool is the same one at twice the scale.
const SMALL := 1.2
const LARGE := 2.4
const SMALL_LASTS := 6.0
const LARGE_LASTS := 8.0
## Pools are harmless while they spread, and again while they dry up.
const SPREADS_FOR := 0.5
const DRIES_FOR := 1.0
## Standing in poison hurts after this long, then once in every HURTS_EVERY seconds.
const GRACE := 0.4
const HURTS_EVERY := 1.0
const DAMAGE := 1
## The most floor that can be covered, counted in small pools. The oldest dry up early to make room.
const MOST := 24.0
## How being poisoned works.
const SICK_EVERY := 1.5
const SICK_TIMES := 3
const SICK_LOOK := Color(0.42, 0.55, 0.12, 0.5)
## Makes bombs stand out from the floor.
const BOMB_LOOK := Color(0.42, 0.56, 0.1, 0.5)


class Pool:
	var drawn: MeshInstance3D
	var at: Vector3
	var radius: float
	var lasts: float
	var age := 0.0

	func hurts() -> bool:
		return age >= SPREADS_FOR and age < lasts - DRIES_FOR

	func dry_up() -> void:
		age = maxf(age, lasts - DRIES_FOR)

	func covers() -> float:
		return pow(radius / SMALL, 2.0)


var pools: Array[Pool] = []
## Seconds each one has spent in poison, by instance id. Below 0 just after being hurt.
var _soaked: Dictionary[int, float] = {}
## Who is poisoned, if anyone.
var _sick: Player
## Their model, which is taken off them when they die.
var _sick_body: Node3D
var _sick_left := 0
var _next_sick := 0.0
var _health_was := 0
var _sick_look: StandardMaterial3D
var _bomb_look: StandardMaterial3D


## The poison in an arena, made the first time it's needed.
static func of(arena: Node) -> Poison:
	var found := arena.get_node_or_null("Poison") as Poison
	if found == null:
		found = Poison.new()
		found.name = "Poison"
		arena.add_child(found)
	return found


func add_pool(at: Vector3, large := false) -> void:
	var pool := Pool.new()
	pool.at = Vector3(at.x, 0.0, at.z)
	pool.radius = LARGE if large else SMALL
	pool.lasts = LARGE_LASTS if large else SMALL_LASTS
	var scene: Node3D = load(POOL).instantiate()
	scene.position = pool.at
	scene.scale = Vector3(pool.radius / SMALL, 1.0, pool.radius / SMALL)
	add_child(scene)
	pool.drawn = scene.get_node("Visual/Model")
	pool.drawn.set_instance_shader_parameter("grow", 0.0)
	pool.drawn.set_instance_shader_parameter("seed", randf())
	pools.append(pool)
	var covered := 0.0
	for i in range(pools.size() - 1, -1, -1):
		covered += pools[i].covers()
		if covered > MOST:
			pools[i].dry_up()


## Lobs a pot over cover. It leaves a small pool where it lands, unless `lets_out` is given, which
## is called with the place instead.
func throw_pot(from: Vector3, to: Vector3, lets_out := Callable()) -> void:
	var arena := get_parent()
	if arena is Arena:
		to = arena.inside(to, 0.8)
	var pot := Lob.throw(load(POT), arena, from, to)
	pot.landed.connect(func(at: Vector3) -> void:
		Wreckage.of(arena).shatter(pot.get_node("Visual"), 0.55)
		if lets_out.is_null():
			add_pool(at)
		elif lets_out.is_valid(): # whoever threw it may be gone
			lets_out.call(at))


## A bigger pot that also hurts any player inside its mark when it lands.
func throw_bomb(from: Vector3, to: Vector3) -> void:
	var arena := get_parent()
	if arena is Arena:
		to = arena.inside(to, 0.8)
	var bomb := Lob.throw(load(BOMB), arena, from, to)
	if _bomb_look == null:
		_bomb_look = _tinted(BOMB_LOOK)
	_tint(bomb.get_node("Visual"), _bomb_look)
	bomb.landed.connect(func(at: Vector3) -> void:
		Wreckage.of(arena).shatter(bomb.get_node("Visual"), 1.0)
		Sounds.play("bomb_blast", 1.2)
		add_pool(at)
		for player: Player in get_tree().get_nodes_in_group("players"):
			if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < SMALL:
				player.take_damage(DAMAGE))


func is_poisoned(at: Vector3) -> bool:
	for pool in pools:
		if pool.hurts() and Vector2(at.x - pool.at.x, at.z - pool.at.z).length() < pool.radius:
			return true
	return false


## Poisons the player, or starts it again if they already are.
func infect(player: Player) -> void:
	if not player.is_alive() or DebugOptions.no_damage \
			or (player.ability != null and player.ability.protects()):
		return
	if _sick != player:
		_cure()
		_sick = player
		_next_sick = SICK_EVERY
		_health_was = player.health
		_sick_body = player.get_node("Visual")
		_tint(_sick_body, _look())
	_sick_left = SICK_TIMES


func is_sick(player: Player) -> bool:
	return _sick == player


## Dries up the pools that reach this close to a player, and cures them. Returns whether there was any.
func clear_near(player: Player, radius: float) -> bool:
	var found := is_sick(player)
	if found:
		_cure()
	for pool in pools:
		if pool.age < pool.lasts - DRIES_FOR and Vector2(player.global_position.x - pool.at.x,
				player.global_position.z - pool.at.z).length() < radius + pool.radius:
			pool.dry_up()
			found = true
	return found


## Dries up every pool and cures the player.
func clear() -> void:
	for pool in pools:
		pool.dry_up()
	_cure()


func _physics_process(delta: float) -> void:
	var arena := get_parent() as Arena
	if arena != null and arena.stage in [Arena.Stage.BREAK, Arena.Stage.CHOOSE]:
		clear()
	for i in range(pools.size() - 1, -1, -1):
		var pool := pools[i]
		pool.age += delta
		if pool.age >= pool.lasts:
			pool.drawn.get_parent().get_parent().queue_free()
			pools.remove_at(i)
			continue
		if pool.age - delta < SPREADS_FOR:
			pool.drawn.set_instance_shader_parameter("grow", minf(pool.age / SPREADS_FOR, 1.0))
		if pool.age > pool.lasts - DRIES_FOR:
			pool.drawn.set_instance_shader_parameter("fade", 1.0 - (pool.lasts - pool.age) / DRIES_FOR)
	_soak(delta)
	_sicken(delta)


func _soak(delta: float) -> void:
	for id: int in _soaked.keys():
		if not is_instance_id_valid(id):
			_soaked.erase(id)
	if pools.is_empty() and _soaked.is_empty():
		return
	for who: Node3D in get_tree().get_nodes_in_group("players") + get_tree().get_nodes_in_group("enemies"):
		if who.is_in_group("goblins") or not who.is_alive():
			continue
		var id := who.get_instance_id()
		var soaked: float = _soaked.get(id, 0.0)
		if is_poisoned(who.global_position):
			soaked += delta
			if soaked >= GRACE:
				soaked = GRACE - HURTS_EVERY
				who.take_damage(DAMAGE)
		else:
			soaked = move_toward(soaked, 0.0, delta)
		if soaked == 0.0:
			_soaked.erase(id)
		else:
			_soaked[id] = soaked


func _sicken(delta: float) -> void:
	if _sick == null:
		return
	# Any healing cures it.
	if not is_instance_valid(_sick) or not _sick.is_alive() or _sick.health > _health_was:
		_cure()
		return
	_health_was = _sick.health
	_next_sick -= delta
	_look().albedo_color.a = SICK_LOOK.a * (0.5 + 0.5 * sin(_next_sick * 9.0))
	if _next_sick <= 0.0:
		_next_sick = SICK_EVERY
		_sick_left -= 1
		_sick.take_damage(DAMAGE)
		_health_was = _sick.health
		if _sick_left <= 0:
			_cure()


func _cure() -> void:
	if is_instance_valid(_sick_body):
		_tint(_sick_body, null)
	_sick = null
	_sick_body = null


func _look() -> StandardMaterial3D:
	if _sick_look == null:
		_sick_look = _tinted(SICK_LOOK)
	return _sick_look


func _tinted(color: Color) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = color
	return look


func _tint(visual: Node3D, with: Material) -> void:
	for part: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = with
