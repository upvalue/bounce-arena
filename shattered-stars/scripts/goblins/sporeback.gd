extends "res://scripts/chaser.gd"
## Slow and tough, with claws. Leaves a large pool of poison where it dies.


func _ready() -> void:
	killed.connect(func() -> void: Poison.of(get_parent()).add_pool(global_position, true))
