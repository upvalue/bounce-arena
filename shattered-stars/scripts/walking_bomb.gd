extends Enemy
## Walks at the player. Close up, or when killed, it turns into a lit bomb.

@export var goes_off_within := 1.5


func _ready() -> void:
	killed.connect(_become_bomb)


func _act(target: Player, delta: float) -> void:
	if global_position.distance_to(target.global_position) <= goes_off_within:
		take_damage(health)
		return
	var way := _way_to(target)
	_face(way)
	_walk(way, delta)


func _become_bomb() -> void:
	var bomb := Bomb.create(global_position)
	bomb.rotation = rotation
	get_parent().add_child(bomb)
	bomb.use_model($Visual/Model)
	bomb.set_off()
