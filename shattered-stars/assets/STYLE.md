# Style notes

> **For new art, read `art/PROMPT.md` instead.** This file covers the models the game uses today.

> **Update, 21 December 2026: the direction has changed.** The target is now roughly Quake-era graphics: recognisable characters and enemies, gritty low-resolution textures and moody coloured light, seen from an isometric camera. `source/room/` holds the concept scene (`room.mp4`, `room.blend`, `build_room.py`). The "bright toy" look below describes the first placeholder models only. Colour by side (player blue-white, enemies red-orange) still applies.
>
> The game now uses that scene's marine, clawed creature and gunman, and its textures. To change them, edit `source/room/build_room.py`, then run `blender -b --factory-startup -P source/room/export_models.py` from this folder. Bullets have a soft glow so they stand out from the textures. Keep bright yellow for the player's own bounced bullets.

**Direction: bright toy-like machines on a dark, quiet floor.**
Chunky low-poly shapes, flat shading, solid colours, no texture detail.

## Rules

- **Colour shows whose side it is on.** Player and player shots are white and cyan. Enemies and their shots are orange and red. Don't use either pair for scenery.
- **Shape repeats the message**, so it doesn't depend on colour alone. The player is rounded with one gun. Enemies are spiky.
- **The floor stays dark and low contrast.** Only characters, shots and pickups should be bright.
- **Put the detail on top.** The camera mostly sees the tops of things. Facing direction must be clear from above: the player's gun, the enemy's two jaws and arrow-shaped eye.
- **Skip small detail.** Parts under about 5 cm vanish at the suggested camera distance.

## Palette

| Use | Colours |
|---|---|
| Player | `#F2F5F7` `#A9B4C0` `#3B4C66`, glow `#22D8F5` |
| Player shot | `#22D8F5` tail, `#B8F6FF` tip |
| Enemy | `#FF5A26` `#B32A1C` `#5C1620`, eye `#FFC98A` |
| Floor | `#353D49` `#303742`, seams `#232932`, vents `#465160` |

All models use `palette.png` for colour and `palette_glow.png` for glowing parts.

## Camera and lighting used in the previews

- 1280x800, perspective, 40° vertical field of view, pitched 60° down, 18 m from the player. The player is about 60 pixels wide.
- One sun light with shadows, plus soft blue-grey ambient light.

## Steam Deck budget (starting targets, not measured)

- 60 fps at 1280x800.
- Up to about 500 triangles for a common enemy, 1,500 for the player.
- One material per mesh, to keep draw calls down. Use MultiMesh for floors and shots.
- One shadow-casting light. Glowing parts are bright without bloom or extra lights, so bloom is optional.

## Using the models in Godot

| File | Triangles | Notes |
|---|---|---|
| `models/player.gltf` | 182 | `Base` turns with movement, `Torso` with aim. Spawn shots at `Torso/Muzzle`. |
| `models/enemy.gltf` | 139 | Single mesh, about 1.2 m across |
| `models/projectile.gltf` | 8 | 0.6 m long, centred on its origin |
| `models/floor_plain.gltf` | 28 | 2 x 2 m |
| `models/floor_panels.gltf` | 64 | 2 x 2 m |
| `models/floor_vent.gltf` | 172 | 2 x 2 m, use sparingly |

- 1 unit = 1 metre. Models face -Z, so `look_at()` works without an offset.
- Characters stand on height 0. Floor tiles are centred, with their top at height 0.
- There are no collision shapes or animations.
- Keep the `.bin` and `.png` files beside the `.gltf` files.

## Rebuilding

Edit `source/build_assets.py`, not the exported files or `source/assets.blend`: the script overwrites them. Godot ignores `source/`. From this folder:

```bash
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P source/build_assets.py
```

```bash
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P source/render_previews.py
```
