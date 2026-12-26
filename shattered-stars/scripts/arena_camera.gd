extends Camera3D
## Keeps the whole arena in view. A window narrower than this shape shows more above and below
## instead of cutting off the sides.

const NARROWEST := 1.2

@onready var _usual_fov := fov


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var shape := get_viewport().get_visible_rect().size
	if shape.x / shape.y >= NARROWEST:
		keep_aspect = KEEP_HEIGHT
		fov = _usual_fov
	else:
		keep_aspect = KEEP_WIDTH
		fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_usual_fov) / 2.0) * NARROWEST))
