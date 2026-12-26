class_name HealthBar
extends Control
## The player's health, with a notch for each point and any armour added on the end.
## Health just lost stays pale for a moment, so a hit can be seen without looking for it.

const POINT := 17.0
const LONGEST := 320.0
const FILL := Color(0.36, 0.72, 0.48)
const LOW_FILL := Color(0.86, 0.3, 0.24)
const LOST := Color(0.9, 0.88, 0.82, 0.85)
const EMPTY := Color(0.17, 0.19, 0.21, 0.9)
const GAP := Color(0, 0, 0, 0.55)
const ARMOR := Color(0.62, 0.7, 0.8)
## At this share of full health or less, it changes colour.
const LOW := 0.3
## How long lost health stays pale, and then how much of the bar goes each second.
const HOLD := 0.35
const DRAIN := 0.8

var _health := 0
var _most := 1
var _armor := 0
var _pale := 0.0
var _hold := 0.0


func show_health(health: int, most: int, armor: int) -> void:
	if health == _health and most == _most and armor == _armor:
		return
	if health < _health:
		_hold = HOLD
	_health = health
	_most = maxi(most, 1)
	_armor = armor
	custom_minimum_size.x = _width() + (_point() * _armor + 3.0 if _armor > 0 else 0.0)
	queue_redraw()


func _process(delta: float) -> void:
	var now := _health / float(_most)
	if _pale <= now:
		_pale = now
		return
	_hold -= delta
	if _hold <= 0.0:
		_pale = maxf(_pale - DRAIN * delta, now)
	queue_redraw()


func _draw() -> void:
	var share := clampf(_health / float(_most), 0.0, 1.0)
	draw_rect(Rect2(-1, -1, _width() + 2, size.y + 2), GAP)
	draw_rect(Rect2(0, 0, _width(), size.y), EMPTY)
	draw_rect(Rect2(0, 0, _width() * minf(_pale, 1.0), size.y), LOST)
	draw_rect(Rect2(0, 0, _width() * share, size.y), LOW_FILL if share <= LOW else FILL)
	if _point() >= 6.0:
		for i in range(1, _most):
			draw_rect(Rect2(i * _point() - 1.0, 0, 1, size.y), GAP)
	for i in _armor:
		draw_rect(Rect2(_width() + 3.0 + i * _point(), 0, maxf(_point() - 2.0, 1.0), size.y), ARMOR)


func _point() -> float:
	return _width() / _most


func _width() -> float:
	return minf(_most * POINT, LONGEST)
