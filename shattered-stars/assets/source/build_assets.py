"""Builds every placeholder model and exports it as glTF. Run:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P build_assets.py

Modelled in metres, facing +Y in Blender, which exports to -Z (Godot's forward).
"""
import math, os
import bpy, bmesh

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(HERE), "models")

# name: (hex, glows). Order fixes each colour's cell in the 4x4 palette image.
PALETTE = {
    "player_white": ("F2F5F7", False), "player_grey": ("A9B4C0", False),
    "player_dark": ("3B4C66", False),  "player_glow": ("22D8F5", True),
    "enemy_main": ("FF5A26", False),   "enemy_dark": ("B32A1C", False),
    "enemy_shadow": ("5C1620", False), "enemy_glow": ("FFC98A", True),
    "floor_top": ("353D49", False),    "floor_alt": ("303742", False),
    "floor_seam": ("232932", False),   "floor_mark": ("465160", False),
    "shot_glow": ("B8F6FF", True),
}
GRID, CELL = 4, 8
NAMES = list(PALETTE)


def make_image(name, glow_map):
    size = GRID * CELL
    px = [0.0, 0.0, 0.0, 1.0] * (size * size)
    for i, key in enumerate(NAMES):
        hexa, glows = PALETTE[key]
        if glows != glow_map:
            continue  # glowing colours are black in the base map, and vice versa
        rgb = [int(hexa[j:j + 2], 16) / 255 for j in (0, 2, 4)]
        cx, cy = i % GRID, i // GRID
        for y in range(cy * CELL, (cy + 1) * CELL):
            for x in range(cx * CELL, (cx + 1) * CELL):
                px[(y * size + x) * 4:(y * size + x) * 4 + 3] = rgb
    img = bpy.data.images.new(name, size, size)
    img.pixels = px
    path = os.path.join(OUT, name + ".png")
    img.filepath_raw, img.file_format = path, "PNG"
    img.save()
    bpy.data.images.remove(img)
    return bpy.data.images.load(path)


def make_material():
    m = bpy.data.materials.new("palette")
    m.use_nodes = True
    m.use_backface_culling = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.85
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Emission Strength"].default_value = 1.0
    for img, socket in ((make_image("palette", False), "Base Color"),
                        (make_image("palette_glow", True), "Emission Color")):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image, t.interpolation = img, "Closest"
        nt.links.new(t.outputs["Color"], bsdf.inputs[socket])
    return m


