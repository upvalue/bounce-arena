"""Shared tools for the alien assets. Runs inside Blender.

Uses the ship set's baking and saving (ship.py), and adds a small builder for curved shells, legs and sacs.
Blender axes: X right, +Y is the way a model faces, Z up, metres. Godot sees +Y as -Z.

Every point carries two numbers for the surfaces to use: "g" is 1 at the rim of a shell plate and 0 in its
middle, and "v" runs from 0 to 1 along the piece, so growth lines and paler edges follow the shape.
"""
import json, math, os, random, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "ship", "source"))
import ship
from ship import *
# after the line above, which brings in the ship's own folders under the same names
HERE = os.path.dirname(os.path.abspath(__file__))
FACTION = os.path.dirname(HERE)
ship.FACTION, ship.SHARED, ship.RES = FACTION, os.path.join(FACTION, "materials"), "res://assets/factions/aliens/"
assert os.path.basename(FACTION) == "aliens"
THIRD = math.tau / 3
UP = Vector((0, 0, 1))


def around(a, r=1., z=0.):
    return Vector((r * math.cos(a), r * math.sin(a), z))


def curve(points, n):
    """n + 1 points on a smooth line through the given ones. Works on vectors and on plain numbers."""
    p = [points[0], *points, points[-1]]; out = []
    for i in range(n + 1):
        t = i / n * (len(points) - 1); j = min(int(t), len(points) - 2); t -= j; a, b, c, d = p[j:j + 4]
        out.append(b + (c - a) * (t * .5) + (a * 2 - b * 5 + c * 4 - d) * (t * t * .5) + (b * 3 - a - c * 3 + d) * (t ** 3 * .5))
    return out


