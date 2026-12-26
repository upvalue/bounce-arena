"""Builds the station-room concept scene and its short animation, saved as room.blend.

  Blender -b --factory-startup -P build_room.py                    build only
  Blender -b --factory-startup -P build_room.py -- still DIR 60 150   also render test frames into DIR
  Blender -b --factory-startup -P build_room.py -- video           also render room.mp4
"""
import math, os, random, sys
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
FPS, SECONDS = 30, 10
FRAMES = FPS * SECONDS
rng = random.Random(7)
nrng = np.random.default_rng(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ---------------------------------------------------------------- textures
# Small hand-coded images shown with hard pixels, in the spirit of 1996.
N = 96  # pixels per 2 metres


def noise(cells, n=N):
    g = nrng.random((cells, cells))
    x = np.arange(n) * cells / n
    i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
    a, b = g[i % cells], g[(i + 1) % cells]
    row = a * (1 - f[:, None]) + b * f[:, None]
    return row[:, i % cells] * (1 - f) + row[:, (i + 1) % cells] * f


def grime(n=N):
    return .45 * noise(4, n) + .3 * noise(12, n) + .15 * noise(32, n) + .1 * nrng.random((n, n))


def base(rgb, amount=.5, n=N):
    return np.array(rgb)[None, None] * (1 - amount / 2 + amount * (grime(n) - .5) * 2)[..., None]


def bevel(im, x0, y0, x1, y1, k=.3):
    """Raised plate: light on the top and left edges, dark on the others."""
    im[y0:y1, x0] *= 1 + k; im[y1 - 1, x0:x1] *= 1 + k
    im[y0:y1, x1 - 1] *= 1 - k; im[y0, x0:x1] *= 1 - k


def rivets(im, pts):
    for x, y in pts:
        im[y:y + 2, x:x + 2] *= 1.5; im[y - 1, x:x + 2] *= .5


def rust(im, amount=.5):
    m = np.clip((noise(6) * .6 + noise(24) * .4 - (1 - amount)) * 5, 0, 1)[..., None]
    return im * (1 - m) + base((.30, .15, .07), .8) * m


def to_image(name, im):
    im = np.round(np.clip(im, 0, 1) * 23) / 23  # few colour steps, like an old palette
    h, w = im.shape[:2]
    px = np.ones((h, w, 4), np.float32); px[..., :3] = im
    img = bpy.data.images.new(name, w, h)
    img.pixels.foreach_set(px.ravel()); img.pack()
    return img


T = {}
im = rust(base((.33, .35, .34)), .42)
for x0, y0, x1, y1 in ((0, 0, 48, 60), (48, 0, 96, 60), (0, 60, 96, 96)):
    bevel(im, x0, y0, x1, y1, .4); bevel(im, x0 + 1, y0 + 1, x1 - 1, y1 - 1, .2)
    rivets(im, [(x0 + 5, y0 + 5), (x1 - 7, y0 + 5), (x0 + 5, y1 - 7), (x1 - 7, y1 - 7)])
im[:12] *= np.linspace(.5, 1, 12)[:, None, None]
T["wall"] = im
im = rust(base((.24, .27, .30)), .35)
bevel(im, 0, 0, 96, 96, .4)
im[14:50, 10:86] *= .45
for y in range(16, 50, 6):
    im[y:y + 3, 12:84] *= 2.3
bevel(im, 10, 60, 40, 86); bevel(im, 44, 60, 86, 86)
im[64:82, 48:82] *= .5
rivets(im, [(4, 4), (90, 4), (4, 90), (90, 90)])
T["wall_vent"] = im
im = rust(base((.31, .32, .33), .45), .30)
for x in (0, 48):
    for y in (0, 48):
        bevel(im, x, y, x + 48, y + 48, .35)
        rivets(im, [(x + 4, y + 4), (x + 42, y + 4), (x + 4, y + 42), (x + 42, y + 42)])
for x in range(4, 44, 6):  # tread marks on two of the four plates
    for y in range(6, 42, 6):
        im[y:y + 1, x:x + 3] *= 1.35; im[y + 48 + 1:y + 48 + 3, x + 48:x + 49] *= 1.35
T["floor"] = im
im = base((.30, .29, .26), .5)
for a in range(0, 96, 8):
    im[a + 2:a + 7, :] *= .25
for a in range(0, 96, 24):
    im[:, a:a + 3] = base((.36, .33, .28), .5)[:, a:a + 3]
T["grate"] = im
yy, xx = np.mgrid[0:N, 0:N]
im = np.where((((xx + yy) // 12) % 2 == 0)[..., None], base((.72, .50, .08), .6), base((.09, .08, .07), .5))
T["hazard"] = rust(im, .38)
im = base((.33, .36, .22), .6)
d = np.minimum(abs(xx - yy), abs(xx + yy - N))
im[d < 6] *= 1.3; im[(d >= 6) & (d < 8)] *= .4
e = np.minimum.reduce([xx, yy, N - 1 - xx, N - 1 - yy])
im[e < 11] = base((.40, .36, .24), .5)[e < 11]; im[(e >= 11) & (e < 13)] *= .4; im[e < 1] *= .5
rivets(im, [(4, 4), (90, 4), (4, 90), (90, 90)])
T["crate"] = rust(im, .3)
T["steel"] = rust(base((.40, .41, .42), .5), .28)
T["dark"] = base((.13, .13, .14), .7)
T["rusty"] = base((.36, .19, .10), .8)
im = base((.55, .13, .07), .6)
im[30:42] = base((.75, .62, .30), .5)[30:42]; im[::24] *= .5
T["barrel"] = rust(im, .3)
im = base((.66, .76, .82), .35)
im[::32] *= .55; im[:, ::32] *= .6; im[nrng.random((N, N)) > .975] *= 1.35
T["armour"] = im
T["armour_blue"] = base((.16, .42, .62), .5)
T["cloth"] = base((.26, .28, .33), .6)
im = base((.74, .42, .30), .7)
v = abs(noise(8) - .5) < .035
im[v] *= .55
T["flesh"] = im
T["flesh_dark"] = base((.52, .22, .17), .7)
T["enemy_armour"] = rust(base((.78, .24, .10), .6), .25)
T["bone"] = base((.86, .78, .60), .4)
im = np.zeros((48, 48, 3)) + (.01, .05, .06)
for y in range(4, 44, 4):
    w = nrng.integers(8, 38); im[y:y + 2, 4:4 + w] = (.2, .85, 1)
im[6:20, 30:44] = (.05, .3, .4); im[12, 30:44] = (1, .6, .2)
T["screen"] = im

MATS = {}


def material(name, image=None, rough=.7, metal=0.0, glow=None, strength=1.0, glow_image=False):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = rough, metal
    if image is not None:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image, t.interpolation = to_image(name, image), "Closest"
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
        if glow_image:
            nt.links.new(t.outputs["Color"], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = strength
    if glow:
        b.inputs["Base Color"].default_value = (0, 0, 0, 1)
        b.inputs["Emission Color"].default_value = (*glow, 1)
        b.inputs["Emission Strength"].default_value = strength
    MATS[name] = m


for k in T:
    if k != "screen":
        material(k, T[k], .5 if k in ("steel", "armour", "armour_blue") else .75,
                 .35 if k in ("steel", "wall", "floor", "wall_vent", "grate") else 0)
material("screen", T["screen"], glow_image=True, strength=3)
material("g_cyan", glow=(.05, .75, 1), strength=6)
material("g_shot", glow=(.35, .9, 1), strength=14)
material("g_orange", glow=(1, .24, .02), strength=1.5)
material("g_lid", glow=(1, .22, .02), strength=1.1)
material("g_ember", glow=(1, .42, .08), strength=16)
material("g_red", glow=(1, .05, .02), strength=6)
material("g_white", glow=(1, .85, .6), strength=6)
material("g_slime", glow=(.16, .8, .10), strength=.75)
material("g_core", glow=(.25, 1, .35), strength=5)
material("g_fire", glow=(1, .50, .10), strength=2.0)
material("smoke", glow=(.02, .018, .016), strength=1)
material("scorch", glow=(.004, .003, .003), strength=1)
# Slime gets slow moving blotches.
nt = MATS["g_slime"].node_tree
b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
co, mp, nz, rp = (nt.nodes.new("ShaderNode" + x) for x in ("TexCoord", "Mapping", "TexNoise", "ValToRGB"))
nz.inputs["Scale"].default_value = 2.2
rp.color_ramp.interpolation = "CONSTANT"
rp.color_ramp.elements[0].color = (.02, .16, .02, 1)
rp.color_ramp.elements[1].position, rp.color_ramp.elements[1].color = .58, (.45, 1, .15, 1)
for p, c in ((.42, (.05, .34, .04, 1)), (.5, (.14, .65, .07, 1))):
    rp.color_ramp.elements.new(p).color = c
nt.links.new(co.outputs["Object"], mp.inputs["Vector"]); nt.links.new(mp.outputs[0], nz.inputs["Vector"])
nt.links.new(nz.outputs[0], rp.inputs[0]); nt.links.new(rp.outputs[0], b.inputs["Emission Color"])
for f, x in ((0, 0), (FRAMES, 1.6)):
    mp.inputs["Location"].default_value = (x, x * .3, x * .5)
    mp.inputs["Location"].keyframe_insert("default_value", frame=f)


# ---------------------------------------------------------------- modelling helpers
class Mesh:
    def __init__(self):
        self.bm = bmesh.new(); self.uv = self.bm.loops.layers.uv.new("UVMap"); self.mats = []

    def _face(self, vs, mat, density=.5, fit=False):
        if mat not in self.mats:
            self.mats.append(mat)
        f = self.bm.faces.new(vs); f.material_index = self.mats.index(mat)
        f.normal_update(); n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        u, v = ((1, 2), (0, 2), (0, 1))[ax]
        cs = [l.vert.co for l in f.loops]
        lo = (min(c[u] for c in cs), min(c[v] for c in cs))
        sz = (max(c[u] for c in cs) - lo[0] or 1, max(c[v] for c in cs) - lo[1] or 1)
        for l, c in zip(f.loops, cs):
            l[self.uv].uv = (((c[u] - lo[0]) / sz[0], (c[v] - lo[1]) / sz[1]) if fit
                             else (c[u] * density, c[v] * density))

    def box(self, c, s, mat, taper=(1, 1), rot=None, fit=False, density=.5, bev=0.0):
        """Box by centre and size; taper shrinks the top."""
        R = Matrix.Rotation(rot[1], 3, rot[0]) if rot else Matrix.Identity(3)
        hx, hy, hz = (k / 2 for k in s)
        rings = [(1, 1, -hz), (taper[0], taper[1], hz)]
        if bev:
            rings = [(1, 1, -hz), (taper[0], taper[1], hz - bev),
                     (taper[0] - bev / hx, taper[1] - bev / hy, hz)]
        vs = [[self.bm.verts.new(Vector(c) + R @ Vector((x * hx * a, y * hy * b2, z)))
               for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for a, b2, z in rings]
        self._skin(vs, mat, density, fit)

    def tube(self, p0, p1, prof, mat, n=8, sq=1.0, density=.5):
        """Shape along a line. prof: (position 0-1, radius across, radius deep)."""
        p0, p1 = Vector(p0), Vector(p1)
        d = (p1 - p0).normalized()
        ref = Vector((0, 1, 0)) if abs(d.y) < .8 else Vector((0, 0, 1))
        u = d.cross(ref).normalized(); w = u.cross(d)
        pw = lambda q: math.copysign(abs(q) ** sq, q)
        vs = []
        for t, ru, rw in prof:
            a0 = math.pi / n
            vs.append([self.bm.verts.new(p0.lerp(p1, t) + u * ru * pw(math.cos(a0 + math.tau * i / n))
                                         + w * rw * pw(math.sin(a0 + math.tau * i / n))) for i in range(n)])
        self._skin(vs, mat, density, False)

    def _skin(self, vs, mat, density, fit):
        n = len(vs[0])
        for a, b2 in zip(vs, vs[1:]):
            for i in range(n):
                j = (i + 1) % n
                self._face((a[i], a[j], b2[j], b2[i]), mat, density, fit)
        self._face(vs[0][::-1], mat, density, fit); self._face(vs[-1], mat, density, fit)

    def ball(self, c, r, mat, n=8, density=.5):
        r = r if hasattr(r, "__len__") else (r, r, r)
        self.tube((c[0], c[1], c[2] - r[2]), (c[0], c[1], c[2] + r[2]),
                  [(.02, r[0] * .3, r[1] * .3), (.2, r[0] * .8, r[1] * .8), (.5, *r[:2]),
                   (.8, r[0] * .8, r[1] * .8), (.98, r[0] * .3, r[1] * .3)], mat, n, 1, density)

    def done(self, name, parent=None, loc=(0, 0, 0)):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        for f in self.bm.faces:
            f.smooth = True
        for ed in self.bm.edges:
            ed.smooth = len(ed.link_faces) == 2 and ed.calc_face_angle(3.2) < math.radians(50)
        me = bpy.data.meshes.new(name); self.bm.to_mesh(me); self.bm.free()
        for m in self.mats:
            me.materials.append(MATS[m])
        ob = bpy.data.objects.new(name, me); scene.collection.objects.link(ob)
        ob.parent, ob.location = parent, loc
        return ob


def empty(name, parent=None, loc=(0, 0, 0)):
    ob = bpy.data.objects.new(name, None); scene.collection.objects.link(ob)
    ob.parent, ob.location = parent, loc
    return ob


def light(name, loc, colour, power, radius=.25, parent=None, kind="POINT", **kw):
    d = bpy.data.lights.new(name, kind); d.color, d.energy = colour, power
    if kind != "SUN":
        d.shadow_soft_size = radius
    for k, v in kw.items():
        setattr(d, k, v)
    ob = bpy.data.objects.new(name, d); scene.collection.objects.link(ob)
    ob.location, ob.parent = loc, parent
    return ob


# ---------------------------------------------------------------- the room
# x -7..7, y -6..6. The camera sits to the south-west, so those walls are cut low.
W, D, H = 7, 6, 3.0
m = Mesh()
m.box((0, -2.5, -.2), (14, 7, .4), "floor")
m.box((0, 4, -.2), (14, 4, .4), "floor")
m.box((0, 1.5, -.9), (14, 1, .2), "dark")
for y in (1.0, 2.0):  # edges of the slime channel
    m.box((0, y, -.45), (14, .06, .8), "rusty")
    m.box((0, y + (-.12 if y < 1.5 else .12), .015), (14, .22, .05), "hazard")
for x, w in ((-1, 3), (5, 2)):  # bridges
    m.box((x, 1.5, .01), (w, 1.3, .06), "grate")
    for s in (-1, 1):
        m.box((x + s * w / 2, 1.5, .05), (.1, 1.4, .14), "steel")
m.box((-1, 7.6, -.2), (2.6, 3.2, .4), "grate")  # corridor behind the north door
m.done("Floor")
m = Mesh(); m.box((0, 1.5, -.5), (14, 1, .3), "g_slime"); m.done("Slime")

m = Mesh()
def wall_run(axis, fixed, a, b, out):
    """Far wall in 2 m pieces with a skirting, ribs and a top beam."""
    n = max(1, round((b - a) / 2)); w = (b - a) / n
    P = (lambda along, depth, z: (along, fixed + out * depth, z)) if axis == "x" else \
        (lambda along, depth, z: (fixed + out * depth, along, z))
    S = (lambda along, depth, z: (along, depth, z)) if axis == "x" else (lambda along, depth, z: (depth, along, z))
    for i in range(n):
        c = a + w * (i + .5)
        m.box(P(c, .2, H / 2), S(w, .4, H), "wall_vent" if i % 3 == 1 else "wall")
        m.box(P(c - w / 2, -.02, H / 2), S(.28, .4, H), "steel", )
        m.box(P(c - w / 2, -.23, .5), S(.36, .1, 1.0), "rusty")
    m.box(P((a + b) / 2, -.06, .14), S(b - a, .16, .28), "dark")
    m.box(P((a + b) / 2, .1, H + .12), S(b - a, .7, .26), "steel", bev=.05)
wall_run("x", D, -W, -2.2, 1); wall_run("x", D, .2, W, 1)
m.box((-1, D + .2, 2.78), (2.4, .4, .96), "wall")
m.box((-1, D + .1, H + .12), (2.4, .7, .26), "steel")
wall_run("y", W, -D, D, 1)
for s in (-1, 1):  # door frame
    m.box((-1 + s * 1.25, D - .08, 1.2), (.3, .5, 2.4), "hazard")
    m.box((-1 + s * 1.6, 7.6, 1.2), (.3, 3.0, 2.4), "dark")
m.box((-1, D - .08, 2.42), (2.8, .5, .28), "hazard")
# Low near walls, with a gap in the west one where the player comes in.
for y0, y1 in ((-D, -4.6), (-2.6, D)):
    m.box((-W - .2, (y0 + y1) / 2, .2), (.4, y1 - y0, .5), "wall", bev=.05)
    m.box((-W - .2, (y0 + y1) / 2, .47), (.2, y1 - y0, .06), "hazard")
m.box((0, -D - .2, .2), (14.8, .4, .5), "wall", bev=.05)
m.box((-W - 1, -3.6, -.2), (2.2, 2, .4), "grate")
m.box((0, 0, -1.3), (14.8, 12.8, .8), "dark")
# Pipes along the far walls
for z, r, mt in ((2.55, .10, "rusty"), (2.28, .07, "steel")):
    m.tube((.4, D - .22, z), (W - .3, D - .22, z), [(0, r, r), (1, r, r)], mt)
    m.tube((W - .22, -D + .2, z), (W - .22, D - .3, z), [(0, r, r), (1, r, r)], mt)
    m.tube((-W + .2, D - .22, z), (-2.6, D - .22, z), [(0, r, r), (1, r, r)], mt)
m.tube((-5, D - .25, 0), (-5, D - .25, 2.5), [(0, .13, .13), (1, .13, .13)], "rusty")
m.tube((-5.4, D - .25, 0), (-5.4, D - .25, 2.5), [(0, .09, .09), (1, .09, .09)], "steel")
m.done("Walls")

m = Mesh()  # strip lamps
for x in (-3.6, 2.2):
    m.box((x, D - .12, 1.95), (1.0, .1, .14), "g_white")
for y in (-4.4, 3.8):
    m.box((W - .12, y, 1.95), (.1, 1.0, .14), "g_white")
m.box((-1, D - .36, 2.42), (.7, .06, .12), "g_red")
for y in (-4.5, -2.7):
    m.box((-W - .2, y, .62), (.3, .12, .25), "g_cyan")
m.done("Lamps")

door = Mesh()
door.box((0, 0, 1.15), (2.2, .16, 2.3), "enemy_armour"); door.box((0, -.1, 1.15), (2.2, .06, .35), "hazard")
door = door.done("Door", loc=(-1, D + .1, 0))

m = Mesh()  # reactor, north-east corner
R = (3.9, 4.0)
m.tube((*R, 0), (*R, .5), [(0, 1.15, 1.15), (.7, 1.1, 1.1), (1, .9, .9)], "steel", 12)
m.tube((*R, .5), (*R, 2.3), [(0, .5, .5), (1, .5, .5)], "g_core", 12)
m.tube((*R, 2.2), (*R, 2.9), [(0, .85, .85), (.5, .95, .95), (1, .6, .6)], "steel", 12)
for i in range(4):
    a = math.pi / 4 + i * math.pi / 2
    x, y = R[0] + .74 * math.cos(a), R[1] + .74 * math.sin(a)
    m.box((x, y, 1.35), (.16, .16, 1.8), "rusty")
for z in (.95, 1.4, 1.85):
    m.tube((*R, z), (*R, z + .09), [(0, .58, .58), (1, .58, .58)], "dark", 12)
m.tube((R[0], R[1], 2.6), (R[0], D, 2.6), [(0, .2, .2), (1, .2, .2)], "rusty")
m.tube((R[0], R[1], .3), (R[0], 2.0, -.2), [(0, .22, .22), (1, .22, .22)], "rusty")
# Consoles on the east wall
for y in (-2.4, -1.0):
    m.box((6.35, y, .45), (.8, 1.3, .9), "steel", bev=.06)
    m.box((6.2, y, .98), (.6, 1.15, .06), "dark", rot=("Y", -.35))
    m.box((6.17, y, 1.02), (.45, .95, .04), "screen", rot=("Y", -.35), fit=True)
    m.box((6.75, y, 1.6), (.12, 1.1, .7), "dark"); m.box((6.67, y, 1.6), (.04, .98, .58), "screen", fit=True)
# Crates
for x, y, z, s, a in ((5.6, -4.9, .55, 1.1, .1), (4.3, -5.2, .5, 1.0, -.15), (5.4, -4.95, 1.5, .8, .5),
                      (-5.9, 4.6, .55, 1.1, .05), (-5.8, 3.3, .45, .9, .4), (-5.95, 4.5, 1.5, .8, -.3),
                      (1.6, -5.3, .4, .8, .3), (-2.6, -5.3, .4, .8, .12)):
    m.box((x, y, z), (s, s, s), "crate", rot=("Z", a), fit=True)
m.done("Props")


def barrel(loc):
    q = Mesh()
    q.tube((0, 0, 0), (0, 0, .95), [(0, .29, .29), (.03, .32, .32), (.32, .32, .32), (.34, .35, .35), (.38, .32, .32),
                                   (.64, .32, .32), (.66, .35, .35), (.70, .32, .32), (.97, .32, .32), (1, .29, .29)],
           "barrel", 12)
    q.tube((0, 0, .95), (0, 0, .97), [(0, .13, .13), (1, .13, .13)], "g_lid", 10)
    return q.done("Barrel", loc=loc)
BARREL = (.55, 4.4)
barrels = [barrel((*BARREL, 0)), barrel((1.2, 4.75, 0)), barrel((.75, 5.1, 0))]
barrel((-6.3, -1.6, 0)); barrel((-6.2, -.8, 0)); barrel((6.3, .4, 0))


# ---------------------------------------------------------------- characters (all face +Y)
def leg(parent, name, side, hip, up, lo, r, mt, boot, pad):
    q = Mesh(); q.tube((0, 0, .04), (0, 0, -up - .03), [(0, r * .9, r), (.3, r * 1.12, r * 1.2), (1, r * .8, r * .85)], mt, density=1)
    if pad:
        q.box((side * r * .5, r * .75, -up * .45), (r * 1.7, r * .7, up * .6), pad, (.8, .8), density=1)
    th = q.done(name + "Thigh", parent, (side * hip, 0, 0))
    q = Mesh(); q.tube((0, 0, .03), (0, 0, -lo + .06), [(0, r * .8, r * .8), (.3, r * .98, r * 1.05), (1, r * .72, r * .72)], boot, density=1)
    if pad:
        q.box((0, r * .8, 0), (r * 1.5, r * .8, r * 1.7), pad, (.8, .8), density=1)
    q.box((0, r * .7, -lo + .07), (r * 1.7, r * 3.3, .14), boot, (.8, .85), density=1)
    return th, q.done(name + "Shin", th, (0, 0, -up))


def trooper(name, enemy=False):
    """Two-legged gunman: the player's marine, or the enemy version of it."""
    plate, trim, glow = ("enemy_armour", "rusty", "g_orange") if enemy else ("armour", "armour_blue", "g_cyan")
    root = empty(name); hips = empty(name + "Hips", root, (0, 0, .92))
    q = Mesh()
    q.tube((0, 0, -.12), (0, 0, .14), [(0, .15, .13), (.4, .21, .16), (1, .18, .14)], "cloth", sq=.7, density=1)
    q.box((0, 0, .08), (.42, .32, .08), "rusty", density=1)
    for x in (-.2, .2):
        q.box((x, .02, .0), (.1, .2, .16), trim, density=1)
    q.done(name + "Pelvis", hips)
    legs = [leg(hips, name + s, k, .13, .43, .47, .105, "cloth", trim, plate) for s, k in (("L", -1), ("R", 1))]
    torso = empty(name + "Torso", hips, (0, 0, .12))
    q = Mesh()
    q.tube((0, 0, 0), (0, 0, .56), [(0, .17, .13), (.3, .2, .15), (.75, .27, .19), (1, .15, .12)], "cloth", sq=.7, density=1)
    q.box((0, .1, .34), (.46, .22, .32), plate, (.85, .7), density=1, bev=.03)
    q.box((0, .09, .12), (.32, .2, .13), trim, density=1)
    q.box((0, -.23, .33), (.40, .2, .44), trim, (.85, .8), density=1, bev=.03)
    for x in (-.12, .12):
        q.tube((x, -.33, .1), (x, -.33, .56), [(0, .06, .06), (.1, .075, .075), (.9, .075, .075), (1, .05, .05)], "steel", density=1)
    q.box((0, -.3, .57), (.1, .1, .05), glow)
    sh = {-1: Vector((-.32, 0, .45)), 1: Vector((.32, 0, .45))}
    grip = {-1: Vector((.02, .62, .24)), 1: Vector((.15, .28, .20))}
    elbow = {-1: Vector((-.32, .30, .16)), 1: Vector((.40, .02, .13))}
    for s in (-1, 1):
        q.tube(sh[s], elbow[s], [(0, .09, .09), (.5, .1, .1), (1, .075, .075)], "flesh" if enemy else "cloth", density=1)
        q.tube(elbow[s], grip[s], [(0, .08, .08), (.35, .1, .1), (.85, .07, .07), (1, .075, .075)], plate, density=1)
        q.ball(grip[s], .07, "cloth", density=1)
        q.ball(sh[s] + Vector((s * .03, 0, .05)), (.16, .19, .15), plate, density=1)
        q.box(sh[s] + Vector((s * .05, 0, .185)), (.09, .22, .03), glow if not enemy else "bone")
    gx, gz = .13, .27  # the gun
    q.box((gx, .34, gz), (.11, .56, .17), "steel", density=1); q.box((gx, .06, gz - .02), (.08, .22, .13), "dark", density=1)
    q.box((gx, .42, gz + .11), (.06, .3, .05), "dark"); q.box((gx, .40, gz - .15), (.07, .12, .18), "dark")
    q.tube((gx, .6, gz), (gx, 1.0, gz), [(0, .06, .06), (.6, .055, .055), (.62, .075, .075), (1, .075, .075)], "dark")
    q.box((gx, .45, gz + .145), (.035, .2, .02), glow)
    q.done(name + "Chest", torso)
    head = empty(name + "Head", torso, (0, .03, .56)); q = Mesh()
    if enemy:  # bare skull-like head, wired eyes
        q.tube((0, 0, -.04), (0, 0, .30), [(0, .08, .09), (.3, .11, .13), (.65, .14, .16), (.9, .1, .12), (1, .04, .05)], "flesh", density=1.5)
        q.box((0, .09, .03), (.15, .13, .08), "bone", density=1)
        for x in (-.055, .055):
            q.box((x, .145, .15), (.055, .05, .045), "g_ember")
        q.box((0, -.04, .29), (.05, .22, .06), "rusty")
    else:
        q.tube((0, 0, -.05), (0, 0, .34), [(0, .12, .12), (.25, .16, .17), (.6, .175, .19), (.88, .13, .15), (1, .05, .07)], plate, density=1)
        q.box((0, .14, .13), (.25, .12, .11), "g_cyan", (.95, .8))
        q.box((0, -.02, .32), (.07, .32, .07), "armour_blue", density=1)
        q.box((0, .15, .01), (.16, .12, .1), "dark")
        for x in (-.175, .175):
            q.tube((x - .03, 0, .12), (x + .03, 0, .12), [(0, .07, .07), (1, .06, .06)], "armour_blue")
    q.done(name + "Skull", head)
    return dict(root=root, hips=hips, torso=torso, head=head, legs=legs, arms=None, hip_z=.92,
                lean=-.10, stride=4.2, scale=1.0, kind="gun")


def beast(name, big=False):
    """Clawed runner, or with big=True the heavy brute."""
    root = empty(name); k = 1.0
    hipz = .80 if not big else 1.02
    hips = empty(name + "Hips", root, (0, 0, hipz)); q = Mesh()
    r = .10 if not big else .19
    q.tube((0, 0, -.12), (0, 0, .16), [(0, r * 1.2, r * 1.2), (.5, r * 2.1, r * 1.6), (1, r * 1.8, r * 1.5)], "flesh_dark", density=1)
    if big:
        q.box((0, .02, .1), (.9, .66, .14), "rusty", density=1); q.box((0, .33, -.1), (.36, .08, .4), "enemy_armour", (1.1, 1), density=1)
    q.done(name + "Pelvis", hips)
    up, lo = (.38, .42) if not big else (.48, .54)
    legs = [leg(hips, name + s, d, r * 1.35, up, lo, r, "flesh_dark", "flesh" if not big else "rusty",
                "enemy_armour" if big else None) for s, d in (("L", -1), ("R", 1))]
    torso = empty(name + "Torso", hips, (0, 0, .1)); q = Mesh()
    if not big:
        q.tube((0, 0, 0), (0, .04, .56), [(0, .13, .11), (.35, .19, .16), (.75, .28, .21), (1, .15, .13)], "flesh", sq=.85, density=1)
        q.box((-.12, -.12, .43), (.34, .28, .1), "enemy_armour", (.8, .8), rot=("Y", -.35), density=1)
        for i in range(4):
            q.tube((0, -.12 - .02 * i, .14 + i * .13), (0, -.33 - .02 * i, .24 + i * .13), [(0, .05, .05), (1, .008, .008)], "bone", 5)
        for i in range(3):
            q.box((0, .165 + i * .01, .2 + i * .09), (.28 + i * .05, .06, .035), "bone")
        shx, shz, ar, au, al = .31, .44, .075, .36, .36
    else:
        q.tube((0, -.02, 0), (0, .10, .95), [(0, .34, .28), (.3, .42, .36), (.7, .62, .46), (.92, .5, .36), (1, .28, .2)], "flesh", sq=.8, density=1)
        q.box((0, .30, .48), (.74, .34, .42), "enemy_armour", (1.05, .8), density=1, bev=.05)
        for i in range(3):
            q.box((0, .46, .36 + i * .1), (.36, .08, .045), "g_ember")
        q.box((0, -.36, .55), (.66, .28, .55), "rusty", (.8, .7), density=1, bev=.05)
        for x in (-.2, .2):
            q.tube((x, -.42, .75), (x, -.5, 1.12), [(0, .09, .09), (.8, .09, .09), (1, .11, .11)], "steel")
            q.tube((x, -.5, 1.11), (x, -.502, 1.13), [(0, .075, .075), (1, .075, .075)], "g_orange")
        shx, shz, ar, au, al = .70, .74, .17, .50, .55
    q.done(name + "Chest", torso)
    arms = []
    for s in (-1, 1):
        q = Mesh()
        q.tube((0, 0, .04), (0, 0, -au), [(0, ar, ar), (.3, ar * 1.25, ar * 1.25), (1, ar * .8, ar * .8)], "flesh", density=1)
        if big or s > 0:
            q.ball((s * ar * .3, 0, .05), (ar * 1.75, ar * 1.8, ar * 1.35), "enemy_armour", density=1)
            q.tube((s * ar * .9, 0, ar * 1.1), (s * ar * 1.9, 0, ar * 2.9), [(0, ar * .45, ar * .45), (1, .01, .01)], "bone", 6)
        ua = q.done(name + "UpperArm", torso, (s * shx, .05, shz)); q = Mesh()
        q.tube((0, 0, .02), (0, 0, -al), [(0, ar * .85, ar * .85), (.45, ar * 1.2, ar * 1.2), (1, ar * .8, ar * .8)], "flesh_dark", density=1)
        if big:
            q.tube((0, 0, -al * .25), (0, 0, -al * .9), [(0, ar * 1.35, ar * 1.35), (1, ar * 1.3, ar * 1.3)], "steel", density=1)
            q.box((0, .02, -al - .1), (.32, .34, .3), "flesh", (1.05, 1.05), density=1)
        for c in (-1, 0, 1):
            L = .27 if not big else .22
            q.tube((c * ar * .7, .03, -al - (0 if not big else .2)), (c * ar * 1.3, .12, -al - L - (0 if not big else .12)),
                   [(0, ar * .32, ar * .32), (1, .006, .006)], "bone", 5)
        arms.append((ua, q.done(name + "Forearm", ua, (0, 0, -au))))
    head = empty(name + "Head", torso, (0, .14, .56) if not big else (0, .34, .90)); q = Mesh(); z = 1 if not big else 1.35
    q.tube((0, -.03, -.05 * z), (0, .04, .25 * z), [(0, .08 * z, .10 * z), (.35, .12 * z, .15 * z), (.7, .13 * z, .15 * z), (1, .06 * z, .08 * z)], "flesh" if not big else "flesh_dark", density=1.5)
    q.box((0, .14 * z, -.01), (.17 * z, .16 * z, .07 * z), "bone", (.8, .8), density=1)
    for x in (-.06 * z, .06 * z):
        q.box((x, .16 * z, .13 * z), (.06 * z, .05, .045 * z), "g_ember")
        if big:
            s = 1 if x > 0 else -1
            q.tube((s * .13, 0, .22), (s * .36, .04, .34), [(0, .075, .075), (1, .055, .055)], "bone", 6)
            q.tube((s * .36, .04, .34), (s * .44, .22, .52), [(0, .055, .055), (1, .008, .008)], "bone", 6)
    q.done(name + "Skull", head)
    return dict(root=root, hips=hips, torso=torso, head=head, legs=legs, arms=arms, hip_z=hipz,
                lean=-.42 if not big else -.22, stride=4.6 if not big else 2.7, scale=1.08 if not big else 1.12,
                kind="brute" if big else "claw")


# ---------------------------------------------------------------- choreography
def track(points):
    """Smoothed path through (time, x, y) points."""
    def at(t):
        for a, b2 in zip(points, points[1:]):
            if t <= b2[0]:
                k = min(1, max(0, (t - a[0]) / (b2[0] - a[0])))
                return Vector((a[1] + (b2[1] - a[1]) * k, a[2] + (b2[2] - a[2]) * k))
        return Vector(points[-1][1:])
    return lambda t: sum((at(t + d * .05) for d in range(-4, 5)), Vector((0, 0))) / 9


ppos = track([(-.3, -8.6, -3.6), (1.1, -5.0, -3.4), (2.4, -3.0, -2.6), (3.8, -1.2, -3.6), (5.2, -2.0, -3.9),
              (6.6, -3.4, -2.8), (7.6, -3.9, -2.0), (10, -3.9, -2.0)])
FOES = {
    "Claw1": (beast, False, [(.2, -.6, 4.6), (1.0, -.9, 2.2), (2.2, -2.0, -.8)]),
    "Claw2": (beast, False, [(1.2, 5.0, .2), (3.4, .3, -2.4)]),
    "Gun1": (trooper, True, [(0, 1.9, 4.0), (1.8, 1.9, 4.0), (2.6, 1.6, 2.9)]),
    "Gun2": (trooper, True, [(3.2, 5.6, -2.9), (4.5, 3.3, -3.0)]),
    "Claw3": (beast, False, [(3.6, 5.4, 3.0), (4.6, 5.0, 1.2), (6.2, 3.1, -.9)]),
    "Brute": (beast, True, [(5.9, -1, 8.2), (8.3, -.75, 3.9)]),
}
player = trooper("Marine")
foes = {n: dict(rig=f(n, a), pos=track(p), hits=[], dies=None) for n, (f, a, p) in FOES.items()}
SPEED = 24
MUZZLE = (.13, 1.02)
yaw_of = lambda v: math.atan2(-v.x, v.y)
turned = lambda x, y, a: Vector((x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)))
bolts, flashes = [], []  # (t0, t1, from, to, friendly), (t, shooter)

volleys = [("Claw1", (1.45, 1.6, 1.75)), ("Claw2", (2.6, 2.75, 2.9)), ("Gun1", (3.45, 3.6, 3.75)),
           ("Gun2", (4.45, 4.6, 4.75)), ("Claw3", (5.8, 5.95, 6.1)), ("Brute", (6.8, 6.95, 7.1, 7.25, 7.4)), ("BARREL", (7.95,))]


def target(name, t):
    return Vector(BARREL) if name == "BARREL" else foes[name]["pos"](t)


BOOM = None
for name, times in volleys:
    for t in times:
        hit = t
        for _ in range(4):
            aim = target(name, hit); a = yaw_of(aim - ppos(t)); src = ppos(t) + turned(*MUZZLE, a)
            hit = t + (aim - src).length / SPEED
        z = .6 if name == "BARREL" else 1.5 if name == "Brute" else 1.0
        bolts.append((t, hit, (*src, 1.31), (*aim, z), True)); flashes.append((t, "Marine"))
        if name == "BARREL":
            BOOM = hit
        else:
            foes[name]["hits"].append(hit)
for n, f in foes.items():
    f["dies"] = BOOM + .05 if n == "Brute" else f["hits"][-1]
for n, times in (("Gun1", (2.75, 3.0, 3.25)), ("Gun2", (4.2, 4.4))):  # enemy fire, always just wide
    for i, t in enumerate(times):
        p, q = foes[n]["pos"](t), ppos(t)
        a = yaw_of(q - p); src = p + turned(*MUZZLE, a)
        miss = q + turned((-1) ** i * .8, 3.0, a)
        bolts.append((t, t + (miss - src).length / 13, (*src, 1.31), (*miss, .05), False)); flashes.append((t, n))


def aim_at(t):
    """Where the player looks: slides between targets instead of snapping."""
    pts = [(vt[0] - .25, vt[-1] + .05, n) for n, vt in volleys]
    def raw(s):
        for a, b2, n in pts:
            if s <= b2:
                return target(n, min(s, foes[n]["dies"]) if n in foes else s)
        return Vector((-.75, 3.9))
    return sum((raw(t + d * .025) for d in range(-4, 5)), Vector((0, 0))) / 9


ease = lambda k: 1 - (1 - min(1, max(0, k))) ** 3


def key(ob, f, loc=None, rot=None, scale=None):
    if loc is not None:
        ob.location = loc; ob.keyframe_insert("location", frame=f)
    if rot is not None:
        ob.rotation_euler = rot; ob.keyframe_insert("rotation_euler", frame=f)
    if scale is not None:
        ob.scale = scale if hasattr(scale, "__len__") else (scale,) * 3; ob.keyframe_insert("scale", frame=f)


def pose(rig, pos, t, look, state):
    """Sets and keys one character for time t."""
    f = round(t * FPS); dead = state.get("dies"); now = min(t, dead) if dead else t
    p, v = pos(now), (pos(now + .02) - pos(now - .02)) / .04
    sp = v.length if not dead or t < dead else 0
    aim = yaw_of(look - p)
    wrap = lambda a: (a + math.pi) % math.tau - math.pi
    body, back = aim, 1
    if sp > .4:
        body = yaw_of(v)
        if abs(wrap(body - aim)) > 1.75:
            body, back = body + math.pi, -1
    state["body"] = body = state.get("body", body) + wrap(body - state.get("body", body)) * .25
    twist = max(-1.3, min(1.3, wrap(aim - body)))
    if rig["kind"] != "gun":
        twist *= .4
    state["ph"] = ph = state.get("ph", rng.random() * 6) + sp / FPS * rig["stride"] / rig["scale"] * back
    amp = min(1, sp / 2.2)
    fall = ease((t - dead) / .75) if dead and t > dead else 0
    since = min([t - h for h in state.get("hits", []) if h <= t] or [9])
    jolt = math.exp(-since * 9) * (0 if fall else 1)
    bob = abs(math.cos(ph)) * .05 * amp - .03 * amp + math.sin(t * 2.4 + state["ph"]) * .006
    big = rig["kind"] == "brute"
    # Dying: tip backwards from the feet, away from the shooter, and slide a little.
    slide = turned(0, -.7 * fall * (1.6 if not big else 1.1), body)
    lift = math.sin(fall * math.pi) * .18 + fall * (.20 if not big else .42)
    key(rig["root"], f, (p.x + slide.x, p.y + slide.y, lift), (fall * 1.5, 0, body + fall * .35), rig["scale"])
    key(rig["hips"], f, (0, 0, rig["hip_z"] + bob - .05 * (1 - amp) * (0 if fall else 1)))
    key(rig["torso"], f, rot=(rig["lean"] * (1 - fall) * (.6 + .5 * amp) + jolt * (.35 if not big else .1) + (.06 if state.get("kick", 0) else 0),
                              math.sin(ph) * .05 * amp, twist * (1 - fall) + math.sin(ph) * (.10 if rig["arms"] else .03) * amp))
    key(rig["head"], f, rot=(-rig["lean"] * .7 * (1 - fall) + jolt * .4 - fall * .3, 0, fall * .5))
    for i, (th, sn) in enumerate(rig["legs"]):
        s = math.sin(ph + i * math.pi); c = math.cos(ph + i * math.pi)
        stance = (.10, -.16)[i] * (1 - amp)
        key(th, f, rot=((s * .78 * amp + .12 * amp + stance) * (1 - fall) + fall * (.5, .12)[i], (.07, -.07)[i] * (1 + 2.5 * fall), 0))
        key(sn, f, rot=((-max(0, c) * 1.15 * amp - .22 * amp - .08) * (1 - fall) - fall * (.9, .2)[i], 0, 0))
    for i, (ua, fa) in enumerate(rig["arms"] or []):
        s = math.sin(ph + i * math.pi + math.pi); side = (-1, 1)[i]
        reach = .75 if not big else .35
        key(ua, f, rot=((reach + s * .55 * amp + math.sin(t * 2 + i) * .06) * (1 - fall) + fall * .3,
                        side * -(.22 + fall * 1.1), 0))
        key(fa, f, rot=((.75 + s * .25 * amp) * (1 - fall) + fall * .3, 0, 0))


for n, fo in foes.items():
    dark = {}
    for ob in fo["rig"]["root"].children_recursive:
        for i, mt in enumerate(ob.data.materials if ob.type == "MESH" else []):
            if mt.name in ("g_ember", "g_orange"):
                if mt.name not in dark:
                    c = dark[mt.name] = mt.copy()
                    s = next(q for q in c.node_tree.nodes if q.type == "BSDF_PRINCIPLED").inputs["Emission Strength"]
                    d = round(fo["dies"] * FPS); on = s.default_value
                    for f, v in ((0, on), (d, on), (d + 12, .02)):
                        s.default_value = v; s.keyframe_insert("default_value", frame=f)
                ob.data.materials[i] = dark[mt.name]

states = {n: dict(dies=f["dies"], hits=f["hits"]) for n, f in foes.items()}
ps = {}
for f in range(FRAMES + 1):
    t = f / FPS
    ps["kick"] = any(0 <= t - s < .07 for s, w in flashes if w == "Marine")
    pose(player, ppos, t, aim_at(t), ps)
    for n, fo in foes.items():
        pose(fo["rig"], fo["pos"], t, ppos(min(t, fo["dies"])), states[n])

for t, z in ((5.5, 0), (6.1, 2.35), (10, 2.35)):
    key(door, round(t * FPS), (-1, D + .1, z))
    key(door, round(t * FPS), scale=(1, 1, 1 if z == 0 else .25))


# ---------------------------------------------------------------- shots, sparks, explosion
def burst(ob, f0, f1):
    """Object exists only between two frames."""
    for f, s in ((f0 - 1, 0), (f0, 1), (f1, 1), (f1 + 1, 0)):
        key(ob, f, scale=s)


def make(fn, name):
    q = Mesh(); fn(q); return q.done(name)


def bolt_shape(mat):
    return lambda q: q.tube((0, -.38, 0), (0, .38, 0), [(0, .015, .015), (.7, .055, .055), (1, .01, .01)], mat, 6)


chip_mesh = {k: make(lambda q: q.box((0, 0, 0), (.07, .07, .07), k), "Chip_" + k) for k in ("g_ember", "g_shot", "flesh_dark", "rusty")}
for ob in chip_mesh.values():
    ob.hide_render = ob.hide_viewport = True


def chips(p, t, kind, count, speed, life, size=1.0, stay=False):
    for _ in range(count):
        ob = bpy.data.objects.new("Chip", chip_mesh[kind].data); scene.collection.objects.link(ob)
        a, up = rng.random() * math.tau, rng.uniform(.4, 1.1) * speed
        v = Vector((math.cos(a), math.sin(a), 0)) * speed * rng.uniform(.3, 1)
        s0, f0 = size * rng.uniform(.6, 1.5), round(t * FPS)
        n = max(2, round(life * FPS)); key(ob, f0 - 1, scale=0)
        for i in range(0, n + 1, 1 if n < 14 else 2):
            q = i / FPS; z = p[2] + up * q - 4.9 * q * q
            pt = Vector(p) + v * q
            if z < .04:
                z = .04; v = v * .8
            key(ob, f0 + i, (pt.x, pt.y, z), (q * 9, q * 7, q * 5) if z > .04 else None, s0 if stay else s0 * (1 - i / n))


for t0, t1, a, b2, mine in bolts:
    ob = make(bolt_shape("g_shot" if mine else "g_ember"), "Bolt")
    if not mine:
        ob.data.transform(Matrix.Diagonal((1.7, .8, 1.7, 1)))
    f0, f1 = round(t0 * FPS), max(round(t0 * FPS) + 1, round(t1 * FPS))
    d = Vector(b2) - Vector(a)
    rot = (math.asin(d.normalized().z), 0, yaw_of(d.xy))
    burst(ob, f0, f1); key(ob, f0, a, rot); key(ob, f1, b2, rot)
    chips(b2, f1 / FPS, "g_shot" if mine else "g_ember", 7, 3.2, .3)

flash_ob = {}
for t, who in flashes:
    if who not in flash_ob:
        rig = player if who == "Marine" else foes[who]["rig"]
        g = "g_shot" if who == "Marine" else "g_ember"
        def star(q):
            for r in (0, math.pi / 3, 2 * math.pi / 3):
                c, s = math.cos(r), math.sin(r)
                q.tube((-.2 * c, .1, -.2 * s), (.2 * c, .1, .2 * s), [(0, .01, .01), (.5, .07, .07), (1, .01, .01)], g, 4)
            q.tube((0, 0, 0), (0, .5, 0), [(0, .08, .08), (1, .01, .01)], g, 5)
        fl = make(star, who + "Flash"); fl.parent = rig["torso"]; fl.location = (.13, 1.02, .27)
        li = light(who + "FlashLight", (.13, 1.3, .4), (.4, .85, 1) if who == "Marine" else (1, .5, .15), 0, .1, rig["torso"])
        key(fl, 0, scale=0); li.data.keyframe_insert("energy", frame=0)
        flash_ob[who] = (fl, li)
    fl, li = flash_ob[who]; f = round(t * FPS)
    burst(fl, f, f + 1)
    for q, e2 in ((f - 1, 0), (f, 130), (f + 1, 90), (f + 3, 0)):
        li.data.energy = e2; li.data.keyframe_insert("energy", frame=q)

for n, fo in foes.items():
    if n != "Brute":
        p = fo["pos"](fo["dies"]); chips((p.x, p.y, 1.0), fo["dies"], "flesh_dark", 9, 2.8, 1.2, 1.1, stay=True)

bf = round(BOOM * FPS); C = Vector((.8, 4.7, .6))
for ob in barrels:
    key(ob, 0, scale=1); key(ob, bf, scale=1); key(ob, bf + 1, scale=0)
for i in range(34):
    hot = i < 22
    ob = make(lambda q: q.ball((0, 0, 0), 1, "g_fire" if i < 9 else "g_orange" if hot else "smoke", 8), "Blast")
    off = Vector((rng.uniform(-1, 1), rng.uniform(-1, .6), rng.uniform(0, 1.2))) * (1.25 if hot else 1.1)
    st = bf + rng.randint(0, 3) + (0 if hot else 5); life = rng.randint(9, 15) if hot else rng.randint(24, 40)
    top = rng.uniform(.3, .72) if hot else rng.uniform(.35, .65)
    key(ob, st - 1, scale=0)
    for j in range(life + 1):
        k = j / life
        key(ob, st + j, C + off * ease(k * 1.5) + Vector((0, 0, k * (.6 if hot else 2.0))), (k, k * 2, i),
            top * ease(k * 4) * (1 - k ** 2.2))
chips(C, BOOM, "g_ember", 34, 7.5, .9, 1.3); chips(C, BOOM, "rusty", 22, 5.5, 1.5, 2.2, stay=True)
li = light("BlastLight", C + Vector((-.3, -.8, 1.2)), (1, .5, .16), 0, .6)
for q, e2 in ((0, 0), (bf - 1, 0), (bf + 1, 1100), (bf + 6, 700), (bf + 22, 0)):
    li.data.energy = e2; li.data.keyframe_insert("energy", frame=q)
sc = make(lambda q: q.tube((0, 0, .02), (0, 0, .026), [(0, .95, .8), (1, .9, .76)], "scorch", 11), "Scorch")
sc.location = (.8, 4.6, 0); key(sc, bf, scale=0); key(sc, bf + 2, scale=1)

# ---------------------------------------------------------------- lights, camera, output
sun = light("Key", (0, 0, 9), (.78, .86, 1), 3.4, kind="SUN", angle=.06); sun.rotation_euler = (math.radians(32), math.radians(-24), 0)
for x in (-3.6, 2.2):
    light("Lamp", (x, D - .7, 1.9), (1, .72, .42), 95, .2)
for y in (-4.4, 3.8):
    light("Lamp", (W - .7, y, 1.9), (1, .72, .42), 95, .2)
for x in (-5.2, 2.2, 6.4):
    light("SlimeLight", (x, 1.5, .25), (.35, 1, .2), 60, .4)
light("CoreLight", (R[0] - .9, R[1] - 1.2, 1.5), (.35, 1, .4), 90, .4)
light("ConsoleLight", (5.6, -1.7, 1.5), (.2, .8, 1), 60, .3)
light("DoorLight", (-1, D - .8, 2.3), (1, .12, .05), 60, .15)
light("Corridor", (-1, 7.8, 2.0), (1, .2, .08), 110, .2)
light("EntryLight", (-6.6, -3.6, 1.6), (.3, .8, 1), 60, .3)
light("Fill", (-1.5, -2.6, 5.5), (1, .86, .7), 420, 1.2)

w = scene.world = bpy.data.worlds.new("Space"); w.use_nodes = True; nt = w.node_tree
bg = next(n for n in nt.nodes if n.type == "BACKGROUND"); out = next(n for n in nt.nodes if n.type == "OUTPUT_WORLD")
bg.inputs[0].default_value, bg.inputs[1].default_value = (.45, .52, .65, 1), .38
co, vo, rp, stars, mix, lp = (nt.nodes.new("ShaderNode" + x) for x in
                              ("TexCoord", "TexVoronoi", "ValToRGB", "Background", "MixShader", "LightPath"))
vo.inputs["Scale"].default_value = 170
rp.color_ramp.elements[0].color = (.8, .9, 1, 1); rp.color_ramp.elements[0].position = .05
rp.color_ramp.elements[1].color = (.002, .003, .007, 1); rp.color_ramp.elements[1].position = .11
nt.links.new(co.outputs["Generated"], vo.inputs["Vector"]); nt.links.new(vo.outputs["Distance"], rp.inputs[0])
nt.links.new(rp.outputs[0], stars.inputs[0]); nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
nt.links.new(bg.outputs[0], mix.inputs[1]); nt.links.new(stars.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], out.inputs[0])

cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera")); scene.collection.objects.link(cam); scene.camera = cam
cam.data.sensor_fit = "VERTICAL"; cam.data.angle_y = math.radians(20)
PITCH, YAW, DIST = math.radians(50), math.radians(-38), 24
view = Vector((math.sin(-YAW) * math.cos(PITCH), math.cos(YAW) * math.cos(PITCH), -math.sin(PITCH)))
cam.rotation_euler = (math.pi / 2 - PITCH, 0, YAW)
for f in range(FRAMES + 1):
    t = f / FPS
    p = sum((ppos(t + d * .15) for d in range(-4, 5)), Vector((0, 0))) / 9
    pull = min(1, max(0, (t - 5.4) / 1.6)); pull = pull * pull * (3 - 2 * pull)  # drift towards the big door
    c = Vector((p.x * .5 + .45 - pull * .55, p.y * .45 + 1.1 + pull * 1.8, .6))
    k = math.exp(-(t - BOOM) * 5) * .16 if t >= BOOM else 0
    key(cam, f, c - view * DIST + Vector((math.sin(f * 2.1), math.cos(f * 2.7), math.sin(f * 3.3))) * k)

r = scene.render
r.engine = "BLENDER_EEVEE"; r.resolution_x, r.resolution_y, r.fps = 1280, 800, FPS
scene.frame_start, scene.frame_end = 0, FRAMES - 1
scene.view_settings.view_transform = "AgX"
for look in ("AgX - Medium High Contrast", "Medium High Contrast"):
    try:
        scene.view_settings.look = look; break
    except TypeError:
        pass
scene.view_settings.exposure = .55
ee = scene.eevee; ee.taa_render_samples = 24
for k, v in (("use_raytracing", True), ("use_shadows", True)):
    if hasattr(ee, k):
        setattr(ee, k, v)
try:  # soft glow around bright things
    g = bpy.data.node_groups.new("Glow", "CompositorNodeTree"); scene.compositing_node_group = g
    g.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    a, gl, o = g.nodes.new("CompositorNodeRLayers"), g.nodes.new("CompositorNodeGlare"), g.nodes.new("NodeGroupOutput")
    gl.inputs["Type"].default_value = "Bloom"; gl.inputs["Threshold"].default_value = 1.2
    gl.inputs["Strength"].default_value = .35; gl.inputs["Size"].default_value = .45
    g.links.new(a.outputs["Image"], gl.inputs["Image"]); g.links.new(gl.outputs["Image"], o.inputs[0])
except Exception as ex:
    print("NO GLOW:", ex)

for ob in scene.objects:
    if ob.type == "MESH":
        ob.data.calc_loop_triangles()
for n in ("Marine", *foes):
    print("TRIS", n, sum(len(o.data.loop_triangles) for o in scene.objects
                         if o.type == "MESH" and o.name.startswith(n) and "Flash" not in o.name))
print("TRIS scene", sum(len(o.data.loop_triangles) for o in scene.objects if o.type == "MESH"), "BOOM", BOOM)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "room.blend"))

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if args[:1] == ["still"]:
    for f in args[2:]:
        scene.frame_set(int(f)); r.filepath = os.path.join(args[1], "f%03d.png" % int(f)); bpy.ops.render.render(write_still=True)
elif args[:1] == ["video"]:
    if hasattr(r.image_settings, "media_type"):
        r.image_settings.media_type = "VIDEO"
    r.image_settings.file_format = "FFMPEG"
    r.ffmpeg.format, r.ffmpeg.codec, r.ffmpeg.constant_rate_factor = "MPEG4", "H264", "HIGH"
    r.filepath = os.path.join(HERE, "room.mp4"); r.use_file_extension = False
    bpy.ops.render.render(animation=True)
