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


var live: Array[Bullet] = []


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
func fire(shooter: Node3D, direction: Vector3, speed: float, damage: int, bounces := -1) -> void:
	if live.size() >= MAX_BULLETS:
		return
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


func _physics_process(delta: float) -> void:
	var targets := get_tree().get_nodes_in_group("players") + get_tree().get_nodes_in_group("enemies")
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	query.collision_mask = WORLD_LAYER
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
		var facing := Basis.looking_at(bullet.direction).scaled_local(shape)
		multimesh.set_instance_transform(
				i, Transform3D(facing, bullet.previous.lerp(bullet.position, fraction)))
		var color := PLAYER_COLOR if bullet.from_player else ENEMY_COLOR
		multimesh.set_instance_color(i, ARMED_COLOR if armed else color)


## Returns false when the bullet is finished.
func _step(bullet: Bullet, delta: float, targets: Array[Node],
		space: PhysicsDirectSpaceState3D, query: PhysicsRayQueryParameters3D) -> bool:
	bullet.time_left -= delta
	if bullet.time_left <= 0.0:
		return false
	bullet.previous = bullet.position
	var distance := bullet.speed * delta
	while distance > 0.0:
		var from := bullet.position
		query.from = from
		# Look slightly ahead so the bullet's edge, not its centre, touches the wall.
		query.to = from + bullet.direction * (distance + RADIUS)
		var wall := space.intersect_ray(query)
		var travel := distance
		if not wall.is_empty():
			travel = clampf(from.distance_to(wall.position) - RADIUS, 0.0, distance)
		bullet.position = from + bullet.direction * travel
		if _hit_target(bullet, from, targets):
			return false
		if wall.is_empty():
			return true
		if bullet.bounces >= bullet.bounces_allowed:
			return false
		var normal: Vector3 = wall.normal
		normal.y = 0.0
		if normal.is_zero_approx():
			return false # started inside a wall
		bullet.direction = bullet.direction.bounce(normal.normalized())
		bullet.bounces += 1
		bullet.speed *= bounce_speed
		# Always use up some distance, so a tight corner can't loop forever.
		distance -= maxf(travel, 0.01)
	return true


func _hit_target(bullet: Bullet, from: Vector3, targets: Array[Node]) -> bool:
	for target: Node3D in targets:
		if not target.is_alive():
			continue
		var is_shooter := target.get_instance_id() == bullet.shooter_id
		if is_shooter and not _can_hit_shooter(bullet):
			continue
		var centre := Vector3(target.global_position.x, HEIGHT, target.global_position.z)
		var closest := Geometry3D.get_closest_point_to_segment(centre, from, bullet.position)
		var reach: float = target.HIT_RADIUS + RADIUS
		if closest.distance_squared_to(centre) <= reach * reach:
			target.take_damage(self_damage if is_shooter else bullet.damage)
			return true
	return false


func _can_hit_shooter(bullet: Bullet) -> bool:
	match self_hit:
		SelfHit.NEVER:
			return false
		SelfHit.AFTER_BOUNCE:
			return bullet.bounces > 0
	# ALWAYS still needs a moment for the bullet to leave the shooter.
	return bullet.bounces > 0 or lifetime - bullet.time_left > 0.1
