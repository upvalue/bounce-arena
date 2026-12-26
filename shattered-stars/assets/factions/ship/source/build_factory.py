"""The robot factory: machines that serve as cover in the arena, and pieces that mark it as robot territory.

  blender -b --factory-startup -P assets/factions/ship/source/build_factory.py -- [quick]

assembler and conveyor fit the arena's two sizes of cover, 2.5 x 2.5 m and 4 x 1.5 m. Unfinished robots are bare
metal with dead eyes, so nobody mistakes them for live ones: orange paint and ember light mean a robot that moves.
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ship import *
made = []


def piece(name, title, kind="prop", notes="", solid=None, ground=True):
    def wrap(f):
        root = empty("".join(w.capitalize() for w in name.split("_"))); k = Kit(); f(k)
        k.object(root.name + "Mesh", root); made.append((root, name, title, kind, notes, solid, ground)); return f
    return wrap


def arc(k, r0, r1, a0, a1, z0, z1, m, n=8, bevel=.012):
    """A flat piece of a ring."""
    t = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
    k.prism([(r1 * math.cos(q), r1 * math.sin(q)) for q in t] + [(r0 * math.cos(q), r0 * math.sin(q)) for q in t[::-1]], z0, z1, m, bevel)


def torso(k, c, turn=0., lying=False):
    """An unfinished guard, without its paint."""
    c = Vector(c); R = Matrix.Rotation(turn, 3, "Z"); p = lambda x, y, z: c + R @ (Vector((x, z, -y)) if lying else Vector((x, y, z)))
    b = lambda x, y, z, s, m, bev=.03: k.box(p(x, y, z), (s[0], s[2], s[1]) if lying else s, m, bev, turn)
    b(0, 0, .22, (.54, .32, .40), "bare", .05); b(0, .17, .24, (.32, .06, .24), "dark"); b(0, 0, -.06, (.30, .22, .16), "dark"); b(0, .02, .53, (.27, .24, .17), "bare", .04); b(0, .145, .53, (.20, .02, .04), "dead", .004)
    for s in (-1, 1): b(s * .37, 0, .34, (.18, .30, .18), "steel", .04); k.rod(p(s * .37, 0, .28), p(s * .39, .04, -.08), .05, "dark", 8)


def arm(k, at, turn, reach, drop, tool="blade"):
    """A robot arm that reaches over whatever it is building."""
    at = Vector(at); d = Vector((math.cos(turn), math.sin(turn), 0)); up = Vector((0, 0, 1))
    k.lathe(at, [(.22, 0), (.22, .10), (.16, .14), (.16, .24)], "dark", 14); a = at + up * .28; b = a + d * reach * .35 + up * .42; c = at + d * reach + up * (.28 - drop + .30)
    k.tube([a - Vector((-d.y, d.x, 0)) * .14, a + Vector((-d.y, d.x, 0)) * .14], .12, "cream", 12); k.limb(a, b, [(0, .10, .10), (.5, .075, .085), (1, .085, .085)], "cream", 8, .7)
    k.tube([b - Vector((-d.y, d.x, 0)) * .12, b + Vector((-d.y, d.x, 0)) * .12], .10, "steel", 12); k.limb(b, c, [(0, .08, .08), (.6, .055, .06), (1, .05, .05)], "cream", 8, .7)
    k.ball(c, .075, "dark", detail=1); k.rod(c, c - up * .30, .03, "steel", 8); k.limb(c - up * .22, c - up * .38, [(0, .05, .05), (1, .008, .008)], tool, 8)
    k.tube([a + d * -.12, a + up * .36, b + up * .10, b + d * .2, c + up * .06], .022, "wire", 6)


start()
surface("cream", "4b4a41", "85826f", .05, .55, bare=("5c5e5a", .9, .42), wear=1., rust=.3, dirt=1.3)
surface("panel", "2a3331", "56625c", .15, .55, bare=("6b6e68", .9, .42), wear=1., rust=.28, dirt=1.2)
surface("bare", "4a4d4e", "7c7e7a", .7, .45, wear=.5, rust=.35)
surface("floor", "222324", "4a4a47", .45, .5, bare=("6c706d", .9, .4), wear=.8, rust=.22, dirt=1.1)
surface("pale", "3c3c35", "605f53", 0, .6, bare=("3a3c3a", .8, .45), wear=1., rust=.25, dirt=1.3)  # the AI's mark, painted on the floor long ago
surface("under", "0c0d0e", "1b1c1d", .3, .75, wear=.2, rust=.3)
surface("wire", "3c1a14", "5c2a1e", 0, .6, wear=0, rust=0, bumps=.2)
surface("blade", "585c5e", "9a9e9e", .9, .28, wear=.5, rust=.3)
surface("belt", "141516", "2a2c2d", 0, .8, wear=0, rust=0, pattern=ribs(.16, "x", .8))
surface("dead", "0a0d0d", "131918", .1, .18, wear=0, rust=0, dirt=.5, bumps=.1)
surface("eye", "1c1c18", "2c2c26", 0, .3, wear=0, rust=0, dirt=0, glow=("d8d4b8", 1.))


@piece("assembler", "Assembly cell", notes="Cover, 2.5 x 2.5 m. Two arms building a guard.", solid=(2.5, 2.5))
def _(k):
    k.prism([(-1.24, -1.05), (-1.05, -1.24), (1.05, -1.24), (1.24, -1.05), (1.24, 1.05), (1.05, 1.24), (-1.05, 1.24), (-1.24, 1.05)], 0, .16, "dark", .03)
    k.prism([(-1.2, -1.02), (-1.02, -1.2), (1.02, -1.2), (1.2, -1.02), (1.2, 1.02), (1.02, 1.2), (-1.02, 1.2), (-1.2, 1.02)], .15, .74, "panel", .04)
    k.lathe((0, 0, 0), [(.62, .73), (.66, .75), (.66, .80), (.58, .82)], "steel", 28); k.lathe((0, 0, 0), [(.56, .80), (.56, .83)], "under", 28)
    for i in range(4):  # fence round the edge, open enough to see in from above
        t = i * math.pi / 2; d = Vector((math.cos(t), math.sin(t), 0)); e = Vector((-d.y, d.x, 0)); q = d * 1.17
        k.box(q + Vector((0, 0, 1.06)), (.05, 1.9, .62), "grille", .01, t); k.box(q + Vector((0, 0, 1.40)), (.13, 2.0, .10), "hazard", .02, t); k.box(q + Vector((0, 0, .44)) + d * .035, (.04, 1.5, .34), "cream", .015, t)
        c = (d + e) * 1.10; k.box(c + Vector((0, 0, .95)), (.26, .26, 1.90), "cream", .04, t); k.box(c + Vector((0, 0, 1.93)), (.30, .30, .10), "dark", .02, t); k.bolts([c + d * .07 + Vector((0, 0, 1.98)), c - d * .07 + Vector((0, 0, 1.98))], .025)
    torso(k, (0, 0, .98), .5); k.rod((0, -.02, .82), (0, -.02, .95), .10, "steel", 10)
    arm(k, (-.82, .72, .74), -.72, .86, -.45); arm(k, (.84, -.66, .74), 2.45, .84, -.30)
    k.box((.80, .80, .90), (.44, .36, .30), "panel", .03, .78); k.box((.80, .80, 1.06), (.24, .16, .02), "eye", .004, .78)
    k.box((-.80, -.80, .84), (.5, .4, .18), "dark", .02, .78); k.rod((-.95, -.75, .95), (-.65, -.85, .95), .05, "bare", 8); k.ball((-.75, -.65, .98), .10, "bare", detail=1)
    k.tube([(-1.0, .55, .76), (-.9, .1, .80), (-.6, -.3, .78)], .035, "rubber", 6); k.tube([(1.0, -.4, .76), (.95, .1, .79), (.85, .5, .80)], .03, "wire", 6)


@piece("conveyor", "Robot conveyor", notes="Cover, 4 x 1.5 m. Carries unfinished robots.", solid=(4.0, 1.5))
def _(k):
    k.box((0, 0, .08), (3.96, 1.40, .16), "dark", .03); k.box((0, 0, .50), (3.90, 1.16, .74), "panel", .04); k.box((0, 0, .90), (3.86, .96, .08), "belt", .015)
    for s in (-1, 1):
        k.box((0, s * .62, .96), (3.96, .20, .66), "cream", .04); k.box((0, s * .62, 1.31), (3.80, .14, .05), "hazard", .015)
        for i in range(5): k.box((-1.56 + i * .78, s * .725, .55), (.60, .04, .50), "grille" if i % 2 else "panel", .015); k.bolts([(-1.56 + i * .78 + d, s * .62, 1.345) for d in (-.39,)], .028)
        k.tube([(s * 1.93, -.48, .86), (s * 1.93, .48, .86)], .12, "steel", 14)
    for x in (-1.80, 1.80):  # frames at the ends
        for s in (-1, 1): k.box((x, s * .62, 1.0), (.22, .24, 1.98), "dark", .03)
        k.box((x, 0, 1.90), (.26, 1.48, .20), "cream", .04); k.box((x, 0, 2.01), (.12, .9, .03), "hazard", .01)
    k.box((-.0, 0, 1.72), (.70, 1.46, .22), "cream", .05); k.box((0, 0, 1.85), (.44, 1.0, .06), "grille", .01)  # the press in the middle
    for s in (-1, 1): k.box((0, s * .62, 1.45), (.40, .24, .5), "dark", .03); k.rod((s * .18, 0, 1.2), (s * .18, 0, 1.65), .06, "steel", 10)
    k.box((0, 0, 1.18), (.56, .74, .10), "steel", .02); k.box((.0, -.45, 1.845), (.16, .10, .04), "eye", .006)
    torso(k, (-1.0, -.24, 1.08), 0, True); torso(k, (1.12, .22, 1.08), math.pi, True)
    k.ball((-1.48, .1, 1.05), .13, "bare", detail=1); k.ball((.56, -.2, 1.04), .12, "bare", detail=1)


@piece("floor_eye", "The AI's mark", "structure", "6 x 6 m, takes the place of three squares by three. Worn paint and plates set into the floor; it doesn't glow.", ground=False)
def _(k):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=3); bm.transform(Matrix.Translation((0, 0, -.05))); k.add_flat(bm, "under")
    for sx in (-1, 1):  # corners outside the circle
        for sy in (-1, 1):
            q = [(2.90 * math.cos(t), 2.90 * math.sin(t)) for t in [math.radians(4 + i * 82 / 10) for i in range(11)]]
            pts = [(x * sx, y * sy) for x, y in q + [(.20, 2.98), (2.98, 2.98), (2.98, .20)]]
            k.prism(pts if sx * sy > 0 else pts[::-1], -.07, 0, "floor", .02); k.bolts([(sx * 2.78, sy * 2.78, 0), (sx * 2.78, sy * 1.2, 0), (sx * 1.2, sy * 2.78, 0)], .035)
    n = 12
    for i in range(n):
        a, b = i * math.tau / n, (i + 1) * math.tau / n; g = .012
        arc(k, 2.44, 2.84, a + g / 2, b - g / 2, -.07, 0, "pale" if i % 3 else "floor"); arc(k, 1.62, 2.40, a + g + .26, b - g + .26, -.07, 0, "floor", 6)
        k.bolts([(2.02 * math.cos(a + .52), 2.02 * math.sin(a + .52), 0)], .035)
    for i in range(6): arc(k, 1.20, 1.58, i * math.tau / 6 + .014, (i + 1) * math.tau / 6 - .014, -.07, 0, "pale", 8)
    for s in (-1, 1):  # iris in two halves round an upright slit
        q = [(1.16 * math.cos(t), 1.16 * math.sin(t)) for t in [-math.pi / 2 + .06 + i * (math.pi - .12) / 14 for i in range(15)]]
        inner = [(.36 * math.cos(t), .95 * math.sin(t)) for t in [math.pi / 2 - .1 - i * (math.pi - .2) / 12 for i in range(13)]]
        pts = [(x * s, y) for x, y in q + inner]; k.prism(pts if s > 0 else pts[::-1], -.07, 0, "floor", .015)
    q = [(.32 * math.cos(i * math.tau / 20), .90 * math.sin(i * math.tau / 20)) for i in range(20)]; k.prism(q, -.07, 0, "pale", .015)


@piece("floor_charger", "Charging pad", "structure", "2 x 2 m floor square. Robots stand here to charge.", ground=False)
def _(k):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=1); bm.transform(Matrix.Translation((0, 0, -.05))); k.add_flat(bm, "under")
    for i in range(4):
        t = i * math.pi / 2; q = [(.80 * math.cos(a), .80 * math.sin(a)) for a in [math.radians(3 + j * 84 / 6) for j in range(7)]] + [(.05, .98), (.98, .98), (.98, .05)]
        R = Matrix.Rotation(t, 2); k.prism([tuple(R @ Vector(p)) for p in q], -.07, 0, "floor", .02); c = R @ Vector((.86, .86)); k.bolts([(c.x, c.y, 0)], .035)
        arc(k, .56, .77, t + .06, t + math.pi / 2 - .06, -.07, .004, "hazard", 6)
    k.lathe((0, 0, 0), [(.52, -.06), (.52, 0), (.47, .012)], "bare", 28)
    for x in (-.2, 0, .2): k.box((x, 0, .013), (.08, .62, .015), "steel", .004)


@piece("wall_dock", "Robot dock", "structure", "Takes the place of a wall square. A sleeping guard hangs in it.", solid=[(0, .6, 2, .8)])
def _(k):  # its face is at the front edge of its square, like the other walls
    k.box((0, .30, 1.2), (1.98, .18, 2.4), "dark", .02)
    for s in (-1, 1): k.box((s * .84, .62, 1.25), (.32, .74, 2.5), "cream", .04); k.box((s * .84, .995, 1.2), (.18, .02, 1.7), "panel", .01); k.box((s * .66, .90, 1.3), (.06, .10, 2.1), "hazard", .01)
    k.box((0, .42, 2.42), (1.40, .32, .16), "cream", .03); k.box((0, .62, .10), (1.4, .72, .20), "steel", .02); k.box((0, .52, 2.52), (.34, .16, .05), "eye", .01)
    torso(k, (0, .66, 1.30))
    for s in (-1, 1): k.rod((s * .13, .66, 1.20), (s * .15, .70, .75), .06, "bare", 8); k.rod((s * .15, .70, .75), (s * .15, .64, .24), .05, "dark", 8); k.box((s * .15, .70, .23), (.14, .30, .07), "bare", .02); k.tube([(s * .30, .40, 2.3), (s * .34, .56, 2.05), (s * .20, .60, 1.75)], .03, "rubber", 6)
    k.box((0, .46, 1.9), (.12, .30, .10), "steel", .02)


roots = [m[0] for m in made]
bpy.context.view_layer.update(); trim([m[0] for m in made if m[6]]); drop_hidden(roots)
bake("ship_factory", roots, 1024 if QUICK else 4096, ground=[m[0] for m in made if m[6]], sizes={"rubber": .6, "dark": .7, "floor": .75, "under": .3, "belt": .8})
for root, name, title, kind, notes, solid, ground in made: save(root, name, "ship_factory", title, kind, notes, solid)