class Model:
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def face(self, verts, colour):
        i = NAMES.index(colour)
        u, v = (i % GRID + .5) / GRID, (i // GRID + .5) / GRID
        f = self.bm.faces.new(verts)
        for loop in f.loops:
            loop[self.uv].uv = (u, v)

    def slab(self, pts, z0, z1, top, side=None, bevel=0.0, bottom=False):
        """Extrude a counter-clockwise outline, with an optional bevelled top."""
        side = side or top
        n = len(pts)
        cx, cy = sum(p[0] for p in pts) / n, sum(p[1] for p in pts) / n
        rings = [(pts, z0), (pts, z1 - bevel)]
        if bevel:
            r = max(math.hypot(x - cx, y - cy) for x, y in pts)
            s = 1 - 1.4 * bevel / r
            rings.append(([(cx + (x - cx) * s, cy + (y - cy) * s) for x, y in pts], z1))
        vs = [[self.bm.verts.new((x, y, z)) for x, y in p] for p, z in rings]
        for k, (a, b) in enumerate(zip(vs, vs[1:])):
            for i in range(n):
                j = (i + 1) % n
                self.face((a[i], a[j], b[j], b[i]), top if k else side)
        self.face(vs[-1], top)
        if bottom:
            self.face(vs[0][::-1], side)

    def box(self, x0, x1, y0, y1, z0, z1, top, side=None, bevel=0.0, bottom=False):
        self.slab([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1, top, side, bevel, bottom)

    def object(self, name, mat, parent=None):
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = parent
        return ob


def ngon(n, r, turn=0.0):
    return [(r * math.cos(turn + math.tau * i / n), r * math.sin(turn + math.tau * i / n))
            for i in range(n)]


def empty(name, loc=(0, 0, 0), parent=None):
    ob = bpy.data.objects.new(name, None)
    ob.location, ob.parent = loc, parent
    bpy.context.scene.collection.objects.link(ob)
    return ob


def player(mat):
    root = empty("Player")
    m = Model()  # Base turns with movement
    m.slab(ngon(8, .50, math.pi / 8), .10, .20, "player_glow", bottom=True)
    m.slab(ngon(8, .44, math.pi / 8), .02, .30, "player_dark", bevel=.04)
    m.object("Base", mat, root)
    m = Model()  # Torso turns with aim
    m.slab([(-.32, -.30), (.32, -.30), (.42, .04), (.20, .32), (-.20, .32), (-.42, .04)],
           .30, .62, "player_white", "player_grey", .06)
    m.box(-.20, .20, -.44, -.24, .34, .70, "player_grey", "player_dark", .04)
    m.slab(ngon(6, .18), .60, .82, "player_white", "player_grey", .04)
    m.box(-.13, .13, .08, .20, .64, .77, "player_glow")
    m.box(-.08, .08, .28, .66, .40, .56, "player_white", "player_grey", .02, True)
    m.box(-.10, .10, .66, .76, .38, .58, "player_glow", bottom=True)
    torso = m.object("Torso", mat, root)
    empty("Muzzle", (0, .80, .48), torso)
    return root


def enemy(mat):
    m = Model()
    for deg in (35, 145, 215, 325):  # four swept spikes
        a = math.radians(deg)
        c, s = math.cos(a), math.sin(a)
        pts = [(.22, -.13), (.70, 0), (.22, .13)]
        m.slab([(x * c - y * s, x * s + y * c) for x, y in pts], .10, .32, "enemy_dark",
               "enemy_shadow", .03, True)
    for sx in (-1, 1):  # two jaws show which way it faces
        pts = [(sx * .08, .28), (sx * .26, .24), (sx * .14, .66)]
        m.slab(pts if sx > 0 else pts[::-1], .16, .36, "enemy_main", "enemy_dark", .03, True)
    m.slab(ngon(6, .42, math.pi / 6), .08, .50, "enemy_main", "enemy_dark", .10, True)
    m.slab(ngon(6, .22, math.pi / 6), .48, .56, "enemy_shadow")
    m.slab([(-.10, -.06), (.10, -.06), (0, .16)], .54, .62, "enemy_glow")
    return m.object("Enemy", mat)


def projectile(mat):
    m = Model()  # stretched diamond centred on the origin
    r = .10
    tip, tail = m.bm.verts.new((0, .30, 0)), m.bm.verts.new((0, -.30, 0))
    ring = [m.bm.verts.new((r * x, .10, r * z)) for x, z in ((1, 0), (0, 1), (-1, 0), (0, -1))]
    for i in range(4):
        a, b = ring[i], ring[(i + 1) % 4]
        m.face((b, a, tip), "shot_glow")
        m.face((a, b, tail), "player_glow")
    return m.object("Projectile", mat)


def floor(name, mat, panels, extras=()):
    m = Model()  # 2 x 2 m, walking surface at height 0
    m.box(-1, 1, -1, 1, -.20, -.03, "floor_seam")
    for x0, x1, y0, y1, colour in panels:
        m.box(x0, x1, y0, y1, -.03, 0, colour, "floor_seam", .015)
    for x0, x1, y0, y1, colour in extras:
        v = [m.bm.verts.new((x, y, .004)) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
        m.face(v, colour)
    return m.object(name, mat)


def export(root, filename):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in [root, *root.children_recursive]:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, filename), export_format="GLTF_SEPARATE",
        use_selection=True, export_yup=True, export_apply=True,
        export_keep_originals=True, export_animations=False)


bpy.ops.wm.read_factory_settings(use_empty=True)
os.makedirs(OUT, exist_ok=True)
mat = make_material()
e = .975
models = {
    "player": player(mat), "enemy": enemy(mat), "projectile": projectile(mat),
    "floor_plain": floor("FloorPlain", mat, [(-e, e, -e, e, "floor_top")]),
    "floor_panels": floor("FloorPanels", mat, [
        (-e, -.02, -e, .38, "floor_top"), (.02, e, -e, .38, "floor_alt"),
        (-e, e, .42, e, "floor_top")]),
    "floor_vent": floor("FloorVent", mat,
        [(-e, e, -e, -.45, "floor_top"), (-e, e, .45, e, "floor_top")]
        + [(-.6, .6, -.40 + i * .165, -.29 + i * .165, "floor_mark") for i in range(5)]
        + [(-e, -.65, -.41, .41, "floor_alt"), (.65, e, -.41, .41, "floor_alt")]),
}
for ob in bpy.data.objects:
    if ob.type == "MESH":
        ob.data.calc_loop_triangles()
        print("TRIS", ob.name, len(ob.data.loop_triangles))
for name, root in models.items():
    export(root, name + ".gltf")
for i, root in enumerate(models.values()):  # spread out for viewing in the .blend
    root.location.x = i * 2.5
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "assets.blend"), relative_remap=True)
