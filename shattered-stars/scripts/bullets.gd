class_name Bullets
extends MultiMeshInstance3D
## Moves, bounces and draws every bullet in a room, with its flashes and sparks.
## Bullets are plain data rather than nodes, which keeps hundreds of them cheap.
## This node draws the bullets, and one made in _ready() draws the effects just beneath them, so
## a flash never hides a bullet. How each looks is in assets/effects/shots.gdshader.

## What an enemy's bullet looks like, so it's clear what is coming. All of them are red.
enum Shape { SLUG, PELLET, LANCE, SHELL }
enum SelfHit { NEVER, AFTER_BOUNCE, ALWAYS }
## What a card shows. The shader has the same list.
enum Card { SHOT, ARMED, ENEMY, PELLET, LANCE, SHELL, TAIL, MUZZLE, SPARK, BOUNCE, HIT, FIZZLE }

const MAX_BULLETS := 1000
## Level with the characters' guns.
const HEIGHT := 1.2
const RADIUS := 0.12
const WORLD_LAYER := 1
## Bullets bounce off these too, but nobody is stopped by them. See scripts/shield.gd.
const SHIELD_LAYER := 8
## Homing bullets notice enemies this close.
const HOMING_RANGE := 9.0
## Between bullets that split at a bounce, in radians.
const SPLIT_ANGLE := 0.45
## Homing bullets steer every few frames, since looking at every enemy is slow.
const STEER_EVERY := 4
## Targets are sorted into squares this wide, so each bullet only checks the ones nearby.
const SQUARE := 2.0

const PLAYER_COLOR := Color("40b8ff")
const ENEMY_COLOR := Color("ff210f")
## The player's own bullet, once it is able to hurt them.
const ARMED_COLOR := Color("ffdb0f")

const SHAPE_CARD: Dictionary[Shape, Card] = {Shape.SLUG: Card.ENEMY, Shape.PELLET: Card.PELLET,
		Shape.LANCE: Card.LANCE, Shape.SHELL: Card.SHELL}
const SHAPE_SIZE: Dictionary[Shape, float] = {
		Shape.SLUG: 1.0, Shape.PELLET: 0.7, Shape.LANCE: 1.0, Shape.SHELL: 2.0}
## The pellets that a bursting shell breaks into.
const FRAGMENT_SPEED := 6.0
const FRAGMENT_REACH := 7.0
## The smaller bullets thrown out by the Shrapnel upgrade.
const SHRAPNEL_SPEED := 13.0
const SHRAPNEL_TIME := 0.6
const SHRAPNEL_DAMAGE := 2
## A dangerous bullet passing this close to the player without hitting is a near miss.
const NEAR_MISS := 1.1
## Bullets that speed up as they bounce stop at this.
const MOST_SPEED := 26.0

const SHADER := preload("res://assets/effects/shots.gdshader")
## Once there are this many effects, new ones replace the oldest.
const MAX_EFFECTS := 2048
## Seconds of flight that a bullet's tail covers.
const TAIL_TIME := 0.11
## Bullets start in the middle of the shooter, so they are first drawn this far out, at the gun.
const MUZZLE := 1.0
## With this many bullets about, there are fewer sparks and less glow.
const CROWD := 250.0

@export_group("Rules")
## When a bullet can hurt whoever fired it.
@export var self_hit := SelfHit.AFTER_BOUNCE
@export var self_damage := 1
@export var max_bounces := 3
@export var lifetime := 5.0
## The most of the player's own bullets that can be dangerous at once. Past this the oldest fizzle out.
@export var most_armed := 12
## Once dangerous, the player's bullets last this many seconds for each bounce the gun allows.
@export var armed_time := 1.1
## Speed is multiplied by this at each bounce.
@export_range(0.1, 1.0) var bounce_speed := 0.85


