class_name Ability
extends Node3D
## Something the player can do with its own button, then has to wait to do again. This part does
## the waiting. Each ability extends it in scripts/abilities/ and fills in _use().
## They are listed with the items, in content/items.gd, and their numbers are set there.

const SCRIPT := "res://scripts/abilities/%s.gd"
## A press this long before it is ready still counts.
const EARLY := 0.15

## Seconds between one use and the next.
var cooldown := 5.0
## What gave the player this ability.
var item: Item

var _wait := 0.0
var _pressed_for := 0.0
var _ring: AbilityEffect

@onready var _player: Player = get_parent()


static func create(from: Item) -> Ability:
	var ability: Ability = load(SCRIPT % from.ability).new()
	ability.item = from
	Content.fill(ability, from.settings)
	return ability


func _physics_process(delta: float) -> void:
	if not _player.is_alive():
		return
	if _wait > 0.0 and _wait <= delta:
		Sounds.play("ability_ready")
	_wait = maxf(_wait - delta, 0.0)
	_pressed_for = maxf(_pressed_for - delta, 0.0)
	if Input.is_action_just_pressed("ability"):
		_pressed_for = EARLY
	if _pressed_for > 0.0 and _wait == 0.0 and _use():
		_pressed_for = 0.0
		_wait = cooldown
		_ring = AbilityEffect.add(self, AbilityEffect.Kind.CHARGE, global_position, 0.75, cooldown + 0.25)
	if is_instance_valid(_ring):
		_ring.set_amount(charge())
	_act(delta)


## 0 just after it is used, and 1 when it is ready.
func charge() -> float:
	return 1.0 - _wait / cooldown


## Whether nothing can hurt the player at the moment.
func protects() -> bool:
	return false


## Returns false if there was nothing to do, so the wait doesn't start.
func _use() -> bool:
	return false


func _act(_delta: float) -> void:
	pass


func _bullets() -> Bullets:
	return get_tree().get_first_node_in_group("bullets")


## From the player to a bullet, along the floor.
func _offset_to(bullet: Bullets.Bullet) -> Vector3:
	var offset := bullet.position - global_position
	offset.y = 0.0
	return offset
