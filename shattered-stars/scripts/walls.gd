@tool
class_name Walls
extends Node3D
## Builds a rectangular floor with four walls and corner lights. Set the size in the Inspector.

const THICKNESS := 1.0
const HEIGHT := 2.0
const FLOOR := preload("res://assets/textures/floor.png")
const WALL := preload("res://assets/textures/wall.png")
const TRIM := preload("res://assets/textures/hazard.png")
const FLOOR_TINT := Color(0.72, 0.72, 0.75)
const WALL_TINT := Color(0.9, 0.86, 0.82)
## Darker than a bounced bullet's yellow, so the two are never confused.
const TRIM_TINT := Color(0.5, 0.45, 0.4)
const LAMP := Color(1.0, 0.72, 0.42)
const SLIME := Color(0.4, 1.0, 0.35)

@export var size := Vector2(20.0, 14.0):
	set(value):
		size = value
		if is_node_ready():
			_build()
## Used instead of the usual textures when set.
@export var floor_material: Material
@export var wall_material: Material


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		child.free()
	var outer := size + Vector2.ONE * THICKNESS * 2.0
	var x := (size.x + THICKNESS) / 2.0
	var z := (size.y + THICKNESS) / 2.0
	var mid := HEIGHT / 2.0
	_add_block(Vector3(0, -0.5, 0), Vector3(outer.x, 1.0, outer.y), FLOOR, FLOOR_TINT,
			floor_material)
	_add_block(Vector3(0, mid, -z), Vector3(outer.x, HEIGHT, THICKNESS))
	_add_block(Vector3(0, mid, z), Vector3(outer.x, HEIGHT, THICKNESS))
	_add_block(Vector3(-x, mid, 0), Vector3(THICKNESS, HEIGHT, size.y))
	_add_block(Vector3(x, mid, 0), Vector3(THICKNESS, HEIGHT, size.y))
	_add_trim(Vector3(0, HEIGHT, -size.y / 2.0 - 0.1), Vector3(size.x, 0.06, 0.2))
	_add_trim(Vector3(0, HEIGHT, size.y / 2.0 + 0.1), Vector3(size.x, 0.06, 0.2))
	_add_trim(Vector3(-size.x / 2.0 - 0.1, HEIGHT, 0), Vector3(0.2, 0.06, size.y))
	_add_trim(Vector3(size.x / 2.0 + 0.1, HEIGHT, 0), Vector3(0.2, 0.06, size.y))
	var corner := size / 2.0 - Vector2(1.5, 1.5)
	_add_light(Vector3(-corner.x, 2.6, -corner.y), LAMP)
	_add_light(Vector3(corner.x, 2.6, corner.y), LAMP)
	_add_light(Vector3(corner.x, 1.6, -corner.y), SLIME)
	_add_light(Vector3(-corner.x, 1.6, corner.y), SLIME)


func _add_block(at: Vector3, block_size: Vector3, texture: Texture2D = WALL,
		tint := WALL_TINT, material := wall_material) -> Block:
	var block := Block.new()
	block.position = at
	block.size = block_size
	block.texture = texture
	block.color = tint
	block.material = material
	add_child(block)
	return block


## A warning stripe along the inside top edge, which marks where bullets bounce.
func _add_trim(at: Vector3, trim_size: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = TRIM
	material.albedo_color = TRIM_TINT
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	var mesh := BoxMesh.new()
	mesh.size = trim_size
	mesh.material = material
	var trim := MeshInstance3D.new()
	trim.mesh = mesh
	trim.position = at
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trim)


func _add_light(at: Vector3, tint: Color) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.light_energy = 2.4
	light.omni_range = 8.0
	add_child(light)