class Bullet:
	var position: Vector3
	var previous: Vector3
	var direction: Vector3
	var speed: float
	var damage: int
	var bounces := 0
	var bounces_allowed: int
	var time_left: float
	var shooter_id: int
	var from_player: bool
	# These two are for enemies.
	var shape := Shape.SLUG
	## How many pellets it breaks into where it ends.
	var bursts := 0
	## How far it goes before it is drawn, so that it appears at the gun.
	var hidden_for := MUZZLE
	## Its shooter's own shields, which it flies through until it bounces.
	var ignores: Array[RID] = []
	# The rest come from the player's gun; see scripts/gun.gd.
	var bounce_damage := 0
	var splits := 0
	var pierce := 0
	var homing := 0.0
	var size := 1.0
	var bounce_boost := 0.0
	var cutting := 0.0
	var blast := 0.0
	var shrapnel := 0
	var pinball := false
	## Stays blue, and never hurts the player, even after a bounce.
	var safe := false
	## Until it can hit the same enemies again, when it is cutting.
	var cut_in := 0.0
	## The enemy it last bounced off, which it can't hit again until its next bounce.
	var left_enemy := 0
	## Getting closer to the player, so it may turn out to be a near miss.
	var nearing := false
	var steer_in := randi() % STEER_EVERY
	## How far it has gone since it was fired or last bounced. Only used for drawing.
	var gone := 0.0
	var seed := randf()
	## Who it has gone through since the last bounce.
	var passed: Array[int] = []


	func copy() -> Bullet:
		var other := Bullet.new()
		for property in get_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				other.set(property.name, get(property.name))
		other.passed = passed.duplicate()
		other.ignores = ignores.duplicate()
		return other


var live: Array[Bullet] = []
var _targets_near: Dictionary[Vector2i, Array] = {}
var _effects: MultiMeshInstance3D
var _materials: Array[ShaderMaterial] = []
var _next_effect := 0
## The kind of bullet each card last showed, to change its colour only when needed.
var _drawn_as := PackedInt32Array()
## Seconds of play so far, for the shader.
var _now := 0.0


func _ready() -> void:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.render_priority = 10
	var card := PlaneMesh.new()
	card.size = Vector2.ONE
	card.material = material
	_draw_with(self, card, MAX_BULLETS)
	multimesh.visible_instance_count = 0
	_drawn_as.resize(MAX_BULLETS)
	_drawn_as.fill(-1)
	_effects = MultiMeshInstance3D.new()
	_effects.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_draw_with(_effects, card, MAX_EFFECTS)
	var beneath: ShaderMaterial = material.duplicate()
	beneath.render_priority = 9
	_effects.material_override = beneath
	add_child(_effects)
	_materials = [material, beneath]
	var nothing := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
	for i in MAX_EFFECTS:
		_effects.multimesh.set_instance_transform(i, nothing)
		_effects.multimesh.set_instance_custom_data(i, Color(Card.FIZZLE, 0.0, 0.0, 0.0))


func _draw_with(node: MultiMeshInstance3D, card: Mesh, most: int) -> void:
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.use_colors = true
	node.multimesh.use_custom_data = true
	node.multimesh.mesh = card
	node.multimesh.instance_count = most
	node.custom_aabb = AABB(Vector3(-500, -10, -500), Vector3(1000, 20, 1000))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Fires a bullet from the middle of the shooter, or from `at`. `bounces` below 0 uses max_bounces.
## Without a shooter, such as for a shell that has landed, it can hit anyone from the start.
## Returns it, or null when there are already too many.
func fire(shooter: Node3D, direction: Vector3, speed: float, damage: int, bounces := -1,
		at := Vector3.INF) -> Bullet:
	if live.size() >= MAX_BULLETS:
		return null
	var bullet := Bullet.new()
	if at == Vector3.INF:
		at = shooter.global_position
	else:
		bullet.hidden_for = 0.0
	bullet.position = Vector3(at.x, HEIGHT, at.z)
	bullet.previous = bullet.position
	bullet.direction = Vector3(direction.x, 0.0, direction.z).normalized()
	bullet.speed = speed
	bullet.damage = damage
	bullet.bounces_allowed = max_bounces if bounces < 0 else bounces
	bullet.time_left = lifetime
	bullet.shooter_id = shooter.get_instance_id() if shooter != null else 0
	bullet.from_player = shooter is Player
	if shooter is Enemy:
		bullet.ignores = shooter.shields
	live.append(bullet)
	return bullet


## Fires an enemy's shot, described by an EnemyShot, as one bullet or a fan.
func fire_shot(shooter: Node3D, direction: Vector3, shot: EnemyShot, at := Vector3.INF) -> void:
	for i in shot.count:
		var across := 0.0 if shot.count == 1 else i / float(shot.count - 1) - 0.5
		_fire_one(shooter, direction.rotated(Vector3.UP, deg_to_rad(shot.spread) * across), shot, at)


