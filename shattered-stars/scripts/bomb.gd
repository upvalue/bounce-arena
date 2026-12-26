class_name Bomb
extends Node3D
## Lies on the floor until someone comes close, a bullet hits it or its time is up. Then it
## flashes and blows up, hurting everyone near and setting off other bombs.
## It isn't an enemy, so it never holds up the end of a wave.

const SCENE := "res://scenes/bomb.tscn"
const BLAST := "res://scenes/blast.tscn"
const LIES_FOR := 12.0
## Sets it off when the player is this close.
const NOTICES := 1.2
const FLASHES_FOR := 0.6
const BLAST_RADIUS := 2.2
const DAMAGE := 2
## Between one bomb and the next in a chain.
const CHAIN_DELAY := 0.15

var hit_radius := 0.4
var _age := 0.0
## Below 0 until it is set off.
var _fuse := -1.0
var _gone := false
var _lamp: Node3D

@onready var _ring: MeshInstance3D = $Ring


static func create(at: Vector3) -> Bomb:
	var bomb: Bomb = load(SCENE).instantiate()
	bomb.position = Vector3(at.x, 0.0, at.z)
	return bomb


func _ready() -> void:
	_ring.scale = Vector3(BLAST_RADIUS, 1.0, BLAST_RADIUS)
	_find_lamp()


## Uses another model, for an enemy that turns into a bomb.
func use_model(model: Node3D) -> void:
	for child in $Visual.get_children():
		child.free()
	model.reparent($Visual)
	_find_lamp()


func set_off(after := FLASHES_FOR) -> void:
	if _fuse < 0.0 and after >= FLASHES_FOR:
		Sounds.play("bomb_fuse")
	if _fuse < 0.0 or after < _fuse:
		_fuse = after


## Dies down without going off.
func fizzle() -> void:
	if _gone:
		return
	_gone = true
	_ring.hide()
	var tween := create_tween()
	tween.tween_property($Visual, "scale", Vector3.ONE * 0.01, 0.3)
	tween.tween_callback(queue_free)


func is_alive() -> bool:
	return not _gone


func take_bullet(_amount: int, _at: Vector3) -> void:
	set_off()


func _find_lamp() -> void:
	_lamp = $Visual.find_child("*Lamp*", true, false) as Node3D


func _physics_process(delta: float) -> void:
	if _gone:
		return
	_age += delta
	if _fuse >= 0.0:
		_fuse -= delta
		if _fuse < 0.0:
			_blow_up()
			return
	elif _age >= LIES_FOR or _player_is_near():
		set_off()
	var flashing := _fuse >= 0.0
	_ring.visible = flashing
	var on := fmod(_age, 0.12 if flashing else 1.0) < (0.06 if flashing else 0.25)
	if _lamp != null:
		_lamp.scale = Vector3.ONE * (1.8 if on else 0.6)
	$Visual.scale = Vector3.ONE * (1.25 if on and flashing else 1.0)


func _player_is_near() -> bool:
	for player: Player in get_tree().get_nodes_in_group("players"):
		if player.is_alive() and _gap(player) < NOTICES:
			return true
	return false


func _blow_up() -> void:
	_gone = true
	Sounds.play("bomb_blast")
	var blast: Node3D = load(BLAST).instantiate()
	blast.position = position
	get_parent().add_child(blast)
	Wreckage.of(get_parent()).shatter($Visual, Wreckage.size_for(hit_radius))
	for who: Node3D in get_tree().get_nodes_in_group("players") + get_tree().get_nodes_in_group("enemies"):
		if who.is_alive() and _gap(who) < BLAST_RADIUS + who.hit_radius * 0.5:
			who.take_blast(DAMAGE)
	for other: Bomb in get_tree().get_nodes_in_group("bombs"):
		if other.is_alive() and _gap(other) < BLAST_RADIUS:
			other.set_off(CHAIN_DELAY)
	queue_free()


func _gap(who: Node3D) -> float:
	return Vector2(who.global_position.x - global_position.x,
			who.global_position.z - global_position.z).length()
