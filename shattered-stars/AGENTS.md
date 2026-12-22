# AGENTS.md

shattered-stars: a top-down 3D shooter in Godot 4.8 (GDScript). Bullets bounce off walls, and your own can hurt you after a bounce, so you build your own bullet hell. It is a prototype. Some files still use the old name, `untitled-game`.

## The game

- **Setting:** a worldship hijacked and controlled by a rogue AI, with factions rampaging across its different levels.
- **Progression:** inspired by Dungeon Crawl. You work through levels, grab items and rebuild your character on the fly.
- **No inventory.** Finding equipment means deciding whether to pick it up, not storing it for later.
- **No going back** to earlier levels.
- **Arena mode is always kept working.** It is a simple room for quickly playtesting loadouts. New weapons, items and enemies should be easy to try there.

This is Phil's framing from 2026-12-21. Where older notes, such as `design/enemies.md`, disagree with it, this wins. How equipment works in detail is not decided yet.

Read `README.md` first for controls, layout and how to add rooms.

## Commands

    godot --path .                              # open the title screen
    godot --path . -- --room=arena              # playtest loadouts; any room name works
    godot --headless --import                   # once, before the first test run
    godot --headless --fixed-fps 60 --script res://tests/smoke_test.gd
    godot --headless --script res://tests/levels_test.gd   # after changing levelgen/

Run the smoke test after changing scripts or scenes. It opens every room and exits non-zero on failure.

## Constraints

- It must run in a browser and on Steam Deck: GDScript only, Compatibility renderer, single-threaded web export, no native add-ons.
- 1 unit = 1 metre. Models face -Z with their base at y = 0.
- Support both mouse and keyboard and gamepad for anything the player does.

## Where things are

- `scripts/bullets.gd`: all bullet movement, bouncing, hits and drawing. Bullets are plain data, not nodes; keep it that way.
- `scripts/enemy.gd`: shared enemy behaviour. Each type extends it and fills in `_act()`.
- `scripts/title_screen.gd` is the title screen, the first scene to open.
- `scripts/room.gd` is one playable room; `scripts/game.gd` runs rooms in order.
- `scripts/arena.gd` is arena mode, and `loadouts/` holds the guns it offers. See "Arena" in the README.
- `levelgen/`: makes levels from settings and a seed, with a 2D viewer. `scripts/generated_level.gd` plays one: `--room=generated`. See its README.
- `design/enemies.md`: proposed enemy roster. Only the chaser (Clawer) and shooter (Rifleman) exist, plus a turret that is not in it.
- `art/PROMPT.md`: **read this first for any art, model, texture, shader or effects work.** It describes the look to match and Phil's feedback so far. The look is a stand-in and only exists in the test scene in `art/`.
- `assets/STYLE.md`: notes on the models the game uses today. For new art, `art/PROMPT.md` replaces it.
- `audio/README.md`: what each sound is for. Sounds are not used by the game yet.
- `rival/`: a separate Godot project, an alternative art take kept for comparison. Not part of the game.

## Generated files

- `assets/models/characters/` and `assets/textures/` come from `assets/source/room/export_models.py` (Blender), except `characters.tres`, which is edited by hand. The other files in `assets/models/` and `audio/sfx/` come from `assets/source/build_assets.py` and `audio/source/build_audio.py`. Edit the scripts, not the outputs.
- `build/` is the web export and is not committed.
