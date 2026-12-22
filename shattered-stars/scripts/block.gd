@tool
class_name Block
extends StaticBody3D
## A solid box that blocks movement and bounces bullets. Used for walls and cover.

@export var size := Vector3(2.5, 2.0, 2.5):
	set(value):
		size = value
		_update()
## Tints the texture, or colours the box when there is no texture.
@export var color := Color(0.5, 0.47, 0.42):
	set(value):
		color = value
		_update()
## Repeats across each side a whole number of times, so panels are never cut off.
@export var texture: Texture2D:
	set(value):
		texture = value
		_update()
## Used instead of the colour and texture when set.
@export var material: Material:
	set(value):
		material = value
		_update()
## Roughly how many metres one copy of the texture covers.
@export var tile_size := 2.0:
	set(value):
		tile_size = value
		_update()

var _visual := MeshInstance3D.new()
var _shape := BoxShape3D.new()
var _material := StandardMaterial3D.new()


func _init() -> void:
	collision_mask = 0
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	_material.roughness = 0.8
	add_child(_visual)
	var collision := CollisionShape3D.new()
	collision.shape = _shape
	add_child(collision)
	_update()


func _update() -> void:
	_shape.size = size
	_material.albedo_color = color
	_material.albedo_texture = texture
	_visual.mesh = _box_mesh()


func _box_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for normal: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT,
			Vector3.FORWARD, Vector3.BACK]:
		var up := Vector3.FORWARD if normal.y != 0.0 else Vector3.UP
		var right := up.cross(normal)
		var repeats := Vector2(_repeats(right), _repeats(up))
		surface.set_normal(normal)
		for corner: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1),
				Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
			surface.set_uv(Vector2(corner.x, 1.0 - corner.y) * repeats)
			surface.add_vertex((normal + right * (corner.x * 2.0 - 1.0)
					+ up * (corner.y * 2.0 - 1.0)) * size / 2.0)
	surface.generate_tangents()
	surface.set_material(material if material != null else _material)
	return surface.commit()


func _repeats(along: Vector3) -> float:
	return maxf(1.0, roundf(absf(along.dot(size)) / tile_size))
