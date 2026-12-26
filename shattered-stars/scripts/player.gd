class_name Player
extends CharacterBody3D

## Health, armour or items changed.
signal changed
signal died

## Between bullets fired backwards by the Backfire upgrade, in radians.
const BACKFIRE_ANGLE := 0.3

@export var acceleration := 60.0
## The most health that can be lost in a second, however many enemies are close. Each hit is
## followed by a moment when nothing else hurts, and a bigger hit gives a longer one.
@export var most_damage_a_second := 2.0
## The longest that moment can be.
@export var longest_immunity := 1.5
## How close a bullet must pass to hit.
@export var hit_radius := 0.45
## Near misses that count towards one shot, with the Close call upgrade.
@export var most_close_calls := 3

var speed := 7.0
var max_health := 10
var health := 10
## Takes damage before health does.
var armor := 0
var items: Array[Item] = []
## What the ability button does. Null until one is chosen.
var ability: Ability
## The starting gun with every item applied.
var gun := Gun.new()
var _starting_gun := gun
var _fire_cooldown := 0.0
var _immunity_left := 0.0
var _close_calls := 0
# Whichever device was touched last decides how aiming works.
var _using_mouse := true


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_set_using_mouse(true)
	elif event is InputEventMouseMotion and not event.relative.is_zero_approx():
		_set_using_mouse(true)
	elif event is InputEventJoypadButton:
		_set_using_mouse(false)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.3:
		_set_using_mouse(false)


func _physics_process(delta: float) -> void:
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	_immunity_left = maxf(_immunity_left - delta, 0.0)
	$Visual.visible = fmod(_immunity_left, 0.16) < 0.1 # blinks while nothing can hurt

	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var wanted := Vector3(move.x, 0.0, move.y) * speed
	velocity = velocity.move_toward(wanted, acceleration * delta)
	move_and_slide()

	var aim := _aim_direction(wanted)
	if not aim.is_zero_approx():
		rotation.y = atan2(-aim.x, -aim.z)

	if Input.is_action_pressed("shoot") and _fire_cooldown == 0.0:
		_shoot()


func use_character(character: Character) -> void:
	speed = character.speed
	max_health = character.health
	health = max_health
	armor = 0
	items = []
	_update_ability()
	_starting_gun = Gun.create(character.gun)
	gun = _starting_gun
	for id in character.items:
		take(Item.create(id))
	changed.emit()


## Swaps the starting gun and health but keeps the items.
func change_character(character: Character) -> void:
	var kept := items
	var armor_kept := armor
	use_character(character)
	for item in kept:
		take(item)
	armor = armor_kept
	heal_fully()


func heal_fully() -> void:
	health = max_health
	changed.emit()


func remove_items() -> void:
	for item in items:
		max_health -= item.max_health
	items = []
	_update_ability()
	armor = 0
	gun = _starting_gun
	health = mini(health, max_health)
	changed.emit()


## Takes away one of these, if there are any.
func remove_item(item_id: String) -> void:
	for i in range(items.size() - 1, -1, -1):
		if items[i].id == item_id:
			armor = maxi(armor - items[i].armor, 0)
			var kept := items.duplicate()
			kept.remove_at(i)
			_replace_items(kept)
			return


## Gives the items held any changes made to them in the item editor.
func update_items() -> void:
	var updated: Array[Item] = []
	for item in items:
		updated.append(Item.create(item.id))
	_replace_items(updated)


func _replace_items(with: Array[Item]) -> void:
	for item in items:
		max_health -= item.max_health
	items = with
	for item in items:
		max_health += item.max_health
	health = mini(health, max_health)
	_update_ability()
	gun = _starting_gun.with_items(items)
	changed.emit()


## Bullets pass by for a while.
func protect(seconds: float) -> void:
	_immunity_left = seconds


func can_take(item: Item) -> bool:
	if item.only_heals():
		return health < max_health
	return item.most == 0 or count_of(item.id) < item.most


## Whether to offer it after a wave.
func is_worth_offering(item: Item) -> bool:
	return can_take(item) and gun.is_worth_adding(item, gun_with(item))


## What its card says, which depends on whether there is room for any bullets it adds.
func describe(item: Item) -> String:
	return gun.describe_full(gun_with(item)) if gun.is_too_full_for(item) else item.text


func count_of(item_id: String) -> int:
	return items.filter(func(item: Item) -> bool: return item.id == item_id).size()


## One of each kind held, in the order they were found.
func different_items() -> Array[Item]:
	var found: Dictionary[String, Item] = {}
	for item in items:
		if not found.has(item.id):
			found[item.id] = item
	var kinds: Array[Item] = []
	kinds.assign(found.values())
	return kinds


