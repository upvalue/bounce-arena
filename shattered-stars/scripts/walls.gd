@tool
class_name Walls
extends Node3D
## Builds a rectangular floor with four walls. Set the size in the Inspector.

const THICKNESS := 1.0
const HEIGHT := 2.0
const FLOOR_COLOR := Color(0.21, 0.24, 0.29)

@export var size := Vector2(20.0, 14.0):
	set(value):
		size = value
		if is_node_ready():
			_build()


func _ready() -> void:
	_build()


func _build() -> void:
	for child in get_children():
		child.free()
	var outer := size + Vector2.ONE * THICKNESS * 2.0
	var x := (size.x + THICKNESS) / 2.0
	var z := (size.y + THICKNESS) / 2.0
	var mid := HEIGHT / 2.0
	_add_block(Vector3(0, -0.5, 0), Vector3(outer.x, 1.0, outer.y)).color = FLOOR_COLOR
	_add_block(Vector3(0, mid, -z), Vector3(outer.x, HEIGHT, THICKNESS))
	_add_block(Vector3(0, mid, z), Vector3(outer.x, HEIGHT, THICKNESS))
	_add_block(Vector3(-x, mid, 0), Vector3(THICKNESS, HEIGHT, size.y))
	_add_block(Vector3(x, mid, 0), Vector3(THICKNESS, HEIGHT, size.y))


func _add_block(at: Vector3, block_size: Vector3) -> Block:
	var block := Block.new()
	block.position = at
	block.size = block_size
	add_child(block)
	return block
