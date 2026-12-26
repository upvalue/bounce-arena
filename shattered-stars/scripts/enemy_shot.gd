class_name EnemyShot
extends Resource
## One pull of an enemy's trigger: a bullet, or a fan of them. Fired by scripts/bullets.gd.

@export var shape := Bullets.Shape.SLUG
@export var damage := 1
## Most fly about as fast as the player walks.
@export var speed := 7.0
@export var bounces := 1
## How many at once, and how wide they fan out, in degrees.
@export var count := 1
@export var spread := 0.0
## How far it goes before it fizzles out, in metres. 0 for as long as any other bullet.
@export var reach := 0.0
## Breaks into this many pellets where it ends.
@export var bursts := 0
