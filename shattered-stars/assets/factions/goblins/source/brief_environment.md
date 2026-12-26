# Brief: goblin environment

Phil: "We also need a goblin environment, not just enemies." You made the goblins and their growths. Now make the place they live: a deck of the hijacked worldship that goblins have stripped, patched, farmed and burrowed into, until hardly any clean ship is left. It should be recognisable at a glance as goblin territory from the game camera, even with no goblins in it. The attached picture is the finished **failing spaceship** level in Godot. Yours needs the same quality and must be clearly a different place built inside the same ship.

`brief.md` still applies: bullet rules, dim and low in contrast, folder and sandbox limits, file layout, `asset.json` (use type `structure` for tiles). Also read `../../../../art/PROMPT.md` again, because it now describes the ship, and these files, which show the tile system to match:

- `../../ship/source/build_structure.py`: the ship's walls, floors and corners. Pieces note which way they face.
- `../../ship/wall_panel/wall_panel.tscn`, `wall_diagonal`, `corner_in`, `corner_out`, `sliding_door`: collision setup.
- `../../../../art/ship/make_tiles.gd` and `make_level.gd`: how tiles become a GridMap and a level.

## Tiles

Goblin tiles must follow the ship's grid **exactly**: 2 m squares, floor surface at height 0, walls on the square outside the floor, the same origin, the same facing for every kind, the same top height (2.6 m; ragged bits up to 2.9 m), and the same collision boxes. Then a level can mix both sets, and ship can turn into goblin warren square by square. Edges must meet the neighbouring tile without gaps in any mix or quarter turn, so keep irregular shapes away from the shared edges or make them match.

| Folder | What |
|---|---|
| `floor_dirt` | Ship plate buried under trodden dirt and compost |
| `floor_patched` | Mismatched scrap plates with gaps and dirt |
| `floor_mycelium` | Plate overgrown with fungal threads |
| `floor_bones` | Dirt with litter: bones, bolts, shells, mostly flat |
| `floor_drain` | Grate over a stagnant spore gutter |
| `wall_scrap` | Plates, pipes and struts lashed over the hull |
| `wall_overgrown` | Hull bulging with roots and shelf fungus |
| `wall_burrow` | Panel torn out, a dark goblin hole behind it |
| `wall_hides` | Stretched hides, rags and trophies |
| `wall_lantern` | Scrap wall with a dim fungus or tallow lantern |
| `wall_diagonal`, `corner_in`, `corner_out` | As the ship's |
| `gate` | Scrap gate 4 m wide, like `sliding_door`, two leaves named `LeafL` and `LeafR` |

At most 1,200 triangles a tile, because a level has over a hundred.

## Set pieces

These give the level its landmarks. At most 4,000 triangles each, with boxes for collision 2 m tall where they should stop bullets.

- `mushroom_farm`: raised beds of cultivated mushrooms, about 4 x 2 m, made from ship parts.
- `brood_pit`: a sunken-looking or walled pool of spore sludge with pods, about 3 m across.
- `chief_throne`: the throne of a goblin chief, built from an engine or cockpit. The landmark of the level, about 3 m high.
- `hut`: a goblin shelter from hull plates and hides, about 2.5 m, readable from above.
- `cook_fire`: a fire pit with a pot. Embers dull and small, never like an enemy bullet.
- `bone_pile`: loose rubble and bones, about 1.2 m.

## Materials

One new 1024 texture set for the whole environment, `materials/warren_*`, plus the existing sets. Tiles may use one material only (`materials/warren.tres`), so the GridMap draws them in one go. Take the lessons of the last passes: medium-sized detail, no fine speckle, no blank plastic, not mauve all over. Main colours: brown-black dirt, dark steel, umber roots, dirty hide, a little moss and bone.

Check for visible repeats: lay each floor out 4 x 4 in random quarter turns and look at it.

## A sample level

Write `source/level_plan.json`, which a Godot script outside this folder turns into a level:

    {"plan": ["  ....  ", ...],        one letter per 2 m square, like PLAN in make_level.gd: space nothing, d diagonal corner,
     "letters": {".": ["floor_dirt", ...], "s": ["ship/floor_plate"], ...},      each letter's floor tiles, picked at random
     "walls": ["wall_scrap", ...],                                              order they are dealt out along the walls
     "wall_at": [[x, y, "wall_burrow"], ...],
     "props": [["chief_throne", x, z, degrees], ["ship/console", x, z, degrees], ...],     metres, the middle of the plan at 0, 0
     "lamps": [[x, height, z, "#rrggbb", energy, range], ...],                  Godot OmniLight3D; at most 8 reach any one place, range near 6
     "enemies": [["grunt", x, z, degrees], ...], "player": [x, z, degrees]}

`ship/` in front of a name uses the ship set. Design a place, not a box: a varied outline, side chambers, a short hallway, the throne as its focus, and one edge where clean ship gives way to warren. About 26 x 20 m, with open ground to fight in and clear lanes to bounce bullets off walls. Every prop must stand on floor and not overlap others or walls. Lamps: mostly dim warm white and tallow, one or two sickly pools of colour. Render the plan in Blender from the game camera to check it.

Finish with a short report: triangles, checks and what is still weak.
