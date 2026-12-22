class_name Gun
## How the player's shots behave. Items change these numbers; see content/items.gd.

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
	return gun
