# untitled-game

Placeholder for a new video game. The name is temporary.

A top-down 3D shooter, built in Godot 4.8. Bullets bounce off walls, and your own can hurt you after a bounce. So far it is a prototype made of placeholder shapes.

## Running

Open `project.godot` in Godot 4.8 and press Play (Cmd+B on macOS, F5 elsewhere), or from this folder:

    godot --path .

That plays the full game: a few rooms in order, with health carried between them.

## Controls

| Action    | Keyboard and mouse  | Gamepad / Steam Deck          |
|-----------|---------------------|-------------------------------|
| Move      | WASD or arrows      | Left stick                    |
| Aim       | Mouse               | Right stick                   |
| Shoot     | Left click or Space | Right trigger or right bumper |
| Pause     | Esc or P            | Start / Menu                  |
| Restart   | R                   | Start / Menu, once it is over |
| Room list | Tab                 | Back / View                   |

In a single room, R restarts at any time except while paused. In the full game, restart works once the run is over.

## Test rooms

Any room can be played by itself:

- In the game, press Tab and pick one.
- In the editor, open the room's scene and run the current scene (Cmd+R on macOS, F6 elsewhere).
- From a terminal: `godot --path . -- --room=bounce_room`
- In the web build, add `?room=bounce_room` to the address.

| Test room         | What it is for                                       |
|-------------------|------------------------------------------------------|
| `bounce_room`     | Bouncing bullets against two shooters and a chaser   |
| `target_practice` | No enemies, for getting the feel of moving and shots |
| `endless_arena`   | A large arena where enemies keep coming              |

To make a new one:

1. Duplicate a scene in `scenes/test_rooms/`. It appears in the room list automatically.
2. Set the room size on the `Walls` node, and drag in `cover.tscn`, `chaser.tscn` or `shooter.tscn`.
3. Change settings for that room alone in the Inspector: bullet rules on `Bullets`, speed, fire rate and health on `Player`, and endless spawning on the room itself.

To add a room to the full game, put it in `scenes/rooms/` and add it to the `rooms` list in `scenes/game.tscn`.

## Layout

- `scenes/`: the full game, the base room, the player and enemies
- `scenes/rooms/`: rooms used by the full game
- `scenes/test_rooms/`: rooms for trying one thing at a time
- `scripts/`: game code
- `tests/`: automated checks
- `assets/`: graphics, worked on separately

The player and enemy scenes keep their placeholder shapes under a node named `Visual`, so models can be swapped in there. Models should face -Z with their base at y = 0. All bullets are drawn together by `scripts/bullets.gd`.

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
