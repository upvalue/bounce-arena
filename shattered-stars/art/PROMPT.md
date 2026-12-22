# Prompt for art threads

Read this before making or changing any art for shattered-stars. It describes the look to match, how to make things that fit it, and what Phil has said so far.

Phil called this look "good enough as a stand in for now". Match it, but don't treat it as final. It exists only in a test scene: the game itself still uses the older models and textures.

## Start here

1. Look at `art/renders/hifi/game.png`, `close.png`, `apse.png` and `hallways.png`. New work should look like it belongs in those pictures.
2. Open the scene: `godot --path . res://art/hifi/hifi.tscn` (arrow keys move the camera).
3. Skim `art/README.md` for which script makes what.

## What is settled

**Phil decided:**

- Inspired by chunky Quake-era games, but with roughly two or three generations more detail. We read that as Quake 3 to Doom 3.
- 256 colours. Phil found a couple of dozen "too restrictive". This was decided before the extra detail, and whether to keep the limit now is an open question.
- Rooms with hallways and items, not plain boxes.
- Work on one faction at a time.

**We proposed, and Phil accepted as a stand-in:** Star reliquary as that faction, the look of the bullets, and everything under "The look" below.

**Still open:** keeping the 256-colour limit, fixed or randomly assembled rooms, a straight or turned camera, which other factions to keep. Ask Phil before settling any of these.

**Not tested:** speed on Steam Deck, and anything in a browser. Both must work in the end.

## What to avoid

These come from Phil's reactions to earlier rounds:

- **Too bright.** "A bit hard on the eyes." Keep rooms dim and low in contrast. Only characters, bullets and pickups should stand out.
- **Cartoon-like textures.** No flat colour, light in visible steps, or thick black outlines and joints.
- **Cartoon-like bullets.** No flat stars or comic-book bursts.
- **Boxy rooms.** Vary the outline, and add columns, alcoves, steps and hallways.
- **Too few colours.**

One more from our own tests: don't let one colour wash over everything. An early version came out far too purple.

## The look

A ruined cathedral in space: worn stone, green aged bronze, rose-coloured glass, candles, and a shattered star on the altar and set into the floor.

- **Shapes:** heavy and chunky first, so they read from above. Then round the edges and add a second layer of detail: mouldings, bolts, straps, clustered shafts.
- **Materials:** realistic and worn. Each has bumps, dirt in the joints, wear on raised parts, and areas that differ in shine.
- **Colour:** stone is close to grey, with a slight violet lean. Colour comes from the light, the glass and the bronze.
- **Light:** warm pools round candles, cool faint light from above, dark corners. Outside the walls is almost black.
- **Characters:** the player is pale blue-white armour with cyan lights. Enemies are raw flesh, bone and dirty plate with ember eyes. Each has a faint coloured rim so it stands off the floor.

| Part | Dark to light (sRGB) |
|---|---|
| Floor | `#2C2830` to `#7B737C` |
| Wall blocks | `#2C2834` to `#777080` |
| Columns and tombs | `#35303A` to `#857C86` |
| Bronze, bare | `#3A2A1C` to `#8A6A42` |
| Bronze, aged green | `#1F4A42` to `#5F9A86` |
| Glass | `#3A0A28` to `#E8648C`, some panes `#F0C8C0` |
| Iron | `#1D1C1D` to `#55524F`, rust `#2A1408` to `#7A4220` |
| Player plate | `#7A848C` to `#CCD4D8`, blue parts `#142C48` to `#3A6C9C` |
| Enemy flesh | `#5A3A34` to `#C89A84` |
| Enemy plate | `#4A423E` to `#B0A49A` |
| Bone | `#6A5A44` to `#D8CCB0` |

These are surface colours. Lighting makes them much darker on screen.

## Bullets

Bullets are the most important thing on screen. The player's own shots become dangerous to them after a bounce, so that change must be obvious at once.

| Bullet | Main colour | Shape |
|---|---|---|
| Player's shot | `#40B8FF`, white core | Thin streak with a fading tail |
| Player's shot after a bounce | `#FFDB0F`, white-hot core | Burning core, broken glass flying round it, small arcs, crumbs along its path |
| Enemy shot | `#FF210F`, pale core | Red plasma that boils and trails |

- Bullets look the same in every dungeon. Nothing else may look like one: no bright yellow, blue or red glow of that size in scenery.
- Always change the shape as well as the colour. With red-green colour blindness the enemy shot looks yellowish too, so shape is what tells them apart.
- Each bullet lights the floor around it and has a soft dark patch behind it, so it shows on pale ground.
- In the game, bullets are plain data drawn by `scripts/bullets.gd`, not nodes. The test scene uses a node per bullet, so moving the look into the game means drawing it in batches.

