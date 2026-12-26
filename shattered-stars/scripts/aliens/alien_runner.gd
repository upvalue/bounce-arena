class_name AlienRunner
extends Enemy
## Runs at the nearest player and hurts them up close. Hatchlings, shards and trines are all this
## with different numbers. One with anything in `brings` splits into those when it is killed.

@export var damage := 1
@export var attack_range := 1.0
@export var attack_interval := 0.9
## Warning time before a hit lands. Getting out of reach in time avoids it.
@export var windup := 0.25
## How far round it comes at you, in degrees. It straightens out as it gets close.
@export var curve := 0.0
## How many it splits into, evenly spread.
@export var splits_into := 0

var _cooldown := 0.0
var _windup_left := 0.0
var _thrown := Vector3.ZERO

@onready var _hiding: Hiding = get_node_or_null("Hiding")


func _physics_process(delta: float) -> void:
	# It does nothing else while it is being thrown.
	if start_delay > 0.0 and not _thrown.is_zero_approx():
		velocity = _thrown
		move_and_slide()
		_thrown = _thrown.move_toward(Vector3.ZERO, delta * 25.0)
	super(delta)
	Brood.keep_inside(self)


## Sends it flying before it starts to run.
func throw(way_and_speed: Vector3) -> void:
	_thrown = way_and_speed


func _act(target: Player, delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	var offset := _way_to(target)
	if _windup_left > 0.0:
		_windup_left -= delta
		if _windup_left <= 0.0 and offset.length() <= attack_range + 0.2:
			target.take_damage(damage)
		return
	if offset.length() <= attack_range:
		_face(offset)
		if _cooldown == 0.0 and (_hiding == null or _hiding.can_attack()):
			_cooldown = attack_interval
			_windup_left = windup
			_pulse(1.35, windup)
			$Visual.attack()
		return
	var way := offset.rotated(Vector3.UP, deg_to_rad(curve) * clampf((offset.length() - 2.0) / 4.0, 0.0, 1.0))
	_face(way)
	_walk(way, delta)


func _break_apart() -> void:
	if splits_into == 0:
		super()
		return
	# Its pieces are the ones it splits into, so only the flash and smoke are added.
	Wreckage.of(get_parent()).burst(global_position, Wreckage.size_for(hit_radius), _push)
	var turned: float = $Visual.global_rotation.y
	for i in splits_into:
		# The model's own parts start at the back and go round the same way.
		var way := Vector3.BACK.rotated(Vector3.UP, turned + TAU * i / splits_into)
		var piece := Brood.let_loose(self, brings[0], global_position + way * 0.4) as AlienRunner
		if piece == null:
			continue
		piece.start_delay = 0.4
		piece.throw(way * 9.0)
		piece.rotation.y = atan2(way.x, way.z)
		piece.curve = absf(piece.curve) * (i - (splits_into - 1) / 2.0)
