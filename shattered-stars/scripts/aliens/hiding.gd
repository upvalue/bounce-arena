class_name Hiding
extends Node
## Put under an enemy, with the name Hiding, to let it fade out of sight or let out clouds of ink.
## Which aliens hide is decided only by this: change the numbers in an enemy's scene, or delete
## the node to stop it hiding. Works for any enemy whose model has a hiding material.

const MATERIALS := "res://assets/factions/aliens/materials/%s_cloak.tres"
const FADE := 0.4
## It must have been in view for this long before it can hurt anyone.
const SEEN_FIRST := 0.5
## Above the ink's 5, and below the bullets' 9.
const OVER_INK := 6
## Counts as under the ink this far outside it, since a boss is wide.
const INK_MARGIN := 2.5

## Fades out as soon as it arrives, for this many seconds.
@export var on_arrival := 0.0
## Comes back into view when the player is this close.
@export var shows_within := 3.5
@export var shows_when_hit := true
## How strong the outline is while it is hidden. A boss needs more, so that it can always be found.
@export var outline := 1.0
## Drawn on top of ink, so that a cloud never covers it. For bosses.
@export var shows_through_ink := false
## Sizes of the clouds it lets out. 1 is 7 metres across, and 0 is none.
@export var ink_when_first_hit := 0.0
@export var ink_when_killed := 0.0

var _hidden_left := 0.0
## 0 is in full view and 1 is hidden.
var _faded := 0.0
var _seen_for := SEEN_FIRST
var _last_health := 0
var _inked := false
var _in_ink := false
## Meshes that have the hiding material on. Parts of a boss can come off and be gone.
var _meshes: Array[MeshInstance3D] = []
var _materials: Dictionary[String, ShaderMaterial] = {}

@onready var _enemy: Enemy = get_parent()


func _ready() -> void:
	_last_health = _enemy.health
	_enemy.killed.connect(_on_killed)
	var arena := _enemy.get_parent() as Arena
	if on_arrival > 0.0 and (arena == null or arena.wave == null or arena.wave.hides):
		hide_for(on_arrival)


func _physics_process(delta: float) -> void:
	if _enemy.health < _last_health:
		_last_health = _enemy.health
		_on_hit()
	if not _enemy.is_alive():
		return # its model has been taken away to break apart
	_hidden_left -= delta
	if _hidden_left > 0.0 and shows_within > 0.0 and _player_is_near():
		_hidden_left = 0.0
		Sounds.play("enemy_warn")
	var wanted := 1.0 if _hidden_left > 0.0 else 0.0
	var in_ink := shows_through_ink and InkCloud.covers(get_tree(), _enemy.global_position, INK_MARGIN)
	if _faded != wanted or in_ink != _in_ink:
		_in_ink = in_ink
		_fade_to(move_toward(_faded, wanted, delta / FADE))
	_seen_for = _seen_for + delta if wanted == 0.0 else 0.0


func hide_for(seconds: float) -> void:
	_hidden_left = seconds
	_seen_for = 0.0


func show_now() -> void:
	_hidden_left = 0.0
	_in_ink = false
	_fade_to(0.0)


func is_hidden() -> bool:
	return _hidden_left > 0.0


## False until the player has had time to see it.
func can_attack() -> bool:
	return _seen_for >= SEEN_FIRST


func let_out_ink(size: float) -> void:
	if size > 0.0:
		InkCloud.let_out(_enemy.get_parent(), _enemy.global_position, size)


func _on_hit() -> void:
	if shows_when_hit:
		_hidden_left = 0.0
	if not _inked:
		_inked = true
		let_out_ink(ink_when_first_hit)


func _on_killed() -> void:
	let_out_ink(ink_when_killed)


func _player_is_near() -> bool:
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_alive() and player.global_position.distance_to(_enemy.global_position) < shows_within:
			return true
	return false


## The hiding material is also what draws a boss on top of ink, so it stays on until both are over.
func _fade_to(amount: float) -> void:
	_faded = amount
	var needed := amount > 0.0 or _in_ink
	if needed and _meshes.is_empty():
		_put_on()
	for mesh: Variant in _meshes:
		if not is_instance_valid(mesh):
			continue # a part that has come off
		if needed:
			mesh.set_instance_shader_parameter("cloak", amount)
		else:
			mesh.material_override = null
	if not needed:
		_meshes.clear()


func _put_on() -> void:
	for mesh: MeshInstance3D in _enemy.get_node("Visual").find_children("*", "MeshInstance3D", true, false):
		var usual := mesh.mesh.surface_get_material(0)
		if usual != null and ResourceLoader.exists(MATERIALS % usual.resource_name):
			mesh.material_override = _material_for(usual.resource_name)
			_meshes.append(mesh)


## The shared material, or this one's own if it is drawn differently.
func _material_for(usual: String) -> ShaderMaterial:
	if not _materials.has(usual):
		var material: ShaderMaterial = load(MATERIALS % usual)
		if outline != 1.0 or shows_through_ink:
			material = material.duplicate()
			material.set_shader_parameter("outline", outline)
			if shows_through_ink:
				material.render_priority = OVER_INK
		_materials[usual] = material
	return _materials[usual]
