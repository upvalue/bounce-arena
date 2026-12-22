"""Shared tools for the failing-spaceship assets. Runs inside Blender.

A set of models (all the enemies, all the props...) shares one picture sheet, so each model
is a single material and draws in one go. Surfaces are described as Blender node materials,
then baked with worn edges, dirt in the corners and soft shading already in them.

Blender axes: X right, +Y is the way a model faces, Z up, metres. Godot sees +Y as -Z.
"""
import json, math, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
FACTION = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(FACTION)))
sys.path.insert(0, os.path.join(ROOT, "art", "hifi"))
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
import kit
from kit import Kit as BaseKit
import materials as paint  # for its PNG writer

SHARED = os.path.join(FACTION, "materials")
RES = "res://assets/factions/ship/"
QUICK = "quick" in sys.argv


class Kit(BaseKit):
    """The usual helpers with cheaper rounded edges: the baked relief does the rest."""
    def box(self, c, s, mat, bevel=.02, turn=0., tilt=None, top=(1, 1), segments=1):
        super().box(c, s, mat, bevel * .55, turn, tilt, top, segments)

    def prism(self, pts, z0, z1, mat, bevel=.02, segments=1):
        super().prism(pts, z0, z1, mat, bevel * .55, segments)

    def ngon(self, c, r, z0, z1, mat, n=8, bevel=.02, twist=None):
        t0 = math.pi / n if twist is None else twist
        self.prism([(c[0] + r * math.cos(t0 + i * math.tau / n), c[1] + r * math.sin(t0 + i * math.tau / n)) for i in range(n)], z0, z1, mat, bevel)

    def rod(self, a, b, r, mat, n=10):
        self.tube([a, b], r, mat, n)

    def bolts(self, pts, r=.018, mat="steel", axis=(0, 0, 1)):
        a = Vector(axis).normalized()
        for p in pts:
            self.tube([Vector(p) - a * r * .3, Vector(p) + a * r * .8], r, mat, 6)


# ------------------------------------------------------------------ describing surfaces
class S:
    """A number or colour inside a node material, so formulas can be written as formulas."""
    def __init__(self, nt, socket): self.nt, self.s = nt, socket
    def _math(self, op, *o):
        n = self.nt.nodes.new("ShaderNodeMath"); n.operation = op
        for i, v in enumerate((self, *o)):
            if isinstance(v, S): self.nt.links.new(v.s, n.inputs[i])
            else: n.inputs[i].default_value = v
        return S(self.nt, n.outputs[0])
    def __add__(self, o): return self._math("ADD", o)
    def __sub__(self, o): return self._math("SUBTRACT", o)
    def __mul__(self, o): return self._math("MULTIPLY", o)
    def __truediv__(self, o): return self._math("DIVIDE", o)
    __radd__, __rmul__ = __add__, __mul__
    def __rsub__(self, o): return self * -1 + o
    def abs(self): return self._math("ABSOLUTE")
    def fract(self): return self._math("FRACT")
    def min(self, o): return self._math("MINIMUM", o)
    def max(self, o): return self._math("MAXIMUM", o)
    def step(self, lo, hi):
        n = self.nt.nodes.new("ShaderNodeMapRange"); n.interpolation_type = "SMOOTHSTEP"
        self.nt.links.new(self.s, n.inputs[0]); n.inputs[1].default_value, n.inputs[2].default_value = lo, hi
        return S(self.nt, n.outputs[0])


def linear(h):
    return (*[((c / 12.92) if c <= .04045 else ((c + .055) / 1.055) ** 2.4) for c in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))], 1)


def mix(nt, a, b, t):
    n = nt.nodes.new("ShaderNodeMix"); n.data_type = "RGBA"
    for socket, v in ((n.inputs[6], a), (n.inputs[7], b)):
        if isinstance(v, S): nt.links.new(v.s, socket)
        else: socket.default_value = linear(v)
    if isinstance(t, S): nt.links.new(t.s, n.inputs[0])
    else: n.inputs[0].default_value = t
    return S(nt, n.outputs[2])


SURFACES = {}


