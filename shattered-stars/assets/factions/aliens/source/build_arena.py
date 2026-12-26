"""What the aliens have grown over the arena: walls, cover and things on the floor.

  blender -b --factory-startup -P assets/factions/aliens/source/build_arena.py -- [quick]

A wall piece is 2 m wide. Its face is at y = 0 with the room at +Y (-Z in Godot), and it reaches 1.1 m back, over the
arena's own wall, which is 2 m tall. art/aliens/make_arena.gd puts everything in place.
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from alien import *
made = []
begin()


def piece(name, title, kind, notes="", solid=None):
    def wrap(f):
        root = empty("".join(w.capitalize() for w in name.split("_"))); k = Bio(); f(k, random.Random(name), root)
        if k.v: k.object(root.name + "Mesh", root)
        made.append((root, name, title, kind, notes, solid)); return f
    return wrap


def sheet(k, xs, profile, mat, wave):
    """A skin across the wall. profile: (distance into the room, height). wave moves each point."""
    rows = [[Vector((x, d, z)) + wave(x, d, z, i) for x in xs] for i, (d, z) in enumerate(profile)]; first = len(k.v); n = len(xs)
    for i, row in enumerate(rows): k.v += row; k.g += [0.] * n; k.along += [i / (len(rows) - 1)] * n
    k.f += [((first + i * n + j, first + i * n + j + 1, first + (i + 1) * n + j + 1, first + (i + 1) * n + j), mat) for i in range(len(rows) - 1) for j in range(n - 1)]


FACE = [(.10, 0), (.04, .25), (.02, .9), (.03, 1.5), (.02, 1.9), (-.08, 2.05), (-.35, 2.12), (-.75, 2.10), (-1.05, 2.0), (-1.12, 1.6), (-1.12, .0)]


def bulge(x, d, z, i):  # flat at both ends of the piece, so neighbours meet
    e = 1 - abs(x) ** 3; return Vector((0, .05 * math.sin(x * 9 + i) * e, .035 * math.sin(x * 7 + i * 2) * e)) if 0 < i < 9 else Vector()


def rib(k, x, r, lean=0., mat="resin", top=2.18):
    """A buttress from the floor, up the wall and over its top."""
    k.tube([(x - lean, .26, 0), (x - lean * .5, .10, .55), (x, .07, 1.4), (x + lean * .3, .02, 1.98), (x + lean * .5, -.35, top + .04), (x + lean * .6, -.85, top), (x + lean * .6, -1.10, 1.7)],
           [r * 1.5, r, r * .85, r, r * 1.15, r, r * .8], mat, 7, 14)


def wall(k, r, ribs):
    sheet(k, [-1 + i * .25 for i in range(9)], FACE, "crust", bulge)
    for x, w, l in ribs: rib(k, x, w, l)
    k.tube([(-1 + i * .2, .03, 2.0) for i in range(11)], [.055 + (.02 * math.sin(i * 2.1) if 0 < i < 10 else 0) for i in range(11)], "husk", 5)


@piece("wall_ribs", "Ribbed wall", "structure")
def _(k, r, root):
    wall(k, r, [(-.66, .13, .08), (0, .15, -.06), (.66, .13, .05)])
    for z in (.5, 1.1, 1.65): k.tube([(-1, .04, z), (-.33, .07, z - .10), (.33, .07, z + .05), (1, .04, z)], [.035, .05, .05, .035], "flesh", 5, 8)


@piece("wall_veins", "Veined wall", "structure")
def _(k, r, root):
    wall(k, r, [(-.72, .12, -.1), (.55, .16, .16)])
    k.tube([(-1, .06, .7), (-.4, .12, .9), (.1, .10, 1.5), (.2, .04, 2.02), (.1, -.5, 2.17), (.25, -1.05, 2.0)], [.05, .08, .08, .08, .09, .05], "flesh", 6, 12)
    k.tube([(-.1, .10, 1.25), (-.3, .08, 1.7), (-.42, .0, 2.04), (-.55, -.5, 2.16), (-1.0, -.7, 2.14)], [.05, .05, .055, .05, .035], "flesh", 5, 9)


@piece("wall_clutch", "Wall with a clutch", "structure", "Three sealed pods. Scenery only, but a wave could start here.")
def _(k, r, root):
    wall(k, r, [(-.84, .11, 0), (.84, .11, 0)])
    for x, z, s in ((-.38, .62, 1), (.40, .72, .92), (.02, 1.42, 1.05)):
        k.ball((x, .06, z), (.27 * s, .20 * s, .36 * s), "sac", 12, 7)
        for t in (0, THIRD, THIRD * 2):  # held shut by three straps
            d = around(math.pi / 2 + t); e = lambda q: Vector((x + d.x * .30 * s * q, .06 + .23 * s * math.sqrt(max(0, 1 - (q * .93) ** 2)), z + d.y * .40 * s * q))
            k.tube([e(0), e(.45), e(.8), e(1.15)], [.035, .045, .06, .09], "husk", 5)
    for x in (-.4, .4): k.tube([(x, .0, 1.95), (x * .8, -.35, 2.18), (x * .4, -1.05, 2.06)], [.10, .12, .07], "resin", 6, 6)


@piece("wall_corner", "Corner nest", "structure", "Fills a corner of the arena. Stands at the corner with the room towards +X and +Y. Hugs the wall, so it needs no collision.")
def _(k, r, root):
    for a, s in ((.0, 1), (.26, .9), (.52, .85), (.79, 1.1), (1.05, .85), (1.31, .9), (1.57, 1)):
        d = around(a); o = Vector((-.05, -.05, 0)); k.tube([o + d * 1.25, o + d * .72 + UP * .42, o + d * .36 + UP * 1.2, o + d * .10 + UP * 2.0, o - around(.785) * .55 + UP * 2.32, o - around(.785) * 1.1 + UP * 2.1],
               [.03, .11 * s, .12 * s, .14 * s, .17, .12], "resin", 6, 12)
    k.ball((-.1, -.1, .2), (.75, .75, .5), "crust", 14, 6); k.ball((-.5, -.5, 1.75), (.62, .62, .5), "crust", 12, 6)
    k.ball((.22, .22, .62), (.24, .24, .30), "sac", 10, 6)


def boulder(k, wide, deep, high, mat):
    """A mound that keeps the flat sides and square plan of the box that bullets bounce off."""
    rows = [(1.03, 0), (1.0, .12), (.985, .6), (.97, 1.3), (.93, 1.75), (.80, 1.96), (.5, high), (.15, high + .03)]; ring = []
    n = 32
    for w, z in rows:
        q = []
        for i in range(n):
            a = math.tau * (i + .5) / n; c, s = math.cos(a), math.sin(a); p = 7 if w > .9 else 4; f = (abs(c) ** p + abs(s) ** p) ** (-1 / p)
            q.append((wide / 2 * w * c * f, deep / 2 * w * s * f, z))
        ring.append(q)
    k.loft(ring, mat)
    # a pale lip along the top edge, which shows where bullets bounce
    n = 40; path = []
    for i in range(n + 1):
        a = math.tau * (i + .5) / n; c, s = math.cos(a), math.sin(a); f = (abs(c) ** 7 + abs(s) ** 7) ** (-1 / 7); path.append((wide * .478 * c * f, deep * .478 * s * f, 1.86 + .02 * math.sin(i * 1.9)))
    k.tube(path, [.055 + .012 * math.sin(i * 2.3) for i in range(n)] + [.055], "husk", 5)


@piece("cover_pod", "Fused pod", "structure", "Cover, 2.5 x 2.5 m. An old brood chamber.", (2.5, 2.5))
def _(k, r, root):
    boulder(k, 2.5, 2.5, 2.02, "crust")
    for i in range(3):  # three big ribs meeting over the top
        a = math.pi / 2 + THIRD * i; f = lambda t: 1 / max(abs(math.cos(t)), abs(math.sin(t)))
        for q in (0, .42):
            t = a + q; e = f(t) if abs(math.sin(2 * t)) < .9 else f(t) * .93
            k.tube([around(t, 1.24 * e, 0), around(t, 1.22 * e, 1.1), around(t, 1.12 * e, 1.85), around(t, .80, 2.06), around(t, .42, 2.08)], [.12, .10, .13, .13, .05], "resin", 6, 10)
    k.turned((0, 0, 1.94), [(.62, 0), (.58, .15), (.46, .20), (.38, .13), (.33, -.05)], "husk", 18, .12, 3, math.pi / 2)
    k.ball((0, 0, 1.92), (.38, .38, .12), "sac", 12, 4)


@piece("cover_ridge", "Fused ridge", "structure", "Cover, 4 x 1.5 m.", (4, 1.5))
def _(k, r, root):
    boulder(k, 4, 1.5, 2.02, "crust")
    k.tube([(-1.75, .05, 1.98), (-.8, -.08, 2.08), (.2, .08, 2.08), (1.1, -.05, 2.08), (1.78, .05, 1.98)], [.06, .15, .17, .15, .06], "resin", 7, 14)
    for i in range(7):
        x = -1.62 + i * .54
        for s in (-1, 1): k.tube([(x + s * .06, s * .76, 0), (x + s * .04, s * .74, 1.1), (x, s * .66, 1.88), (x - s * .05, s * .30, 2.06), (x - s * .1, 0, 2.10)], [.10, .08, .10, .09, .04], "resin", 6, 8)
    for x in (-1.08, 0, 1.08): k.plate([(x - .24, 0, 2.18), (x, 0, 2.24), (x + .24, 0, 2.18)], [.06, .17, .06], [.03, .06, .03], "husk", thick=.04, nu=4)


@piece("floor_crust", "Crust", "growth", "Lies on the floor, 3 cm high. Nothing bumps into it. Turn and scale it freely.")
def _(k, r, root):
    k.patch((0, 0, 0), 1.6, .032, "crust", 3, 40, .30)
    for i in range(3):
        a = math.pi / 2 + THIRD * i; k.tube([around(a, .15, .03), around(a + .10, .9, .035), around(a - .06, 1.7, .025), around(a + .08, 2.5, .0)], [.09, .10, .07, .01], "resin", 6, 9, flat=.5)


@piece("floor_veins", "Floor veins", "growth", "Lies on the floor. Nothing bumps into it.")
def _(k, r, root):
    for i in range(3):
        a = math.pi / 2 + THIRD * i
        k.tube([around(a, .0, .02), around(a + .16, .7, .03), around(a - .06, 1.4, .025), around(a + .14, 2.2, .0)], [.10, .085, .06, .01], "flesh", 6, 10, flat=.5)
        for q, b in ((.6, .75), (1.2, -.7)): s = around(a + .12, q, .02); k.tube([s, s + around(a + b, .4, .0), s + around(a + b * .5, .95, -.02)], [.05, .04, .006], "flesh", 5, 6, flat=.5)
    k.ball((0, 0, .02), (.20, .20, .05), "flesh", 9, 4)


@piece("husks", "Hatched eggs", "prop", "Old shells on the floor, 0.4 m high at most. Nothing bumps into them.")
def _(k, r, root):
    for c, s, turn in (((0, 0, 0), 1, .3), ((1.0, .35, 0), .8, 1.5), ((.25, .95, 0), .7, 2.4)):
        c = Vector(c); k.turned(c, [(.34 * s, 0), (.30 * s, .06), (.18 * s, .05)], "resin", 10, .18, 3, turn)
        for i in range(3):
            a = turn + THIRD * i; d = around(a); k.plate([c + d * .20 * s + UP * .05, c + d * .46 * s + UP * .10 * s, c + d * .72 * s + UP * .20 * s, c + d * .88 * s + UP * .38 * s], [.18 * s, .30 * s, .24 * s, .03],
                    [-.08 * s, -.12 * s, -.09 * s, -.01], "dead", thick=.025, nu=6, steps=5)
    for i in range(5):
        a = r.random() * 6; p = around(a, r.uniform(.6, 1.5), .02); k.plate([p, p + around(a + 1, .14, .03), p + around(a + 1, .28, .0)], [.03, .10, .02], [.01, .04, .01], "dead", thick=.015, nu=3)


@piece("spines", "Spines", "growth", "Three curved spines, 1.2 m tall. For the foot of a wall.")
def _(k, r, root):
    k.ball((0, 0, 0), (.42, .42, .20), "crust", 12, 6)
    for i in range(3):
        a = math.pi / 2 + THIRD * i; h = (1.25, .95, .75)[i]
        k.tube([around(a, .14, .05), around(a, .26, h * .45), around(a + .3, .24, h * .8), around(a + .8, .10, h)], [.13, .10, .06, .004], "dead", 6, 8)


roots = [m[0] for m in made]; trim(roots); drop_hidden(roots)
bake("alien_arena", roots, 1024 if QUICK else 2048, ground=roots, sizes={})
for root, name, title, kind, notes, solid in made: finish(root, name, "alien_arena", title, kind, notes, solid)
