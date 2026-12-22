# Brief: goblin faction, first set

You are making the first game-ready 3D assets for the **goblin** faction of shattered-stars, a top-down 3D shooter in Godot 4.8. The setting is a worldship hijacked by a rogue AI, with factions rampaging across its levels. Goblins have taken over some decks: they live off scrap, farm poisonous mushrooms, and organic growth has spread through the ship's metal. You own the artistic interpretation; make it distinctive, a bit nasty and a bit funny in the shapes, but not cartoon-like in the surfaces.

## Read first

- `../../../../art/PROMPT.md` (the level of detail, bullet rules, what Phil dislikes, sizes, joint names, "Filing an asset"). Its cathedral theme and palette belong to another faction: carry over the detail and material approach, not the theme.
- `../../../../art/hifi/kit.py`, `materials.py`, `build_characters.py`: modelling helpers and procedural materials worth reusing (import them or copy what you need; `melt` is good for organic skin).
- `../../../../scripts/character_visual.gd`: how walking characters are animated.
- The attached pictures show the target fidelity: roughly Quake 3 to Doom 3.

## What to make

Work in this order. Quality over quantity: if you must cut, cut from the end.

| Folder | Type | What |
|---|---|---|
| `grunt` | enemy | Hunched scrap-armoured goblin with a crude gun, about 1.4 m tall. Large ears and head so it reads as a goblin from above. Walking joints. |
| `sporeback` | enemy | Heavier goblin with a hump of living mushrooms on its back, about 1.7 m, bare clawed hands or a crude club. Walking joints. Clearly different outline from the grunt. |
| `puffcap` | enemy | Rooted mushroom turret grown over a broken ship machine. A separate part named `Head` turns to aim, faces -Z, with its mouth about 1.2 m up. |
| `mushroom_cluster` | growth | Clump of poisonous mushrooms, about 1.2 m across. |
| `wall_growth` | growth | Fleshy roots and shelf fungus climbing a wall and spilling onto the floor, for placing against a flat 2.5 m wall. About 3 m wide, its back at Z = 0 and growing towards -Z. |
| `floor_growth` | growth | Low mat of mycelium and roots, about 3 m across, irregular outline, at most 8 cm high so characters can walk over it. |
| `burst_conduit` | growth | A ship pipe or duct split open by growth coming out of it. |
| `overgrown_terminal` | prop | Ship computer terminal swallowed by fungus, its screen dead or barely lit. |
| `scrap_barricade` | prop | Goblin cover made of deck plates, pipes and bones. About 2.5 m wide, 1 m high. |
| `spore_still` | prop | Goblin brewing rig: tanks, hoses and a pot of spore sludge. |
| `totem` | prop | Goblin marker made from ship parts, a dead robot's head and mushrooms. About 2 m. |
| `spore_cloud` | hazard | Poison cloud about 3 m across. A scene of one or a few flat or simple meshes with a small shader, no GPUParticles. Include a very simple .glb if useful, otherwise give it type `effect`. |

## Rules that decide whether it is accepted

1. **Bullets stay the easiest thing to see.** Bullets are blue-white streaks `#40B8FF`, yellow bursts `#FFDB0F` and red plasma `#FF210F`. No glow in yellow, blue or red, and nothing bright and bullet-sized. Spores are murky and dull (moss, grey-olive, mauve-brown), soft-edged, bigger than any bullet, and much darker than one. Any glow is faint and covers a small area. The health pickup is a green vial, so no bright pure green points either. The cloud must let bullets show clearly through it.
2. **Dim and low in contrast.** No flat colour, no black outlines, no toy-like shine. Materials have bumps, dirt in the joints, wear, and areas that differ in shine. Don't let green wash over everything: rusty metal, bruised purple gills, bone, dirty cloth and pale stalks should balance it.
3. **Readable from above.** The camera is 17 m up and 9 m back, 45 degree field of view. Big shapes first, then a second layer of detail. Nothing smaller than 5 cm matters. You must be able to tell which way a character faces.
4. **Light enough for Steam Deck and web.** Walkers and the turret at most 6,000 triangles each, props and growths at most 4,000. All goblin textures together: at most two shared sets at 1024 x 1024 (colour, normal, surface with red = shade, green = roughness, blue = metal, and one glow map if needed), reused across every asset.
5. 1 unit = 1 metre, base at height 0, facing -Z in Godot (+Y in Blender).

## Files

You can write only in this faction folder and in `/tmp`. Everything else is read-only on purpose, because other people are working in it. Don't use git to change anything.

- `source/build_goblins.py`: makes every model from scratch, run with `blender -b --factory-startup -noaudio -P source/build_goblins.py -- [asset ...]`. Split it into more files if that helps.
- `source/make_materials.py`: makes the textures. Plain `python3` has numpy but not PIL. `magick` is installed.
- `source/previews/`: preview renders.
- `materials/`: the PNGs and Godot materials (`StandardMaterial3D` `.tres`, or a `.gdshader` for the cloud). It must work in the Compatibility renderer. Refer to files as `res://assets/factions/goblins/...`.
- `<asset>/<asset>.glb` with no embedded images, `<asset>/<asset>.tscn` that puts the shared materials on it, and `<asset>/asset.json`. The catalogue checks the fields. Use `"made_by": "GPT-6.3-Astra in Codex, Blender script"`, `"licence": "original, made for this project"`, `"status": "draft"`. No downloaded material.
- Write the `.tscn` files by hand or by script. Don't write `.import` files.

## Tools

- **Blender must be a new background process.** Never use a Blender MCP server or connect to a running Blender: the open one holds unsaved work.
- In this sandbox Blender hangs when it quits. End every Blender script with `sys.stdout.flush(); os._exit(0)`, and run it with `timeout 300`. Rendering with Cycles on the CPU works.
- Check that everything loads in Godot: copy what you need into a small project under `/tmp`, then run `timeout 120 godot --headless --path <copy> --import` and a script that instantiates each scene. Set `HOME` to a folder in `/tmp` if Godot complains. Godot can't draw pictures in the sandbox; that is checked outside it.
- `python3 ../../catalog.py --check` checks the metadata.

## Working method

Make the materials and the grunt first. Render it from the game camera's angle and close up, **look at the pictures**, and fix what is weak before going on. Do the same for every asset, and at the end render the whole set together at game scale (`source/previews/set_game.png`, 1280x800) and closer (`source/previews/set_close.png`). Be your own harshest critic about lumpy, unreadable or toy-like results.

Finish with a short report: what each asset is, triangle counts, what you checked, and what you think is still weak.

Deleting files with `rm` is refused in this sandbox. Overwrite files, or leave scratch files in `/tmp`. Use only the shell, file editing and image viewing: no connectors, web or other services.