def surface(name, low, high, metal=0., rough=.6, bare=("6a6c68", .9, .38), wear=1., rust=.25, dirt=1., bumps=.4, pattern=None, glow=None):
    """low/high: the darkest and lightest paint. bare: what shows where it has rubbed off (colour, metal, roughness).
    glow: (colour, strength) or a function of (nt, x, y, z) giving a colour."""
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    co = nt.nodes.new("ShaderNodeTexCoord").outputs["Object"]
    sep = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(co, sep.inputs[0]); x, y, z = (S(nt, o) for o in sep.outputs)

    def noise(scale, detail=6, stretch=None):
        n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail
        if stretch:
            q = nt.nodes.new("ShaderNodeMapping"); q.inputs["Scale"].default_value = stretch; nt.links.new(co, q.inputs[0]); nt.links.new(q.outputs[0], n.inputs["Vector"])
        else:
            nt.links.new(co, n.inputs["Vector"])
        return S(nt, n.outputs[0])
    big, mid, fine = noise(1.7), noise(9), noise(60, 3)
    streaks = noise(3, 4, (5, 5, .35))
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    bev = nt.nodes.new("ShaderNodeBevel"); bev.samples = 12; bev.inputs[0].default_value = .045
    dot = nt.nodes.new("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"; nt.links.new(bev.outputs[0], dot.inputs[0]); nt.links.new(geo.outputs["Normal"], dot.inputs[1])
    edge = (1 - S(nt, dot.outputs["Value"])).step(.002, .045)
    def shade(distance):
        a = nt.nodes.new("ShaderNodeAmbientOcclusion"); a.samples = 16; a.inputs["Distance"].default_value = distance
        return S(nt, a.outputs["AO"])
    near, far = shade(.12), shade(.7)

    colour = mix(nt, low, high, (big * .5 + mid * .6 + fine * .25 - .1).step(.25, .85)); height = fine * .15 + mid * .2
    r = S(nt, (big * 0 + rough).s); me = big * 0 + metal
    if pattern:
        colour, height, r, me = pattern(dict(nt=nt, x=x, y=y, z=z, big=big, mid=mid, fine=fine, normal=S(nt, geo.outputs["Normal"])), colour, height, r, me)
    # paint rubs off along edges and in the odd patch
    ragged = noise(22, 5)
    chip = ((edge * near.step(.3, .7) * .34 + ragged * .55 + big * .25).step(.60, .65)).max((ragged * .55 + big * .6).step(.655, .67)) * wear
    chip = chip.min(1.)
    colour = mix(nt, colour, bare[0], chip * .9); me = me * (1 - chip) + chip * bare[1]; r = r * (1 - chip) + chip * bare[2]; height = height - chip * .35
    if rust:
        rusty = ((big * .55 + fine * .25 + mid * .3 + edge * .12).step(.66 - rust * .22, .78 - rust * .16)) * min(1, rust * 2.4)
        colour = mix(nt, colour, mix(nt, "24140c", "6e3a1e", mid.step(.3, .7)), rusty * .9); me = me * (1 - rusty); r = r * (1 - rusty) + rusty * .9; height = height + rusty * fine * .5
    grime = ((1 - near) * 1.5 + (streaks * .6 + mid * .4).step(.50, .72) * .5 + big.step(.5, .7) * .2) * dirt
    grime = grime.min(.92)
    colour = mix(nt, colour, "0f0f0e", grime * .8); r = r + grime * (.85 - r) * .7
    bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = bumps; bump.inputs["Distance"].default_value = .012
    nt.links.new(height.s, bump.inputs["Height"]); nt.links.new(bev.outputs[0], bump.inputs["Normal"])
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); nt.links.new(bump.outputs[0], b.inputs["Normal"])
    pack = nt.nodes.new("ShaderNodeCombineColor")
    for i, v in enumerate(((far * .75 + near * .25) * 1.02, r, me)): nt.links.new(v.s, pack.inputs[i])
    if glow is None: g = mix(nt, "000000", "000000", 0.)
    elif callable(glow): g = glow(dict(nt=nt, x=x, y=y, z=z, mid=mid, fine=fine))
    else:
        g = mix(nt, "000000", glow[0], glow[1])
    e = nt.nodes.new("ShaderNodeEmission")
    SURFACES[name] = dict(nt=nt, emit=e, bsdf=b, a=colour.s, orm=pack.outputs[0], e=g.s, glows=glow is not None)
    return m


# patterns: each takes the coordinates and the plain paint, and returns it changed
def stripes(a, b, width=.12):
    def f(c, colour, h, r, m):
        t = (((c["x"] + c["y"] + c["z"]) / (width * 2)).fract() - .5).abs().step(.235, .265)
        return mix(c["nt"], a, b, t), h, r, m
    return f


def ribs(size=.06, axis="z", depth=1.6):
    def f(c, colour, h, r, m):
        t = ((c[axis] / size).fract() - .5).abs().step(.22, .34)
        return mix(c["nt"], "08090a", colour, t), h + t * depth, r, m
    return f


