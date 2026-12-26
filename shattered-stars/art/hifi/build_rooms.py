"""Models the two sample areas and bakes their lighting.

  blender -b --factory-startup -P art/hifi/build_rooms.py -- [reliquary] [slagworks] [quick]

Writes models/<room>.glb, textures/<room>_light.png (the baked light) and models/<room>.json
(lamp positions, for highlights and character lighting in Godot).
"""
import sys; sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from kit import *

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
QUICK = "quick" in args
lamps = []


def lamp(at, colour, watts, radius=.2, live=True):
    d = bpy.data.lights.new("Lamp", "POINT"); d.color, d.energy, d.shadow_soft_size = colour, watts, radius
    o = bpy.data.objects.new("Lamp", d); o.location = at; bpy.context.scene.collection.objects.link(o)
    if live:
        lamps.append(dict(at=[at[0], at[2], -at[1]], colour=list(colour), watts=watts))


def panel_light(at, size, colour, watts, turn=(0, 0, 0)):
    d = bpy.data.lights.new("Sky", "AREA"); d.color, d.energy, d.shape, d.size, d.size_y = colour, watts, "RECTANGLE", *size
    o = bpy.data.objects.new("Sky", d); o.location = at; o.rotation_euler = turn; bpy.context.scene.collection.objects.link(o)


def edges(outline):
    """Each wall: start, direction along it, direction into the room, length."""
    for a, b in zip(outline, outline[1:] + outline[:1]):
        a, b = Vector(a), Vector(b); d = (b - a); n = d.length; d /= n
        yield a, d, Vector((-d.y, d.x)), n


def spot(a, d, inn, along, off, z):
    p = a + d * along + inn * off
    return Vector((p.x, p.y, z))


# ------------------------------------------------------------------ Star reliquary
def lancet(cx, half, foot, spring, n=9):
    """Points of a pointed arch, in (across, up)."""
    r = half * 2; pts = [(-half, foot), (-half, spring)]
    top = math.acos(half / r)
    pts += [(half - r * math.cos(top * i / n), spring + r * math.sin(top * i / n)) for i in range(1, n + 1)]
    return [(cx + x, z) for x, z in pts] + [(cx - x, z) for x, z in reversed(pts[:-1])]


