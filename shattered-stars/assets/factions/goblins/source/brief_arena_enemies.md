# Brief: goblins for the wave arena

The game is now one square arena, 22 x 22 m, seen whole by a fixed camera at (0, 23, 12) looking down 62 degrees, 45 degree field of view. Enemies are therefore small on screen: big shapes, a clear outline from above and separation from a dark brown floor matter more than detail. Up to 25 are alive at once.

Read `../../../../art/goblins/ENEMIES.md` for what each one does. `brief.md` still applies (bullet rules, dim, layout, sandbox limits, joint names, `asset.json`), with the existing shared material sets. Do not change existing assets or materials.

## Models

| Folder | What | Triangles |
|---|---|---|
| `runt` | Tiny fast goblin, 0.9 m, bent forward, with an oversized cracked pot of spores strapped to its back: the pot is what you see from above. Two legs, all the walker joints including arms, no gun | up to 2,500 |
| `bilger` | Stooped goblin, 1.5 m, with a big round tank on its back and a hose and nozzle held forward. The tank is its weak spot, so it must stand out from above and behind. Walker joints. Tank is a separate part named `Tank` under Torso; hose, nozzle and arms fixed to Torso like the grunt's. Nozzle at about 1.0 m | up to 5,500 |
| `chief` | The boss. A hulking goblin 3 m tall and about 2.4 m wide, front clad in torn ship plating, iron-shod fists, horned or crowned silhouette, a huge cauldron on its back. Walker joints including arms that swing. Under Torso: `Cauldron`, and on it a separate `Lid` that can be hidden to show bubbling sludge inside (stage 3) | up to 12,000 |
| `spore_pot` | The thrown pot, 0.45 m, origin at its middle, tumbles in flight | up to 400 |

The chief must not look like an enlarged sporeback.

## Poison effects

Flat planes with shaders in `materials/`, like `spore_cloud`, unshaded, no shadows, cheap in the Compatibility renderer (up to 24 on screen: no loops over many points, no screen or depth texture). Type `hazard` or `effect`. Every value the game animates is an `instance uniform`, if the Compatibility renderer of Godot 4.8 supports that; test it, and if not use plain uniforms and say so in the notes.

- `poison_pool`: a pool of thick sludge on the floor, on a plane 1 cm up. The shader has `grow` 0 to 1 (spreads from the middle), `fade` 0 to 1 (dries up) and `seed` (a different outline each). Radius that hurts is 1.2 m at scale 1; the visible edge must match it within 0.1 m, because players judge safety by it. The large pool is the same at scale 2, so detail must hold up at both. Pools overlap to make trails: no hard seam or heavy double darkening where they do.
- `landing_mark`: warning ring 1.2 m in radius where a pot will land, with `progress` 0 to 1 closing in. Dull bone or sick olive, never bright yellow, red or blue.
- `poison_spray`: a cone 4 m long and about 50 degrees wide, origin at the nozzle, pointing -Z, with `strength` 0 to 1. Hanging droplets and mist.

Poison colour: murky sick green-olive with a pale scummy rim, clearly different from the brown floor and from the ship's grey floor, noticeable at a glance in a busy fight, never glowing, and dark enough that blue, yellow and red bullets stay the brightest things over it. Not pure green (that is the health pickup).

Put everything in `source/build_arena_enemies.py` and new shader files. Another run is making arena decoration at the same time in `source/build_arena.py`; leave its files alone (`arena_*`, `cover_*`).

Render previews from the game camera with every enemy at true size on a dark brown floor beside pools at grow 0.4, 1 and fade 0.6, look at them, and fix what doesn't read. Check that the joints bend without gaps. Finish with a short report: triangles, checks, weak points.
