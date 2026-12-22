# Prompt for art threads

Read this before making or changing any art for shattered-stars. It describes the look to match, how to make things that fit it, and what Phil has said so far.

The game is set on a worldship hijacked by a rogue AI, with a different faction rampaging across each level. So each level has its own setting and enemies, while the player, bullets and pickups stay the same everywhere.

There are three settings so far:

- **The failing spaceship** (`assets/factions/ship/`) is the basic level and the one to build on. Its models load in the game. Phil asked for it on 2026-12-21 and has not yet commented on how it looks.
- **The goblin warren** (`assets/factions/goblins/`) is a deck of the same ship that goblins have taken over. Phil asked for it on 2026-12-21, made by GPT-6.3-Astra through Codex, and has not yet commented on how it looks.
- **Star reliquary** (`art/hifi/`) is the earlier cathedral. Phil called it "good enough as a stand in for now". It exists only in a test scene. It set the level of detail and the bullets.

## Start here

1. Look at `game.png`, `lab.png`, `core.png` and `pods.png` in `art/renders/ship/`, then `game.png` and `close.png` in `art/renders/hifi/`. New work should match their level of detail.
2. Open the sample level: `godot --path . res://art/ship/walk.tscn` (arrow keys move the camera). `res://art/ship/lineup.tscn` shows every ship model side by side.
3. Skim `art/README.md` for which script makes what.

## What is settled

**Phil decided:**

- Inspired by chunky Quake-era games, but with roughly two or three generations more detail. We read that as Quake 3 to Doom 3.
- 256 colours. Phil found a couple of dozen "too restrictive". This was decided before the extra detail, and whether to keep the limit now is an open question.
- Rooms with hallways and items, not plain boxes.
- Work on one faction at a time.
- Start with a basic "failing spaceship": computers and terminals strewn around, sciency things, and simple automaton enemies such as robots and turrets.
- Make assets Godot can use, not only pictures.

**We proposed, and Phil accepted as a stand-in:** Star reliquary as that faction, the look of the bullets, and everything under "The look" below.

**Still open:** keeping the 256-colour limit, fixed or randomly assembled rooms, a straight or turned camera, which other factions to keep. Ask Phil before settling any of these.

**Tested:** the ship's sample level looks the same in Chrome and runs at 60 frames a second there, but on an RTX 4090. **Not tested:** speed on Steam Deck or an ordinary laptop.

## What to avoid

These come from Phil's reactions to earlier rounds:

- **Too bright.** "A bit hard on the eyes." Keep rooms dim and low in contrast. Only characters, bullets and pickups should stand out.
- **Cartoon-like textures.** No flat colour, light in visible steps, or thick black outlines and joints.
- **Cartoon-like bullets.** No flat stars or comic-book bursts.
- **Boxy rooms.** Vary the outline, and add columns, alcoves, steps and hallways.
- **Too few colours.**

One more from our own tests: don't let one colour wash over everything. An early cathedral came out far too purple, and the first ship far too green. Keep the main lamps close to white and let small pools of colour do the work.

## The look: failing spaceship

All of this is proposed, not yet confirmed by Phil. A research deck the AI has turned against its crew: grey steel plates, grimy cream and grey-green panels, dead and hijacked screens, cryo pods with people still in them.

- **Shapes:** big plain blocks with worn edges, then a second layer: bolts, grilles, pipes, cables. Put the detail on top, where the camera sees it.
- **Light:** dim, nearly white strip lights, some failing. Amber emergency lamps in a corner or two. Faint green from tanks and screens.
- **Something is wrong:** torn floor plates, a wall panel hanging off with sparks, a fallen girder, a smashed tank.
- **The AI's mark:** every screen it controls shows the same pale eye, a ring with a dot. Use it on anything it has taken over.
- **Robots:** worn grey plating with dull orange service paint and small ember lights. Orange belongs to them, so keep it out of the scenery.

| Part | Dark to light (sRGB) |
|---|---|
| Floor | `#222324` to `#4A4A47` |
| Wall panels | `#2E3331` to `#5E6560`, cream `#4B4A41` to `#85826F` |
| Wall tops | `#17191B` to `#2C3032` |
| Trim and crates | `#1C2E30` to `#3C5658` |
| Copper | `#33251D` to `#66483A` |
| Screens and tanks | `#081410` to `#4C8470`, the eye `#D8D4B8` |
| Emergency lamps | `#B0641A` |
| Robot plating | `#3C3E40` to `#74756C` |
| Robot paint | `#4A2A18` to `#8A4E2E`, lights `#E8560E` |

## The look: goblin warren

