# untitled-game

Placeholder for a new video game. The name is temporary.

A top-down 3D shooter, built in Godot 4.8. Bullets bounce off walls, and your own can hurt you after a bounce. So far it is a prototype.

## Running

Open `project.godot` in Godot 4.8 and press Play (Cmd+B on macOS, F5 elsewhere), or from this folder:

    godot --path .

That opens the title screen. **Start game** begins at wave 1. The menu works with the mouse, arrow keys and Enter, or a gamepad. Beside it is a short explanation of how to play, in `scripts/how_to_play.gd`. Change it when the controls or the bullets' colours change.

You fight waves of enemies in one square arena. After each wave you choose one of three upgrades from a menu (mouse, arrow keys and Enter, 1 to 3, or a gamepad), which change how your gun behaves. After a boss the choice is a new kind of shot instead: a fan, a saw blade or an exploding shell. After the first wave you also choose an ability. It has its own button, then takes a while to recharge: a ring round your feet fills up until it is ready. Health items drop from enemies: walk over them. Medkits disappear after 12 seconds. Clearing the last wave wins. Dying means starting again, unless wizard mode is on.

## Controls

| Action    | Keyboard and mouse  | Gamepad / Steam Deck          |
|-----------|---------------------|-------------------------------|
| Move      | WASD or arrows      | Left stick                    |
| Aim       | Mouse               | Right stick                   |
| Shoot     | Left click or Space | Right trigger or right bumper |
| Ability   | Right click or E    | Left trigger or left bumper   |
| Pause     | Esc or P            | Start / Menu                  |
| Restart   | R, once it is over  | Start / Menu, once it is over |
| Leave     | Tab, when paused or over | Back / View, when paused or over |
| Menus     | Mouse, or arrows and Enter; Esc goes back | D-pad or left stick, A; B goes back |

While playtesting, R and Tab work at any time.

**Screenshot mode**, on the pause screen, clears everything off the screen while the game stays frozen. Esc, Enter or a click brings the menu back, or A, B or Start on a gamepad.

## Wizard mode

For trying things out, and only there when the game is started with `--wizard` (`?wizard` on the web). Then it is on, with a switch on the title and pause screens, and the title also has **Playtest**. Players never see any of this. It is never saved.

- **When you die**, a menu opens and you can keep playing from where you fell.
- **On the pause screen**, you can change character or wave, add or remove items, and heal. Left and right change an entry.
- **The item editor** is there too, under "Items". It lists every item. Choose one to add or remove it, take it out of the game so it is never offered or dropped, or change its numbers. Changes work at once and last between games, in every copy of the game on the same computer, until they are put back. They apply with wizard mode off as well. `scripts/item_changes.gd` says where the file is and how to make them permanent.
- There are also switches to show where your shots will go and to take no damage. To add one, see `scripts/debug_options.gd`.

## Playtesting

Start at any wave, as any character, with any items. With `--wizard`, **Playtest** on the title screen has a menu for it. Or from a terminal:

    godot --path . -- --wave=3 --character=heavy --items=rubber,splitter --ability=warp

Any one of these is enough. On the web, use `?wave=3&character=heavy&items=rubber,splitter&ability=warp`.

- `--wave=0` is an empty arena, for getting the feel of moving and shooting.
- `--ability` is `shield`, `warp` or `pulse`. Without it, you choose one after the first wave you clear.
- `--items=random` gives one random item for each wave skipped, for a fair try at a later wave.
- `--wizard` turns on wizard mode, described above.
- `--paused` opens on the pause screen (`&paused` on the web). Restarting doesn't pause again.
- Restarting keeps the same start.
- The terminal prints how long each wave took next to its target.

## Changing the game

The game is described by three lists, each with its settings explained at the top. A misspelt setting is caught by the smoke test.

| File | What it holds |
|---|---|
| `content/waves.gd` | Every wave in order: which enemies, how many, when and where |
| `content/items.gd` | Every item you can pick up, and the abilities. Each needs a picture too; see Layout |
| `content/characters.gd` | Starting guns, health and items |

