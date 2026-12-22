class_name Waves
## The whole game, in order. Clearing the last wave wins.
## Waves 1 to 5 are the robots, from design/robots.md.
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
	{"title": "Cleaning crew", "faction": "ship", "seconds": 30, "enemies": [
		{"type": "scrubber", "count": 4},
		{"type": "scrubber", "count": 4, "after": 7.0, "from": "edge"},
		{"type": "scrubber", "count": 6, "after": 14.0, "every": 0.5, "from": "edge"},
	], "include": ["banked", "splitter"]},
	{"title": "Infestation", "seconds": 35, "enemies": [
		{"type": "scrubber", "count": 5, "from": "edge"},
		{"type": "mite", "count": 8, "after": 6.0, "every": 0.1, "from": "edge"},
		{"type": "scrubber", "count": 5, "after": 13.0, "from": "edge"},
		{"type": "mite", "count": 8, "after": 20.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "Special delivery", "seconds": 40, "enemies": [
		{"type": "scrubber", "count": 5, "from": "edge"},
		{"type": "minelayer", "count": 2, "after": 5.0},
		{"type": "mite", "count": 8, "after": 13.0, "every": 0.1, "from": "edge"},
		{"type": "minelayer", "count": 1, "after": 20.0},
		{"type": "scrubber", "count": 4, "after": 20.0, "from": "edge"},
		{"type": "mite", "count": 8, "after": 28.0, "every": 0.1, "from": "edge"},
	]},
	{"title": "Chain reaction", "seconds": 45, "enemies": [
		{"type": "walking_bomb", "count": 4, "from": "edge"},
		{"type": "scrubber", "count": 4, "from": "edge"},
		{"type": "rammer", "count": 2, "after": 8.0, "from": "edge"},
		{"type": "mite", "count": 8, "after": 15.0, "every": 0.1, "from": "edge"},
		{"type": "minelayer", "count": 1, "after": 15.0},
		{"type": "walking_bomb", "count": 4, "after": 23.0, "from": "edge"},
		{"type": "rammer", "count": 2, "after": 23.0, "from": "edge"},
		{"type": "minelayer", "count": 1, "after": 31.0},
		{"type": "scrubber", "count": 4, "after": 31.0, "from": "edge"},
		{"type": "mite", "count": 8, "after": 33.0, "every": 0.1, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "The Hauler", "seconds": 120, "enemies": [
		{"type": "hauler", "from": "boss"},
	]},
]


static func name_of(number: int) -> String:
	return "practice, no enemies" if number == 0 else "%d, %s" % [number, ALL[number - 1].title]