def common():
    """Surfaces every set can use."""
    surface("steel", "3a3d3e", "6f7270", .75, .42, wear=.7, rust=.2)
    surface("dark", "1b1d1f", "3a3d3f", .5, .5, bare=("55585a", .9, .4), wear=.7, rust=.12)
    surface("rubber", "101112", "222425", 0, .8, wear=0, rust=0, bumps=.25)
    surface("hazard", "5c4a20", "8a6a2a", 0, .6, wear=1, rust=.2, pattern=stripes("7d5c20", "17171a"))
    surface("grille", "2a2c2d", "4a4d4e", .6, .5, wear=.4, rust=.2, pattern=ribs())


# ------------------------------------------------------------------ baking and saving
def meshes(roots, clear=False):
    """The solid meshes, or with clear=True the see-through ones, which are not baked."""
    return [o for r in roots for o in (r, *r.children_recursive) if o.type == "MESH" and bool(o.get("clear")) == clear]


def trim(roots, below=.02):
    """Drops faces that rest on the floor and can never be seen."""
    for o in meshes(roots):
        bm = bmesh.new(); bm.from_mesh(o.data); m = o.matrix_world
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -.9 and (m @ f.calc_center_median()).z < below], context="FACES")
        bm.to_mesh(o.data); bm.free()


def drop_hidden(roots, ground=True):
    """Removes faces buried inside other parts, so no triangles or picture space go to waste."""
    import random
    from mathutils.bvhtree import BVHTree
    rnd = random.Random(1); rays = []
    while len(rays) < 40:
        v = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized(); rays.append(v)
    before = after = 0
    for r in roots:
        obs = meshes([r]); verts, faces = [], []
        for o in obs:
            n = len(verts); verts += [o.matrix_world @ v.co for v in o.data.vertices]; faces += [[n + i for i in p.vertices] for p in o.data.polygons]
        if ground:
            n = len(verts); verts += [Vector((x, y, -.45)) for x, y in ((-9, -9), (9, -9), (9, 9), (-9, 9))]; faces.append([n, n + 1, n + 2, n + 3])
        tree = BVHTree.FromPolygons(verts, faces)
        for o in obs:
            m = o.matrix_world; bm = bmesh.new(); bm.from_mesh(o.data); bm.normal_update(); gone = []
            for f in bm.faces:
                nor = (m.to_3x3() @ f.normal).normalized(); c = f.calc_center_median(); seen = False
                spots = [c] + [c.lerp(v.co, .93) for v in f.verts]
                for _ in range(min(80, int(f.calc_area() * 300))):  # big faces may show only in part
                    a, b = sorted((rnd.random(), rnd.random())); q = rnd.randrange(len(f.verts)); spots.append(c * a + f.verts[q].co * (b - a) + f.verts[q - 1].co * (1 - b))
                for p in spots:
                    p = m @ p + nor * .002
                    if any(tree.ray_cast(p, d if d.dot(nor) > 0 else -d)[0] is None for d in rays): seen = True; break
                if not seen: gone.append(f)
            before += len(bm.faces); after += len(bm.faces) - len(gone)
            bmesh.ops.delete(bm, geom=gone, context="FACES"); bm.to_mesh(o.data); bm.free()
    print("HIDDEN faces dropped: %d of %d" % (before - after, before))


def shrink(obs, sizes):
    """Gives surfaces nobody looks at closely a smaller share of the picture. sizes: material -> scale."""
    for o in obs:
        small = {i: sizes[m.name] for i, m in enumerate(o.data.materials) if m.name in sizes}; uv = o.data.uv_layers.active.data
        for f in o.data.polygons:
            if f.material_index in small:
                for i in f.loop_indices: uv[i].uv *= small[f.material_index]


def unwrap(obs, size, sizes):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(58), island_margin=0, area_weight=0)
    bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT"); shrink(obs, sizes); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=8 / size, shape_method="CONCAVE" if not QUICK else "AABB")
    bpy.ops.object.mode_set(mode="OBJECT")