## Making an asset

**Size and direction.** 1 unit is 1 metre. Models face -Z in Godot (+Y in Blender) with their base at height 0. Walls are 2.5 m high and open at the top. The camera looks down from about 17 m up and 9 m back, with a 45 degree field of view. Detail smaller than about 5 cm is lost at that distance.

**Materials.** Add a function to `art/hifi/materials.py` and its size in metres to `METRES` in `kit.py`. Textures are 1024 pixels square and repeat without a visible join. Each is saved as `_a` (colour), `_n` (bumps), `_m` (red is shade, green is roughness, blue is metal) and, if it glows, `_e`. Use `stone`, not `ashlar`, on columns and props: `ashlar` has block joints that look wrong on small objects.

**Props and rooms.** Build them in `art/hifi/build_rooms.py` with the helpers in `kit.py`. A room starts as an outline of its floor, listed anticlockwise. Each surface is named after its material, and Godot picks the textures by that name. Run the script again afterwards to work out the lighting.

**Characters.** Build them in `art/hifi/build_characters.py`. Keep the joint names (`Hips`, `Torso`, `Head`, `LThigh`, `LShin`, `UpperArm`, `Forearm` and so on), because `scripts/character_visual.gd` finds them by name. Joints are separate rigid pieces. Current models have 23,000 to 30,000 triangles, which is probably more than needed.

**Pickups.** They sit on a low round iron base. Health is a green vial in a steel cage, ammo is a blue case with bronze rounds, a weapon floats above its base.

**New factions.** Only when Phil asks. `art/renders/` has earlier sketches of Slagworks, Drowned hull and Bonefield. Change the stone, metal, glass and light. Keep the player, bullets and pickups the same.

## Filing an asset

Anything the game may load goes in `assets/factions/<faction>/`, whoever or whatever made it. Factions so far: `ship` and `goblins`.

    <asset>/<asset>.tscn    what the game loads, named like its folder in snake_case
    <asset>/<asset>.glb     the model
    <asset>/asset.json      what it is and where it came from
    materials/              textures and materials the faction shares
    source/                 build scripts and preview pictures, with an empty .gdignore

`asset.json` has these fields, all of them required (`notes` may be empty):

    {"name": "Sentry turret", "faction": "ship", "type": "enemy",
     "source": "source/build_ship.py", "made_by": "Claude, Blender script",
     "licence": "original, made for this project", "status": "draft", "notes": ""}

- `type`: enemy, prop, structure, growth, hazard, pickup or effect.
- `status`: draft (not checked in Godot), ready, in_game or retired.
- `source` is relative to the faction folder. `made_by` names the tool and model. For anything downloaded, put the web address in `notes` and the real licence in `licence`.

Then run `python3 assets/catalog.py`. It reports anything missing and rewrites `assets/CATALOG.md`, the list of every asset with its triangles, size and origin. Test scenes that the game never loads stay in `art/`.

## Technical limits

- GDScript only, Compatibility renderer, single-threaded web export, no native add-ons.
- **Colour:** this renderer shows shader values unchanged. Do the lighting sums in linear colour and convert to sRGB at the end, as `surface.gdshader` does. Don't mark textures `source_color`.
- **Lamps:** scenery light is baked into `<room>_light.png`. Lamp highlights and character light come from a list passed to `surface.gdshader`, up to 16 lamps and 24 bullets. The only real Godot light is the overhead one, for moving shadows.
- **Importing:** new textures import uncompressed. `art/README.md` lists the settings to change. The baked light and the palette must stay lossless without mipmaps.
- **Blender:** run it in the background with `blender -b --factory-startup -P <script>`. Don't use Phil's open Blender window without asking. It may hold unsaved work.

## Before you show it

- [ ] Save pictures with `sh art/shoot.sh /some/folder` (on cachy) and look at them at 1280x800, from the `game` view first.
- [ ] Compare with `art/renders/hifi/game.png`. That picture averages 12% brightness. Yours should be close.
- [ ] Put a bounced bullet on top of the asset. Check it in greyscale and with red-green colour blindness, as in `art/renders/hifi/vision_check.png`.
- [ ] Check that you can tell which way a character faces from above.
- [ ] Run `python3 assets/catalog.py` and commit `assets/CATALOG.md` with the asset.
- [ ] Run the smoke test if you touched anything outside `art/`.

Show Phil pictures from the engine rather than descriptions. When Phil decides something, update this file, and keep what Phil decided separate from what we only proposed.

The illustrated version is the [art direction document](https://claude.ai/artifact/7Bak9QrMedXmQEUAsqfwWx). If the two disagree, this file wins.
