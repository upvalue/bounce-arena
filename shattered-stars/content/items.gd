class_name Items
## Everything you can pick up. Most change the gun; the rest give health or armour.
## These are placeholders to prove each effect works.
##
## `add` and `times` change any setting in scripts/gun.gd. Items stack: every `add` is applied
## first and then every `times`, so the order you find them in doesn't matter.
## Items with `projectile` on are a new kind of shot, and are only offered after a boss. They
## stack with each other and with everything else.
## `most` is how many of an item you can have. After that it is no longer offered. However they
## add up, one shot never fires more than Gun.MOST_BULLETS bullets, and the rest become damage.
## `heal`, `max_health` and `armor` help the player instead. `lasts` is how many seconds one stays
## on the floor before it is gone; leave it out and it stays. Items with `offered` off are never
## a choice after a wave, and only drop from enemies. The rest is in scripts/item.gd.
##
## Items with an `ability` give the player something to do with its own button. One of them is
## chosen after the first wave, and only one is held at a time. `ability` is a script in
## scripts/abilities/, and `settings` changes the numbers at the top of it. Take one out of the
## list and it is gone from the game.

const ALL: Dictionary[String, Dictionary] = {
	"rubber": {"title": "Rubber rounds", "text": "Bullets bounce 1 more time. +1 damage",
		"add": {"bounces": 1, "damage": 1}, "most": 2},
	"banked": {"title": "Banked shots", "text": "+2 damage for every bounce",
		"add": {"bounce_damage": 2}, "most": 2},
	"splitter": {"title": "Splitter", "text": "The first bounce throws off a blue bullet that can't hurt you",
		"add": {"splits": 1}, "most": 1},
	"seeker": {"title": "Seeker", "text": "Bullets curve towards enemies",
		"add": {"homing": 90.0}, "most": 1},
	"piercing": {"title": "Piercing", "text": "Bullets go through 1 more enemy. +1 damage",
		"add": {"pierce": 1, "damage": 1}, "most": 2},
	"twin": {"title": "Twin barrel", "text": "+1 bullet a shot. It stops at walls, so it can't hurt you",
		"add": {"bullets_per_shot": 1, "spread_degrees": 10.0}, "most": 1},
	"slug": {"title": "Slug", "text": "Big, slow bullets: +3 damage, slower to fire",
		"add": {"damage": 3}, "times": {"size": 1.6, "bullet_speed": 0.75, "fire_interval": 1.5},
		"most": 1},
	"trigger": {"title": "Hair trigger", "text": "Fires 15% faster",
		"times": {"fire_interval": 0.87}, "most": 2},
	"pinball": {"title": "Pinball", "text": "Bullets bounce off enemies too. +1 damage",
		"add": {"pinball": 1, "damage": 1}, "most": 1},
	"superball": {"title": "Superball", "text": "Bullets keep their speed when they bounce. +1 damage",
		"add": {"bounce_boost": 0.15, "damage": 1}, "most": 1},
	"shrapnel": {"title": "Shrapnel", "text": "Kills with a bounced bullet throw out 3 blue fragments",
		"add": {"shrapnel": 3}, "most": 1},
	"backfire": {"title": "Backfire", "text": "Every shot also fires one behind you, which stops at walls",
		"add": {"backfire": 1}, "most": 1},
	"close_call": {"title": "Close call", "text": "A dangerous bullet that just misses you makes your next shot hit harder",
		"add": {"close_call": 5}, "most": 2},
	"scatter": {"title": "Scatter", "text": "Fires a fan of 3 bullets, less often. Only the middle one bounces",
		"add": {"bullets_per_shot": 2, "spread_degrees": 26.0, "fire_interval": 0.15},
		"projectile": true, "most": 1},
	"saw": {"title": "Saw", "text": "Slow blades that cut through every enemy in their way",
		"add": {"cutting": 5.0, "fire_interval": 0.12}, "times": {"bullet_speed": 0.65},
		"projectile": true, "most": 1},
	"shell": {"title": "Shell", "text": "Heavy shots that explode. Yellow blasts can hurt you",
		"add": {"damage": 2, "blast": 1.8, "fire_interval": 0.18}, "times": {"size": 1.4, "bullet_speed": 0.85},
		"projectile": true, "most": 1},
	"medkit": {"title": "Medkit", "text": "Heals 3", "heal": 3, "lasts": 12.0, "offered": false},
	"heart": {"title": "Spare heart", "text": "+3 health for good", "max_health": 3, "offered": false, "filler": true},
	"plating": {"title": "Plating", "text": "Blocks the next 3 damage", "armor": 3, "offered": false, "filler": true},
	"shield": {"title": "Shield", "text": "Nothing hurts you for 1.5 seconds, and bullets bounce off you. Ready again in 10 seconds",
		"ability": "shield", "settings": {"cooldown": 10.0, "seconds": 1.5}, "offered": false},
	"warp": {"title": "Phase warp", "text": "Jump 7.5 metres the way you are walking, past anything. Nothing hurts as you land. Ready again in 1.5 seconds",
		"ability": "warp", "settings": {"cooldown": 1.5, "distance": 7.5, "safe_for": 0.4}, "offered": false},
	"pulse": {"title": "Pulse", "text": "Throws enemies back, dries up poison and turns nearby bullets blue. Ready again in 5 seconds",
		"ability": "pulse", "settings": {"cooldown": 5.0, "radius": 5.5, "push": 4.0, "stun": 1.2}, "offered": false},
}
