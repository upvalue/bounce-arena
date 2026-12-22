extends SceneTree
## Generates many levels with every set of rules and checks each can be played and built.
##   godot --headless --script res://tests/levels_test.gd

const LEVELS_EACH := 300


func _init() -> void:
	var failures := 0
	var rules_found := LevelRules.find()
	for name in rules_found:
		var rules := rules_found[name]
		var began := Time.get_ticks_msec()
		var short := 0
		var insides := {}
		var hallway := 0.0
		var hallway_total := 0.0
		var line := 0.0
		var route := 0
		var width := 0.0
		var height := 0.0
		for level_seed in range(1, LEVELS_EACH + 1):
			var level := LevelGenerator.generate(rules, level_seed)
			for problem in level.problems():
				failures += 1
				print("FAIL %s seed %d: %s" % [name, level_seed, problem])
			# a cut corner can narrow the end of a room, so allow a few squares more than the connection itself
			if level.longest_hallway() > (maxi(2, rules.longest_hallway) + 6) * LevelLayout.METRES:
				failures += 1
				print("FAIL %s seed %d: %.0f m hallway" % [name, level_seed, level.longest_hallway()])
			for wrong in _wrong_shape(level, rules):
				failures += 1
				print("FAIL %s seed %d: %s" % [name, level_seed, wrong])
			width += level.size.x * LevelLayout.METRES
			height += level.size.y * LevelLayout.METRES
			short += int(level.rooms.size() < rules.rooms)
			for room in level.rooms:
				insides[room.inside] = insides.get(room.inside, 0) + 1
			hallway = maxf(hallway, level.longest_hallway())
			hallway_total += level.longest_hallway()
			line += level.longest_clear_line()
			route += level.route.size()
		var each := float(Time.get_ticks_msec() - began) / LEVELS_EACH
		print("%s: %d levels, %.0f ms each, %d with fewer rooms than asked, longest hallway %.0f m (usually %.0f), on average %.1f rooms from start to exit and %.0f m of clear line" % [
				name, LEVELS_EACH, each, short, hallway, hallway_total / LEVELS_EACH, float(route) / LEVELS_EACH, line / LEVELS_EACH])
		print("  average size %.0f x %.0f m" % [width / LEVELS_EACH, height / LEVELS_EACH])
		print("  inside rooms: ", insides)
		if var_to_str(_summary(rules)) != var_to_str(_summary(rules)):
			failures += 1
			print("FAIL %s: the same seed gave two different levels" % name)
	print("%d failure(s)" % failures)
	quit(1 if failures > 0 else 0)


## Levels run from the start at the left end to the exit at the right, within the limits.
func _wrong_shape(level: LevelLayout, rules: LevelRules) -> PackedStringArray:
	var found := PackedStringArray()
	# the layout has one square of wall on every side
	if level.size.x > rules.width + 2 or level.size.y > rules.height + 2:
		found.append("%s squares is over the limit" % level.size)
	for room in level.rooms:
		if room.area.position.x < level.rooms[level.route[0]].area.position.x:
			found.append("a room is further left than the start")
		if room.area.end.x > level.rooms[level.route[-1]].area.end.x:
			found.append("a room is further right than the exit")
	if level.size.x < rules.width * 0.75:
		found.append("only %d squares wide" % level.size.x)
	return found


func _summary(rules: LevelRules) -> Array:
	var level := LevelGenerator.generate(rules, 7)
	return [level.cells, level.partitions, level.start, level.exit, level.items]
