# Raiders

Phil asked for the raiders on 2026-12-22: the first enemies with guns. The look below is Claude's proposal and Phil has not commented on it yet. `ENEMIES.md` has the enemy ideas and what the game code needs to know. Pictures are in `art/renders/raiders/`.

## The look

Pirates in blackened steel and old leather. Chalky white war paint marks what matters from above: gun muzzles, shoulders and shields. No other faction has it.

- **White paint** goes on muzzles, so you can see where a gun points. Diagonal black and white stripes go on armour: the Shield's plate, the Spinner's shoulders, the wagon.
- **Dark red cloth** is for the Longshot, the captain, and banners. Keep it dull, because bright red belongs to enemy shots.
- **The arena** is dark brown-grey scrap plating with sandbags, stolen cargo, robot heads on poles and a skull painted on the deck. The floor stays darker than the raiders.
- **Lights on them** are pale and tiny, so they never look like bullets.

## Rebuilding

    blender -b --factory-startup -P assets/factions/raiders/source/build_enemies.py   # add -- quick for a rough version
    blender -b --factory-startup -P assets/factions/raiders/source/build_props.py
    godot --headless --import
    godot --headless --path . --script res://art/raiders/make_arena.gd                # after changing floors, walls or the layout

`source/raiders.py` borrows the ship's modelling tools and holds the raiders' surfaces. `look.tscn` shows the arena with a frozen fight, from the game's own camera.
