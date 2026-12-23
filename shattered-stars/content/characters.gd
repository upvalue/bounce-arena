class_name Characters
## Who you can play as: a starting gun, health and items. The full game uses the first one.
## The others came from the old arena loadouts and are mostly for playtesting.
## `gun` takes any setting in scripts/gun.gd. `items` are names from content/items.gd.

const ALL: Dictionary[String, Dictionary] = {
	"standard": {"title": "Standard", "text": "The normal gun"},
	"scatter": {"title": "Scatter", "text": "Three shots in a fan",
		"gun": {"fire_interval": 0.45, "bullet_speed": 13.0, "bullets_per_shot": 3,
				"spread_degrees": 26.0, "bounces": 2}},
	"ricochet": {"title": "Ricochet", "text": "Bounces six times",
		"gun": {"fire_interval": 0.3, "bounces": 6}},
	"rapid": {"title": "Rapid", "text": "Fast and inaccurate",
		"gun": {"fire_interval": 0.08, "bullet_speed": 16.0, "spread_degrees": 10.0, "bounces": 2}},
	"heavy": {"title": "Heavy", "text": "Slow, but hits hard",
		"gun": {"fire_interval": 0.85, "bullet_speed": 20.0, "damage": 4}},
}