## Fires one in every direction, evenly spaced. `turned` is in radians.
func fire_ring(shooter: Node3D, count: int, shot: EnemyShot, at := Vector3.INF, turned := 0.0) -> void:
	for i in count:
		_fire_one(shooter, Vector3.FORWARD.rotated(Vector3.UP, turned + TAU * i / count), shot, at)


func _fire_one(shooter: Node3D, direction: Vector3, shot: EnemyShot, at: Vector3) -> void:
	var bullet := fire(shooter, direction, shot.speed, shot.damage, shot.bounces, at)
	if bullet == null:
		return
	bullet.shape = shot.shape
	bullet.size = SHAPE_SIZE[shot.shape]
	bullet.bursts = shot.bursts
	if shot.reach > 0.0:
		bullet.time_left = shot.reach / shot.speed


func _physics_process(delta: float) -> void:
	var targets := get_tree().get_nodes_in_group("players") + get_tree().get_nodes_in_group("enemies") \
			+ get_tree().get_nodes_in_group("bombs")
	_sort_targets(targets, delta)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = WORLD_LAYER | SHIELD_LAYER
	query.hit_from_inside = true
	var watching := get_tree().get_nodes_in_group("players").filter(
			func(player: Player) -> bool: return player.gun.close_call > 0)
	for i in range(live.size() - 1, -1, -1):
		if not _step(live[i], delta, targets, space, query):
			live[i] = live[-1]
			live.pop_back()
			continue
		for player: Player in watching:
			if not live[i].from_player or (live[i].bounces > 0 and not live[i].safe):
				_watch_for_miss(live[i], player)
	_limit_armed()


func _process(delta: float) -> void:
	_now += delta
	for material in _materials:
		material.set_shader_parameter("now", _now)
	_materials[0].set_shader_parameter("crowd", _crowd())
	# Physics runs at a fixed rate, so draw each bullet part-way between its last two positions.
	var fraction := Engine.get_physics_interpolation_fraction()
	# Later ones are drawn on top, so the bullets that can hurt the player are filled in from the end.
	var showing := 0
	for bullet in live:
		if bullet.bounces > 0 or bullet.gone > bullet.hidden_for:
			showing += 1
	multimesh.visible_instance_count = showing
	var first := 0
	var last := showing - 1
	for bullet in live:
		if bullet.bounces == 0 and bullet.gone <= bullet.hidden_for:
			continue
		var card := _card_for(bullet)
		var i := first
		if card == Card.SHOT:
			first += 1
		else:
			i = last
			last -= 1
		var way := bullet.direction
		# The same layout as in _write(), which is too slow to call for every bullet.
		multimesh.set_instance_transform(i, Transform3D(Vector3(way.x, way.z, _tail_of(bullet)),
				Vector3(0.0, 0.0, bullet.size), Vector3.ZERO,
				bullet.previous.lerp(bullet.position, fraction)))
		var form := (1.0 if bullet.cutting > 0.0 else 0.0) + (2.0 if bullet.blast > 0.0 else 0.0)
		multimesh.set_instance_custom_data(i, Color(card, bullet.seed, form, 1.0))
		if _drawn_as[i] != card:
			_drawn_as[i] = card
			multimesh.set_instance_color(i, _color_for(card))


func _card_for(bullet: Bullet) -> Card:
	if not bullet.from_player:
		return SHAPE_CARD[bullet.shape]
	return Card.ARMED if _can_hit_shooter(bullet) else Card.SHOT


func _color_for(card: Card) -> Color:
	match card:
		Card.SHOT:
			return PLAYER_COLOR
		Card.ARMED:
			return ARMED_COLOR
	return ENEMY_COLOR


## Short at first, so that it doesn't reach back through the gun or the wall.
func _tail_of(bullet: Bullet) -> float:
	var clear := bullet.gone if bullet.bounces > 0 else bullet.gone - bullet.hidden_for
	return clampf(clear, 0.0, bullet.speed * TAIL_TIME) / bullet.size