def reliquary():
    k = Kit(); rnd = random.Random(4)
    glow("void", (0, 0, 0), 0); glow("candle", (1, .55, .2), 26); glow("star", (.72, .82, 1), 7); glow("vial", (.35, 1, .6), 5)
    room = [(-5.5, -6), (5.5, -6), (7.5, -4), (7.5, -1.4), (16, -1.4), (16, 1.6), (7.5, 1.6), (7.5, 4), (5.5, 6), (2.4, 6), (2.4, 7.8), (1.2, 9.2),
            (-1.2, 9.2), (-2.4, 7.8), (-2.4, 6), (-5.5, 6), (-7.5, 4), (-7.5, 2.2), (-11, 2.2), (-11, 9), (-14, 9), (-14, -.8), (-7.5, -.8), (-7.5, -4)]
    H = 2.5
    k.flat(room, 0, "flagstone")
    k.sweep(room, [(-.02, 0), (-.02, .34), (0, .36)], "carved")
    k.sweep(room, [(0, .36), (.10, .46), (.10, 2.02), (.0, 2.10)], "ashlar")
    k.sweep(room, [(0, 2.10), (-.07, 2.14), (-.09, 2.24), (-.03, 2.30)], "bronze")
    k.sweep(room, [(-.03, 2.30), (-.10, 2.34), (-.10, H - .03), (-.07, H), (.42, H), (.45, H - .03), (.45, H - .3)], "stone")
    k.sweep(room, [(.45, H - .3), (.45, -1)], "void")
    for a, d, inn, n in edges(room):
        turn = math.atan2(d.y, d.x)
        if n < 1.7:
            continue
        bays = max(1, round(n / 2.1)); w = n / bays
        for i in range(bays + 1):  # clustered buttresses
            if (i in (0, bays)) and n < 2.5:
                continue
            s = min(max(i * w, .22), n - .22); p = spot(a, d, inn, s, .06, 0)
            k.box(p + Vector((0, 0, .26)), (.62, .46, .52), "carved", .03, turn)
            k.box(p + Vector((0, 0, 1.3)), (.36, .30, 2.1), "ashlar", .05, turn)
            for x in (-.17, .17):
                q = spot(a, d, inn, s + x, .24, 0); k.lathe(q, [(.075, .5), (.075, .56), (.05, .62), (.05, 2.0), (.07, 2.06), (.09, 2.2)], "stone", 10)
            k.box(p + Vector((0, 0, 2.36)), (.70, .54, .22), "carved", .04, turn)
            k.box(p + Vector((0, 0, 2.60)), (.46, .40, .30), "bronze", .05, turn, top=(.55, .5))
        for i in range(bays):
            c = (i + .5) * w
            if w < 1.5 or n < 2:
                continue
            for x, half, spring in ((0, .27, 1.35), (-.42, .15, 1.15), (.42, .15, 1.15)) if w > 1.8 else ((0, .27, 1.35),):
                arch = lancet(c + x, half, .62, spring)
                bm = bmesh.new(); f = bm.faces.new([bm.verts.new(spot(a, d, inn, s, -.035, z)) for s, z in arch]); f.normal_update()
                if f.normal.dot(Vector((*inn, 0))) < 0:
                    f.normal_flip()
                k.add_flat(bm, "glass")
                k.tube([spot(a, d, inn, s, .0, z) for s, z in arch], 0, "bronze", closed=True, box=(.055, .11))
            k.box(spot(a, d, inn, c, .06, .56), (min(w * .62, 1.3), .22, .09), "carved", .02, turn)

    def column(x, y):
        k.prism([(x + .62 * math.cos(t), y + .62 * math.sin(t)) for t in [math.pi / 8 + i * math.pi / 4 for i in range(8)]], 0, .16, "carved", .03)
        k.lathe((x, y, 0), [(.52, .16), (.54, .22), (.50, .30), (.42, .34), (.44, .40), (.36, .46)], "stone", 24)
        k.lathe((x, y, 0), [(.27, .44), (.27, 2.0)], "stone", 20)
        for i in range(8):
            t = i * math.pi / 4; k.lathe((x + .29 * math.cos(t), y + .29 * math.sin(t), 0), [(.075, .44), (.075, 2.0)], "stone", 10)
        for z in (.9, 1.55):
            k.lathe((x, y, 0), [(.36, z), (.39, z + .03), (.39, z + .08), (.36, z + .11)], "bronze", 24)
        k.lathe((x, y, 0), [(.36, 1.98), (.40, 2.03), (.40, 2.10), (.50, 2.26), (.56, 2.30), (.56, 2.44)], "carved", 8, math.pi / 8)
        k.lathe((x, y, 0), [(.42, 2.44), (.40, 2.50), (.10, 2.62)], "bronze", 8, math.pi / 8)
    for x, y in ((-4.6, 2.9), (4.6, 2.9), (4.6, -3.0)):
        column(x, y)
    # the fourth one has fallen
    k.prism([(-4.6 + .62 * math.cos(t), -3 + .62 * math.sin(t)) for t in [math.pi / 8 + i * math.pi / 4 for i in range(8)]], 0, .16, "carved", .03)
    k.lathe((-4.6, -3, 0), [(.52, .16), (.54, .22), (.50, .30), (.42, .34), (.36, .46), (.33, .62), (.22, .74), (.05, .70)], "stone", 14)
    for i, (x, y, l) in enumerate(((-3.7, -3.5, .9), (-2.7, -4.05, .75))):
        d = Vector((.87, -.45, 0)); c = Vector((x, y, .33)); k.tube([c - d * l / 2, c + d * l / 2], .33, "stone", 14)
    for i in range(46):
        t = rnd.uniform(0, 1); s = rnd.choice((.05, .07, .1, .16)); k.rock((-4.3 + t * 3.2 + rnd.gauss(0, .45), -3.2 - t * 1.3 + rnd.gauss(0, .45), s * .45), s, "stone", i)

    # the shattered star, bronze laid into the floor
    for i in range(12):
        t = i * math.tau / 12 + .12; long = (2.55, 1.5, 1.95)[i % 3]; w = (.17, .10, .13)[i % 3]; f = Vector((math.cos(t), math.sin(t))); s = Vector((-f.y, f.x)); g = .42 + .12 * (i % 2)
        k.prism([f * g, f * (g + (long - g) * .3) - s * w, f * long, f * (g + (long - g) * .3) + s * w], -.02, .012, "bronze", .006, 1)
    for r in (2.75, 2.95):
        for i in range(24):
            if i % 8 != 5:
                a0, a1 = i * math.tau / 24 + .02, (i + 1) * math.tau / 24 - .02; R = r + .07
                k.prism([(r * math.cos(a0), r * math.sin(a0)), (R * math.cos(a0), R * math.sin(a0)), (R * math.cos(a1), R * math.sin(a1)), (r * math.cos(a1), r * math.sin(a1))], -.02, .010, "bronze", .004, 1)

    def tomb(x, y, turn, broken=False):
        R = Matrix.Rotation(turn, 3, "Z"); at = lambda *p: Vector((x, y, 0)) + R @ Vector(p)
        k.box(at(0, 0, .09), (2.5, 1.3, .18), "stone", .03, turn); k.box(at(0, 0, .24), (2.3, 1.1, .14), "carved", .04, turn)
        k.box(at(0, 0, .56), (2.1, .92, .56), "carved", .02, turn)
        for sx in (-1, 1):
            for sy in (-1, 1):
                k.box(at(sx * 1.05, sy * .46, .56), (.16, .16, .62), "stone", .03, turn)
        if broken:
            k.box(at(-.45, .05, .93), (1.25, 1.12, .16), "stone", .04, turn + .1); k.box(at(.85, .55, .55), (.95, 1.0, .15), "stone", .04, turn - .2, ("X", .9))
            k.box(at(.6, 0, .80), (.75, .7, .06), "iron", .01, turn)
            return
        k.box(at(0, 0, .93), (2.36, 1.16, .16), "stone", .045, turn); k.box(at(0, 0, 1.03), (2.1, .9, .06), "carved", .02, turn)
        # a knight in stone, asleep on the lid
        k.box(at(-.1, 0, 1.15), (.75, .42, .2), "stone", .08, turn, segments=3); k.box(at(.52, .1, 1.12), (.75, .16, .15), "stone", .06, turn); k.box(at(.52, -.1, 1.12), (.75, .16, .15), "stone", .06, turn)
        k.lathe(at(-.66, 0, 1.05), [(.10, 0), (.14, .06), (.14, .15), (.08, .23), (.02, .25)], "stone", 12); k.box(at(-.68, 0, 1.08), (.34, .46, .08), "stone", .03, turn)
        k.box(at(.18, 0, 1.27), (1.15, .05, .04), "bronze", .01, turn); k.box(at(-.2, 0, 1.27), (.05, .3, .04), "bronze", .01, turn)
    tomb(2.3, -3.6, .06); tomb(-2.5, 3.5, -.05, True)

    # apse: steps, altar and the star itself
    for i, (g, z) in enumerate(((0, .14), (.4, .28), (.8, .42))):
        k.prism([(-2.36, 6.2 + g), (2.36, 6.2 + g), (2.36, 7.8), (1.18, 9.16), (-1.18, 9.16), (-2.36, 7.8)], 0 if not i else z - .16, z, "ashlar", .025)
    k.lathe((0, 7.9, .42), [(.62, 0), (.62, .1), (.44, .18), (.36, .5), (.46, .62), (.58, .68), (.58, .78)], "carved", 8, math.pi / 8)
    k.lathe((0, 7.9, 1.2), [(.30, 0), (.34, .05), (.16, .12), (.10, .2)], "bronze", 16)
    for i in range(5):
        t = i * math.tau / 5; k.tube([(.12 * math.cos(t), 7.9 + .12 * math.sin(t), 1.34), (.42 * math.cos(t), 7.9 + .42 * math.sin(t), 1.55), (.40 * math.cos(t), 7.9 + .40 * math.sin(t), 1.95), (.22 * math.cos(t), 7.9 + .22 * math.sin(t), 2.2)], .025, "bronze", 6)
    for i in range(9):
        r = random.Random(i + 30); v = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1.2))).normalized(); s = v.orthogonal().normalized(); u = v.cross(s); long = r.uniform(.2, .42); bm = bmesh.new()
        tip, tail = bm.verts.new(v * long), bm.verts.new(-v * .06); ring = [bm.verts.new(v * .1 + s * .05 * math.cos(q) + u * .05 * math.sin(q)) for q in (0, 1.57, 3.14, 4.71)]
        for a, b in zip(ring, ring[1:] + ring[:1]):
            bm.faces.new((a, b, tip)); bm.faces.new((b, a, tail))
        k.add(bm, "star", at=Matrix.Translation((0, 7.9, 1.78)))
    lamp((0, 7.9, 1.9), (.66, .78, 1), 190, .25)

    def candles(x, y, z=0., n=7, seed=0):
        r = random.Random(seed)
        for i in range(n):
            a, q, h = r.random() * 6.3, r.uniform(.03, .3), r.uniform(.08, .34); p = (x + q * math.cos(a), y + q * math.sin(a), z)
            k.lathe(p, [(.055, 0), (.045, .015), (.034, .03), (.034, h), (.02, h + .008)], "bone", 8); k.lathe((p[0], p[1], z + h + .01), [(.004, 0), (.016, .025), (.012, .05), (.001, .085)], "candle", 6)
        lamp((x, y, z + .62), (1, .50, .19), 58, .08)
    for i, c in enumerate(((-1.6, 6.45, .14), (1.7, 6.5, .14), (6.7, -3.6, 0), (-6.6, -3.5, 0), (-6.6, 3.3, 0), (6.7, 3.4, 0), (3.4, -3.6, 1.05), (12.6, 1.15, 0), (-13.4, .0, 0), (-11.6, 6.4, 0))):
        candles(*c, seed=i)

    # hallways: ribs across the floor, a sealed door, a dead end
    for x in (9.4, 11.6, 13.8):
        k.box((x, .1, .012), (.34, 3.0, .05), "carved", .01)
    for y in (4.0, 6.2):
        k.box((-12.5, y, .012), (3.0, .34, .05), "carved", .01)
    for y0, s in ((-.62, -1), (.82, 1)):  # bronze double door at the east end
        k.box((15.9, y0, 1.1), (.16, 1.4, 2.2), "bronze", .03)
        for z in (.45, 1.1, 1.75):
            k.box((15.8, y0, z), (.08, 1.05, .46), "carved", .03)
        k.lathe((15.74, .1 + s * .22, 1.1), [(.02, -.12), (.05, -.08), (.05, .08), (.02, .12)], "bronze", 8)
    for x, y, r, s in ((-13.3, 8.2, .32, 1), (-12.6, 8.45, .26, 2), (8.3, -1.0, .24, 3), (-6.9, -.2, .22, 4)):  # urns
        k.lathe((x, y, 0), [(r * .5, 0), (r * .55, .04), (r * .35, .08), (r, .42), (r * .95, .62), (r * .45, .78), (r * .5, .84), (r * .62, .87)], "bronze", 18)
    for i in range(26):
        s = rnd.choice((.03, .05, .08)); a = rnd.choice(((7.0, -3.3), (-13.5, 7.5), (14.9, 1.2), (-6.9, 3.6), (2.0, 5.6))); k.rock((a[0] + rnd.gauss(0, .35), a[1] + rnd.gauss(0, .35), s * .4), s, "ashlar", 100 + i)
    items(k, [("health", 5.9, 1.0), ("ammo", -.6, -4.9), ("weapon", -12.5, 7.3), ("health", 11.6, -.7), ("ammo", -9.5, .4)])
    panel_light((0, -1, 9), (20, 12), (.80, .82, 1), 210); panel_light((-12, 4, 7), (3, 10), (.80, .82, 1), 38); panel_light((12, 0, 7), (8, 3), (.80, .82, 1), 38)
    return k, 9.


