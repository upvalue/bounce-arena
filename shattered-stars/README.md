# untitled-game

Placeholder for a new video game. The name is temporary.

A top-down 3D shooter, built in Godot 4.8. Bullets bounce off walls, and your own can hurt you after a bounce. So far it is a prototype.

## Running

Open `project.godot` in Godot 4.8 and press Play (Cmd+B on macOS, F5 elsewhere), or from this folder:

    godot --path .

That opens the title screen. **Start game** plays the full game: a few rooms in order, with health carried between them. The menu works with the mouse, arrow keys and Enter, or a gamepad.

## Controls

| Action    | Keyboard and mouse  | Gamepad / Steam Deck          |
|-----------|---------------------|-------------------------------|
| Move      | WASD or arrows      | Left stick                    |
| Aim       | Mouse               | Right stick                   |
| Shoot     | Left click or Space | Right trigger or right bumper |
| Pause     | Esc or P            | Start / Menu                  |
| Restart   | R                   | Start / Menu, once it is over |
| Room list | Tab                 | Back / View                   |
| Menus     | Mouse, or arrows and Enter; Esc goes back | D-pad or left stick, A; B goes back |
| Loadout (arena) | Q / E or 1 to 5 | D-pad left / right          |

In a single room, R restarts at any time except while paused. In the full game, restart works once the run is over.

## Debug options

Pause the game to switch these on or off, with the mouse, arrow keys and Enter, or a gamepad. They are all off when the game starts, and stay as you set them until it closes.

- **Show where your shots will go:** a line from the gun to just past the first bounce.
- **Take no damage**

To add one, see `scripts/debug_options.gd`.

## Arena

A room for quickly trying loadouts. Enemies and turrets keep arriving, and the floor glows where one is about to appear. Restarting keeps the chosen loadout.

    godot --path . -- --room=arena

- **Loadouts** are the files in `loadouts/`. Duplicate one and change its numbers in the Inspector, and it appears in the arena. They only cover the gun for now, as a stand-in until equipment is designed.
- **Enemies:** set `Spawn Scenes`, `Spawn Every`, `Max Enemies` and `Max Turrets` on the arena's root node in `scenes/test_rooms/arena.tscn`. Turrets appear at the markers under `TurretSpots`.
- **Look:** the enemies are the ship robots in `assets/factions/ship/`. The player, floor and walls use `art/hifi/` as placeholders, through the materials in `assets/materials/`. To swap a character, set `Model` on its `Visual` node (`scenes/arena/` has the arena's enemies). A turret model needs a part named `Head`, which turns.

## Generated levels

A level made by the generator in `levelgen/`, built from plain blocks with the arena's enemies in it. Get from the start on the left to the exit on the right, marked by a red disc. Enemies wait until you enter their room or hit one of them. Purple discs in side rooms give back health.

    godot --path . -- --room=generated --seed=5 --rules=goblins

Without `--seed` and `--rules` it starts with the spaceship, seed 1. On the web, use `?room=generated&seed=5&rules=goblins`.

| Action | Keyboard | Gamepad |
|---|---|---|
| Next or previous seed | N / B | D-pad up / down |
| Ship or goblin layout | T | D-pad left |
| Same level again | R | |

Finishing a level moves on to the next seed. `scripts/generated_level.gd` places the enemies, `scripts/level_walls.gd` builds the blocks, and `scripts/level_paths.gd` helps enemies find their way.

## Test rooms

Any room can be played by itself:

- In the game, press Tab and pick one.
- In the editor, open the room's scene and run the current scene (Cmd+R on macOS, F6 elsewhere).
- From a terminal: `godot --path . -- --room=bounce_room`
- In the web build, add `?room=bounce_room` to the address.

| Test room         | What it is for                                       |
|-------------------|------------------------------------------------------|
| `bounce_room`     | Bouncing bullets against two shooters and a chaser   |
| `generated`       | A generated level, described above                   |
| `target_practice` | No enemies, for getting the feel of moving and shots |

To make a new one:

1. Duplicate a scene in `scenes/test_rooms/`. It appears in the room list automatically.
2. Set the room size on the `Walls` node, and drag in `cover.tscn`, `chaser.tscn` or `shooter.tscn`.
3. Change settings for that room alone in the Inspector: bullet rules on `Bullets`, speed, fire rate and health on `Player`, and endless spawning on the room itself.

To add a room to the full game, put it in `scenes/rooms/` and add it to the `rooms` list in `scenes/game.tscn`.

## Layout

- `scenes/`: the title screen, the full game, the base room, the player and enemies
- `scenes/rooms/`: rooms used by the full game
- `scenes/test_rooms/`: the arena, and rooms for trying one thing at a time
- `scenes/arena/`: enemies used by the arena
- `loadouts/`: guns to try in the arena
- `scripts/`: game code
- `tests/`: automated checks
- `assets/`: graphics. `models/characters/` and `textures/` are used by the game, and `ui/` has the title picture and the mouse pointer used in rooms

The player and enemy scenes keep their model under a node named `Visual`, so another can be swapped in there. Models should face -Z with their base at y = 0. `scripts/character_visual.gd` on that node does the walking, recoil and falling over; it finds the joints by name and leaves a model without them still. Room surfaces and corner lights are set at the top of `scripts/walls.gd`. All bullets are drawn together by `scripts/bullets.gd`. `scripts/warm_up.gd` draws a room's enemies and bullets once behind a black screen, so their shaders aren't compiled mid-fight. It covers `Spawn Scenes`, turrets and enemies placed in the room; anything else that appears later needs adding to `_scenes_to_warm_up()`.

## Testing

Open the project in the editor once (or run `godot --headless --import`), then:

    godot --headless --fixed-fps 60 --script res://tests/smoke_test.gd

This also opens every room, so a broken new room is caught.

## Keeping the game web-friendly

The game should stay easy to publish to the web, playable with mouse and keyboard, as well as on Steam Deck.

- Write game code in GDScript. Godot 4's C# projects can't be exported to the web.
- Use the Compatibility renderer on every platform, so the game looks the same in browsers and on the Deck.
- Keep the web export single-threaded, so it runs on ordinary web hosts without special server settings.
- Avoid native add-ons (GDExtensions) unless they have a web version.

The export settings are in `export_presets.cfg`. Exporting needs Godot's export templates, installed from the editor under Editor > Manage Export Templates. Then:

    mkdir -p build/web
    godot --headless --export-release Web build/web/index.html

To play the web build, serve it and open http://localhost:8000 (opening the HTML file directly doesn't work):

    python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
