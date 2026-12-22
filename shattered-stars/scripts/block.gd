@tool
class_name Block
extends StaticBody3D
## A solid box that blocks movement and bounces bullets. Used for walls and cover.

@export var size := Vector3(2.5, 2.0, 2.5):
	set(value):
		size = value
		_update()
@export var color := Color(0.5, 0.47, 0.42):
	set(value):
		color = value
		_update()

var _mesh := BoxMesh.new()
var _shape := BoxShape3D.new()
var _material := StandardMaterial3D.new()


func _init() -> void:
	collision_mask = 0
	_mesh.material = _material
	var visual := MeshInstance3D.new()
	visual.mesh = _mesh
	add_child(visual)
	var collision := CollisionShape3D.new()
	collision.shape = _shape
	add_child(collision)
	_update()


func _update() -> void:
	_mesh.size = size
	_shape.size = size
	_material.albedo_color = color
