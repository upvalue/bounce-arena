"""Exports the room concept's characters and surface textures for the game.

  blender -b --factory-startup -P export_models.py

Reuses the models and textures in build_room.py, so edit those there and run this again.
Writes marine.glb, clawer.glb and gunman.glb to assets/models/characters/, and textures
to assets/textures/. Joints stay separate objects, which scripts/character_visual.gd moves.
"""
import math, os
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.dirname(os.path.dirname(HERE))
MODELS = os.path.join(ASSETS, "models", "characters")
TEXTURES = os.path.join(ASSETS, "textures")
os.makedirs(MODELS, exist_ok=True); os.makedirs(TEXTURES, exist_ok=True)

# Everything in build_room.py before the animation: textures, materials, modelling helpers, characters.
source = open(os.path.join(HERE, "build_room.py")).read()
marker = source.index("# ---------------------------------------------------------------- choreography")
room = {"__file__": os.path.join(HERE, "build_room.py"), "__name__": "room"}
exec(compile(source[:marker], "build_room.py", "exec"), room)
T, N = room["T"], room["N"]

# One image holds every character texture, so each body part is a single draw call.
GRID = 4
CELLS = ["armour", "armour_blue", "cloth", "flesh", "flesh_dark", "enemy_armour", "bone",
         "rusty", "steel", "dark", "g_cyan", "g_orange", "g_ember"]
GLOW = {"g_cyan": (.25, .9, 1), "g_orange": (1, .42, .12), "g_ember": (1, .72, .3)}
BRIGHTER = 1.25  # the concept's lighting was far stronger than the game's


def save(name, pixels):
    pixels = np.round(np.clip(pixels, 0, 1) * 31) / 31
    h, w = pixels.shape[:2]
    rgba = np.ones((h, w, 4), np.float32); rgba[..., :3] = pixels
    image = bpy.data.images.new(name + "_out", w, h)
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw = os.path.join(TEXTURES, name + ".png"); image.file_format = "PNG"
    image.save()


atlas, glow = np.zeros((GRID * N, GRID * N, 3)), np.zeros((GRID * N, GRID * N, 3))
for i, cell in enumerate(CELLS):
    area = np.s_[i // GRID * N:(i // GRID + 1) * N, i % GRID * N:(i % GRID + 1) * N]
    if cell in GLOW:
        atlas[area] = np.array(GLOW[cell]) * .3; glow[area] = GLOW[cell]
    else:
        atlas[area] = T[cell] * (BRIGHTER if cell != "armour" else .9)  # the white plates already are
save("characters", atlas); save("characters_glow", glow)
for name in ("floor", "wall", "crate", "hazard"):
    save(name, T[name])


def pack(ob):
    """Moves each face's texture coordinates into its cell of the shared image."""
    mesh = ob.data; uv = mesh.uv_layers[0].data
    names = [m.name for m in mesh.materials]
    for face in mesh.polygons:
        cell = CELLS.index(names[face.material_index])
        points = np.array([uv[i].uv for i in face.loop_indices])
        low = points.min(0); size = np.minimum(points.max(0) - low, .98)
        start = .01 + (low % 1) * (.98 - size)
        for i, p in zip(face.loop_indices, points):
            q = start + np.minimum(p - low, size)
            uv[i].uv = ((cell % GRID + q[0]) / GRID, (cell // GRID + q[1]) / GRID)
        face.material_index = 0
    mesh.materials.clear()


trooper, beast = room["trooper"], room["beast"]
for name, rig in (("marine", trooper("Marine")), ("gunman", trooper("Gunman", True)), ("clawer", beast("Clawer"))):
    parts = [rig["root"], *rig["root"].children_recursive]
    for ob in bpy.context.scene.objects:
        ob.select_set(ob in parts)
    triangles = 0
    for ob in parts:
        if ob.type == "MESH":
            pack(ob); ob.data.calc_loop_triangles(); triangles += len(ob.data.loop_triangles)
    bpy.ops.export_scene.gltf(filepath=os.path.join(MODELS, name + ".glb"), export_format="GLB",
                              use_selection=True, export_animations=False, export_yup=True)
    print("EXPORTED", name, triangles, "triangles", [ob.name for ob in parts])
