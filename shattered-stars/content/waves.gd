class_name Waves
## The whole game, in order. Clearing the last wave wins.
## These are placeholders to prove waves work.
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
##   hurry     the next group comes early once this few enemies are left (2 unless given).
##             Use 0 for a boss with helpers, so they only come early once it is dead.
##
## Each group:
##   type      a scene name in scenes/enemies/
##   count     how many
##   after     seconds into the wave before the first arrives (0 unless given)
##   every     seconds between one and the next (0, all at once, unless given)
##   from      "anywhere" (unless given), "edge" by the walls, or "post" at a turret spot

const ALL: Array[Dictionary] = [
	{"title": "Cleaning crew", "seconds": 20, "faction": "ship",
			"include": ["banked", "splitter"], "enemies": [
		{"type": "scrubber", "count": 8},
	]},
	{"title": "Security", "seconds": 30, "enemies": [
		{"type": "scrubber", "count": 6},
		{"type": "guard", "count": 3, "after": 3.0, "every": 2.0, "from": "edge"},
	]},
	{"title": "Gun posts", "seconds": 40, "enemies": [
		{"type": "turret", "count": 2, "from": "post"},
		{"type": "scrubber", "count": 10, "after": 2.0, "every": 1.0, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "Crossfire", "seconds": 45, "enemies": [
		{"type": "guard", "count": 5},
		{"type": "turret", "count": 2, "after": 4.0, "from": "post"},
		{"type": "guard", "count": 3, "after": 10.0, "every": 1.0, "from": "edge"},
	], "drops": ["medkit"]},
	{"title": "Everyone", "seconds": 60, "enemies": [
		{"type": "scrubber", "count": 14},
		{"type": "guard", "count": 6, "after": 4.0, "every": 1.5, "from": "edge"},
		{"type": "turret", "count": 5, "after": 6.0, "every": 2.0, "from": "post"},
	], "drops": ["medkit", "plating"]},
]


static func name_of(number: int) -> String:
	return "practice, no enemies" if number == 0 else "%d, %s" % [number, ALL[number - 1].title]