def bake(sheet, roots, size=1024, ground=(), sizes={}):
    """roots: the finished models. ground: those that stand on a floor and should be shaded by it."""
    obs = meshes(roots); unwrap(obs, size, sizes)
    # a joined copy with the models set apart, so they don't shade one another
    side = math.ceil(len(roots) ** .5); copies, spare = [], []
    bpy.context.view_layer.update()
    for i, r in enumerate(roots):
        shift = Matrix.Translation(((i % side) * 12, (i // side) * 12, 0))
        for o in meshes([r]):
            c = o.copy(); c.data = o.data.copy(); c.parent = None; c.matrix_world = shift @ o.matrix_world; bpy.context.scene.collection.objects.link(c); copies.append(c)
        if r in ground:
            bpy.ops.mesh.primitive_plane_add(size=11, location=((i % side) * 12, (i // side) * 12, -.004)); spare.append(bpy.context.object)
    for o in obs: o.hide_render = True
    bpy.ops.object.select_all(action="DESELECT")
    for c in copies: c.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]; bpy.ops.object.join(); one = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = 16 if QUICK else 96; s.cycles.use_denoising = False
    p = bpy.context.preferences.addons["cycles"].preferences; p.compute_device_type = "OPTIX"; p.get_devices()
    for d in p.devices: d.use = d.type != "CPU"
    s.cycles.device = "GPU"; s.render.bake.margin = 4; s.render.bake.margin_type = "EXTEND"
    used = {m.name for m in one.data.materials}
    def run(kind, socket=None):
        img = bpy.data.images.new("bake", size, size, float_buffer=True); img.colorspace_settings.name = "Non-Color"
        for n in used:
            q = SURFACES[n]; nt = q["nt"]; out = next(k for k in nt.nodes if k.type == "OUTPUT_MATERIAL")
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = img; nt.nodes.active = t
            if socket: nt.links.new(q[socket], q["emit"].inputs[0]); nt.links.new(q["emit"].outputs[0], out.inputs[0])
            else: nt.links.new(q["bsdf"].outputs[0], out.inputs[0])
        bpy.ops.object.select_all(action="DESELECT"); one.select_set(True); bpy.context.view_layer.objects.active = one
        bpy.ops.object.bake(type=kind, use_clear=True, **({"normal_space": "TANGENT"} if kind == "NORMAL" else {}))
        px = np.empty(size * size * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(size, size, 4)[::-1, :, :3]
        return px.reshape(size // 2, 2, size // 2, 2, 3).mean((1, 3))  # baked at twice the size it is saved at, for clean edges
    srgb = lambda v: np.where(v <= .0031308, v * 12.92, 1.055 * np.clip(v, 1e-6, None) ** (1 / 2.4) - .055)
    paint.OUT = SHARED
    paint.write(sheet + "_colour", srgb(np.clip(run("EMIT", "a"), 0, 1)))
    paint.write(sheet + "_surface", run("EMIT", "orm"))
    n = run("NORMAL"); n[(n ** 2).sum(-1) < .01] = (.5, .5, 1); paint.write(sheet + "_normal", n)
    glows = any(SURFACES[n]["glows"] for n in used)
    if glows: paint.write(sheet + "_glow", srgb(np.clip(run("EMIT", "e"), 0, 1)))
    for o in (one, *spare): bpy.data.objects.remove(o)
    area = sum(p.area for o in obs for p in o.data.polygons); uv = 0
    for o in obs:
        o.hide_render = False; d = o.data.uv_layers.active.data
        for p in o.data.polygons:
            q = [d[i].uv for i in p.loop_indices]; uv += abs(sum(a.x * b.y - b.x * a.y for a, b in zip(q, q[1:] + q[:1]))) / 2
    print("SHEET", sheet, "%d pixels per metre, %.0f%% used" % ((uv / area) ** .5 * size / 2, uv * 100))
    write_material(sheet, glows)


def write_material(sheet, glows):
    T = RES + "materials/" + sheet
    maps = [("colour", "albedo_texture"), ("surface", "orm_texture"), ("normal", "normal_texture")] + ([("glow", "emission_texture")] if glows else [])
    out = ['[gd_resource type="ORMMaterial3D" format=3]\n']
    out += ['[ext_resource type="Texture2D" path="%s_%s.png" id="%s"]' % (T, a, a) for a, _ in maps]
    out += ['\n[resource]', 'resource_name = "%s"' % sheet, 'texture_filter = 5', 'normal_enabled = true', 'normal_scale = 1.0', 'ao_light_affect = 0.45'] + ['%s = ExtResource("%s")' % (b, a) for a, b in maps]
    if glows: out += ['emission_enabled = true', 'emission_energy_multiplier = 1.0']
    path = os.path.join(SHARED, sheet + ".tres")
    if not os.path.exists(path):  # edited by hand in Godot after the first run
        open(path, "w").write("\n".join(out) + "\n")
    for a, _ in maps:  # compressed on the graphics card, with smaller copies for distance
        settings(os.path.join(SHARED, "%s_%s.png" % (sheet, a)), "texture", {"compress/mode": 2, "compress/normal_map": 1 if a == "normal" else 0, "mipmaps/generate": True, "process/size_limit": {"glow": 512, "surface": 1024}.get(a, 0), "detect_3d/compress_to": 0})


def settings(path, importer, params):
    """Godot import settings, written once. Godot fills in the rest."""
    path += ".import"
    if os.path.exists(path):
        return
    value = lambda v: json.dumps(v)
    open(path, "w").write('[remap]\n\nimporter="%s"\n\n[params]\n\n' % importer + "\n".join("%s=%s" % (k, value(v)) for k, v in params.items()) + "\n")


def save(root, name, sheet, title, kind, notes="", solid=None):
    """Writes <name>/<name>.glb and its asset.json. All its surfaces use the sheet's one material."""
    m = bpy.data.materials.get("SHEET_" + sheet) or bpy.data.materials.new("SHEET_" + sheet); tris = 0
    for o in meshes([root]):
        o.data.materials.clear(); o.data.materials.append(m)
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
        for p in o.data.polygons: p.material_index = 0
        o.data.calc_loop_triangles(); tris += len(o.data.loop_triangles)
    for o in meshes([root], True):
        o.data.materials.clear(); o.data.materials.append(bpy.data.materials.get("ship_glass") or bpy.data.materials.new("ship_glass"))
    folder = os.path.join(FACTION, name); os.makedirs(folder, exist_ok=True)
    m.name = sheet; kit.MODELS = folder; kit.export([root, *root.children_recursive], name); m.name = "SHEET_" + sheet
    settings(os.path.join(folder, name + ".glb"), "scene", {"meshes/generate_lods": True, "animation/import": False,
             "_subresources": {"materials": {n: {"use_external/enabled": True, "use_external/path": RES + "materials/%s.tres" % n} for n in [sheet] + ["ship_glass"] * bool(meshes([root], True))}}})
    write_scene(folder, name, solid)
    path = os.path.join(folder, "asset.json"); old = json.load(open(path)) if os.path.exists(path) else {}
    data = dict(name=title, faction="ship", type=kind, source="source/" + os.path.basename(sys.argv[sys.argv.index("-P") + 1]), made_by="Claude, Blender script",
                licence="original, made for this project", status=old.get("status", "draft"), notes=notes)
    open(path, "w").write(json.dumps(data, indent=2) + "\n")
    print("MODEL", name, tris, "triangles")


def write_scene(folder, name, solid):
    """The scene the game loads. solid: (wide, deep) of the box that stops people and bounces bullets, or a list of
    (x, y, wide, deep). Every box is 2 m tall, so a bullet at 1.2 m always bounces off it."""
    title = "".join(w.capitalize() for w in name.split("_")); path = os.path.join(folder, name + ".tscn")
    out = ['[gd_scene format=3]\n', '[ext_resource type="PackedScene" path="%s%s/%s.glb" id="model"]\n' % (RES, name, name)]
    if solid == "diagonal":
        out += ['[sub_resource type="BoxShape3D" id="box"]\nsize = Vector3(2.83, 2, 0.8)\n', '[node name="%s" type="StaticBody3D"]\ncollision_mask = 0\n' % title, '[node name="Model" parent="." instance=ExtResource("model")]\n',
                '[node name="Shape" type="CollisionShape3D" parent="."]\nposition = Vector3(-0.283, 1, 0.283)\nrotation = Vector3(0, -0.7853982, 0)\nshape = SubResource("box")\n']
    elif not solid:
        out += ['[node name="%s" instance=ExtResource("model")]' % title]
    else:
        boxes = solid if isinstance(solid, list) else [(0, 0, *solid)]
        for i, b in enumerate(boxes): out += ['[sub_resource type="BoxShape3D" id="box%d"]\nsize = Vector3(%g, 2, %g)\n' % (i, b[2], b[3])]
        out += ['[node name="%s" type="StaticBody3D"]\ncollision_mask = 0\n' % title, '[node name="Model" parent="." instance=ExtResource("model")]\n']
        for i, b in enumerate(boxes): out += ['[node name="Shape%d" type="CollisionShape3D" parent="."]\nposition = Vector3(%g, 1, %g)\nshape = SubResource("box%d")\n' % (i, b[0], -b[1], i)]
    open(path, "w").write("\n".join(out).rstrip() + "\n")


def empty(name, parent=None, loc=(0, 0, 0)):
    o = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(o); o.parent, o.location = parent, loc
    return o


def clear(k, name, parent):
    """A see-through part, made with its own Kit."""
    o = k.object(name, parent); o["clear"] = True; return o


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True); SURFACES.clear(); common()