Phil asked for goblins, poisonous mushroom spores, organic growths in the spaceship, and an environment as well as enemies. The rest is proposed. Goblins have stripped, patched, farmed and burrowed into the ship. Pictures are in `art/renders/goblins/`, and `godot --path . res://art/goblins/walk.tscn` opens the sample level.

- **Shapes:** scrap plates, struts, bones, tusks and hides over the ship's own walls, with roots and shelf fungus growing through. Rounded mushroom caps with rolled rims, never flat jagged slabs.
- **Colour:** brown-black dirt, dark steel, umber roots, dirty hide, bone. Caps are bruised mauve and mossy olive. Goblin skin is olive with dull red ears. Early versions came out hot pink all over, then grey-mauve all over.
- **Surfaces:** medium-sized wear and dirt. Fine speckle over everything looks like sponge and shimmers from the game's camera. Blank surfaces look like plastic.
- **Spores:** a murky olive cloud with a rolling edge and dark specks. It never glows, and bullets show clearly through it.
- **Watch for** lanterns that go yellow, embers that go red and floor plates that go pale blue. Each looked like a bullet in an early version.
- **Tiles** use the ship's 2 m grid, facing and collision boxes, so a level can mix both sets. `source/level_plan.json` describes the sample level, and `art/goblins/make_level.gd` builds it and the shared tile set.
- **The wave arena** in goblin dress is `assets/factions/goblins/arena/arena.tscn`, built by `art/goblins/make_arena.gd` from `source/arena_plan.json`. `art/goblins/arena_view.tscn` shows it from the game's camera with enemies, poison and bullets. The enemies' behaviour is proposed in `art/goblins/ENEMIES.md`.
- **Poison on the floor** is murky olive sludge that never glows, so bullets stay the brightest things over it. The first version, a clean outlined disc, looked like lily pads.
- `source/brief.md` and `source/brief_environment.md` are the briefs Codex worked from. `source/WARREN.md` says how to rebuild everything.

## The look: aliens

Phil asked for aliens that hatch and multiply, and for each faction to change the arena. The rest is proposed. Enemies are in `art/aliens/ENEMIES.md`, pictures in `art/renders/aliens/`, and `godot --path . res://art/aliens/scene.tscn` opens the set in its arena.

- **Threes:** eggs open in three, trines split in three, cover stands in threes. Smooth curved plates and hard points, never roots, caps or anything fluffy: those are the goblins'.
- **Colour:** teal shells with pale edges, dark plum flesh, violet-pink inner light. The arena's growth is near black and slightly violet, so the teal stands out against it.
- **The light marks what to shoot.** Keep it patchy and dim. The first version was flat hot pink and looked like a cartoon.
- **A pale lip** runs along the top edge of walls and cover, to show where bullets bounce.
- **Old shells on the floor** are grey and dim. When they were pale they looked like hatchlings.
- **Hiding:** aliens fade to a thin rim with their light still lit, or sit under dark violet ink. Bullets, the player and the tops of cover always show. Ink must never look like goblin poison, which is olive and lies on the floor.
- **To rebuild:** `build_enemies.py`, `build_arena.py` and `make_floor.py` in `assets/factions/aliens/source/`, then `godot --headless --import`, then `art/aliens/make_arena.gd`.

## The look: Star reliquary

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
- In the game, bullets are plain data drawn by `scripts/bullets.gd`, not nodes. The look, and every muzzle flash, spark, bounce and hit, is in `assets/effects/shots.gdshader`. To add an effect, add a kind to `Card` in the script and to the list in the shader, in the same place.
- **Effects are always drawn beneath bullets**, and the bullets that can hurt the player are drawn last. All of them show over walls and characters, so nothing hides one.
- **Effects are short and thin,** 0.1 to 0.4 seconds, so a spark is never mistaken for a bullet. Glow and sparks shrink as the arena fills up.
- Phil asked for much better bullet effects on 2026-12-22 and has not yet commented on these.
- An even ring of points round the bounced shot looked like a cartoon star. Keep the pieces uneven and tumbling.

## Pickups in the game

Phil asked for better medkit graphics on 2026-12-22 and has not yet commented on these. The look is proposed.

- **The medkit** (`assets/factions/ship/medkit/`, built by `source/build_pickups.py`) is a pale case tipped towards the camera, with a lit green cross on the lid. It is the same in every arena. The cross is never red, which is enemy fire.
- **The ring** under a pickup is `assets/effects/pickup_ring.gdshader`. It runs down like a clock if the item expires, and the item blinks for its last 4 seconds.
- Armour still uses the old plain green gem, with its name written under it.

## Making an asset for the ship