## 0 with few bullets about, 1 with a great many.
func _crowd() -> float:
	return minf(live.size() / CROWD, 1.0)


## The shader explains what goes where.
func _write(into: MultiMesh, index: int, card: Card, at: Vector3, way: Vector3, color: Color,
		tail: float, size: float, lasts: float, seed: float, speed: float, strength: float,
		drift := Vector3.ZERO, slowing := 6.0) -> void:
	into.set_instance_transform(index, Transform3D(Basis(Vector3(way.x, way.z, tail),
			Vector3(_now, lasts, size), Vector3(drift.x, drift.z, slowing)), at))
	into.set_instance_color(index, color)
	into.set_instance_custom_data(index, Color(card, seed, speed, strength))


func _add_effect(card: Card, at: Vector3, way: Vector3, color: Color, size: float, lasts: float,
		strength := 1.0, tail := 0.0, drift := Vector3.ZERO) -> void:
	_write(_effects.multimesh, _next_effect, card, at, way, color, tail, size, lasts, randf(), 0.0,
			strength, drift)
	_next_effect = (_next_effect + 1) % MAX_EFFECTS


## Throws sparks out in a fan. `spread` is how far to each side, in radians.
func _add_sparks(count: int, at: Vector3, way: Vector3, spread: float, speed: float,
		color: Color, size: float) -> void:
	for i in ceili(count * (1.0 - 0.7 * _crowd())):
		_write(_effects.multimesh, _next_effect, Card.SPARK, at,
				way.rotated(Vector3.UP, randf_range(-spread, spread)), color, 0.0, size,
				randf_range(0.15, 0.4), randf(), speed * randf_range(0.35, 1.0), 1.0)
		_next_effect = (_next_effect + 1) % MAX_EFFECTS


func _show_firing(bullet: Bullet) -> void:
	var shooter := instance_from_id(bullet.shooter_id) as CharacterBody3D
	var drift := shooter.velocity if shooter != null else Vector3.ZERO
	var color := _color_for(_card_for(bullet))
	var at := bullet.position + bullet.direction * bullet.hidden_for
	_add_effect(Card.MUZZLE, at, bullet.direction, color, sqrt(bullet.size), 0.09, 1.0, 0.0, drift)
	_add_sparks(2, at, bullet.direction, 0.5, 9.0, color, 0.8)
	if bullet.from_player:
		Sounds.play("player_shot", 1.0 / sqrt(bullet.size))


## Call before the bullet turns, but once it counts as bounced.
func _show_bounce(bullet: Bullet, normal: Vector3) -> void:
	var color := _color_for(_card_for(bullet))
	var before := PLAYER_COLOR if bullet.from_player else ENEMY_COLOR
	if bullet.bounces > 1:
		before = color
	_add_effect(Card.TAIL, bullet.position, bullet.direction, before, bullet.size, 0.12, 1.0,
			_tail_of(bullet))
	_add_effect(Card.BOUNCE, bullet.position, normal, color, sqrt(bullet.size), 0.3,
			1.0 - 0.5 * _crowd())
	_add_sparks(7, bullet.position, bullet.direction.bounce(normal).lerp(normal, 0.4).normalized(),
			0.9, 11.0, color, sqrt(bullet.size))


## `at` is the closest it came to the middle of the target.
func _show_hit(bullet: Bullet, target: Node3D, from: Vector3, at: Vector3) -> void:
	var color := _color_for(_card_for(bullet))
	var back := minf(target.hit_radius * 0.45, from.distance_to(at) + RADIUS)
	var spot := at - bullet.direction * back
	var size := sqrt(bullet.size) * (1.7 if target is Player else 1.0)
	_add_effect(Card.HIT, spot, bullet.direction, color, size, 0.2)
	_add_sparks(8, spot, -bullet.direction, 1.5, 13.0, color, size)


## It ran out of time or bounces.
func _show_end(bullet: Bullet) -> void:
	_add_effect(Card.FIZZLE, bullet.position, bullet.direction, _color_for(_card_for(bullet)),
			sqrt(bullet.size), 0.35)


