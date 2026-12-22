# Brief: the arena as goblin territory

The game is now one square arena, 22 x 22 m inside its walls, seen whole by a fixed camera at (0, 23, 12) looking down 62 degrees, 45 degree field of view, 16:9. During the goblin waves it should look taken over by goblins. Bullets bounce off its walls and cover, so what the player sees must match what bullets hit. It must stay open, dim and calm enough to read a hundred bullets and poison pools on the floor.

Read `brief.md` and `brief_environment.md` in this folder (rules, layout, tile system, sandbox limits), `WARREN.md`, and the current `../../../../scenes/arena.tscn`, `../../../../scripts/walls.gd` and `../../../../scripts/block.gd`. Your scene replaces the look of the floor and walls, the lights and the cover. The game keeps its own collision for the outer walls (inner face at 11 m); the cover brings its own.

## New pieces

- `cover_block` fills a 2.5 x 2 x 2.5 m block exactly, `cover_long` a 4 x 2 x 1.5 m one, origin on the floor in the middle: goblin-made cover, such as a scrap-walled compost bed with mushrooms on top or a stack of lashed ship crates. Sides flat enough that bounces off the box look right: at 1.2 m height the surface lies within 0.1 m of the box all round. Tops may be ragged up to 2.4 m. Up to 3,000 triangles. Each scene has a StaticBody3D on layer 1 with one box of exactly the size above.
- `arena_rim`: what lies outside the walls and fills the rest of the picture instead of black: roofs, roots, pipes and huts in near darkness, up to 5 m out, clearly not a place to walk. One or more pieces to repeat round the edge. Nothing taller than 3 m on the side near the camera. Up to 12,000 triangles in total as placed.

Use the existing `warren`, `salvage` and `mat` materials. Do not change existing assets.

## The layout

Write `source/arena_plan.json` in the format of `level_plan.json`, for a script outside this folder to build: 11 x 11 floor squares centred on 0, 0, so squares sit at -10, -8 .. 10 and walls on the ring at -12 and 12, with the inner wall face at 11 m. Props: four or five cover pieces, in your own arrangement (the present one is Cover1 to Cover4 in `arena.tscn`) with quarter turns only, at least 3 m between them and from the walls, and the middle of the arena clear for 2.5 m; the rim, and landmarks **outside or inside the wall line only**, such as the chief's throne looking over the back wall. Nothing solid-looking stands on the open floor other than cover. The turret posts at (±9, 0), (0, ±9), (-9, -9) and (9, 9) must be clear for 1.5 m around. Flat growth on the floor is fine if it cannot be taken for poison.

Floor: mostly `floor_dirt` and `floor_patched`, quiet in the middle, richer near the walls. Poison is a murky olive green, so keep green and pale mycelium off the open floor. Walls: a mix, with a few lanterns.

Lamps: at most 8 reach any place; even enough that no corner hides an enemy; dim warm white and tallow, one or two sickly corners.

Put new code in `source/build_arena.py`. Another run is making enemies and poison at the same time in `source/build_arena_enemies.py`; leave its files alone (`runt`, `bilger`, `chief`, `spore_pot`, `poison_*`, `landing_mark` and their materials).

Render the whole arena from the game camera, with the player, grunts and some bullets as bright blue, yellow and red streaks for judging, look at it, and fix what doesn't read. Finish with a short report: triangles, checks, weak points.
