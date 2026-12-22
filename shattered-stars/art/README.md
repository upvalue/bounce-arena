# Art direction tests

Making new art? Read `PROMPT.md` first. It describes the look to match.

The arena uses the characters and some textures from `hifi/` as placeholders. The web export leaves out the rest of this folder, so a texture newly used by the game must be removed from `exclude_filter` in `export_presets.cfg`.

## hifi: the current direction

Star reliquary at roughly the Quake 3 to Doom 3 level of detail: a hall with an apse and two hallways, realistic materials, light baked ahead of time, new characters, pickups and bullets.

    godot --path . res://art/hifi/hifi.tscn                          # arrow keys move the camera
    godot --path . res://art/hifi/hifi.tscn -- --view=close --limit=1

Views: `game`, `close`, `apse`, `west`, `east`, `whole`, `bullets`. `--limit=1` keeps the picture to 256 colours, `--pixel=2` makes the pixels bigger, and `--shots=/some/folder` saves pictures and quits. On cachy, `sh art/shoot.sh /some/folder` does that without opening a window.

To change something, edit the script and run it again, then `godot --headless --import`:

- `materials.py`: every material (colour, bumps, shine). `python3 art/hifi/materials.py flagstone` makes one.
- `build_rooms.py`: the room's shape and lamps, and the light bake. `blender -b --factory-startup -P art/hifi/build_rooms.py -- reliquary` takes about 15 seconds on an RTX 4090. Add `quick` for a rough bake. It also holds an unfinished Slagworks.
- `build_characters.py`: marine, gunman and clawer, with the same joints as the game's.
- `make_palette.py`: picks the 256 colours from saved pictures.
- `surface.gdshader` draws all solid surfaces, `shot.gdshader` and `glow.gdshader` the bullets, `soft.gdshader` halos, blood and mist, `finish.gdshader` the vignette and the 256-colour step.

New textures import uncompressed. Set `compress/mode=2` and mipmaps on for materials, and `compress/normal_map=1` for the `_n` files. Leave `*_light` and `snap256` lossless without mipmaps.

Pictures are in `renders/hifi/`.

## lookdev: the earlier round

Four candidate enemy factions and their dungeons, drawn in Godot with the game's own characters.

    godot --path . res://art/lookdev/lookdev.tscn -- --look=reliquary

Factions: `slagworks`, `drowned`, `reliquary`, `bonefield`. Views: `--view=game`, `close` or `turned` (38 degrees). `--visitors=drowned` puts that faction's enemies in the room too. Add `--shots=/some/folder` to save pictures instead of showing one.

- `lookdev/palette.py`: the 256 colours, 16 rows of 16. Edit and run this to change a colour.
- `lookdev/looks.gd`: which rows each faction uses, and its lights.
- `lookdev/world.gdshader`: walls, floors and props. `character.gdshader`, `bullet.gdshader` and `screen.gdshader` do the rest.
- `lookdev/make_textures.py`: the textures, which hold brightness only. Edit the scripts, not the PNG files.
- `renders/`: the latest pictures. `vision_check.png` shows each room as drawn, in greyscale, and as seen with red-green colour blindness.

The PNG files in `lookdev/textures/` must be imported as lossless, without mipmaps, or the colours drift.