- **A new enemy** is a scene in `scenes/enemies/` with a script that extends `scripts/enemy.gd`. Waves use its file name.
  - A gunman usually only needs `scripts/shooter.gd` with different numbers and an `EnemyShot` (`scripts/enemy_shot.gd`), which sets the shape, speed, bounces and width of the fan. Anything else can call `fire_shot()` or `fire_ring()` in `scripts/bullets.gd`. The shape tells the player what is coming, so keep each shape's meaning.
  - Something thrown over cover is a scene with `scripts/lob.gd`, sent off with `Lob.throw()`. It marks the floor where it will land.
  - A plate that bullets bounce off is a node with `scripts/shield.gd` anywhere under the enemy.
  - A boss has `boss` turned on and arrives with `"from": "boss"`. It gets helpers with `call_in()` in `scripts/arena.gd`. Killing it ends the wave.
  - List everything it lets loose, such as helpers and lobbed things, in its `brings` setting.
- **A new gun effect** is a new setting in `scripts/gun.gd`, copied onto each bullet in `_shoot()` in `scripts/player.gd`, and acted on in `scripts/bullets.gd`. Items can then change it. Only the main bullet of each shot bounces and turns yellow; any others are blue, never hurt the player and stop at the first wall. Prefer upgrades that add damage over ones that add bullets, so that no mix of them makes the game unplayable.
- **A new ability** is a script in `scripts/abilities/` that extends `scripts/ability.gd`, and an item with an `ability` setting. Deleting the item takes it out of the game.
- **A faction's look:** when a wave names a faction, the arena shows `assets/factions/<faction>/arena/arena.tscn` in place of its own floor, walls, corner lights and cover. The scene is centred on the origin for a 22 x 22 m floor, and its cover needs its own collision (layer 1, 2 m tall). Name each piece `Cover...` and make it a StaticBody3D, so the Hauler can smash it. Keep the middle and the places under `Posts` in `scenes/arena.tscn` clear.

## Layout

- `content/`: the waves, items and characters
- `scenes/`: the title screen, playtest menu, arena, player and pickups
- `scenes/enemies/`: one scene for each enemy
- `scripts/`: game code
- `tests/`: automated checks
- `assets/`: graphics. `models/characters/` and `textures/` are used by the game, and `ui/` has the title picture and the mouse pointer used in rooms

The row along the top is `scripts/hud.gd`. An item's picture is `assets/ui/icons/<item>.svg`, on a 64 x 64 square in pale grey, with purple for gun items, green for health and orange for abilities. After adding one, turn on mipmaps and set the SVG scale to 2 in its import settings, or it looks rough when small.

The player and enemy scenes keep their model under a node named `Visual`, so another can be swapped in there. Models should face -Z with their base at y = 0. `scripts/character_visual.gd` on that node does the walking and recoil, and the player falling over; it finds the joints by name and leaves a model without them still. Killed enemies break into pieces of their own model, which `scripts/wreckage.gd` does for any model; turn off `breaks_apart` on an enemy that should die another way. The plain arena's surfaces and corner lights are set at the top of `scripts/walls.gd`. All bullets, with their muzzle flashes, sparks and hits, are drawn together by `scripts/bullets.gd` and `assets/effects/shots.gdshader`. `scripts/warm_up.gd` draws the enemies, items and bullets once behind a black screen, so their shaders aren't compiled mid-fight. It covers the enemies in every wave; anything else that appears later needs adding to `_scenes_to_warm_up()`.

## Testing

Open the project in the editor once (or run `godot --headless --import`), then:

    godot --headless --fixed-fps 60 --script res://tests/smoke_test.gd

This also plays every wave, so a broken new one is caught.

## Keeping the game web-friendly

The game should stay easy to publish to the web, playable with mouse and keyboard, as well as on Steam Deck.

- Write game code in GDScript. Godot 4's C# projects can't be exported to the web.
- Use the Compatibility renderer on every platform, so the game looks the same in browsers and on the Deck.
- Keep the web export single-threaded, so it runs on ordinary web hosts without special server settings.
- Avoid native add-ons (GDExtensions) unless they have a web version.

## Releasing

The export settings are in `export_presets.cfg`. Exporting needs Godot's export templates, installed from the editor under Editor > Manage Export Templates. Then, to build the latest commit for the Steam Deck and for browsers:

    tools/release.sh

The zips go in `~/box/slop/shattered-stars`. The Steam Deck one has a README inside that explains how to add the game to Steam, which the Deck's controls need. Copies of the zips can be uploaded to itch.io with `tools/upload.sh`, which needs [butler](https://itch.io/docs/butler/).

To play the web build here, serve it and open http://localhost:8000 (opening the HTML file directly doesn't work):

    python3 -m http.server 8000 --bind 127.0.0.1 --directory ~/.cache/shattered-stars/web
