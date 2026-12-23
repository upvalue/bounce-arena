class_name Waves
## The whole game, in order. Clearing the last wave wins.
## Waves 1 to 5 are the robots, from design/robots.md. Waves 6 to 10 are the raiders, from
## art/raiders/ENEMIES.md, with a few robots mixed in. Waves 11 to 15 are the goblins, from
## art/goblins/ENEMIES.md, and 16 to 20 the aliens, from art/aliens/ENEMIES.md.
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
	{"title": "Infestation", "seconds": 35, "hurry": 5, "enemies": [
		{"type": "scrubber", "count": 7, "from": "edge"},
		{"type": "mite", "count": 12, "after": 5.0, "every": 0.1, "from": "edge"},
		{"type": "scrubber", "count": 7, "after": 11.0, "from": "edge"},
		{"type": "mite", "count": 14, "after": 17.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit"]},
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

	{"title": "Boarding party", "seconds": 35, "faction": "raiders", "hurry": 5, "most": 32, "enemies": [
		{"type": "gunhand", "count": 6, "from": "edge"},
		{"type": "mite", "count": 12, "after": 7.0, "every": 0.1, "from": "edge"},
		{"type": "gunhand", "count": 6, "after": 12.0, "every": 0.2, "from": "edge"},
		{"type": "gunhand", "count": 8, "after": 20.0, "every": 0.2, "from": "edge"},
	]},
	{"title": "Close quarters", "seconds": 40, "hurry": 5, "most": 32, "enemies": [
		{"type": "gunhand", "count": 6, "from": "edge"},
		{"type": "scatter", "count": 4, "after": 3.0, "from": "edge"},
		{"type": "scrubber", "count": 12, "after": 9.0, "every": 0.2, "from": "edge"},
		{"type": "scatter", "count": 4, "after": 12.0, "from": "edge"},
		{"type": "gunhand", "count": 7, "after": 18.0, "every": 0.2, "from": "edge"},
		{"type": "scatter", "count": 6, "after": 24.0, "every": 0.2, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "Shield wall", "seconds": 45, "hurry": 5, "most": 32, "enemies": [
		{"type": "shieldbearer", "count": 3, "from": "edge"},
		{"type": "gunhand", "count": 5, "after": 1.0, "from": "edge"},
		{"type": "lobber", "count": 2, "after": 7.0, "from": "edge"},
		{"type": "walking_bomb", "count": 6, "after": 11.0, "from": "edge"},
		{"type": "gunhand", "count": 5, "after": 14.0, "from": "edge"},
		{"type": "shieldbearer", "count": 4, "after": 20.0, "from": "edge"},
		{"type": "lobber", "count": 2, "after": 21.0, "from": "edge"},
		{"type": "gunhand", "count": 6, "after": 23.0, "every": 0.2, "from": "edge"},
	], "drops": ["plating"]},
	{"title": "Crossfire", "seconds": 50, "hurry": 6, "most": 32, "enemies": [
		{"type": "gunhand", "count": 6, "from": "edge"},
		{"type": "longshot", "count": 1, "after": 2.0, "from": "edge"},
		{"type": "scatter", "count": 5, "after": 7.0, "from": "edge"},
		{"type": "shieldbearer", "count": 3, "after": 8.0, "from": "edge"},
		{"type": "spinner", "count": 1, "after": 14.0, "from": "edge"},
		{"type": "gunhand", "count": 6, "after": 15.0, "from": "edge"},
		{"type": "longshot", "count": 2, "after": 22.0, "from": "edge"},
		{"type": "scatter", "count": 6, "after": 23.0, "from": "edge"},
		{"type": "spinner", "count": 1, "after": 30.0, "from": "edge"},
		{"type": "shieldbearer", "count": 3, "after": 30.0, "from": "edge"},
		{"type": "gunhand", "count": 6, "after": 31.0, "every": 0.2, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "The Broadside", "seconds": 120, "enemies": [
		{"type": "broadside", "from": "boss"},
	], "drops": ["medkit", "medkit"]},

	{"title": "Down in the bilge", "seconds": 40, "faction": "goblins", "hurry": 9, "most": 32, "enemies": [
		{"type": "runt", "count": 12, "every": 0.1, "from": "edge"},
		{"type": "grunt", "count": 6, "after": 3.0, "from": "edge"},
		{"type": "runt", "count": 12, "after": 8.0, "every": 0.1, "from": "edge"},
		{"type": "grunt", "count": 7, "after": 14.0, "from": "edge"},
		{"type": "runt", "count": 12, "after": 16.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "Heavy growth", "seconds": 45, "hurry": 8, "most": 32, "enemies": [
		{"type": "sporeback", "count": 3, "from": "edge"},
		{"type": "grunt", "count": 7, "after": 2.0, "from": "edge"},
		{"type": "runt", "count": 12, "after": 7.0, "every": 0.1, "from": "edge"},
		{"type": "sporeback", "count": 4, "after": 13.0, "from": "edge"},
		{"type": "shieldbearer", "count": 3, "after": 14.0, "from": "edge"},
		{"type": "grunt", "count": 8, "after": 20.0, "from": "edge"},
		{"type": "runt", "count": 12, "after": 24.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit", "medkit"]},
	{"title": "Spore season", "seconds": 50, "hurry": 9, "most": 34, "enemies": [
		{"type": "puffcap", "count": 3},
		{"type": "grunt", "count": 8, "after": 1.0, "from": "edge"},
		{"type": "runt", "count": 12, "after": 7.0, "every": 0.1, "from": "edge"},
		{"type": "gunhand", "count": 6, "after": 13.0, "from": "edge"},
		{"type": "puffcap", "count": 3, "after": 18.0},
		{"type": "grunt", "count": 9, "after": 19.0, "from": "edge"},
		{"type": "runt", "count": 14, "after": 26.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit", "medkit"]},
	{"title": "Everything leaks", "seconds": 60, "hurry": 9, "most": 36, "enemies": [
		{"type": "bilger", "count": 4, "from": "edge"},
		{"type": "runt", "count": 14, "after": 2.0, "every": 0.1, "from": "edge"},
		{"type": "sporeback", "count": 4, "after": 7.0, "from": "edge"},
		{"type": "minelayer", "count": 3, "after": 8.0},
		{"type": "puffcap", "count": 3, "after": 13.0},
		{"type": "grunt", "count": 9, "after": 14.0, "from": "edge"},
		{"type": "runt", "count": 14, "after": 20.0, "every": 0.1, "from": "edge"},
		{"type": "bilger", "count": 5, "after": 25.0, "from": "edge"},
		{"type": "puffcap", "count": 3, "after": 31.0},
		{"type": "sporeback", "count": 5, "after": 32.0, "from": "edge"},
		{"type": "grunt", "count": 9, "after": 37.0, "from": "edge"},
		{"type": "runt", "count": 16, "after": 41.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit", "medkit", "plating"]},
	{"title": "The Chief", "seconds": 120, "hurry": 0, "enemies": [
		{"type": "chief", "from": "boss"},
	]},

	{"title": "Nursery", "seconds": 45, "faction": "aliens", "hurry": 20, "most": 45, "enemies": [
		{"type": "egg", "count": 12},
		{"type": "hatchling", "count": 15, "after": 2.0, "every": 0.1, "from": "edge"},
		{"type": "gunhand", "count": 5, "after": 6.0, "from": "edge"},
		{"type": "egg", "count": 12, "after": 8.0, "every": 0.1},
		{"type": "hatchling", "count": 18, "after": 13.0, "every": 0.1, "from": "edge"},
		{"type": "egg", "count": 15, "after": 18.0, "every": 0.1},
		{"type": "gunhand", "count": 6, "after": 20.0, "from": "edge"},
		{"type": "hatchling", "count": 24, "after": 24.0, "every": 0.1, "from": "edge"},
		{"type": "egg", "count": 12, "after": 28.0, "every": 0.1},
	]},
	{"title": "Everything in threes", "seconds": 50, "hurry": 20, "most": 45, "enemies": [
		{"type": "trine", "count": 6, "from": "edge"},
		{"type": "runt", "count": 18, "after": 4.0, "every": 0.1, "from": "edge"},
		{"type": "egg", "count": 12, "after": 8.0, "every": 0.1},
		{"type": "trine", "count": 9, "after": 13.0, "every": 0.1, "from": "edge"},
		{"type": "egg", "count": 12, "after": 19.0, "every": 0.1},
		{"type": "runt", "count": 18, "after": 22.0, "every": 0.1, "from": "edge"},
		{"type": "trine", "count": 12, "after": 25.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "Ink", "seconds": 55, "hurry": 20, "most": 45, "enemies": [
		{"type": "brooder", "count": 3, "from": "edge"},
		{"type": "hatchling", "count": 18, "after": 2.0, "every": 0.1, "from": "edge"},
		{"type": "trine", "count": 6, "after": 7.0, "from": "edge"},
		{"type": "gunhand", "count": 6, "after": 11.0, "from": "edge"},
		{"type": "brooder", "count": 4, "after": 15.0, "from": "edge"},
		{"type": "puffcap", "count": 3, "after": 15.0},
		{"type": "hatchling", "count": 18, "after": 19.0, "every": 0.1, "from": "edge"},
		{"type": "trine", "count": 9, "after": 23.0, "every": 0.1, "from": "edge"},
		{"type": "gunhand", "count": 6, "after": 27.0, "from": "edge"},
		{"type": "brooder", "count": 4, "after": 29.0, "from": "edge"},
		{"type": "hatchling", "count": 24, "after": 31.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "All of them", "seconds": 60, "hurry": 24, "most": 45, "enemies": [
		{"type": "spire", "count": 3, "from": "post"},
		{"type": "trine", "count": 6, "from": "edge"},
		{"type": "runt", "count": 18, "after": 4.0, "every": 0.1, "from": "edge"},
		{"type": "walking_bomb", "count": 6, "after": 8.0, "from": "edge"},
		{"type": "brooder", "count": 4, "after": 11.0, "from": "edge"},
		{"type": "spinner", "count": 2, "after": 15.0},
		{"type": "hatchling", "count": 18, "after": 17.0, "every": 0.1, "from": "edge"},
		{"type": "trine", "count": 9, "after": 21.0, "every": 0.1, "from": "edge"},
		{"type": "spire", "count": 3, "after": 23.0, "from": "post"},
		{"type": "runt", "count": 18, "after": 25.0, "every": 0.1, "from": "edge"},
		{"type": "walking_bomb", "count": 6, "after": 28.0, "from": "edge"},
		{"type": "brooder", "count": 3, "after": 30.0, "from": "edge"},
		{"type": "hatchling", "count": 24, "after": 32.0, "every": 0.1, "from": "edge"},
		{"type": "trine", "count": 9, "after": 35.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit", "medkit"]},
	{"title": "The Matriarch", "seconds": 120, "most": 45, "enemies": [
		{"type": "matriarch", "from": "boss"},
	]},
]


static func name_of(number: int) -> String:
	return "practice, no enemies" if number == 0 else "%d, %s" % [number, ALL[number - 1].title]
