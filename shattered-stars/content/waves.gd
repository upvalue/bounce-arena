class_name Waves
## The whole game, in order. Clearing the last wave wins.
## Three waves and a boss for each faction. Waves 1 to 4 are the robots, from design/robots.md.
## Waves 5 to 8 are the raiders, from art/raiders/ENEMIES.md, with a few robots mixed in. Waves 9
## to 12 are the goblins, from art/goblins/ENEMIES.md, and 13 to 16 the aliens, from
## art/aliens/ENEMIES.md.
##
## Each wave:
##   title     shown as it starts
##   enemies   groups, described below
##   offers    how many items to choose between afterwards (3 unless given, 0 for none)
##   include   one of the choices is always one of these items
##   faction   whose decoration to use, from assets/factions/<faction>/arena/arena.tscn.
##             It stays until a wave names another. The plain arena is used if it's missing.
##   drops     items that fall from enemies killed during the wave
##   seconds   how long it should take, printed next to the real time when it is cleared
##   most      others wait while this many enemies are here (25 unless given)
##   hurry     the next group comes early once this few enemies are left (2 unless given).
##             Use 0 for a boss with helpers, so they only come early once it is dead.
##   hides     false stops aliens fading out of sight, while the player learns the rest of them
##
## Each group:
##   type      a scene name in scenes/enemies/
##   count     how many
##   after     seconds into the wave before the first arrives (0 unless given)
##   every     seconds between one and the next (0, all at once, unless given)
##   from      "anywhere" (unless given), "edge" by the walls, "post" at a turret spot,
##             or "boss" for whichever side is furthest from the player

