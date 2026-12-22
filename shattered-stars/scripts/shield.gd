class_name Shield
extends StaticBody3D
## A flat plate that bullets bounce off, carried by an enemy. It doesn't block walking.
## Its front faces -Z. Keep it outside the enemy's hit_radius, or shots reach the enemy first.

@export var size := Vector3(3.0, 2.0, 0.6)


func _init() -> void:
	collision_layer = Bullets.SHIELD_LAYER
	collision_mask = 0


func _ready() -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	add_child(shape)


func facing() -> Vector3:
	return -global_basis.orthonormalized().z


## The same place, moved out to just in front of the plate.
func in_front(at: Vector3, gap: float) -> Vector3:
	var local := global_transform.affine_inverse() * at
	local.z = -size.z / 2.0 - gap - 0.01
	var moved := global_transform * local
	return Vector3(moved.x, at.y, moved.z)
