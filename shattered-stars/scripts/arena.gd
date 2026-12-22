class_name Arena
extends Room
## A room for quickly trying loadouts. Enemies keep arriving, and turrets appear at the
## markers under TurretSpots. The chosen loadout is kept when the room restarts.

## How long the floor glows before an enemy appears there.
const WARNING := 0.9
const WARNING_COLOR := Color(1.0, 0.35, 0.12)

static var _chosen := 0

@export_group("Turrets")
@export var turret_scene: PackedScene
@export var max_turrets := 3
## Every so many arrivals, a turret is tried first.
@export var turret_every := 4

var loadouts := Loadout.find()
var _arrivals := 0
var _walkers_coming := 0
## Spots with a turret on the way or standing there.
var _taken_spots: Array[Node] = []


func _ready() -> void:
	super()
	choose_loadout(_chosen)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("loadout_next"):
		choose_loadout(_chosen + 1)
	elif event.is_action_pressed("loadout_previous"):
		choose_loadout(_chosen - 1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < loadouts.size():
			choose_loadout(number)


func choose_loadout(index: int) -> void:
	_chosen = posmod(index, loadouts.size())
	player.use_loadout(loadouts[_chosen])
	var names := PackedStringArray()
	for i in loadouts.size():
		names.append(("[%d %s]" if i == _chosen else "%d %s") % [i + 1, loadouts[i].title])
	$HUD/Loadouts.text = "%s\n%s\nQ / E, number keys or D-pad: change loadout" % [
			loadouts[_chosen].description, "    ".join(names)]


func turrets() -> Array[Enemy]:
	return enemies().filter(func(enemy: Enemy) -> bool: return enemy is Turret)


func _scenes_to_warm_up() -> Array[PackedScene]:
	return super() + ([turret_scene] as Array[PackedScene])


func _spawn() -> void:
	_arrivals += 1
	if _arrivals % turret_every == 1 and _send_turret():
		return
	if enemies().size() - turrets().size() + _walkers_coming < max_enemies:
		_walkers_coming += 1
		await _arrive(spawn_scenes.pick_random(), _pick_spawn_point())
		_walkers_coming -= 1


func _send_turret() -> bool:
	if _taken_spots.size() >= max_turrets:
		return false
	var free := $TurretSpots.get_children().filter(func(spot: Node3D) -> bool:
		return not spot in _taken_spots \
				and spot.global_position.distance_to(player.global_position) > 5.0)
	if free.is_empty():
		return false
	var spot: Node3D = free.pick_random()
	_taken_spots.append(spot)
	_place_turret(spot)
	return true


func _place_turret(spot: Node3D) -> void:
	var turret := await _arrive(turret_scene, spot.global_position)
	if turret == null:
		_taken_spots.erase(spot)
	else:
		turret.killed.connect(func() -> void: _taken_spots.erase(spot))


## Warns, then adds the enemy. Gives up if the player is standing there or the room is over.
func _arrive(scene: PackedScene, at: Vector3) -> Enemy:
	var marker := _add_warning(at)
	await marker.tree_exited
	if not is_inside_tree() or finished or at.distance_to(player.global_position) < 1.5:
		return null
	return add_enemy(scene, at)


func _add_warning(at: Vector3) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(WARNING_COLOR, 0.15)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.75
	ring.outer_radius = 0.9
	ring.rings = 24
	ring.ring_segments = 4
	ring.material = material
	var marker := MeshInstance3D.new()
	marker.mesh = ring
	marker.position = at + Vector3.UP * 0.05
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	var tween := marker.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(material, "albedo_color:a", 0.8, WARNING)
	tween.parallel().tween_property(marker, "scale", Vector3(0.6, 1.0, 0.6), WARNING)
	tween.tween_callback(marker.queue_free)
	return marker