# ------------------------------------------------------------------ Slagworks
def slagworks():
    k = Kit(); rnd = random.Random(9)
    glow("lamp", (1, .72, .42), 12); glow("screen", (1, .45, .12), 3.5); glow("vial", (.35, 1, .6), 5); glow("star", (.72, .82, 1), 7)
    room = [(-8, -6), (2.9, -6), (2.9, -7), (5.1, -7), (5.1, -6), (8, -6), (9.2, -4.8), (9.2, -.4), (15, -.4), (15, 2.6), (9.2, 2.6), (9.2, 4.4), (7.6, 6), (5.1, 6), (5.1, 7),
            (2.9, 7), (2.9, 6), (-.6, 6), (-.6, 12), (-3.8, 12), (-3.8, 6), (-6.4, 6), (-8, 4.4), (-8, 1.2), (-13.5, 1.2), (-13.5, -2), (-8, -2)]
    H = 2.4; cx0, cx1 = 3.05, 4.95
    west = [(-8, -6), (cx0, -6), (cx0, 6), (-.6, 6), (-.6, 12), (-3.8, 12), (-3.8, 6), (-6.4, 6), (-8, 4.4), (-8, 1.2), (-13.5, 1.2), (-13.5, -2), (-8, -2)]
    east = [(cx1, -6), (8, -6), (9.2, -4.8), (9.2, -.4), (15, -.4), (15, 2.6), (9.2, 2.6), (9.2, 4.4), (7.6, 6), (cx1, 6)]
    k.flat(west, 0, "deck"); k.flat(east, 0, "deck")
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=2, y_segments=14, size=1)
    bm.transform(Matrix.Translation((4, 0, -.55)) @ Matrix.Diagonal((1.05, 7, 1, 1))); k.add_flat(bm, "slag")
    for x, s in ((cx0, 1), (cx1, -1)):
        k.box((x + s * .02, 0, -.4), (.10, 14, .8), "iron", .02); k.box((x - s * .16, 0, .03), (.36, 12, .07), "hazard", .015)
        k.box((x - s * .0, 0, .06), (.12, 12, .14), "iron", .03)
    for y, w in ((-2.6, 2.0), (3.2, 1.5)):  # bridges
        k.box((4, y, .045), (2.5, w, .08), "grate", .01)
        for s in (-1, 1):
            k.box((4, y + s * w / 2, .07), (2.6, .12, .16), "iron", .03)
            for x in (2.95, 4, 5.05):
                k.box((x, y + s * w / 2, .5), (.07, .07, .9), "iron", .015)
            k.tube([(2.95, y + s * w / 2, .95), (5.05, y + s * w / 2, .95)], .035, "iron", 8); k.tube([(2.95, y + s * w / 2, .55), (5.05, y + s * w / 2, .55)], .022, "iron", 8)
    k.sweep(room, [(-.04, -.9), (-.04, .3), (.0, .36)], "iron")
    k.sweep(room, [(0, .36), (.08, .42), (.08, 1.9), (0, 1.98)], "panel")
    k.sweep(room, [(0, 1.98), (-.10, 2.02), (-.10, 2.2), (.02, 2.26), (.02, H), (1.3, H), (1.3, -1)], "iron")
    for ei, (a, d, inn, n) in enumerate(edges(room)):
        if n < 1.7:
            continue
        turn = math.atan2(d.y, d.x); bays = max(1, round(n / 2.4)); w = n / bays
        for i in range(bays + 1):  # girders
            if n < 2.5 and i in (0, bays):
                continue
            s = min(max(i * w, .2), n - .2)
            for x, dep, wide in ((0, .16, .10), (-.15, .05, .06), (.15, .05, .06)):
                k.box(spot(a, d, inn, s + x, .06 + dep / 2, 1.2), (wide, .16 + dep, 2.5), "iron", .015, turn)
            k.box(spot(a, d, inn, s, .2, .16), (.56, .44, .32), "iron", .04, turn); k.box(spot(a, d, inn, s, .12, 2.46), (.60, .5, .16), "iron", .03, turn)
        for i in range(bays):
            c = (i + .5) * w; kind = (i * 3 + ei) % 4
            if kind == 0:  # caged lamp
                k.box(spot(a, d, inn, c, .06, 1.62), (.62, .12, .26), "iron", .03, turn); k.box(spot(a, d, inn, c, .15, 1.62), (.48, .08, .12), "lamp", .03, turn)
                for x in (-.18, 0, .18):
                    k.box(spot(a, d, inn, c + x, .21, 1.62), (.02, .04, .2), "iron", .005, turn)
                p = spot(a, d, inn, c, .55, 1.6); lamp(p, (1, .66, .36), 38, .15)
            elif kind == 1:  # vertical pipes with valves
                for x, r in ((-.4, .09), (-.15, .06), (.02, .06), (.32, .12)):
                    k.tube([spot(a, d, inn, c + x, .16, .0), spot(a, d, inn, c + x, .16, 2.3)], r, "iron", 12)
                    for z in (.6, 1.5):
                        q = spot(a, d, inn, c + x, .16, z); k.lathe(q, [(r * 1.3, 0), (r * 1.3, .07)], "iron", 12)
            elif kind == 2:  # vent hood
                k.box(spot(a, d, inn, c, .1, 1.05), (1.2, .22, .9), "panel", .04, turn)
                for z in (.78, .93, 1.08, 1.23):
                    k.box(spot(a, d, inn, c, .22, z), (.95, .10, .05), "iron", .01, turn, ("X", .5))
        if n > 3:  # long pipes near the top
            for z, r in ((2.08, .085), (1.86, .05)):
                k.tube([spot(a, d, inn, .3, .30, z), spot(a, d, inn, n - .3, .30, z)], r, "iron", 12)
                for i in range(int(n / 1.1)):
                    q = spot(a, d, inn, .7 + i * 1.1, .30, z); k.tube([q - Vector((*d, 0)) * .04, q + Vector((*d, 0)) * .04], r * 1.35, "iron", 12)

    # the smelter
    c = (-5.2, 3.3)
    k.lathe((*c, 0), [(1.75, 0), (1.75, .22), (1.55, .32), (1.45, .5), (1.45, 1.7), (1.30, 1.95), (.9, 2.3), (.72, 2.45), (.72, 2.9), (.82, 2.95), (.82, 3.05), (.60, 3.06), (.60, 2.85)], "iron", 28)
    for z in (.62, 1.18, 1.66):
        k.lathe((*c, 0), [(1.46, z), (1.53, z + .02), (1.53, z + .10), (1.46, z + .12)], "iron", 28)
    for i in range(12):
        t = i * math.tau / 12 + .13; f = Vector((math.cos(t), math.sin(t)))
        k.box((c[0] + f.x * 1.52, c[1] + f.y * 1.52, .95), (.10, .12, 1.4), "iron", .02, t)
        if i in (7, 8, 9, 10, 11, 0):
            t += math.pi / 12; f = Vector((math.cos(t), math.sin(t))); k.box((c[0] + f.x * 1.43, c[1] + f.y * 1.43, .92), (.10, .5, .3), "slag", .01, t); k.box((c[0] + f.x * 1.50, c[1] + f.y * 1.50, 1.10), (.14, .62, .05), "iron", .01, t); k.box((c[0] + f.x * 1.50, c[1] + f.y * 1.50, .74), (.14, .62, .05), "iron", .01, t)
    k.lathe((*c, 0), [(.58, 2.8), (.58, 2.84)], "slag", 20); lamp((c[0] + 1.3, c[1] - 2.0, .9), (1, .36, .08), 95, .4)
    k.tube([(-4.0, 4.2, 1.9), (-3.0, 5.0, 1.9), (-3.0, 5.9, 1.9)], .2, "iron", 14); k.tube([(-3.7, 3.0, .35), (-1.0, 3.0, .35), (1.4, 4.6, .35), (2.9, 4.6, .35), (3.3, 4.6, -.1)], .15, "iron", 12)
    for y in range(3):
        k.box((-2.8 + y * 1.0, 3.0, .12), (.2, .42, .24), "iron", .03)

    def crate(x, y, z, s, turn):
        R = Matrix.Rotation(turn, 3, "Z"); at = lambda *p: Vector((x, y, z + s / 2)) + R @ (Vector(p) * s)
        k.box(at(0, 0, 0), (s * .92,) * 3, "panel", .02, turn)
        for a in (-1, 1):
            for b in (-1, 1):
                k.box(at(a * .45, b * .45, 0), (s * .12, s * .12, s), "iron", .015, turn)
                k.box(at(0, a * .45, b * .45), (s, s * .10, s * .10), "iron", .012, turn); k.box(at(a * .45, 0, b * .45), (s * .10, s, s * .10), "iron", .012, turn)
        k.box(at(0, 0, .47), (s * .5, s * .16, s * .06), "hazard", .01, turn)
    for q in ((-.2, -3.6, 0, 1.15, .1), (.95, -3.9, 0, .95, -.2), (.0, -3.6, 1.15, .75, .5), (6.9, 1.2, 0, 1.1, .15), (7.0, 4.6, 0, 1.2, .7), (-6.9, -5.0, 0, 1.2, .05), (-6.8, -3.8, 0, .9, .3), (-2.9, 10.8, 0, 1.1, .2), (7.9, -4.6, 0, 1.1, .75)):
        crate(*q)

    def barrel(x, y, tip=None):
        prof = [(.27, 0), (.30, .02), (.30, .28), (.325, .30), (.325, .33), (.30, .35), (.30, .60), (.325, .62), (.325, .65), (.30, .67), (.30, .92), (.31, .94), (.31, .96), (.27, .96), (.27, .93)]
        if tip is None:
            k.lathe((x, y, 0), prof, "panel", 20); k.lathe((x + .13, y, .93), [(.045, 0), (.045, .03)], "iron", 8)
        else:
            bm = bmesh.new(); d = Vector((math.cos(tip), math.sin(tip), 0)); k.tube([Vector((x, y, .3)) - d * .47, Vector((x, y, .3)) + d * .47], .3, "panel", 18)
            for q in (-.16, .16):
                k.tube([Vector((x, y, .3)) + d * (q - .02), Vector((x, y, .3)) + d * (q + .02)], .325, "iron", 18)
    for q in ((1.9, .8), (2.35, 1.35), (1.75, 1.55), (8.3, 3.6), (8.5, 2.95), (-7.3, .7), (-4.6, -5.3), (14.2, 2.0), (10.4, 0)):
        barrel(*q)
    barrel(-3.6, -4.9, .6)

    # control desk
    for i, y in enumerate((-3.2, -1.9)):
        k.box((8.3, y, .42), (.8, 1.2, .84), "panel", .04); k.box((8.15, y, .95), (.75, 1.14, .10), "iron", .03, 0, ("Y", -.35)); k.box((8.12, y - .15, 1.005), (.42, .6, .02), "screen", .005, 0, ("Y", -.35))
        for j in range(4):
            k.lathe((8.0 + .02 * j, y + .33 + .06 * (j % 2), .98 + .015 * j), [(.022, 0), (.022, .06), (.03, .07), (.03, .09)], "iron", 8)
        k.box((8.85, y, 1.5), (.12, 1.1, .7), "iron", .03); k.box((8.78, y, 1.5), (.03, .94, .54), "screen", .005)
    lamp((7.6, -2.5, 1.5), (1, .45, .14), 18, .3)
    # cables on the floor
    for s in range(5):
        r = random.Random(s + 70); y = -1.6 + s * .16; k.tube([(8.0 - i * .55, y + r.gauss(0, .10) + math.sin(i * .9 + s) * .16, .035) for i in range(6)], .032, "cloth", 6)
    # drain and blast doors
    k.box((-3.2, -.4, .008), (1.9, 1.9, .05), "grate", .01)
    for x, y, sx, sy in ((-3.2, -1.4, 2.1, .14), (-3.2, .6, 2.1, .14), (-4.2, -.4, .14, 2.1), (-2.2, -.4, .14, 2.1)):
        k.box((x, y, .02), (sx, sy, .08), "iron", .02)
    for s in (-1, 1):
        k.box((-13.4, -.4 + s * .78, 1.05), (.2, 1.5, 2.1), "panel", .04); k.box((-13.28, -.4 + s * .12, 1.05), (.12, .2, 2.0), "hazard", .02); k.box((14.9, 1.1 + s * .74, 1.05), (.2, 1.45, 2.1), "panel", .04); k.box((14.78, 1.1 + s * .12, 1.05), (.12, .2, 2.0), "hazard", .02)
        k.box((-2.2 + s * .8, 11.9, 1.05), (1.5, .2, 2.1), "panel", .04); k.box((-2.2 + s * .12, 11.78, 1.05), (.2, .12, 2.0), "hazard", .02)
    for x in (-9.2, -11.4):
        k.box((x, -.4, .015), (.3, 3.1, .05), "iron", .01)
    for y in (7.6, 9.8):
        k.box((-2.2, y, .015), (3.1, .3, .05), "iron", .01)
    for i in range(40):
        s = rnd.choice((.03, .04, .07)); a = rnd.choice(((-3.4, 3.8), (2.4, -5.3), (6.0, 5.2), (-7.2, -2.8), (0, -4.6))); k.rock((a[0] + rnd.gauss(0, .5), a[1] + rnd.gauss(0, .4), s * .4), s, "iron", 200 + i)
    items(k, [("health", 6.4, -4.9), ("ammo", 1.6, 4.9), ("weapon", -10.6, -.4), ("health", -2.2, 8.7), ("ammo", 12, 1.2)])
    for y in (-5, -1.5, 1, 5):
        lamp((4, y, .15), (1, .34, .07), 42, .5)
    panel_light((0, 0, 9), (20, 13), (1, .82, .66), 430); panel_light((-2, 9, 7), (3, 6), (1, .82, .66), 60); panel_light((12, 1, 7), (6, 3), (1, .82, .66), 60); panel_light((-11, -.4, 7), (5, 3), (1, .82, .66), 60)
    return k, 5.


