class_name Items
## Everything you can pick up. Most change the gun; the rest give health or armour.
## These are placeholders to prove each effect works.
##
## `add` and `times` change any setting in scripts/gun.gd. Items stack: every `add` is applied
## first and then every `times`, so the order you find them in doesn't matter.
## `heal`, `max_health` and `armor` help the player instead. Items with `offered` off are never
## a choice after a wave, and only drop from enemies. The rest is in scripts/item.gd.
##
## Items with an `ability` give the player something to do with its own button. One of them is
## chosen after the first wave, and only one is held at a time. `ability` is a script in
## scripts/abilities/, and `settings` changes the numbers at the top of it. Take one out of the
## list and it is gone from the game.

const ALL: Dictionary[String, Dictionary] = {
	"rubber": {"title": "Rubber rounds", "text": "Bullets bounce 2 more times",
		"add": {"bounces": 2}},
	"banked": {"title": "Banked shots", "text": "+1 damage for every bounce",
		"add": {"bounce_damage": 1}},
	"splitter": {"title": "Splitter", "text": "Bullets split at their first bounce",
		"add": {"splits": 1}, "most": 3},
	"seeker": {"title": "Seeker", "text": "Bullets curve towards enemies",
		"add": {"homing": 90.0}, "most": 3},
	"piercing": {"title": "Piercing", "text": "Bullets go through 1 more enemy",
		"add": {"pierce": 1}},
	"twin": {"title": "Twin barrel", "text": "+1 bullet a shot, in a fan",
		"add": {"bullets_per_shot": 1, "spread_degrees": 10.0}, "most": 4},
	"slug": {"title": "Slug", "text": "Big, slow bullets: +2 damage, slower to fire",
		"add": {"damage": 2}, "times": {"size": 1.6, "bullet_speed": 0.75, "fire_interval": 1.5},
		"most": 2},
	"trigger": {"title": "Hair trigger", "text": "Fires 25% faster",
		"times": {"fire_interval": 0.8}, "most": 4},
	"medkit": {"title": "Medkit", "text": "Heals 4", "heal": 4, "offered": false},
	"heart": {"title": "Spare heart", "text": "+3 health for good", "max_health": 3, "offered": false},
	"plating": {"title": "Plating", "text": "Blocks the next 3 damage", "armor": 3, "offered": false},
	"shield": {"title": "Shield", "text": "Nothing hurts you for 1.5 seconds, and bullets bounce off you",
		"ability": "shield", "settings": {"cooldown": 10.0, "seconds": 1.5}, "offered": false},
	"warp": {"title": "Phase warp", "text": "Jump 5 metres the way you are walking, past anything in between",
		"ability": "warp", "settings": {"cooldown": 4.0, "distance": 5.0}, "offered": false},
	"pulse": {"title": "Pulse", "text": "Nearby yellow bullets turn blue and fly away from you, ready to bounce again",
		"ability": "pulse", "settings": {"cooldown": 7.0, "radius": 4.5}, "offered": false},
}