## What the gun would be with one more item.
func gun_with(item: Item) -> Gun:
	return _starting_gun.with_items(items + ([item] as Array[Item]))


func take(item: Item) -> void:
	max_health += item.max_health
	health = mini(health + item.heal + item.max_health, max_health)
	armor += item.armor
	if not item.ability.is_empty():
		items = items.filter(func(other: Item) -> bool: return other.ability.is_empty())
	if not item.only_heals():
		items.append(item)
		_update_ability()
		gun = _starting_gun.with_items(items)
	changed.emit()


## Matches the ability to the items held, keeping the one in use if it hasn't changed.
func _update_ability() -> void:
	var from: Item = null
	for item in items:
		if not item.ability.is_empty():
			from = item
	if ability != null and (from == null or from.id != ability.item.id):
		ability.free()
		ability = null
	if ability == null and from != null:
		ability = Ability.create(from)
		add_child(ability)
	elif ability != null and ability.item != from: # the same one, with other numbers
		ability.item = from
		Content.fill(ability, from.settings)


func is_alive() -> bool:
	return health > 0


func take_damage(amount: int) -> void:
	if not is_alive() or _immunity_left > 0.0 or DebugOptions.no_damage \
			or (ability != null and ability.protects()):
		return
	_immunity_left = minf(amount / most_damage_a_second, longest_immunity)
	var blocked := mini(armor, amount)
	armor -= blocked
	health = maxi(health - amount + blocked, 0)
	changed.emit()
	Sounds.play("player_hit" if health > 0 else "player_death")
	if health == 0:
		$Visual.show() # its body stays behind
		hide()
		$AimLine.set_physics_process(false)
		$AimLine.hide()
		set_physics_process(false)
		$Shape.set_deferred("disabled", true)
		died.emit()


func take_bullet(amount: int, _at: Vector3) -> void:
	take_damage(amount)


func take_blast(amount: int) -> void:
	take_damage(amount)


## A bullet that could have hurt went past; see scripts/bullets.gd.
func just_missed() -> void:
	_close_calls = mini(_close_calls + 1, most_close_calls)


## Shoves the player for a moment.
func push(speed_and_way: Vector3) -> void:
	velocity = speed_and_way


## Right stick first, then the mouse, then (on a gamepad) the direction of travel.
func _aim_direction(move_direction: Vector3) -> Vector3:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if not stick.is_zero_approx():
		return Vector3(stick.x, 0.0, stick.y)
	if not _using_mouse:
		return move_direction

	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector3.ZERO
	var mouse := get_viewport().get_mouse_position()
	var gun_plane := Plane(Vector3.UP, global_position.y + Bullets.HEIGHT)
	var point: Variant = gun_plane.intersects_ray(
			camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if point == null:
		return Vector3.ZERO
	var direction: Vector3 = point - global_position
	direction.y = 0.0
	return direction


func _shoot() -> void:
	_fire_cooldown = gun.fire_interval
	var bonus := gun.close_call * _close_calls
	_close_calls = 0
	for i in gun.bullets_per_shot:
		var across := randf() if gun.bullets_per_shot == 1 else i / float(gun.bullets_per_shot - 1)
		var angle := deg_to_rad(gun.spread_degrees) * (across - 0.5)
		@warning_ignore("integer_division")
		_fire(angle, bonus, i == gun.bullets_per_shot / 2)
	for i in gun.backfire:
		_fire(PI + BACKFIRE_ANGLE * (i - (gun.backfire - 1) / 2.0), bonus, false)
	$Visual.attack()


## Fires one bullet at this angle from straight ahead, in radians. Only the main one of each shot
## bounces, and so turns dangerous. The others stop at the first wall.
func _fire(angle: float, bonus: int, main: bool) -> void:
	var bullets: Bullets = get_tree().get_first_node_in_group("bullets")
	var bullet := bullets.fire(self, (-global_basis.z).rotated(Vector3.UP, angle),
			gun.bullet_speed, gun.damage + bonus, gun.bounces if main else 0)
	if bullet == null:
		return
	bullet.safe = not main
	bullet.bounce_damage = gun.bounce_damage
	bullet.bounce_boost = gun.bounce_boost
	bullet.splits = gun.splits
	bullet.pierce = gun.pierce
	bullet.homing = deg_to_rad(gun.homing)
	bullet.size = gun.size * (1.5 if bonus > 0 else 1.0)
	bullet.cutting = gun.cutting
	if gun.cutting > 0.0:
		bullet.size *= gun.blade_size
	bullet.blast = gun.blast
	bullet.shrapnel = gun.shrapnel
	bullet.pinball = gun.pinball > 0


func _set_using_mouse(value: bool) -> void:
	if value == _using_mouse:
		return
	_using_mouse = value
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_HIDDEN
