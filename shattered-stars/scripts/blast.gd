extends Node3D
## The flash of a bomb going off. Removes itself.

const LASTS := 0.35


func _ready() -> void:
	var material: StandardMaterial3D = $Visual/Ball.material_override.duplicate()
	$Visual/Ball.material_override = material
	$Visual.scale = Vector3.ONE * 0.4
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property($Visual, "scale", Vector3.ONE * Bomb.BLAST_RADIUS, LASTS * 0.5) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(material, "albedo_color:a", 0.0, LASTS)
	tween.tween_property($Light, "light_energy", 0.0, LASTS)
	tween.chain().tween_callback(queue_free)
