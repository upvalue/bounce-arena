# The warren

The chief sits north of the open court. The west corridor leads back to the lab. The east passage connects the growing beds and brood pit. A two-leaf gate closes the south exit.

## Rebuilding

Run from assets/factions/goblins.

    python3 source/make_warren.py
    timeout 300 blender -b --factory-startup -noaudio -P source/build_warren.py --

Append asset folder names after the double dash to rebuild a subset. The environment uses the shared modelling helpers in art/hifi and the goblin source folder. Its only sheet is warren_a, warren_n and warren_m. Keep vertex colour enabled on warren.tres for the contact shadows and tinting.

## Checking the sample

In a temporary project copy containing both factions and art/goblins/make_level.gd, copy source/check_warren.gd to the project root. From that root run the following commands. The level builder overwrites the mesh library and sample scene in that copy.

    timeout 120 godot --headless --import
    timeout 60 godot --headless --script res://art/goblins/make_level.gd
    timeout 60 godot --headless --script res://check_warren.gd

The checker writes /tmp/warren_cells.json from the saved GridMap. From assets/factions/goblins in the original project run the following command to use those exact placements.

    timeout 300 blender -b --factory-startup -noaudio -P source/preview_warren.py

The populated preview adds the player and enemies from the plan. The supplied Godot builder places the environment and lamps only. For an open gate move LeafL and LeafR outwards by 1.5 m and disable the collision box. The loose bone pile is walkable.