## It ran out of time, or hit a wall for the last time.
func _end(bullet: Bullet, normal := Vector3.ZERO) -> void:
	_show_end(bullet)
	if bullet.blast > 0.0:
		_explode(bullet)
	if bullet.bursts == 0:
		return
	Sounds.play("bomb_blast", 1.3)
	_add_effect(Card.HIT, bullet.position, bullet.direction, ENEMY_COLOR, 2.2, 0.3)
	_add_sparks(12, bullet.position, bullet.direction, PI, 11.0, ENEMY_COLOR, 1.2)
	var shot := EnemyShot.new()
	shot.shape = Shape.PELLET
	shot.speed = FRAGMENT_SPEED
	shot.reach = FRAGMENT_REACH
	shot.bounces = 0
	if normal.is_zero_approx():
		fire_ring(null, bullet.bursts, shot, bullet.position, randf() * TAU)
		return
	# Against a wall they all go back into the room.
	shot.count = bullet.bursts
	shot.spread = 160.0
	fire_shot(null, normal.normalized(), shot, bullet.position)


## Lists each target under every square a bullet could hit it from this frame.
func _sort_targets(targets: Array[Node], delta: float) -> void:
	_targets_near.clear()
	var reach := 0.0
	for bullet in live:
		reach = maxf(reach, bullet.speed * delta + RADIUS * bullet.size)
	for target: Node3D in targets:
		var margin: Vector3 = Vector3.ONE * (reach + target.hit_radius)
		var first := _square(target.global_position - margin)
		var last := _square(target.global_position + margin)
		for x in range(first.x, last.x + 1):
			for z in range(first.y, last.y + 1):
				_targets_near.get_or_add(Vector2i(x, z), []).append(target)


func _square(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / SQUARE), floori(at.z / SQUARE))


## Fizzled shells don't explode, since nothing warned of it.
func _limit_armed() -> void:
	var armed := live.filter(func(bullet: Bullet) -> bool: return bullet.from_player and bullet.bounces > 0 and not bullet.safe)
	if armed.size() <= most_armed:
		return
	armed.sort_custom(func(a: Bullet, b: Bullet) -> bool: return a.time_left < b.time_left)
	for bullet: Bullet in armed.slice(0, armed.size() - most_armed):
		_show_end(bullet)
		live.erase(bullet)


## Returns false when the bullet is finished.
func _step(bullet: Bullet, delta: float, targets: Array[Node],
		space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D) -> bool:
	bullet.time_left -= delta
	if bullet.time_left <= 0.0:
		_end(bullet)
		return false
	if bullet.gone == 0.0 and bullet.bounces == 0:
		_show_firing(bullet)
	bullet.previous = bullet.position
	if bullet.cutting > 0.0:
		bullet.cut_in -= delta
		if bullet.cut_in <= 0.0:
			bullet.cut_in = 1.0 / bullet.cutting
			bullet.passed.clear()
	if bullet.homing > 0.0:
		bullet.steer_in -= 1
		if bullet.steer_in < 0:
			bullet.steer_in = STEER_EVERY - 1
			_home_in(bullet, delta * STEER_EVERY, targets)
	if query.exclude != bullet.ignores:
		query.exclude = bullet.ignores
	var radius := RADIUS * bullet.size
	var distance := bullet.speed * delta
	var near: Array = _targets_near.get(_square(bullet.position), [])
	while distance > 0.0:
		var from := bullet.position
		query.from = from
		# Look slightly ahead so the bullet's edge, not its centre, touches the wall.
		query.to = from + bullet.direction * (distance + radius)
		var wall := space.intersect_ray(query)
		var travel := distance
		if not wall.is_empty():
			travel = clampf(from.distance_to(wall.position) - radius, 0.0, distance)
		bullet.position = from + bullet.direction * travel
		bullet.gone += travel
		var bounces := bullet.bounces
		if _hit_target(bullet, from, near):
			return false
		if bullet.bounces > bounces:
			return true # off an enemy
		if wall.is_empty():
			return true
		var normal: Vector3 = wall.normal
		normal.y = 0.0
		if bullet.bounces >= bullet.bounces_allowed:
			_end(bullet, normal)
			return false
		if normal.is_zero_approx():
			if not wall.collider is Shield:
				return false # started inside a wall
			# A moving shield has swept over the bullet, so carry it along in front.
			normal = wall.collider.facing()
			bullet.position = wall.collider.in_front(bullet.position, radius)
			if bullet.direction.dot(normal) > 0.0:
				return true
		normal = normal.normalized()
		if wall.collider is Shield:
			wall.collider.struck.emit(bullet.damage + bullet.bounce_damage * bullet.bounces)
		_bounce(bullet, normal)
		if not bullet.ignores.is_empty():
			bullet.ignores = []
			query.exclude = []
		# Always use up some distance, so a tight corner can't loop forever.
		distance -= maxf(travel, 0.01)
	return true