# ------------------------------------------------------------------ pickups, the same in every dungeon
def items(k, places):
    for kind, x, y in places:
        k.lathe((x, y, 0), [(.42, 0), (.42, .05), (.36, .08), (.34, .14), (.26, .16)], "iron", 20)
        if kind == "health":  # a vial in a steel cage
            k.lathe((x, y, .16), [(.13, 0), (.13, .06)], "iron", 14); k.lathe((x, y, .22), [(.085, 0), (.10, .03), (.10, .26), (.085, .29)], "vial", 14); k.lathe((x, y, .51), [(.13, 0), (.13, .06), (.06, .08), (.06, .14)], "iron", 14)
            for i in range(4):
                t = i * math.pi / 2 + .4; k.box((x + .12 * math.cos(t), y + .12 * math.sin(t), .37), (.02, .035, .32), "iron", .004, t)
            lamp((x, y, .75), (.35, 1, .6), 5, .1)
        elif kind == "ammo":
            k.box((x, y, .32), (.52, .34, .30), "plate_blue", .025, .5); k.box((x, y, .48), (.54, .36, .05), "iron", .015, .5)
            for i in range(5):
                k.lathe((x - .16 + i * .08, y - .085 + i * .044, .5), [(.022, 0), (.022, .09), (.012, .12), (.003, .14)], "bronze", 8)
        else:
            z = .62; R = Matrix.Rotation(.6, 3, "Z"); at = lambda a, b, c: Vector((x, y, z)) + R @ Vector((a, b, c))
            k.box(at(-.1, 0, 0), (.62, .11, .16), "plate_pale", .025, .6); k.box(at(-.52, 0, -.03), (.3, .08, .15), "iron", .02, .6); k.box(at(-.18, 0, -.16), (.09, .07, .2), "iron", .015, .6); k.box(at(.08, 0, -.15), (.12, .08, .18), "plate_blue", .015, .6)
            k.tube([at(.2, 0, .02), at(.72, 0, .02)], .038, "iron", 10); k.tube([at(.6, 0, .02), at(.74, 0, .02)], .055, "iron", 10); k.box(at(-.05, 0, .11), (.26, .05, .05), "iron", .01, .6); k.box(at(.05, 0, .09), (.2, .03, .03), "star", .005, .6)
            lamp((x, y, 1.0), (.6, .75, 1), 8, .2)


