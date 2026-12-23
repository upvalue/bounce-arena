class_name Gun
## How the player's shots behave. Items change these numbers; see content/items.gd.

## However upgrades add up, one shot never fires more than this, counting any behind the player.
const MOST_BULLETS := 3

## What each setting is called on an upgrade's card. The rest speak for themselves.
const LABELS: Dictionary[String, String] = {
	"damage": "Damage",
	"fire_interval": "Shots a second",
	"bullets_per_shot": "Bullets a shot",
	"bullet_speed": "Bullet speed",
	"bounces": "Bounces",
	"bounce_damage": "Damage per bounce",
	"splits": "Extra bullets on bouncing",
	"pierce": "Enemies passed through",
	"homing": "Turning speed",
	"cutting": "Cuts a second",
	"blast": "Blast radius",
	"shrapnel": "Fragments a kill",
	"backfire": "Bullets behind you",
	"close_call": "Near-miss damage",
}

## Seconds between shots.
var fire_interval := 0.22
var bullet_speed := 14.0
var damage := 1
var bullets_per_shot := 1
## Several bullets fan out evenly across this angle. A single one strays at random within it.
var spread_degrees := 0.0
var bounces := 3
## Extra damage for each bounce so far.
var bounce_damage := 0
## Extra bullets made at the first bounce.
var splits := 0
## How many enemies a bullet goes through. This resets at each bounce.
var pierce := 0
## Degrees a second that bullets turn towards the nearest enemy.
var homing := 0.0
## Times the usual width.
var size := 1.0
## Above 0, bullets pass through every enemy, hitting this many times a second on the way.
var cutting := 0.0
## How wide those are, on top of `size`. A second Saw leaves this alone.
var blade_size := 0.73
## Above 0, bullets explode where they end, hurting everything within this many metres.
var blast := 0.0
## Small bullets thrown out when a bounced bullet kills.
var shrapnel := 0
## Extra bullets fired out of the player's back with each shot.
var backfire := 0
## Extra damage on the next shot each time a dangerous bullet just misses the player.
var close_call := 0
## Above 0, bullets bounce off enemies as well as walls.
var pinball := 0
## Added to how much of its speed a bullet keeps at each bounce, which is usually 0.85.
var bounce_boost := 0.0


static func create(settings: Dictionary) -> Gun:
	var gun := Gun.new()
	Content.fill(gun, settings)
	return gun


## A new gun with these items added to this one.
func with_items(items: Array[Item]) -> Gun:
	var settings := {}
	for property in get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			settings[property.name] = get(property.name)
	var kinds := settings.duplicate()
	for item in items:
		for setting: String in item.add:
			settings[setting] += item.add[setting]
	for item in items:
		for setting: String in item.times:
			settings[setting] *= item.times[setting]
	for setting: String in settings:
		if kinds[setting] is int:
			settings[setting] = roundi(settings[setting])
	var gun := Gun.create(settings)
	gun.fire_interval = maxf(gun.fire_interval, 0.04)
	gun.bullets_per_shot = maxi(gun.bullets_per_shot, 1)
	gun.damage = maxi(gun.damage, 1)
	gun._limit_bullets()
	return gun


## Turns bullets over the limit into damage, shared out between the rest.
func _limit_bullets() -> void:
	backfire = mini(backfire, MOST_BULLETS - 1)
	var extra := bullets_per_shot + backfire - MOST_BULLETS
	if extra > 0:
		bullets_per_shot -= extra
		damage += ceili(damage * extra / float(MOST_BULLETS))


## A line for each number that differs in another gun, such as "Bounces: 5 (now 3)".
func changes_to(other: Gun) -> PackedStringArray:
	var lines := PackedStringArray()
	for setting: String in LABELS:
		var now: float = get(setting)
		var then: float = other.get(setting)
		if setting == "fire_interval":
			now = 1.0 / now
			then = 1.0 / then
		if not is_equal_approx(now, then):
			lines.append("%s: %s (now %s)" % [LABELS[setting], _short(then), _short(now)])
	return lines


func _short(number: float) -> String:
	return str(snappedf(number, 0.1)).trim_suffix(".0")
