extends Camera3D
## Follows the player, but stays over the room so the screen isn't half empty near walls.

## Roughly how much floor is visible either side of the camera's centre.
const VISIBLE_HALF := Vector2(8.0, 5.0)

@export var target: Node3D
@export var offset := Vector3(0.0, 17.0, 9.0)
@export var follow_speed := 8.0

var _limit := Vector2.ZERO


func _ready() -> void:
	var walls: Walls = $"../Walls"
	_limit = (walls.size / 2.0 - VISIBLE_HALF).max(Vector2.ZERO)
	global_position = _goal(target.global_position)
	look_at(global_position - offset)


func _process(delta: float) -> void:
	var goal := _goal(target.get_global_transform_interpolated().origin)
	global_position = global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))


func _goal(focus: Vector3) -> Vector3:
	return Vector3(clampf(focus.x, -_limit.x, _limit.x), 0.0,
			clampf(focus.z, -_limit.y, _limit.y)) + offset