def bake(ob, name, strength):
    """Bounced light, soft shadows and all, into one picture on a second set of texture coordinates."""
    size = 1024 if QUICK else 4096
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = 32 if QUICK else 700; s.cycles.max_bounces = 6
    p = bpy.context.preferences.addons["cycles"].preferences; p.compute_device_type = "OPTIX"; p.get_devices()
    for d in p.devices:
        d.use = d.type != "CPU"
    s.cycles.device = "GPU"
    w = bpy.data.worlds.new("W"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[1].default_value = 0
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    light = ob.data.uv_layers.new(name="Light"); ob.data.uv_layers.active = light
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.0008, area_weight=.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    img = bpy.data.images.new("light", size, size, float_buffer=True)
    for m in ob.data.materials:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img; m.node_tree.nodes.active = t
        for n in m.node_tree.nodes:
            if n.type == "BSDF_PRINCIPLED" and n.inputs["Emission Color"].is_linked:
                n.inputs["Emission Strength"].default_value = strength
    s.render.bake.margin = 6; s.render.bake.margin_type = "EXTEND"
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, use_clear=True)
    px = np.empty(size * size * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(size, size, 4)[::-1, :, :3]
    if not QUICK:  # light is soft, so half the size holds it
        px = px.reshape(size // 2, 2, size // 2, 2, 3).mean((1, 3))
    print("LIGHT", name, "median", np.median(px[px.sum(-1) > 0], axis=0), "99%", np.percentile(px, 99))
    from importlib import util
    spec = util.spec_from_file_location("materials", os.path.join(HERE, "materials.py")); mats = util.module_from_spec(spec); spec.loader.exec_module(mats)
    mats.write(name + "_light", (np.clip(px, 0, 4) / 4) ** (1 / 2.2))  # brightest value 4, stored the way screens store colour


for name in ("reliquary", "slagworks"):
    if name not in args and any(a in ("reliquary", "slagworks") for a in args):
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True); GLOWS.clear(); lamps.clear()
    kit, strength = globals()[name](); ob = kit.object(name)
    bake(ob, name, strength)
    ob.data.uv_layers.active_index = 0; ob.data.uv_layers[0].active_render = True
    export([ob], name)
    json.dump(lamps, open(os.path.join(MODELS, name + ".json"), "w"))
