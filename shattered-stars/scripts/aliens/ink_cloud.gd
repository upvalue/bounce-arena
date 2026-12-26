class_name InkCloud
extends Node3D
## A cloud that hides whatever is under it, but never bullets, tall cover or what is close to the
## player. It does no damage. See scripts/aliens/hiding.gd for who lets them out.

const SCENE := "res://scenes/aliens/ink_cloud.tscn"
const LASTS := 6.0
const GROWS := 0.4
const FADES := 1.5
## How far across it is at size 1.
const WIDTH := 7.0
## When there are more than this, the oldest starts to fade.
const MOST := 2

var _age := 0.0
var _size := 1.0

@onready var _ink: MeshInstance3D = $Visual/Ink


static func let_out(arena: Node, at: Vector3, size: float) -> void:
	var others := arena.get_tree().get_nodes_in_group("ink")
	for i in others.size() - MOST + 1:
		others[i].fade()
	var cloud: InkCloud = load(SCENE).instantiate()
	cloud._size = size
	cloud.position = Vector3(at.x, 0.0, at.z)
	arena.add_child.call_deferred(cloud)


## Whether there is ink, even if it is fading, over this spot, or within `margin` of it.
static func covers(tree: SceneTree, at: Vector3, margin := 0.0) -> bool:
	for cloud: InkCloud in tree.get_nodes_in_group("any_ink"):
		var gap := cloud.global_position - at
		if Vector2(gap.x, gap.z).length() < WIDTH / 2.0 * cloud._size + margin:
			return true
	return false


func _ready() -> void:
	# Only sideways, so that it stays below the tops of the cover.
	_ink.scale = Vector3(_size, 1.0, _size)
	_ink.set_instance_shader_parameter("seed", randf())
	_ink.set_instance_shader_parameter("grow", 0.0)


func fade() -> void:
	_age = maxf(_age, LASTS - FADES)


func _physics_process(delta: float) -> void:
	var arena := get_parent() as Arena
	if arena != null and not arena.stage in [Arena.Stage.FIGHT, Arena.Stage.PRACTICE]:
		fade()
	_age += delta
	if _age >= LASTS:
		queue_free()
		return
	if _age > LASTS - FADES:
		remove_from_group("ink")


func _process(_delta: float) -> void:
	_ink.set_instance_shader_parameter("grow", ease(clampf(_age / GROWS, 0.0, 1.0), 0.4))
	_ink.set_instance_shader_parameter("fade", clampf((_age - LASTS + FADES) / FADES, 0.0, 1.0))
	var player := get_tree().get_first_node_in_group("players") as Node3D
	if player != null:
		_ink.set_instance_shader_parameter("player_at", player.global_position)
