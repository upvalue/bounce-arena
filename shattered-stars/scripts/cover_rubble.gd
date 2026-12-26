extends Node3D
## What is left of a piece of cover: chunks thrown up, then a low heap that blocks nothing.


func _ready() -> void:
	$Visual/Chunks.restart()
	$Visual/Dust.restart()
	$Visual/Heap.scale = Vector3(1.0, 0.05, 1.0)
	create_tween().tween_property($Visual/Heap, "scale", Vector3.ONE, 0.2)
