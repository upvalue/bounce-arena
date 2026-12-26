"""Walls, floors and a door for the failing spaceship, on a 2 m grid.

  blender -b --factory-startup -P assets/factions/ship/source/build_structure.py -- [quick]

Every piece is centred on its 2 m square. A wall's face is at the front edge of its square (+Y here, -Z in
Godot) and its body reaches 0.8 m back, so walls stand on the squares just outside the floor.
art/ship/make_tiles.gd gathers these into the tile set that Godot's GridMap paints with.
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ship import *
H = 2.5; T = .8; made = []


def piece(name, title, kind="structure", notes="", solid=None, ground=False):
    def wrap(f):
        root = empty("".join(w.capitalize() for w in name.split("_"))); k = Kit(); r = random.Random(name); f(k, r, root)
        if k.parts: k.object(root.name + "Mesh", root)
        made.append((root, name, title, kind, notes, solid, ground)); return f
    return wrap


import random
start()
surface("floor", "222324", "4a4a47", .45, .5, bare=("6c706d", .9, .4), wear=.8, rust=.22, dirt=1.1)
surface("under", "0c0d0e", "1b1c1d", .3, .75, wear=.2, rust=.3)
surface("panel", "2e3331", "5e6560", .15, .55, bare=("6b6e68", .9, .42), wear=1., rust=.28, dirt=1.2)
surface("cream", "4b4a41", "85826f", .05, .55, bare=("5c5e5a", .9, .42), wear=1., rust=.3, dirt=1.3)
surface("teal", "1c2e30", "3c5658", .1, .5, wear=1., rust=.25, dirt=1.)
surface("cap", "17191b", "2c3032", .4, .6, bare=("3c403f", .8, .5), wear=.8, rust=.15)
surface("copper", "33251d", "66483a", .8, .42, bare=("80604c", .95, .3), wear=.8, rust=.1)
surface("wire", "3c1a14", "5c2a1e", 0, .6, wear=0, rust=0, bumps=.2)
surface("tube", "8a9a94", "b0beb8", 0, .4, wear=0, rust=0, dirt=.2, glow=("b8dcd0", 1.))
surface("amber", "2c1c08", "4c3010", 0, .4, wear=0, rust=0, dirt=0, glow=("b0641a", 1.))
surface("back", "08090a", "121415", .2, .8, wear=0, rust=0, dirt=.3)
surface("tread", "24282a", "4a504f", .6, .45, bare=("7b807d", .95, .35), wear=.9, rust=.25,
        pattern=lambda c, colour, h, r, m: (colour, h + ((((c["x"] + c["y"]) * 9).fract() - .5).abs().step(.32, .42)).max(((((c["x"] - c["y"]) * 9).fract() - .5).abs()).step(.32, .42)) * .9, r, m))


# ------------------------------------------------------------------ floors
def plates(k, rects, mats, r, z=0., gap=.018):
    for i, (x0, y0, x1, y1) in enumerate(rects):
        k.box(((x0 + x1) / 2, (y0 + y1) / 2, z - .035), (x1 - x0 - gap * 2, y1 - y0 - gap * 2, .07), mats[i % len(mats)], .022)


def bed(k):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1); bm.transform(Matrix.Translation((0, 0, -.05))); k.add_flat(bm, "under")


@piece("floor_plate", "Floor plate")
def _(k, r, root):
    bed(k); plates(k, [(-1, -1, 1, 1)], ["floor"], r); k.bolts([(x, y, 0) for x in (-.88, .88) for y in (-.88, .88)], .035)


@piece("floor_split", "Split floor plate")
def _(k, r, root):
    bed(k); plates(k, [(-1, -1, 1, .3), (-1, .3, .35, 1), (.35, .3, 1, 1)], ["floor"], r); k.box((-.3, .65, .002), (.9, .34, .012), "tread", .004)
    k.bolts([(x, y, 0) for x, y in ((-.88, -.88), (.88, -.88), (-.88, .18), (.88, .18), (.88, .88), (.47, .42))], .03)


@piece("floor_panels", "Floor panels")
def _(k, r, root):
    bed(k); plates(k, [(-1, -1, .2, 0), (.2, -1, 1, -.3), (.2, -.3, 1, .4), (-1, 0, -.3, 1), (-.3, 0, .2, 1), (.2, .4, 1, 1)], ["floor", "floor", "tread", "tread", "floor", "floor"], r)
    k.bolts([(-.9, -.9, 0), (.1, -.9, 0), (.9, -.9, 0), (.9, .9, 0), (-.9, .9, 0), (-.4, .1, 0), (.3, .5, 0)], .028)


@piece("floor_grate", "Floor grate", notes="Pipes and cables show through the bars.")
def _(k, r, root):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1); bm.transform(Matrix.Translation((0, 0, -.42))); k.add_flat(bm, "under")
    for s in (-1, 1): k.box((s * .92, 0, -.04), (.16, 2, .08), "floor", .02); k.box((0, s * .92, -.04), (1.68, .16, .08), "floor", .02); k.box((s * .99, 0, -.24), (.02, 2, .36), "under", 0); k.box((0, s * .99, -.24), (2, .02, .36), "under", 0)
    for i in range(12): k.box((-.77 + i * .14, 0, -.03), (.035, 1.68, .06), "steel", .006)
    for y in (-.42, 0, .42): k.box((0, y, -.045), (1.68, .03, .05), "steel", .005)
    k.tube([(-1, .35, -.26), (1, .35, -.26)], .10, "copper", 8); k.tube([(-1, .10, -.28), (1, .10, -.28)], .06, "steel", 8); k.tube([(-1, -.3, -.3), (-.2, -.36, -.3), (.4, -.25, -.3), (1, -.3, -.3)], .035, "wire", 6); k.tube([(-1, -.5, -.3), (0, -.44, -.3), (1, -.5, -.3)], .045, "rubber", 6)


@piece("floor_hatch", "Floor hatch")
def _(k, r, root):
    bed(k); plates(k, [(-1, -1, 1, -.62), (-1, .62, 1, 1), (-1, -.62, -.62, .62), (.62, -.62, 1, .62)], ["floor"], r)
    k.ngon((0, 0), .66, -.05, .012, "hazard", 8, .01); k.ngon((0, 0), .54, -.02, .03, "tread", 8, .02); k.lathe((0, 0, .02), [(.16, 0), (.16, .02), (.10, .03)], "steel", 12)
    for t in range(4):
        a = t * math.pi / 2 + math.pi / 4; k.box((.36 * math.cos(a), .36 * math.sin(a), .035), (.24, .07, .03), "steel", .01, a)


@piece("floor_torn", "Torn floor", notes="A plate has blown out. Looks like a hole, but nothing falls in.")
def _(k, r, root):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1); bm.transform(Matrix.Translation((0, 0, -.42))); k.add_flat(bm, "under")
    for s in (-1, 1): k.box((s * .99, 0, -.24), (.02, 2, .36), "under", 0); k.box((0, s * .99, -.24), (2, .02, .36), "under", 0)
    ring = [(.62 + r.uniform(-.14, .14)) for _ in range(16)]
    def edge(a):  # where a ray from the centre meets the square
        c, s = math.cos(a), math.sin(a); return 1 / max(abs(c), abs(s))
    for i in range(16):
        a, b = i * math.tau / 16, (i + 1) * math.tau / 16
        inner = [(ring[i] * math.cos(a), ring[i] * math.sin(a)), (ring[(i + 1) % 16] * math.cos(b), ring[(i + 1) % 16] * math.sin(b))]; outer = [(edge(b) * math.cos(b), edge(b) * math.sin(b)), (edge(a) * math.cos(a), edge(a) * math.sin(a))]
        k.prism(inner + outer, -.06, 0, "floor", 0)
        if i % 3 != 1:  # bent-up edges
            m = (Vector((*inner[0], 0)) + Vector((*inner[1], 0))) / 2; k.box(m * .99 + Vector((0, 0, .06)), (.03, .2, .18), "steel", .008, (a + b) / 2, ("Y", r.uniform(-.2, .7)))
    k.tube([(-1, .28, -.26), (-.1, .28, -.26)], .10, "copper", 8); k.tube([(.35, .30, -.27), (1, .28, -.26)], .10, "copper", 8)
    k.tube([(-1, -.2, -.28), (1, -.2, -.28)], .06, "steel", 8); k.tube([(-1, -.4, -.3), (-.4, -.3, -.25), (-.1, -.05, -.05), (.05, .02, .08)], .03, "wire", 6); k.tube([(1, -.42, -.3), (.5, -.35, -.2), (.3, -.1, -.02), (.22, .05, .06)], .03, "rubber", 6)


@piece("floor_edge", "Floor with warning edge", notes="The stripe is along the front. Use it at doors.")
def _(k, r, root):
    bed(k); plates(k, [(-1, -1, 0, .55), (0, -1, 1, .55)], ["floor", "tread"], r); plates(k, [(-1, .55, 1, 1)], ["hazard"], r)


# ------------------------------------------------------------------ walls
def shell(k, gap=None):
    """The body, foot rail, top and end frames shared by every straight wall."""
    k.box((0, 1 - T + .05, H / 2 - .03), (2, .1, H - .08), "back", 0); k.box((0, 1 - T / 2 - .05, H - .06), (2, T - .1, .12), "cap", .02)
    k.box((0, 1 - T / 2 - .05, H + .01), (1.5, .34, .05), "cap", .02)
    k.box((0, .97, .14), (2, .14, .28), "cap", .03); k.box((0, .93, H - .20), (2, .16, .20), "panel", .03)
    for s in (-1, 1): k.box((s * .95, .92, H / 2), (.10, .22, H - .02), "panel", .025); k.box((s * .93, .72, H + .02), (.14, .5, .08), "panel", .02)
    k.box((0, .80, 1.2), (1.84, .05, 2.2), "under", 0)


def cladding(k, rects, mats, y=.93, deep=.10):
    for i, (x0, z0, x1, z1) in enumerate(rects): k.box(((x0 + x1) / 2, y - deep / 2, (z0 + z1) / 2), (x1 - x0 - .03, deep, z1 - z0 - .03), mats[i % len(mats)], .03)


WALL = dict(solid=[(0, .6, 2, .8)], ground=True)


@piece("wall_panel", "Wall panels", **WALL)
def _(k, r, root):
    shell(k); cladding(k, [(-.9, .28, .9, .95), (-.9, .95, 0, 2.2), (0, .95, .9, 2.2)], ["panel", "cream", "cream"]); k.box((0, .945, 1.0), (1.8, .05, .10), "teal", .01)
    k.box((-.45, .94, 1.75), (.5, .03, .22), "grille", .01); k.bolts([(x, .935, z) for x in (-.82, -.08, .08, .82) for z in (1.12, 2.1)], .022, axis=(0, 1, 0))


@piece("wall_pipes", "Wall with pipes", **WALL)
def _(k, r, root):
    shell(k); cladding(k, [(-.9, .28, .9, 2.2)], ["panel"], .86)
    for x, q, m in ((-.62, .10, "copper"), (-.38, .06, "steel"), (-.24, .06, "steel"), (.55, .13, "teal")):
        k.tube([(x, .93, .2), (x, .93, 2.3)], q, m, 10)
        for z in (.6, 1.4, 2.0): k.tube([(x, .93, z), (x, .93, z + .06)], q * 1.28, "dark", 10)
    k.tube([(.08, .92, 2.3), (.08, .92, 1.5), (.30, .93, 1.3), (.30, .93, .2)], .035, "wire", 6)
    k.tube([(.55, .98, 1.1), (.55, 1.10, 1.1)], .03, "steel", 6); k.tube([(.55 + .11 * math.cos(i * math.tau / 8), 1.10, 1.1 + .11 * math.sin(i * math.tau / 8)) for i in range(8)], .018, "hazard", 6, closed=True)


@piece("wall_light", "Wall with a strip light", notes="Put a real light 0.6 m in front of it, about 1.8 m up.", **WALL)
def _(k, r, root):
    shell(k); cladding(k, [(-.9, .28, .9, .95), (-.9, .95, -.5, 2.2), (.5, .95, .9, 2.2), (-.5, .95, .5, 1.45)], ["panel", "cream", "cream", "panel"])
    k.box((0, .88, 1.83), (.98, .10, .68), "dark", .03)
    for z in (1.72, 1.95): k.tube([(-.38, .955, z), (.38, .955, z)], .04, "tube", 8); k.box((-.41, .95, z), (.07, .10, .12), "steel", .01); k.box((.41, .95, z), (.07, .10, .12), "steel", .01)
    for x in (-.2, 0, .2): k.box((x, 1.01, 1.83), (.02, .02, .5), "steel", .004)


@piece("wall_vent", "Wall with a vent", **WALL)
def _(k, r, root):
    shell(k); cladding(k, [(-.9, 1.5, .9, 2.2), (-.9, .28, -.6, 1.5), (.6, .28, .9, 1.5)], ["cream", "panel", "panel"]); k.box((0, .82, .9), (1.2, .04, 1.2), "under", 0)
    for s in (-1, 1): k.box((s * .57, .92, .9), (.08, .14, 1.22), "steel", .015); k.box((0, .92, .9 + s * .57), (1.2, .14, .08), "steel", .015)
    for i in range(7): k.box((0, .90, .46 + i * .148), (1.08, .13, .03), "steel", .006, 0, ("X", -.6))
    k.box((0, .94, 1.85), (.9, .03, .10), "hazard", .008)


@piece("wall_broken", "Broken wall", notes="Panel torn off, wires hanging out. A good place for sparks.", **WALL)
def _(k, r, root):
    shell(k); cladding(k, [(-.9, .28, -.1, .95), (-.9, .95, -.35, 2.2), (.55, 1.4, .9, 2.2)], ["panel", "cream", "cream"])
    for x in (-.1, .3, .7): k.box((x, .84, 1.2), (.06, .06, 2.0), "steel", .01)
    for z in (.7, 1.3, 1.9): k.box((.3, .85, z), (1.2, .05, .06), "steel", .01)
    k.box((.36, 1.12, .52), (.9, .05, 1.1), "cream", .02, .12, ("X", .42)); k.tube([(-.1, .88, 1.6), (.9, .88, 1.55)], .06, "copper", 8)
    for i in range(7):
        x = -.2 + i * .15; q = r.uniform(.5, 1.1); k.tube([(x, .86, 2.1), (x + .04, .95, 1.95), (x + r.uniform(-.1, .1), 1.02, 1.9 - q * .5), (x + r.uniform(-.15, .15), 1.04 + r.uniform(0, .1), 1.9 - q)], .02, ("wire", "rubber", "copper")[i % 3], 5)


@piece("wall_amber", "Wall with an emergency lamp", notes="Dim amber, for rooms where the main lights are out.", **WALL)
def _(k, r, root):
    shell(k); cladding(k, [(-.9, .28, -.3, 2.2), (.3, .28, .9, 2.2), (-.3, .28, .3, 1.5)], ["panel", "panel", "cream"]); k.box((0, .86, 1.85), (.56, .10, .66), "dark", .03)
    k.lathe((0, .95, 1.68), [(.11, 0), (.13, .02), (.13, .05), (.09, .07)], "steel", 10); k.lathe((0, .95, 1.75), [(.08, 0), (.08, .14), (.05, .2), (.01, .22)], "amber", 10)
    for t in range(3):
        a = t * 2.1 + .5; k.rod((.105 * math.cos(a), .95 + .105 * math.sin(a), 1.72), (.08 * math.cos(a), .95 + .08 * math.sin(a), 1.98), .01, "steel", 4)
    k.box((0, .94, 1.35), (.4, .03, .16), "hazard", .008); k.box((-.6, .945, 1.6), (.36, .03, .5), "grille", .01); k.tube([(.6, .95, .3), (.6, .95, 2.2)], .05, "steel", 8)


@piece("corner_in", "Inner corner", notes="Fills the gap where two walls meet in a room's corner. The room is towards front right.", solid=[(.6, .6, .8, .8)], ground=True)
def _(k, r, root):
    k.box((.6, .6, H / 2 - .02), (.8, .8, H - .04), "back", 0); k.box((.62, .62, H - .04), (.80, .80, .14), "cap", .03); k.box((.64, .64, H + .04), (.5, .5, .08), "panel", .03); k.bolts([(.64 + x, .64 + y, H + .08) for x in (-.18, .18) for y in (-.18, .18)], .03)
    k.box((.95, .95, H / 2), (.16, .16, H), "panel", .04)


@piece("corner_out", "Outer corner", notes="For a wall that sticks out into the room. Faces front and right.", solid=[(0, .6, 2, .8), (.6, 0, .8, 2)], ground=True)
def _(k, r, root):
    k.box((.1, .60, H / 2 - .04), (1.78, .7, H - .08), "panel", .03); k.box((.60, .1, H / 2 - .04), (.7, 1.78, H - .08), "panel", .03)
    k.box((.0, .57, H - .05), (2.0, .74, .14), "cap", .025); k.box((.57, .0, H - .05), (.74, 2.0, .14), "cap", .025); k.box((.6, .6, H + .04), (.6, .6, .08), "panel", .03)
    k.box((.92, .92, H / 2), (.22, .22, H + .02), "cream", .05); k.box((.94, .94, .5), (.22, .22, .5), "hazard", .03)
    for q in ((0, .97, 2, .14), (.97, 0, .14, 2)): k.box((q[0], q[1], .14), (q[2], q[3], .28), "cap", .03)
    k.box((-.02, .955, 1.35), (1.4, .06, 1.5), "cream", .03); k.box((.955, -.02, 1.35), (.06, 1.4, 1.5), "cream", .03)


@piece("wall_diagonal", "Diagonal wall", notes="Cuts a room's corner at 45 degrees, floor included. The room is towards front right.", ground=True, solid="diagonal")
def _(k, r, root):
    k.prism([(-.98, .98), (.98, -.98), (.98, .98)], -.06, 0, "floor", .02)
    far = -1.8; m = -1.8 + T * math.tan(math.pi / 8)
    out = [(-1, 1), (far, 1), (far, 1 - T * math.tan(math.pi / 8)), (1 - T * math.tan(math.pi / 8), far), (1, far), (1, -1)]
    k.prism(out, 0, H - .1, "back", 0); k.prism(out, H - .12, H, "cap", .02)
    c = Vector((0, 0, 0)); t = -math.pi / 4; n = Vector((.7071, .7071, 0)); d = Vector((.7071, -.7071, 0)); L = 2.828
    def b(along, off, z, w, dep, h, mat, bev=.03): k.box(d * along + n * off + Vector((0, 0, z)), (w, dep, h), mat, bev, t)
    b(0, .02, .14, L - .1, .12, .28, "cap"); b(0, -.02, H - .2, L - .1, .16, .2, "panel")
    for s in (-1, 0, 1): b(s * 1.32, -.0, H / 2, .14, .20, H, "panel"); b(s * 1.32, -.3, H + .02, .14, .5, .08, "panel", .02)
    for s in (-1, 1): b(s * .66, -.02, .62, 1.14, .08, .64, "panel"); b(s * .66, -.02, 1.58, 1.14, .08, 1.22, "cream"); b(s * .66, .03, 1.0, 1.14, .04, .1, "teal", .01); b(s * .66, .03, 1.75, .6, .03, .26, "grille", .01)


@piece("sliding_door", "Sliding door", notes="4 m wide, for a hallway two squares across. Move LeafL and LeafR apart by 1.5 m to open it.", ground=True, solid=[(0, 0, 4, .5)])
def _(k, r, root):
    for s in (-1, 1):
        k.box((s * 1.82, 0, H / 2), (.36, .8, H), "panel", .05); k.box((s * 1.63, 0, H / 2), (.06, .5, H - .1), "hazard", .01); k.box((s * 1.82, 0, H + .04), (.30, .5, .10), "cap", .03)
        k.box((s * 1.82, .41, 1.3), (.2, .05, .34), "dark", .015); k.box((s * 1.82, .44, 1.36), (.12, .015, .10), "amber", .003)
    k.box((0, 0, H - .08), (3.4, .56, .20), "cap", .04); k.box((0, 0, H + .05), (1.2, .4, .10), "panel", .03); k.box((0, 0, H + .11), (.5, .08, .03), "amber", .006)
    for x in (-1.1, 1.1): k.box((x, 0, H + .04), (.5, .3, .06), "grille", .01)
    k.box((0, 0, .006), (3.4, .5, .03), "tread", .006)
    for s, n in ((-1, "LeafL"), (1, "LeafR")):
        leaf = empty(n, root, (s * .8, 0, 0)); q = Kit()
        q.box((0, 0, 1.19), (1.58, .22, 2.36), "teal", .03); q.box((s * .06, 0, 1.75), (1.1, .28, .7), "cream", .04); q.box((s * .06, 0, .75), (1.1, .28, .8), "cream", .04); q.box((-s * .72, 0, 1.19), (.12, .27, 2.34), "hazard", .012)
        for z in (.75, 1.75): q.bolts([(s * .06 + x, y, z + w) for x in (-.45, .45) for y in (-.14, .14) for w in (-.24, .24)], .03, axis=(0, 1, 0))
        q.object(n + "Mesh", leaf)


bpy.context.view_layer.update()
trim([m[0] for m in made if m[0].name.startswith("Wall") or m[0].name.startswith("Corner")])
drop_hidden([m[0] for m in made])
bake("ship_structure", [m[0] for m in made], 2048 if QUICK else 4096, ground=[m[0] for m in made if m[6]], sizes={"back": .08, "under": .3})
for root, name, title, kind, notes, solid, _g in made: save(root, name, "ship_structure", title, kind, notes, solid)