class Bio:
    def __init__(self): self.v, self.f, self.g, self.along = [], [], [], []

    def loft(self, rings, mat, gs=None, vs=None, caps=True):
        """Skins a list of rings of points."""
        first = len(self.v); n = len(rings[0]); m = len(rings)
        for i, ring in enumerate(rings):
            for j, p in enumerate(ring):
                self.v.append(Vector(p)); self.g.append(gs[i][j] if gs else 0.); self.along.append(vs[i] if vs else i / (m - 1))
        faces = [(first + i * n + j, first + i * n + (j + 1) % n, first + (i + 1) * n + (j + 1) % n, first + (i + 1) * n + j) for i in range(m - 1) for j in range(n)]
        if caps: faces += [tuple(range(first + n - 1, first - 1, -1)), tuple(range(first + (m - 1) * n, first + m * n))]
        self.f += [(f, mat) for f in faces]

    def tube(self, path, radii, mat, n=6, steps=0, flat=1.):
        """A leg, horn, vein or cord. flat below 1 squashes it top to bottom."""
        path = [Vector(p) for p in path]; radii = list(radii)
        if steps: path, radii = curve(path, steps), curve(radii, steps)
        rings = []; u = None
        for i, p in enumerate(path):
            t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            if u is None: u = (t.cross(UP) if abs(t.z) < .95 else t.cross(Vector((0, 1, 0)))).normalized()
            w = t.cross(u).normalized(); u = w.cross(t); r = max(radii[i], .003)
            rings.append([p + u * (r * math.cos(math.tau * k / n)) + w * (r * flat * math.sin(math.tau * k / n)) for k in range(n)])
        self.loft(rings, mat)

    def plate(self, spine, widths, bulges, mat, side=None, up=UP, thick=.035, nu=6, steps=0, ridge=0.):
        """A curved shell along a line. side and up are vectors, or one for each point. ridge raises a crest along the middle."""
        spine = [Vector(p) for p in spine]; widths, bulges = list(widths), list(bulges)
        if steps:
            spine, widths, bulges = curve(spine, steps), curve(widths, steps), curve(bulges, steps)
            if isinstance(up, list): up = [q.normalized() for q in curve(up, steps)]
            if isinstance(side, list): side = [q.normalized() for q in curve(side, steps)]
        rings, gs = [], []; m = len(spine)
        for i, p in enumerate(spine):
            t = (spine[min(i + 1, m - 1)] - spine[max(i - 1, 0)]).normalized(); n = up[i] if isinstance(up, list) else up
            s = (side[i] if isinstance(side, list) else side) if side is not None else t.cross(n).normalized()
            w, b = max(widths[i], .006), bulges[i]; us = [2 * k / nu - 1 for k in range(nu + 1)]
            top = [p + s * (w * q) + n * (b * (1 - q * q) + ridge * w * max(0, 1 - abs(q) * 2.5)) for q in us]
            low = [p + s * (w * q * .9) + n * (b * (1 - q * q) - min(thick, w)) for q in us[::-1]]
            rings.append(top + low); rim = max(0, i / (m - 1) * 2 - 1)
            gs.append([max(abs(q), rim) for q in us] + [.35] * (nu + 1))
        self.loft(rings, mat, gs)

    def turned(self, c, profile, mat, n=12, lobes=0., count=3, twist=0., axis=None, stretch=(1, 1)):
        """profile: (radius, height) from the bottom up. lobes: how strongly it bulges in count directions."""
        c = Vector(c); q = axis.to_track_quat("Z", "Y").to_matrix() if axis is not None else Matrix.Identity(3)
        rings = [[c + q @ Vector((max(r, .003) * (1 + lobes * math.cos(count * (math.tau * k / n - twist))) * math.cos(math.tau * k / n) * stretch[0],
                                  max(r, .003) * (1 + lobes * math.cos(count * (math.tau * k / n - twist))) * math.sin(math.tau * k / n) * stretch[1], z)) for k in range(n)] for r, z in profile]
        self.loft(rings, mat)

    def ball(self, c, r, mat, n=10, rows=6, axis=None, lobes=0., twist=0.):
        r = r if hasattr(r, "__len__") else (r, r, r)
        self.turned(c, [(math.sin(math.pi * i / rows), -math.cos(math.pi * i / rows) * r[2]) for i in range(rows + 1)], mat, n, lobes, 3, twist, axis, r[:2])

    def patch(self, c, r, high, mat, seed=0, n=30, rough=.25, stretch=1., rows=((1, 0), (.95, .75), (.82, 1), (.5, .8), (.2, .9))):
        """A thin crust on the floor with a wandering edge."""
        rnd = random.Random(seed); ph = [rnd.random() * 6.3 for _ in range(4)]
        def edge(a): return r * (1 + rough * (.5 * math.sin(3 * a + ph[0]) + .3 * math.sin(5 * a + ph[1]) + .22 * math.sin(9 * a + ph[2]) + .12 * math.sin(14 * a + ph[3])))
        first = len(self.v); m = len(rows)
        for i, (w, h) in enumerate(rows):
            for j in range(n):
                a = math.tau * j / n; e = edge(a) * w; self.v.append(Vector((c[0] + e * math.cos(a) * stretch, c[1] + e * math.sin(a), c[2] + high * h * (1 + .3 * math.sin(4 * a + i + ph[1])))))
                self.g.append(max(0, w * 2 - 1)); self.along.append(w)
        self.f += [((first + i * n + j, first + i * n + (j + 1) % n, first + (i + 1) * n + (j + 1) % n, first + (i + 1) * n + j), mat) for i in range(m - 1) for j in range(n)]
        self.f.append((tuple(range(first + (m - 1) * n, first + m * n)), mat))

    def leg(self, a, knee, foot, r, mat="flesh", claw="claw", n=5):
        a, knee, foot = map(Vector, (a, knee, foot))
        self.tube([a, a.lerp(knee, .55) + UP * r * .5, knee], [r * .8, r * 1.15, r * .8], mat, n)
        self.tube([knee - (knee - a).normalized() * r * .4 + UP * r * .3, knee.lerp(foot, .35) + UP * r * .3, foot], [r * 1.05, r * .85, .004], claw, n)

    def object(self, name, parent=None, loc=(0, 0, 0), sharp=52):
        me = bpy.data.meshes.new(name); mats = list(dict.fromkeys(m for _, m in self.f))
        me.from_pydata(self.v, [], [f for f, _ in self.f])
        for m in mats: me.materials.append(bpy.data.materials[m])
        for p, (_, m) in zip(me.polygons, self.f): p.material_index = mats.index(m)
        for key, data in (("g", self.g), ("v", self.along)): me.attributes.new(key, "FLOAT", "POINT").data.foreach_set("value", data)
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for f in bm.faces: f.smooth = True
        for e in bm.edges: e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(3.2) < math.radians(sharp)
        bm.to_mesh(me); bm.free(); me.uv_layers.new(name="UVMap")
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.parent, o.location = parent, loc
        self.__init__(); return o


# ------------------------------------------------------------------ surfaces
def value(c, name):
    n = c["nt"].nodes.new("ShaderNodeAttribute"); n.attribute_name = name; return S(c["nt"], n.outputs["Fac"])


def sine(s): return s._math("SINE")