This is the way to make anything the game will load. The cathedral's way, below, is only for its test scene.

- `source/ship.py` holds the tools, and `build_enemies.py`, `build_structure.py` and `build_props.py` the models. Copy a small prop such as `canister` to start.
- Run `blender -b --factory-startup -P assets/factions/ship/source/build_props.py` (under a minute on an RTX 4090), then `godot --headless --import`. Add `-- quick` for a rough version.
- Each script makes a whole set that shares one picture sheet, so each solid mesh is one material and draws in one go. Glass is a separate part. Worn edges, dirt and shading are worked out from the shapes and baked in.
- They use ordinary Godot materials (`materials/*.tres`) and ordinary Godot lights. The build script doesn't overwrite a material once it exists, so edit it in Godot.
- **Rooms** are painted with a GridMap using `materials/ship_tiles.meshlib`, on 2 m squares. Walls stand on the squares outside the floor. After changing a wall or floor, run `art/ship/make_tiles.gd`. `art/ship/make_level.gd` lays out the sample level from a plan made of letters.
- **Lamps:** at most eight may reach any one mesh, so keep the GridMap's octant size at 3 and lamp ranges near 6 m.
- **Things that block the way** have a collision box 2 m tall, so bullets, which fly at 1.2 m, always bounce off them. Guns also fire from 1.2 m.
- **Sizes to aim for:** 500 to 3,500 triangles, about 70 to 115 pixels per metre of texture. The whole set is 23 MB imported.

## Making an asset for Star reliquary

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
    arena/arena.tscn        the faction's look for the whole wave arena, built from its assets; has no asset.json
    materials/              textures and materials the faction shares
    source/                 build scripts and preview pictures, with an empty .gdignore

`asset.json` has these fields, all of them required (`notes` may be empty):

    {"name": "Sentry turret", "faction": "ship", "type": "enemy",
     "source": "source/build_ship.py", "made_by": "Claude, Blender script",
     "licence": "original, made for this project", "status": "draft", "notes": ""}

- `type`: enemy, prop, structure, growth, hazard, pickup, effect or picture.
- `status`: draft (not checked in Godot), ready, in_game or retired.
- `source` is relative to the faction folder. `made_by` names the tool and model. For anything downloaded, put the web address in `notes` and the real licence in `licence`.

Pictures for menus go in `assets/ui/<asset>/` instead, as `<asset>.png` and an `asset.json` with `"faction": "ui"` and `"type": "picture"`. Import large ones as Lossy, which keeps the web build small. The title screen is one: Phil made it with Astra 6.3 on 2026-12-21.

Then run `python3 assets/catalog.py`. It reports anything missing and rewrites `assets/CATALOG.md`, the list of every asset with its triangles, size and origin. Test scenes that the game never loads stay in `art/`.

## Technical limits

- GDScript only, Compatibility renderer, single-threaded web export, no native add-ons.
- **Colour (cathedral shaders only):** this renderer shows shader values unchanged. Do the lighting sums in linear colour and convert to sRGB at the end, as `surface.gdshader` does. Don't mark textures `source_color`.
- **Lamps (cathedral only):** scenery light is baked into `<room>_light.png`. Lamp highlights and character light come from a list passed to `surface.gdshader`, up to 16 lamps and 24 bullets. The only real Godot light is the overhead one, for moving shadows.
- **Importing:** new textures import uncompressed. `art/README.md` lists the settings to change. The baked light and the palette must stay lossless without mipmaps.
- **Blender:** run it in the background with `blender -b --factory-startup -P <script>`. Don't use Phil's open Blender window without asking. It may hold unsaved work.

## Before you show it

- [ ] Save pictures with `SCENE=res://art/ship/walk.tscn sh art/shoot.sh /some/folder` (on cachy) and look at them at 1280x800, from the `game` view first.
- [ ] Compare with `art/renders/ship/game.png` and `art/renders/hifi/game.png`. They average 16% and 12% brightness. Yours should be close.
- [ ] Put a bounced bullet on top of the asset. Check it in greyscale and with red-green colour blindness, as in `art/renders/hifi/vision_check.png`.
- [ ] Check that you can tell which way a character faces from above.
- [ ] Run `python3 assets/catalog.py` and commit `assets/CATALOG.md` with the asset.
- [ ] Run the smoke test if you touched anything outside `art/`.

Show Phil pictures from the engine rather than descriptions. When Phil decides something, update this file, and keep what Phil decided separate from what we only proposed.

The illustrated version is the [art direction document](https://claude.ai/artifact/7Bak9QrMedXmQEUAsqfwWx). If the two disagree, this file wins.