## `off` is the enemy it bounced off, if it wasn't a wall.
func _bounce(bullet: Bullet, normal: Vector3, off: Node3D = null) -> void:
	bullet.bounces += 1
	_show_bounce(bullet, normal)
	bullet.gone = 0.0
	bullet.nearing = false
	if bullet.from_player and bullet.bounces == 1:
		bullet.time_left = minf(bullet.time_left, armed_time * bullet.bounces_allowed)
	bullet.direction = bullet.direction.bounce(normal)
	bullet.speed *= bounce_speed + bullet.bounce_boost
	if bullet.bounce_boost > 0.0:
		bullet.speed = minf(bullet.speed, MOST_SPEED)
	bullet.passed.clear()
	bullet.left_enemy = off.get_instance_id() if off != null else 0
	if bullet.splits > 0:
		_split(bullet, normal)


## Hurts everything close by. It only hurts the player if the bullet itself could have, so blue
## explosions are always safe. `spared` has already been hit by the bullet.
func _explode(bullet: Bullet, spared: Node3D = null) -> void:
	var color := _color_for(_card_for(bullet))
	_add_effect(Card.HIT, bullet.position, bullet.direction, color, bullet.blast * 1.7, 0.3)
	_add_effect(Card.FIZZLE, bullet.position, bullet.direction, color, bullet.blast * 2.0, 0.3, 2.5)
	_add_sparks(14, bullet.position, bullet.direction, PI, bullet.blast * 8.0, color, 1.2)
	Sounds.play("bomb_blast", 1.4 / sqrt(bullet.blast / 1.6))
	for group in ["players", "enemies", "bombs"]:
		for target: Node3D in get_tree().get_nodes_in_group(group):
			if target == spared or not target.is_alive():
				continue
			var offset := target.global_position - bullet.position
			offset.y = 0.0
			if offset.length() > bullet.blast + target.hit_radius * 0.5:
				continue
			if target is Player:
				if _can_hit_shooter(bullet):
					target.take_damage(self_damage)
			else:
				_strike(bullet, target, bullet.position)


## Hurts an enemy or sets off a bomb.
func _strike(bullet: Bullet, target: Node3D, at: Vector3) -> void:
	target.take_bullet(bullet.damage + bullet.bounce_damage * bullet.bounces, at)
	if bullet.shrapnel > 0 and bullet.bounces > 0 and target is Enemy and not target.is_alive():
		_throw_shrapnel(bullet, target.global_position)


## The fragments count as bounced, so they can set each other off, but they never hurt the player.
func _throw_shrapnel(bullet: Bullet, at: Vector3) -> void:
	var turned := randf() * TAU
	for i in bullet.shrapnel:
		if live.size() >= MAX_BULLETS:
			return
		var piece := Bullet.new()
		piece.position = Vector3(at.x, HEIGHT, at.z)
		piece.previous = piece.position
		piece.direction = Vector3.FORWARD.rotated(Vector3.UP, turned + TAU * i / bullet.shrapnel)
		piece.speed = SHRAPNEL_SPEED
		piece.damage = SHRAPNEL_DAMAGE
		piece.bounces = 1
		piece.bounces_allowed = 1
		piece.safe = true
		piece.time_left = SHRAPNEL_TIME
		piece.shooter_id = bullet.shooter_id
		piece.from_player = true
		piece.size = 0.7
		piece.bounce_damage = bullet.bounce_damage
		piece.homing = bullet.homing
		piece.shrapnel = bullet.shrapnel
		live.append(piece)


## Tells the player once a dangerous bullet has come close and gone past.
func _watch_for_miss(bullet: Bullet, player: Player) -> void:
	var offset := player.global_position - bullet.position
	offset.y = 0.0
	if offset.dot(bullet.direction) > 0.0:
		bullet.nearing = true
	elif bullet.nearing:
		bullet.nearing = false
		if offset.length() < NEAR_MISS + RADIUS * bullet.size and player.is_alive():
			player.just_missed()
			_add_sparks(6, bullet.position, offset.normalized(), 0.5, 9.0, PLAYER_COLOR, 1.2)


