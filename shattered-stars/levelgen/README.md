# Level generator

Makes a floor plan from a set of rules and a seed. The same two always give the same level. To play one, see "Generated levels" in the main README.

    godot --path . res://levelgen/viewer.tscn

The viewer draws levels from above. Every rule has a slider, and nothing is kept until you press Save settings.

| Key | What it does |
|---|---|
| Left / Right | Other seeds |
| G, or click a level | Switch between one level and many |
| B | Test shots from the mouse: blue until the first bounce, then yellow |
| V | A box about the size of what the game's camera shows |

To save a picture without using the window, add `-- --picture=/some/file.png`. It also takes `--rules=goblins`, `--seed=5`, `--count=1`, `--shots` and `--screen`.

## Shape of a level

Levels run from left to right, inside the `width` and `height` limits. The main path is built first, from a start room at the left end to an exit room at the right. Side rooms then fill the space above, below and between. `wander` sets how much the main path goes up and down on the way.

## What the drawing means

Green is the start and red the exit. Grey rooms are on the shortest way between them, and purple rooms are off it, each with a spot for an item. White lines are thin partitions, pale squares are pillars, and brown squares are loose cover. Blue doorways were added to make circuits. One square is 2 m.

## Files

- `rules/`: one settings file per kind of level. Duplicate one and it appears in the viewer.
- `level_rules.gd`: the settings. A new one with an `@export_range` gets a slider by itself.
- `level_generator.gd`: makes the level. The steps are listed at the top.
- `level_layout.gd`: the finished floor plan, as plain data. This is what the game would read.
- `viewer.gd` and `map_view.gd`: only for looking at the results.

## What it guarantees

`tests/levels_test.gd` makes 300 levels of each kind and checks these:

- Every square of floor can be reached.
- The ship's wall pieces fit around every room. They stand on the squares outside the floor, so rooms are 4 m apart.
- The start is in the leftmost room, the exit is in the rightmost, and the level stays inside its limits.
- The longest stretch 6 m wide or less stays near the `longest_hallway` rule.

The generator also keeps a way at least 4 m wide between all of a room's doorways.

## For the 3D step

Generated levels are playable now, but only with plain blocks. To use the ship and goblin pieces:

- Partitions and pillars need new pieces, as the ship set only has walls that face one way.
- Light can't be worked out ahead of time as in the cathedral scene in `art/hifi/`. The ship pieces use ordinary Godot lights, which suit generated rooms.
