class_name Bullets
extends MultiMeshInstance3D
## Moves, bounces and draws every bullet in a room.
## Bullets are plain data rather than nodes, which keeps hundreds of them cheap.

enum SelfHit { NEVER, AFTER_BOUNCE, ALWAYS }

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

const PLAYER_COLOR := Color("22d8f5")
const ENEMY_COLOR := Color("ff5a26")
## The player's own bullet, once it is able to hurt them.
const ARMED_COLOR := Color("ffe14d")

@export_group("Rules")
## When a bullet can hurt whoever fired it.
@export var self_hit := SelfHit.AFTER_BOUNCE
@export var self_damage := 1
@export var max_bounces := 3
@export var lifetime := 5.0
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
	# The rest come from the player's gun; see scripts/gun.gd.
	var bounce_damage := 0
	var splits := 0
	var pierce := 0
	var homing := 0.0
	var size := 1.0
	var steer_in := randi() % STEER_EVERY
	## Who it has gone through since the last bounce.
	var passed: Array[int] = []


	func copy() -> Bullet:
		var other := Bullet.new()
		for property in get_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				other.set(property.name, get(property.name))
		other.passed = passed.duplicate()
		return other


var live: Array[Bullet] = []
var _targets_near: Dictionary[Vector2i, Array] = {}


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = material
	var drawn := ArrayMesh.new()
	drawn.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.get_mesh_arrays())
	drawn.surface_set_material(0, material)
	_add_halo(drawn)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = drawn
	multimesh.instance_count = MAX_BULLETS
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-500, -10, -500), Vector3(1000, 20, 1000))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A soft glow around each bullet, so they stand out from the textured floor.
func _add_halo(mesh: ArrayMesh) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.55))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = texture
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3.5
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plane.get_mesh_arrays())
	mesh.surface_set_material(1, material)


## Fires a bullet from the middle of the shooter. `bounces` below 0 uses max_bounces.
## Returns it, or null when there are already too many.
func fire(shooter: Node3D, direction: Vector3, speed: float, damage: int, bounces := -1) -> Bullet:
	if live.size() >= MAX_BULLETS:
		return null
	var bullet := Bullet.new()
	bullet.position = Vector3(shooter.global_position.x, HEIGHT, shooter.global_position.z)
	bullet.previous = bullet.position
	bullet.direction = Vector3(direction.x, 0.0, direction.z).normalized()
	bullet.speed = speed
	bullet.damage = damage
	bullet.bounces_allowed = max_bounces if bounces < 0 else bounces
	bullet.time_left = lifetime
	bullet.shooter_id = shooter.get_instance_id()
	bullet.from_player = shooter is Player
	live.append(bullet)
	return bullet


func _physics_process(delta: float) -> void:
	var targets := get_tree().get_nodes_in_group("players") + get_tree().get_nodes_in_group("enemies") \
			+ get_tree().get_nodes_in_group("bombs")
	_sort_targets(targets, delta)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = WORLD_LAYER | SHIELD_LAYER
	query.hit_from_inside = true
	for i in range(live.size() - 1, -1, -1):
		if not _step(live[i], delta, targets, space, query):
			live[i] = live[-1]
			live.pop_back()


func _process(_delta: float) -> void:
	# Physics runs at a fixed rate, so draw each bullet part-way between its last two positions.
	var fraction := Engine.get_physics_interpolation_fraction()
	multimesh.visible_instance_count = live.size()
	for i in live.size():
		var bullet := live[i]
		var armed := bullet.from_player and _can_hit_shooter(bullet)
		var shape := Vector3(0.34, 0.34, 0.34) if armed else Vector3(0.2, 0.2, 0.6)
		var facing := Basis.looking_at(bullet.direction).scaled_local(shape * bullet.size)
		multimesh.set_instance_transform(
				i, Transform3D(facing, bullet.previous.lerp(bullet.position, fraction)))
		var color := PLAYER_COLOR if bullet.from_player else ENEMY_COLOR
		multimesh.set_instance_color(i, ARMED_COLOR if armed else color)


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


## Returns false when the bullet is finished.
func _step(bullet: Bullet, delta: float, targets: Array[Node],
		space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D) -> bool:
	bullet.time_left -= delta
	if bullet.time_left <= 0.0:
		return false
	bullet.previous = bullet.position
	if bullet.homing > 0.0:
		bullet.steer_in -= 1
		if bullet.steer_in < 0:
			bullet.steer_in = STEER_EVERY - 1
			_home_in(bullet, delta * STEER_EVERY, targets)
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
		if _hit_target(bullet, from, near):
			return false
		if wall.is_empty():
			return true
		if bullet.bounces >= bullet.bounces_allowed:
			return false
		var normal: Vector3 = wall.normal
		normal.y = 0.0
		if normal.is_zero_approx():
			if not wall.collider is Shield:
				return false # started inside a wall
			# A moving shield has swept over the bullet, so carry it along in front.
			normal = wall.collider.facing()
			bullet.position = wall.collider.in_front(bullet.position, radius)
			if bullet.direction.dot(normal) > 0.0:
				return true
		bullet.direction = bullet.direction.bounce(normal.normalized())
		bullet.bounces += 1
		bullet.speed *= bounce_speed
		bullet.passed.clear()
		if bullet.splits > 0:
			_split(bullet, normal.normalized())
		# Always use up some distance, so a tight corner can't loop forever.
		distance -= maxf(travel, 0.01)
	return true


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


## Adds copies fanned out on both sides of a bullet that has just bounced.
func _split(bullet: Bullet, normal: Vector3) -> void:
	var extra := bullet.splits
	bullet.splits = 0
	for i in extra:
		if live.size() >= MAX_BULLETS:
			return
		var other := bullet.copy()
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
		if target.get_instance_id() in bullet.passed:
			continue
		var centre := Vector3(target.global_position.x, HEIGHT, target.global_position.z)
		var closest := Geometry3D.get_closest_point_to_segment(centre, from, bullet.position)
		var reach: float = target.hit_radius + RADIUS * bullet.size
		if closest.distance_squared_to(centre) <= reach * reach:
			if is_shooter:
				target.take_damage(self_damage)
				return true
			target.take_bullet(bullet.damage + bullet.bounce_damage * bullet.bounces, closest)
			if bullet.pierce <= bullet.passed.size():
				return true
			bullet.passed.append(target.get_instance_id())
	return false


func _can_hit_shooter(bullet: Bullet) -> bool:
	match self_hit:
		SelfHit.NEVER:
			return false
		SelfHit.AFTER_BOUNCE:
			return bullet.bounces > 0
	# ALWAYS still needs a moment for the bullet to leave the shooter.
	return bullet.bounces > 0 or lifetime - bullet.time_left > 0.1