## Turns towards the nearest enemy that isn't behind it.
func _home_in(bullet: Bullet, delta: float, targets: Array[Node]) -> void:
	var nearest := HOMING_RANGE * HOMING_RANGE
	var way := Vector3.ZERO
	for target in targets:
		if not target is Enemy or not target.is_alive() or target.get_instance_id() in bullet.passed:
			continue
		var offset: Vector3 = target.global_position - bullet.position
		offset.y = 0.0
		if offset.length_squared() < nearest and offset.dot(bullet.direction) > 0.0:
			nearest = offset.length_squared()
			way = offset
	if way != Vector3.ZERO:
		var turn := bullet.direction.signed_angle_to(way, Vector3.UP)
		var most := bullet.homing * delta
		bullet.direction = bullet.direction.rotated(Vector3.UP, clampf(turn, -most, most))


## Adds copies fanned out on both sides of a bullet that has just bounced. They stop at the next
## wall, and never hurt the player.
func _split(bullet: Bullet, normal: Vector3) -> void:
	var extra := bullet.splits
	bullet.splits = 0
	for i in extra:
		if live.size() >= MAX_BULLETS:
			return
		var other := bullet.copy()
		other.seed = randf()
		other.safe = true
		other.bounces_allowed = other.bounces
		@warning_ignore("integer_division")
		var angle := SPLIT_ANGLE * (i / 2 + 1) * (1.0 if i % 2 == 0 else -1.0)
		other.direction = bullet.direction.rotated(Vector3.UP, angle)
		if other.direction.dot(normal) < 0.0:
			other.direction = other.direction.bounce(normal)
		live.append(other)


func _hit_target(bullet: Bullet, from: Vector3, targets: Array) -> bool:
	for target: Node3D in targets:
		if not target.is_alive():
			continue
		var is_shooter := target.get_instance_id() == bullet.shooter_id
		if is_shooter and not _can_hit_shooter(bullet):
			continue
		if target.get_instance_id() in bullet.passed or target.get_instance_id() == bullet.left_enemy:
			continue
		var centre := Vector3(target.global_position.x, HEIGHT, target.global_position.z)
		var closest := Geometry3D.get_closest_point_to_segment(centre, from, bullet.position)
		var reach: float = target.hit_radius + RADIUS * bullet.size
		if closest.distance_squared_to(centre) <= reach * reach:
			_show_hit(bullet, target, from, closest)
			if is_shooter:
				target.take_damage(self_damage)
				return true
			if not bullet.from_player:
				target.take_bullet(bullet.damage, closest)
				return true
			_strike(bullet, target, closest)
			if bullet.cutting == 0.0 and bullet.pierce <= bullet.passed.size():
				if bullet.pinball and target is Enemy and bullet.bounces < bullet.bounces_allowed:
					_bounce_off(bullet, target, from, closest, reach)
					return false
				if bullet.blast > 0.0:
					bullet.position = closest
					_explode(bullet, target)
				return true
			bullet.passed.append(target.get_instance_id())
	return false


## Goes back to where it touched the enemy, and off at an angle as if they were round.
func _bounce_off(bullet: Bullet, target: Node3D, from: Vector3, closest: Vector3, reach: float) -> void:
	var centre := Vector3(target.global_position.x, HEIGHT, target.global_position.z)
	var back := sqrt(maxf(reach * reach - closest.distance_squared_to(centre), 0.0))
	var touched := closest - bullet.direction * back
	bullet.position = from + bullet.direction * maxf((touched - from).dot(bullet.direction), 0.0)
	_bounce(bullet, (touched - centre).normalized(), target)


func _can_hit_shooter(bullet: Bullet) -> bool:
	if bullet.safe:
		return false
	match self_hit:
		SelfHit.NEVER:
			return false
		SelfHit.AFTER_BOUNCE:
			return bullet.bounces > 0
	# ALWAYS still needs a moment for the bullet to leave the shooter.
	return bullet.bounces > 0 or bullet.gone > MUZZLE
