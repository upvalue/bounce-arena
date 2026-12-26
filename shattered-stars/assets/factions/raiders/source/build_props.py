"""Everything that turns the arena into raider territory: floor plates, walls, cover and clutter.

  blender -b --factory-startup -P assets/factions/raiders/source/build_props.py -- [quick]

Floors and walls are 2 m wide. A wall's face is at the front edge of its square (+Y here, -Z in Godot) and its body reaches 1 m back,
the same as the arena's own walls. Tops matter most, because the camera looks nearly straight down.
art/raiders/make_arena.gd puts the pieces together.
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import random
from raiders import *
V = Vector; H = 2.0; made = []


def prop(name, title, kind="prop", notes="", solid=None, ground=True):
    def wrap(f):
        root = empty("".join(w.capitalize() for w in name.split("_"))); k = Kit(); f(k, random.Random(name), root)
        k.object(root.name + "Mesh", root); made.append((root, name, title, kind, notes, solid, ground)); return f
    return wrap


start(); raider_surfaces()
surface("deck", "191919", "302e2c", .35, .66, bare=("484641", .8, .48), wear=.8, rust=.22, dirt=1.1)
surface("patch", "25221f", "3f3932", .4, .58, bare=("585349", .85, .45), wear=.9, rust=.3, dirt=1.1)
surface("under", "0b0b0c", "191817", .3, .8, wear=.2, rust=.3)
surface("wall", "26282a", "4b4c4a", .3, .6, bare=("65655f", .85, .42), wear=1., rust=.45, dirt=1.2)
surface("floorpaint", "38352e", "565145", 0, .8, bare=("2d2b28", .3, .65), wear=1., rust=.1, dirt=1.2)
surface("sack", "2c2820", "4a4335", 0, .95, wear=0, rust=0, dirt=1.2, bumps=.8)
surface("robot", "4a2a18", "7a452a", .1, .6, bare=("5c5a55", .9, .42), wear=1., rust=.45, dirt=1.2)


def bed(k):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1); bm.transform(Matrix.Translation((0, 0, -.05))); k.add_flat(bm, "under")


def plates(k, rects, mats):
    for i, (x0, y0, x1, y1) in enumerate(rects): k.box(((x0 + x1) / 2, (y0 + y1) / 2, -.035), (x1 - x0 - .03, y1 - y0 - .03, .07), mats[i % len(mats)], .02)


def weld(k, a, b, r):
    a, b = V(a), V(b); n = max(2, int((b - a).length / .045))
    for i in range(n): k.ball(a.lerp(b, i / (n - 1)) + V((r.uniform(-.004, .004), r.uniform(-.004, .004), 0)), (.024, .024, .012), "gun", detail=0)


@prop("floor_scrap_a", "Scrap floor, plain", "structure", ground=False)
def _(k, r, root):
    bed(k); plates(k, [(-1, -1, 1, .1), (-1, .1, .2, 1), (.2, .1, 1, 1)], ["deck"]); k.bolts([(x, y, 0) for x, y in ((-.9, -.9), (.9, -.9), (-.9, 0), (.9, 0), (-.9, .9), (.9, .9), (.3, .2))], .03)


@prop("floor_scrap_b", "Scrap floor, patched", "structure", ground=False)
def _(k, r, root):
    bed(k); plates(k, [(-1, -1, -.3, 1), (-.3, -1, 1, -.2), (-.3, -.2, 1, 1)], ["deck"]); k.box((.22, .28, .004), (.95, .72, .02), "patch", .006, .13); k.box((-.6, -.55, .004), (.5, .62, .02), "patch", .006, -.09)
    for c, w, h, t in (((.22, .28), .95, .72, .13), ((-.6, -.55), .5, .62, -.09)):
        R = Matrix.Rotation(t, 3, "Z"); q = [V((*c, .008)) + R @ V((sx * w / 2, sy * h / 2, 0)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        weld(k, q[0], q[1], r); weld(k, q[2], q[3], r)
    k.bolts([(.9, -.9, 0), (-.9, .9, 0), (.9, .9, 0), (-.9, -.9, 0)], .03)


@prop("floor_scrap_c", "Scrap floor, grating", "structure", "Bars over a dark gap.", ground=False)
def _(k, r, root):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1); bm.transform(Matrix.Translation((0, 0, -.3))); k.add_flat(bm, "under")
    plates(k, [(-1, -1, 1, -.62), (-1, .62, 1, 1), (-1, -.62, -.7, .62), (.7, -.62, 1, .62)], ["deck", "deck", "patch", "deck"])
    for i in range(11): k.box((-.62 + i * .124, 0, -.03), (.04, 1.26, .06), "patch", .006)
    for y in (-.32, .32): k.box((0, y, -.05), (1.4, .05, .05), "patch", .005)
    k.tube([(-.8, .2, -.2), (0, .1, -.22), (.8, .22, -.2)], .07, "leather", 7)


@prop("floor_mark", "Raider skull painted on the deck", "structure", "5 m across, a few millimetres high. Faces the camera when not turned.", ground=False)
def _(k, r, root):
    Z = .012
    def poly(pts, mat="floorpaint", z=Z): k.flat([(p[0], p[1], z) for p in pts], z, mat)
    def bar(a, b, w, mat="floorpaint", z=Z): a, b = V((*a, 0)), V((*b, 0)); n = (b - a).normalized().cross(V((0, 0, 1))) * w / 2; poly([a - n, b - n, b + n, a + n], mat, z)
    for s in (-1, 1):  # crossed rifles
        bar((s * -1.9, -1.75), (s * 1.75, 1.75), .20, z=.006 + .002 * (s > 0)); bar((s * -2.2, -2.05), (s * -1.45, -1.32), .44, z=.006 + .002 * (s > 0)); bar((s * -.95, -.62), (s * -.68, -.95), .16, z=.006 + .002 * (s > 0))
    skull = [(1.12 * math.cos(t), .42 + 1.02 * math.sin(t)) for t in [-.35 + i * (math.pi + .7) / 16 for i in range(17)]] + [(-.62, -.30), (-.62, -.80), (.62, -.80), (.62, -.30)]
    k.flat([(x * 1.12, y * 1.10, 0) for x, y in skull], .010, "under"); poly(skull)
    for s in (-1, 1): k.flat([(s * .44 + .29 * math.cos(t), .30 + .27 * math.sin(t) - s * .0, 0) for t in [i * math.tau / 10 for i in range(10)]], .014, "under")
    k.flat([(-.13, -.16, 0), (.13, -.16, 0), (0, .10, 0)], .014, "under"); [k.flat([(x - .03, -.80, 0), (x + .03, -.80, 0), (x + .03, -.46, 0), (x - .03, -.46, 0)], .014, "under") for x in (-.36, -.12, .12, .36)]
    for i in range(20):  # a broken ring round it
        if r.random() < .8: a, b = i * math.tau / 20 + .03, (i + 1) * math.tau / 20 - .03; poly([(2.62 * math.cos(b), 2.62 * math.sin(b)), (2.62 * math.cos(a), 2.62 * math.sin(a)), (2.46 * math.cos(a), 2.46 * math.sin(a)), (2.46 * math.cos(b), 2.46 * math.sin(b))][::-1])


# ------------------------------------------------------------------ walls
def body(k, r, top="wall", spikes=0):
    """Mismatched hull plates on a frame. The face is at y = 1, the back at y = 0."""
    k.box((0, .46, H / 2 - .04), (2, .84, H - .08), "under", 0)
    x = -1.
    while x < .99:
        w = min(r.choice((.5, .66, .8)), 1 - x); w = 1 - x if 1 - x - w < .3 else w; h = r.uniform(1.7, 2.06)
        k.box((x + w / 2, .93 + r.uniform(-.02, .02), h / 2), (w - .02, .10, h), r.choice(("wall", "wall", "plate", "patch")), .02); k.bolts([(x + w / 2 + s * (w / 2 - .08), .985, z) for s in (-1, 1) for z in (.2, h - .15)], .025, axis=(0, 1, 0)); x += w
    x = -1.
    while x < .99:
        w = min(r.choice((.6, .9, 1.1)), 1 - x); w = 1 - x if 1 - x - w < .35 else w; k.box((x + w / 2, .42, H - .02 + r.uniform(0, .04)), (w - .03, .86, .08), top if r.random() < .7 else "patch", .02); x += w
    k.tube([(-1, .88, H + .06), (1, .88, H + .06)], .045, "gun", 8)  # rail along the edge where bullets bounce
    for i in range(spikes):
        x = -.85 + i * 1.7 / max(1, spikes - 1); k.limb((x, .84, H), (x + r.uniform(-.06, .06), 1.02, H + .42), [(0, .045, .045), (1, .006, .006)], "gun", 6)


WALL = dict(kind="structure", solid=[(0, .5, 2, 1.)])
def wall(name, title, notes=""): return prop(name, title, notes=notes, **WALL)


@wall("wall_scrap", "Scrap wall")
def _(k, r, root):
    body(k, r); k.box((-.35, .985, 1.2), (.5, .02, .30), "dazzle", .004); k.tube([(-1, .30, H + .06), (-.4, .22, H + .08), (.3, .36, H + .06), (1, .30, H + .06)], .045, "rubber", 7)


@wall("wall_spikes", "Spiked wall")
def _(k, r, root):
    body(k, r, spikes=7); k.box((0, .35, H + .08), (1.3, .5, .12), "dazzle", .02)


@wall("wall_banner", "Wall with a banner", "The cloth hangs over the top, so it shows from above.")
def _(k, r, root):
    body(k, r); pts = [(.10, H + .06), (.5, H + .10), (.90, H + .13), (1.03, H + .02), (1.05, 1.4), (1.04, .75)]; bm = bmesh.new(); rows = []
    for j, (y, z) in enumerate(pts): rows.append([bm.verts.new((x * (.62 - .02 * j), y + .025 * math.sin(i * 1.7 + j), z + (.02 * math.cos(i * 1.7) if j < 3 else 0) - (.16 * (i % 2) if j == 5 else 0))) for i, x in enumerate([-1 + q * .25 for q in range(9)])])
    for a, b in zip(rows, rows[1:]):
        for i in range(8): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.02); k.add(bm, "oxblood", smooth=70)
    k.tube([(-.75, .12, H + .10), (.75, .12, H + .10)], .04, "gun", 7)
    k.box((0, .50, H + .145), (.42, .34, .02), "chalk", .004, top=(.9, .9)); [k.box((s * .10, .53, H + .16), (.10, .10, .015), "rubber", .003) for s in (-1, 1)]; k.box((0, .30, H + .145), (.24, .14, .02), "chalk", .004)
    k.box((0, 1.075, 1.45), (.44, .02, .40), "chalk", .004); [k.box((s * .11, 1.09, 1.48), (.11, .015, .11), "rubber", .003) for s in (-1, 1)]; k.box((0, 1.075, 1.18), (.26, .02, .18), "chalk", .004)


@wall("wall_trophies", "Wall with robot heads", "Trophies from the ship's own robots.")
def _(k, r, root):
    body(k, r)
    for i, x in enumerate((-.62, .05, .66)):
        z = H + (.55, .75, .5)[i]; k.rod((x, .55, H), (x, .55, z), .03, "gun", 7); t = r.uniform(-.5, .5); c = V((x, .55, z + .10)); k.box(c, (.34, .32, .24), "robot", .05, t, ("X", .2), top=(.85, .85)); f = V((-math.sin(t), math.cos(t), 0)); k.box(c + f * .16, (.24, .05, .08), "rubber", .01, t)
        for j in range(3): k.tube([c + V((j * .06 - .06, 0, -.1)), c + V((j * .10 - .1, .08, -.28)), c + V((j * .12 - .12, .05, -.42))], .014, ("rubber", "brass", "oxblood")[j], 5)
    k.tube([(-.9, .95, 1.6), (-.3, 1.05, 1.35), (.3, 1.05, 1.38), (.9, .95, 1.62)], .03, "gun", 6)


@wall("wall_guns", "Wall with a gun rack")
def _(k, r, root):
    body(k, r); k.box((0, 1.0, .75), (1.6, .10, .10), "leather", .02); k.box((0, 1.0, 1.45), (1.6, .10, .08), "leather", .02)
    for i in range(5): x = -.64 + i * .32; k.rod((x, 1.06, .95), (x + .03, 1.04, 1.85), .03, "gun", 8); k.box((x, 1.06, .72), (.07, .07, .42), "leather", .02); k.box((x, 1.06, 1.02), (.08, .08, .26), "gun", .015)
    for s in (-1, 1): k.box((s * .48, .42, H + .16), (.72, .46, .26), "leather", .03); k.box((s * .48, .42, H + .30), (.74, .10, .03), "chalk", .006); k.box((s * .48, .42, H + .16), (.06, .48, .28), "gun", .01)


@prop("wall_corner", "Corner tower", "structure", "1 m square, for the arena's outer corners. A lamp stands on top.", solid=(1, 1))
def _(k, r, root):
    k.box((0, 0, 1.1), (1.0, 1.0, 2.2), "wall", .05); k.box((0, 0, 2.24), (1.14, 1.14, .12), "plate", .03); [k.box((x * .5, y * .5, 1.1), (.14, .14, 2.24), "gun", .02) for x in (-1, 1) for y in (-1, 1)]
    k.rod((0, 0, 2.3), (0, 0, 2.75), .05, "gun", 8); k.box((0, 0, 2.82), (.62, .30, .30), "plate", .04); [k.lathe((x, 0, 2.95), [(.115, 0), (.115, .04), (.10, .05)], "gun", 12) for x in (-.15, .15)]; [k.lathe((x, 0, 2.99), [(.085, 0), (.085, .012)], "glint", 12) for x in (-.15, .15)]


@prop("boarding_pod", "Boarding pod", "structure", "6 m wide, in place of three walls. The raiders cut their way in with it. The ramp lies on the floor and blocks nothing.", solid=[(0, .5, 6, 1.)])
def _(k, r, root):
    k.box((0, .40, 1.0), (6, .7, 1.98), "under", 0)
    for s in (-1, 1): k.box((s * 2.42, .5, 1.0), (1.16, .98, 2.04), "wall", .04); k.box((s * 2.42, .5, 2.06), (.8, .6, .08), "dazzle", .02); k.box((s * 1.78, .6, 1.05), (.22, 1.1, 2.3), "gun", .04, 0, ("Y", s * .10))
    for i in range(9):  # torn hull bent outwards round the hole
        t = math.pi * (i + .5) / 9; c = V((1.75 * math.cos(t), 1.02, .35 + 1.75 * math.sin(t))); k.box(c, (.42, .05, .34), "wall", .01, 0, ("Y", -t + math.pi / 2))
    # the pod behind the wall, a stubby armoured drum with teeth
    k.tube([(0, .75, .75), (0, -2.6, .75)], 1.45, "plate", 20); k.tube([(0, .35, .75), (0, .15, .75)], 1.58, "chalk", 20); k.tube([(0, -.9, .75), (0, -1.1, .75)], 1.56, "gun", 20); k.tube([(0, -2.4, .75), (0, -2.7, .75)], 1.56, "chalk", 20)
    k.box((0, -.42, 2.19), (.9, .7, .08), "dazzle", .02); k.box((0, -1.75, 2.18), (.7, .8, .12), "patch", .03); k.lathe((0, -1.75, 2.24), [(.26, 0), (.26, .06), (.18, .10)], "gun", 14)
    for i in range(12): t = i * math.tau / 12; c = V((1.42 * math.cos(t), .78, .75 + 1.42 * math.sin(t))); k.limb(c, c + V((0, .36, 0)), [(0, .09, .09), (1, .01, .01)], "gun", 6)
    k.tube([(0, .74, .75), (0, .80, .75)], 1.25, "rubber", 20); k.box((0, 1.65, .05), (1.9, 1.7, .08), "patch", .02, 0, ("X", -.03)); [k.box((0, 1.0 + i * .28, .10), (1.7, .06, .04), "gun", .01) for i in range(6)]
    for s in (-1, 1): k.box((s * .92, 1.65, .10), (.08, 1.6, .06), "chalk", .01)


# ------------------------------------------------------------------ cover and clutter
@prop("cover_loot", "Stolen cargo", notes="2.5 m square cover.", solid=(2.5, 2.5))
def _(k, r, root):
    k.box((-.60, .30, .70), (1.24, 1.84, 1.38), "wall", .04); k.box((.64, .62, .70), (1.16, 1.20, 1.38), "patch", .04); k.box((.60, -.62, .46), (1.22, 1.20, .92), "leather", .04); k.box((-.62, -.95, .45), (1.2, .56, .90), "plate", .04)
    k.box((-.55, .42, 1.68), (1.1, 1.3, .60), "leather", .04); k.box((.66, .60, 1.62), (.94, .94, .50), "wall", .04); k.box((-.55, .42, 2.0), (.16, 1.34, .04), "gun", .01); k.box((-.55, .42, 2.0), (1.14, .12, .04), "gun", .01)
    k.box((.66, .60, 1.885), (.70, .70, .03), "dazzle", .006); k.box((.60, -.62, .935), (.60, .60, .03), "chalk", .006); [k.box((.60 + s * .13, -.56, .955), (.13, .13, .02), "rubber", .003) for s in (-1, 1)]; k.box((.60, -.80, .955), (.05, .14, .02), "rubber", .002)
    for x, y, z in ((-1.18, -.6, .7), (0.02, -.32, .7), (-1.18, 1.18, .7), (1.2, .04, .7), (1.2, 1.18, .7)): k.box((x, y, z), (.09, .09, 1.42), "gun", .012)
    for i in range(3): k.lathe((-1.0 + i * .26, -.95, .9), [(.10, 0), (.11, .03), (.11, .30), (.06, .38), (.01, .42)], "brass", 10)
    k.tube([(-1.22, .9, 1.2), (-.55, .95, 2.04), (.05, .9, 1.45), (.66, 1.0, 1.92), (1.24, .95, 1.1)], .03, "sack", 6); k.tube([(-1.22, -.1, 1.2), (-.55, -.05, 2.04), (.05, -.1, 1.42), (.10, -.4, 1.0)], .03, "sack", 6)
    k.tube([(-1.24, -1.24, .06), (1.24, -1.24, .06), (1.24, 1.24, .06), (-1.24, 1.24, .06)], 0, "gun", closed=True, box=(.06, .12))


@prop("cover_barricade", "Barricade", notes="4 x 1.5 m cover of hull plates and sandbags.", solid=(4.0, 1.5))
def _(k, r, root):
    for s in (-1, 1):
        x = -1.98
        while x < 1.9:
            w = min(r.choice((.6, .8, 1.0)), 1.98 - x); w = 1.98 - x if 1.98 - x - w < .35 else w; h = r.uniform(1.75, 2.0); k.box((x + w / 2, s * .68, h / 2), (w - .02, .10, h), r.choice(("wall", "dazzle", "plate", "patch")), .02); k.bolts([(x + w / 2 + q * (w / 2 - .09), s * .735, z) for q in (-1, 1) for z in (.25, h - .2)], .028, axis=(0, s, 0)); x += w
    for s in (-1, 1): k.box((s * 1.94, 0, .92), (.10, 1.4, 1.84), "wall", .02)
    k.box((0, 0, .8), (3.8, 1.3, 1.6), "under", 0)
    for row, n in ((-.38, 8), (0, 7), (.38, 8)):  # sandbags packed along the top
        for i in range(n): k.ball((-1.62 + (3.24 / (n - 1)) * i * (1 if n == 8 else .92) + (.13 if n == 7 else 0), row + r.uniform(-.03, .03), 1.68 + r.uniform(0, .05)), (.27, .20, .14), "sack", ("Z", r.uniform(-.25, .25)), 1)
    for i in range(6): x = -1.6 + i * .64; k.limb((x, .60, 1.5), (x + r.uniform(-.1, .1), .74, 2.25), [(0, .05, .05), (1, .006, .006)], "gun", 6)
    k.rod((-1.0, .0, 1.8), (-1.0, .0, 2.5), .03, "gun", 7); k.prism([(-1.0, -.02), (-.25, -.10), (-.45, .06), (-.22, .20), (-1.0, .16)], 2.30, 2.32, "oxblood", 0)


@prop("shell_casings", "Spent casings", notes="Flat litter.")
def _(k, r, root):
    for i in range(34): c = V((r.gauss(0, .42), r.gauss(0, .32), .025)); a = r.random() * 6.3; d = V((math.cos(a), math.sin(a), 0)) * .055; k.rod(c - d, c + d, .022, "leather", 6)
    for i in range(3): k.box((r.gauss(0, .5), r.gauss(0, .4), .02), (.26, .14, .03), "plate", .006, r.random() * 6)


@prop("oil_stain", "Oil and drag marks", notes="Flat litter.", ground=False)
def _(k, r, root):
    for i in range(5):
        c = V((r.gauss(0, .45), r.gauss(0, .3), 0)); n = 14; q = r.uniform(.2, .55); k.flat([(c.x + q * r.uniform(.75, 1.2) * math.cos(t), c.y + q * .7 * r.uniform(.75, 1.2) * math.sin(t), 0) for t in [j * math.tau / n for j in range(n)]], .004 + i * .001, "rubber")


@prop("ammo_pile", "Ammunition", notes="Low, 0.5 m. Put it against a wall.")
def _(k, r, root):
    for x, y, t, m in ((-.4, .1, .1, "leather"), (.35, .15, -.15, "plate"), (.0, -.35, .4, "leather")): k.box((x, y, .17), (.62, .36, .34), m, .03, t); k.box((x, y, .345), (.44, .10, .02), "chalk", .004, t)
    for i in range(5): k.lathe((-.75 + i * .16, -.45 + .05 * (i % 2), 0), [(.07, 0), (.075, .02), (.075, .32), (.04, .42), (.008, .46)], "brass" if i % 2 else "chalk", 9)


# floor_mark is modelled as seen by the camera, which looks towards +Y here; the rest face +Y
bpy.context.view_layer.update()
drop_hidden([m[0] for m in made if m[1] not in ("floor_mark", "oil_stain")])
bake("raider_props", [m[0] for m in made], 2048 if QUICK else 4096, ground=[m[0] for m in made if m[6]], sizes={"under": .25, "rubber": .5})
for root, name, title, kind, notes, solid, _g in made: save(root, name, "raider_props", title, kind, notes, solid)