def lines(rim, count=26, inner=None):
    """Growth lines across a shell, a pale rim, and a darker or tinted middle."""
    def f(c, colour, h, r, m):
        g, v = value(c, "g"), value(c, "v"); wave = sine(v * count + c["mid"] * 3) * .5 + .5
        if inner: colour = mix(c["nt"], inner, colour, g.step(.0, .55))
        if not inner: colour = mix(c["nt"], colour, "222a52", (c["big"] * .7 + c["mid"] * .3).step(.44, .64) * .7)  # drifts to indigo in places
        colour = mix(c["nt"], colour, "0b0f12", (1 - wave).step(.55, 1.) * .55)
        colour = mix(c["nt"], colour, rim, (g + c["mid"] * .3).step(.92, 1.16) * .85)
        return colour, h + wave * .9 + g * .3, r + (1 - wave) * .15, m
    return f


def rings(count=18, dark="08070b", depth=1.3):
    """Ridges across a limb or cord."""
    def f(c, colour, h, r, m):
        wave = sine(value(c, "v") * count + c["big"] * 2) * .5 + .5
        return mix(c["nt"], dark, colour, wave.step(.05, .6)), h + wave * depth, r, m
    return f


def surfaces():
    """Teal shell, pale claws, dark wet flesh and a violet-pink inner light. The arena's growth is near black."""
    surface("shell", "0f3536", "3a857c", .15, .32, bare=("9fb5a4", 0, .4), wear=.5, rust=0, dirt=.55, bumps=.5, pattern=lines("a9bca8"))
    surface("bossshell", "123838", "38807a", .15, .32, bare=("9fb5a4", 0, .4), wear=.6, rust=0, dirt=.6, bumps=.6, pattern=lines("a9bca8", 60))
    surface("claw", "4d5a52", "b4bfa9", 0, .38, wear=0, rust=0, dirt=.5, bumps=.3, pattern=rings(9, "39423e", .5))
    surface("flesh", "1c111c", "4c2a42", 0, .28, wear=0, rust=0, dirt=.5, bumps=.6, pattern=rings(22))
    surface("sac", "2c1a2a", "6b4560", 0, .22, wear=0, rust=0, dirt=.4, bumps=.4, glow=sacglow)
    surface("light", "2a0e26", "3a1434", 0, .3, wear=0, rust=0, dirt=0, glow=("b0389c", 1.))
    surface("resin", "0f1015", "2b2b37", .1, .34, bare=("4d4d5c", 0, .3), wear=.5, rust=0, dirt=.5, bumps=.6, pattern=rings(30, "07070a", 1.1))
    surface("crust", "121319", "343442", .05, .42, bare=("47475a", 0, .35), wear=.15, rust=0, dirt=.5, bumps=.9, pattern=cells)
    surface("dead", "1c2020", "444b47", 0, .6, wear=.2, bare=("5c625a", 0, .6), rust=0, dirt=1.1, bumps=.5, pattern=lines("565e56", 22, "1a1620"))  # old shells, dim so nobody shoots at them
    surface("husk", "3a4644", "7e8a80", 0, .5, wear=.3, bare=("a0a898", 0, .5), rust=0, dirt=1.1, bumps=.5, pattern=lines("8f9a8c", 22, "2a2430"))


def voronoi(c, scale, feature="DISTANCE_TO_EDGE"):
    n = c["nt"].nodes.new("ShaderNodeTexVoronoi"); n.feature = feature; n.inputs["Scale"].default_value = scale
    co = c["nt"].nodes.new("ShaderNodeTexCoord"); c["nt"].links.new(co.outputs["Object"], n.inputs["Vector"]); return S(c["nt"], n.outputs["Distance"])


def cells(c, colour, h, r, m):
    """Low scales grown edge to edge."""
    d = voronoi(c, 3.4).step(.0, .11)
    return mix(c["nt"], "050508", colour, d), h + d * 1.6, r, m


def sacglow(c):
    """Light through a skin, blocked by the dark shapes curled up inside."""
    inside = voronoi(c, 4.2, "F1").step(.10, .50); veins = voronoi(c, 6.5).step(.0, .10)
    return mix(c["nt"], "0c040b", "84306f", inside * (veins * .75 + .25) * c["mid"].step(.25, .75))


def finish(root, name, sheet, title, kind, notes="", solid=None):
    whole = [root, *root.children_recursive]  # two models may both have a Head, but Blender adds .001 to the second
    for o in whole: o.name = o.name.split(".")[0]
    save(root, name, sheet, title, kind, notes, solid)
    for o in whole: o.name = "done " + name + " " + o.name
    path = os.path.join(FACTION, name, "asset.json"); data = json.load(open(path)); data["faction"] = "aliens"
    open(path, "w").write(json.dumps(data, indent=2) + "\n")


def begin():
    start(); surfaces()
