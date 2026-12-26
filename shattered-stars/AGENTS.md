# AGENTS.md

shattered-stars: a top-down 3D shooter in Godot 4.8 (GDScript). Bullets bounce off walls, and your own can hurt you after a bounce, so you build your own bullet hell. It is a prototype. Some files still use the old name, `untitled-game`.

## The game

- **One square arena.** Robotron-style waves of enemies until the last one is cleared. The arena can be decorated.
- **Four factions in turn**, three waves and a boss each (16 waves), each harder and with its own twist: robots (contact and simple bombs), raiders (guns), goblins (poison) and aliens (enemies that hatch or multiply). By the end it should be incredibly chaotic.
- **Builds come only from items** that change how the gun behaves, in the spirit of Noita, plus some health and defence. There is an upgrade after every wave. Bounced shots only do more damage through items.
- **Length:** about 20 minutes, up to 30 for a slow player. Boss fights take about 2 minutes each.
- **The story isn't told in the game.** The setting is a worldship hijacked by a rogue AI.
- **Starting at any wave, as any character, must always work**, for quick playtesting. See "Playtesting" in the README.
- **Wizard mode** is off, and hidden, unless the game is started with `--wizard`. Use it for Phil's play tests only. It lets Phil carry on after dying and change things from the pause screen.

This is Phil's framing from 2026-12-22. Where older notes, such as `design/enemies.md`, disagree with it, this wins.

Read `README.md` first for controls, layout and how to add waves, enemies and items.

## Commands

    godot --path .                              # open the title screen
    godot --path . -- --wave=3 --character=heavy --items=rubber   # start partway in
    godot --headless --import                   # once, before the first test run
    godot --headless --fixed-fps 60 --script res://tests/smoke_test.gd

Only one game window for Phil at a time. Before opening one, check that no other is running, with `pgrep -af godot`. If one is, leave it alone and wait until Phil has closed it. Always open it with `--paused`, so that it waits for Phil, and `--wizard`, so that they can change things: `godot --path . -- --paused --wizard --wave=3`.

Run the smoke test after changing scripts, scenes or `content/`. It plays every wave and exits non-zero on failure.

## Constraints

- It must run in a browser and on Steam Deck: GDScript only, Compatibility renderer, single-threaded web export, no native add-ons.
- 1 unit = 1 metre. Models face -Z with their base at y = 0.
- Support both mouse and keyboard and gamepad for anything the player does.

## Where things are

- `scripts/bullets.gd`: all bullet movement, bouncing, hits and drawing. Bullets are plain data, not nodes; keep it that way.
- `scripts/enemy.gd`: shared enemy behaviour. Each type extends it and fills in `_act()`.
- `content/`: the waves, items and characters, as plain lists. Most changes to the game start here.
- `scripts/arena.gd`: runs the waves, choices, winning and losing.
- `scripts/gun.gd`: everything an item can change about the gun. `scripts/player.gd` puts those settings on each bullet.
- `scripts/item_editor.gd`: wizard mode's screen for removing and changing items. `scripts/item_changes.gd` keeps Phil's changes in a file outside the project and puts them on top of `content/items.gd`, so check that file when an item doesn't behave as listed.
- `scripts/ability.gd` and `scripts/abilities/`: what the player's ability button does. They are listed in `content/items.gd`.
- `scripts/wreckage.gd`: how every enemy breaks apart when killed. It cuts up whatever model it is given. See it with `art/ship/deaths.tscn`.
- `scripts/hud.gd`: the row along the top while playing. `scripts/upgrade_screen.gd`, `scripts/pause_screen.gd` and `scripts/screenshot_mode.gd` are the menus, and `assets/ui/icons/` has a picture for every item.
- `scripts/bomb.gd`: the one bomb every robot uses. `scripts/shield.gd`: a plate that bullets bounce off, for any enemy to carry.
- `scripts/goblins/`: the goblins, and `poison.gd`, which does all poison. `art/goblins/ENEMIES.md` is their design, and `tests/goblin_test.gd` tests them.
- `scenes/enemies/`: one scene for each enemy. `scripts/title_screen.gd` is the first screen to open.
- `design/robots.md`: the robot enemies and waves, with a link to the full plan. `design/enemies.md` is an older roster that it replaces.
- `art/PROMPT.md`: **read this first for any art, model, texture, shader or effects work.** It describes the look to match and Phil's feedback so far. The look is a stand-in and only exists in the test scene in `art/`.
- `assets/STYLE.md`: notes on the models the game uses today. For new art, `art/PROMPT.md` replaces it.
- `scripts/sounds.gd`: plays every sound, and lists them. `audio/README.md`: what each is for, and how to add one.
- `scripts/music.gd`: plays the songs in `audio/music/`. They are CC BY, so keep the credits screen (`scripts/credits.gd`) and `audio/CREDITS.md` in step with them.
- `rival/`: a separate Godot project, an alternative art take kept for comparison. Not part of the game.

## Generated files

- `assets/models/characters/` and `assets/textures/` come from `assets/source/room/export_models.py` (Blender), except `characters.tres`, which is edited by hand. The other files in `assets/models/` and `audio/sfx/` come from `assets/source/build_assets.py` and `audio/source/build_audio.py`. Edit the scripts, not the outputs.
- This folder is synchronized between Phil's computers. Put large binaries, such as builds, zips and downloads, in a folder of their own under `~/box/slop`, not here.
- `tools/release.sh` builds the Steam Deck and browser zips from the latest commit into `~/box/slop/shattered-stars`. `tools/upload.sh` sends them to itch.io.