const ALL: Array[Dictionary] = [
	{"title": "Cleaning crew", "seconds": 30, "faction": "ship", "hurry": 3,
			"include": ["banked", "splitter"], "enemies": [
		{"type": "scrubber", "count": 6},
		{"type": "scrubber", "count": 6, "after": 6.0, "from": "edge"},
		{"type": "scrubber", "count": 9, "after": 12.0, "every": 0.4, "from": "edge"},
	]},
	{"title": "Special delivery", "seconds": 40, "hurry": 5, "enemies": [
		{"type": "scrubber", "count": 7, "from": "edge"},
		{"type": "minelayer", "count": 3, "after": 4.0},
		{"type": "mite", "count": 12, "after": 11.0, "every": 0.1, "from": "edge"},
		{"type": "minelayer", "count": 2, "after": 17.0},
		{"type": "scrubber", "count": 7, "after": 17.0, "from": "edge"},
		{"type": "mite", "count": 12, "after": 24.0, "every": 0.1, "from": "edge"},
	]},
	{"title": "Chain reaction", "seconds": 45, "hurry": 5, "most": 32, "enemies": [
		{"type": "walking_bomb", "count": 5, "from": "edge"},
		{"type": "scrubber", "count": 5, "from": "edge"},
		{"type": "rammer", "count": 3, "after": 7.0, "from": "edge"},
		{"type": "mite", "count": 12, "after": 13.0, "every": 0.1, "from": "edge"},
		{"type": "minelayer", "count": 2, "after": 13.0},
		{"type": "walking_bomb", "count": 6, "after": 20.0, "from": "edge"},
		{"type": "rammer", "count": 3, "after": 20.0, "from": "edge"},
		{"type": "minelayer", "count": 1, "after": 27.0},
		{"type": "scrubber", "count": 6, "after": 27.0, "from": "edge"},
		{"type": "mite", "count": 12, "after": 29.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "The Hauler", "seconds": 120, "enemies": [
		{"type": "hauler", "from": "boss"},
	]},

	{"title": "Boarding party", "seconds": 35, "faction": "raiders", "hurry": 4, "most": 22, "enemies": [
		{"type": "gunhand", "count": 5, "from": "edge"},
		{"type": "mite", "count": 10, "after": 7.0, "every": 0.1, "from": "edge"},
		{"type": "gunhand", "count": 5, "after": 12.0, "every": 0.2, "from": "edge"},
		{"type": "mite", "count": 8, "after": 18.0, "every": 0.1, "from": "edge"},
		{"type": "gunhand", "count": 7, "after": 21.0, "every": 0.3, "from": "edge"},
	]},
	{"title": "Shield wall", "seconds": 45, "hurry": 4, "most": 22, "enemies": [
		{"type": "scatter", "count": 4, "from": "edge"},
		{"type": "gunhand", "count": 3, "after": 2.0, "from": "edge"},
		{"type": "shieldbearer", "count": 3, "after": 8.0, "from": "edge"},
		{"type": "scrubber", "count": 8, "after": 13.0, "every": 0.2, "from": "edge"},
		{"type": "scatter", "count": 5, "after": 19.0, "every": 0.2, "from": "edge"},
		{"type": "shieldbearer", "count": 3, "after": 25.0, "from": "edge"},
		{"type": "gunhand", "count": 5, "after": 26.0, "every": 0.3, "from": "edge"},
	], "drops": ["medkit", "plating"]},
	{"title": "Crossfire", "seconds": 50, "hurry": 4, "most": 22, "enemies": [
		{"type": "gunhand", "count": 4, "from": "edge"},
		{"type": "lobber", "count": 2, "after": 2.0, "from": "edge"},
		{"type": "scatter", "count": 4, "after": 8.0, "from": "edge"},
		{"type": "longshot", "count": 1, "after": 9.0, "from": "edge"},
		{"type": "walking_bomb", "count": 5, "after": 14.0, "from": "edge"},
		{"type": "spinner", "count": 1, "after": 16.0, "from": "edge"},
		{"type": "gunhand", "count": 5, "after": 22.0, "from": "edge"},
		{"type": "shieldbearer", "count": 3, "after": 23.0, "from": "edge"},
		{"type": "longshot", "count": 2, "after": 29.0, "from": "edge"},
		{"type": "lobber", "count": 2, "after": 30.0, "from": "edge"},
		{"type": "scatter", "count": 5, "after": 32.0, "every": 0.2, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "The Broadside", "seconds": 120, "enemies": [
		{"type": "broadside", "from": "boss"},
	], "drops": ["medkit", "medkit"]},

	{"title": "Down in the bilge", "seconds": 40, "faction": "goblins", "hurry": 6, "most": 24, "enemies": [
		{"type": "runt", "count": 10, "every": 0.1, "from": "edge"},
		{"type": "grunt", "count": 5, "after": 4.0, "from": "edge"},
		{"type": "runt", "count": 12, "after": 9.0, "every": 0.1, "from": "edge"},
		{"type": "grunt", "count": 6, "after": 15.0, "from": "edge"},
		{"type": "runt", "count": 12, "after": 19.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "Heavy growth", "seconds": 45, "hurry": 6, "most": 24, "enemies": [
		{"type": "sporeback", "count": 3, "from": "edge"},
		{"type": "grunt", "count": 6, "after": 2.0, "from": "edge"},
		{"type": "runt", "count": 12, "after": 8.0, "every": 0.1, "from": "edge"},
		{"type": "puffcap", "count": 3, "after": 14.0},
		{"type": "grunt", "count": 6, "after": 16.0, "from": "edge"},
		{"type": "sporeback", "count": 4, "after": 22.0, "from": "edge"},
		{"type": "runt", "count": 12, "after": 26.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit", "medkit"]},
	{"title": "Everything leaks", "seconds": 60, "hurry": 6, "most": 26, "enemies": [
		{"type": "bilger", "count": 3, "from": "edge"},
		{"type": "runt", "count": 12, "after": 2.0, "every": 0.1, "from": "edge"},
		{"type": "sporeback", "count": 4, "after": 8.0, "from": "edge"},
		{"type": "puffcap", "count": 3, "after": 14.0},
		{"type": "grunt", "count": 7, "after": 15.0, "from": "edge"},
		{"type": "runt", "count": 14, "after": 21.0, "every": 0.1, "from": "edge"},
		{"type": "bilger", "count": 4, "after": 26.0, "from": "edge"},
		{"type": "puffcap", "count": 3, "after": 32.0},
		{"type": "sporeback", "count": 4, "after": 33.0, "from": "edge"},
		{"type": "grunt", "count": 7, "after": 38.0, "from": "edge"},
		{"type": "runt", "count": 14, "after": 42.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit", "medkit", "plating"]},
	{"title": "The Chief", "seconds": 120, "hurry": 0, "enemies": [
		{"type": "chief", "from": "boss"},
	]},

	{"title": "Nursery", "seconds": 45, "faction": "aliens", "hurry": 4, "most": 18, "enemies": [
		{"type": "egg", "count": 4},
		{"type": "hatchling", "count": 5, "after": 6.0, "every": 0.3, "from": "edge"},
		{"type": "egg", "count": 5, "after": 13.0, "every": 0.3},
		{"type": "hatchling", "count": 7, "after": 20.0, "every": 0.3, "from": "edge"},
		{"type": "egg", "count": 6, "after": 27.0, "every": 0.3},
		{"type": "hatchling", "count": 8, "after": 34.0, "every": 0.3, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "Everything in threes", "seconds": 50, "hides": false, "hurry": 4, "most": 20, "enemies": [
		{"type": "trine", "count": 2, "from": "edge"},
		{"type": "hatchling", "count": 6, "after": 7.0, "every": 0.3, "from": "edge"},
		{"type": "trine", "count": 3, "after": 14.0, "every": 0.3, "from": "edge"},
		{"type": "egg", "count": 5, "after": 21.0, "every": 0.3},
		{"type": "trine", "count": 4, "after": 28.0, "every": 0.3, "from": "edge"},
		{"type": "hatchling", "count": 8, "after": 35.0, "every": 0.2, "from": "edge"},
		{"type": "trine", "count": 4, "after": 40.0, "every": 0.3, "from": "edge"},
	], "drops": ["medkit", "medkit"]},
	{"title": "All of them", "seconds": 60, "hurry": 6, "most": 26, "enemies": [
		{"type": "brooder", "count": 2, "from": "edge"},
		{"type": "hatchling", "count": 8, "after": 4.0, "every": 0.2, "from": "edge"},
		{"type": "trine", "count": 3, "after": 11.0, "every": 0.3, "from": "edge"},
		{"type": "runt", "count": 8, "after": 17.0, "every": 0.2, "from": "edge"},
		{"type": "spire", "count": 2, "after": 22.0, "from": "post"},
		{"type": "brooder", "count": 2, "after": 25.0, "from": "edge"},
		{"type": "trine", "count": 4, "after": 31.0, "every": 0.3, "from": "edge"},
		{"type": "hatchling", "count": 10, "after": 37.0, "every": 0.2, "from": "edge"},
		{"type": "walking_bomb", "count": 4, "after": 42.0, "from": "edge"},
		{"type": "spire", "count": 2, "after": 44.0, "from": "post"},
		{"type": "trine", "count": 5, "after": 47.0, "every": 0.3, "from": "edge"},
	], "drops": ["medkit", "medkit", "plating"]},
	{"title": "The Matriarch", "seconds": 120, "most": 22, "enemies": [
		{"type": "matriarch", "from": "boss"},
	], "drops": ["medkit", "medkit"]},
]


static func name_of(number: int) -> String:
	return "practice, no enemies" if number == 0 else "%d, %s" % [number, ALL[number - 1].title]
