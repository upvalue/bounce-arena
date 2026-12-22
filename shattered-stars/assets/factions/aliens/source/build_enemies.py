"""The aliens. Everything comes in threes, and everything hatches, splits or lays.

  blender -b --factory-startup -P assets/factions/aliens/source/build_enemies.py -- [quick]

Moving parts are separate objects, found by name:
  hatchling     one solid piece, because there will be dozens of them
  egg      Petal1..3 (lean outwards about their own X axis to open), Yolk
  shard    one solid piece
  trine    Core only: trine.tscn adds three shards round it, as Shard1..3
  brooder  Head, Sac (swells before it lays), LegsA, LegsB (swing in turn), Vent (where eggs come out)
  spire    Blade1..3 (lean outwards about X to fire), Throat, Muzzle
  matriarch  Plate1..3 (come off one at a time), Head, SacL, SacR, LegsA, LegsB, VentL, VentR
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from alien import *


def hatchling():
    root = empty("Hatchling"); k = Bio()
    k.tube([(0, -.34, .13), (0, -.1, .16), (0, .2, .15), (0, .34, .12)], [.05, .13, .15, .06], "flesh", 6)
    # three plates, each tucked under the one in front
    k.plate([(0, -.48, .10), (0, -.34, .15), (0, -.14, .20)], [.02, .13, .12], [.02, .08, .08], "shell", thick=.03, nu=4)
    k.plate([(0, -.28, .14), (0, -.14, .20), (0, .06, .25)], [.10, .21, .17], [.05, .10, .09], "shell", thick=.03, nu=4)
    k.plate([(0, -.06, .19), (0, .10, .24), (0, .28, .21), (0, .40, .12)], [.16, .29, .27, .10], [.07, .13, .11, .04], "shell", thick=.03, nu=6)
    k.ball((0, .02, .385), (.055, .085, .03), "light", 6, 3)
    for s in (-1, 1):
        k.tube([(s * .10, .32, .12), (s * .20, .47, .10), (s * .07, .60, .07)], [.045, .036, .003], "claw", 4)
        for y, out, fore in ((.16, .40, .22), (.0, .44, -.02), (-.16, .38, -.24)):
            k.tube([(s * .10, y, .15), (s * (out - .13), y + fore * .5, .25), (s * out, y + fore, .0)], [.036, .032, .004], "claw", 4)
    k.object("HatchlingBody", root); return root


EGG = [(.25, .05), (.40, .22), (.46, .44), (.41, .68), (.27, .88), (.13, 1.0)]


def egg():
    root = empty("Egg"); k = Bio()
    k.turned((0, 0, 0), [(.40, 0), (.36, .05), (.26, .09)], "resin", 12, .18, 3, THIRD / 2)
    for i in range(3):  # three gripping roots, under the seams
        a = math.pi / 2 + THIRD * (i + .5); k.tube([around(a, .24, .10), around(a, .42, .09), around(a + .12, .62, .01)], [.09, .065, .004], "resin", 5)
    k.object("EggBase", root)
    k.turned((0, 0, 0), [(r * .84, z * .93 + .02) for r, z in EGG[:-1]] + [(.12, .93), (.02, .95)], "sac", 12); k.object("Yolk", root)
    h = math.radians(47)
    for i in range(3):
        a = math.pi / 2 + THIRD * i; petal = empty("Petal%d" % (i + 1), root, around(a, .25, .05)); petal.rotation_euler.z = a - math.pi / 2
        local = Matrix.Rotation(-(a - math.pi / 2), 3, "Z"); d = Vector((0, 1, 0)); k = Bio(); pts = []; ups = []
        for j, (r, z) in enumerate(EGG):
            pts.append(d * (r * math.cos(h) - .25) + UP * (z - .05)); q = EGG[min(j + 1, 5)], EGG[max(j - 1, 0)]
            ups.append((d * (q[0][1] - q[1][1]) - UP * (q[0][0] - q[1][0])).normalized())
        k.plate(pts, [r * math.sin(h) for r, _ in EGG[:-1]] + [.03], [r * (1 - math.cos(h)) for r, _ in EGG], "shell", side=Vector((1, 0, 0)), up=ups, thick=.03, nu=6, steps=7, ridge=.16)
        k.tube([d * -.14 + UP * .90, d * -.10 + UP * 1.02, d * -.02 + UP * 1.12], [.05, .035, .003], "claw", 4)  # a hooked tip
        k.object("EggPetal%d" % (i + 1), petal)
    return root


ARC, HUB = .66, .36  # the crescent's radius, and how far in front of a shard's middle its centre lies


def crescent(k, r, centre, z, wide, high, half, mat="shell", claw="claw", steps=8, nu=6, thick=.05, n=5):
    """A curved horned shell in the ground plane, open towards +Y."""
    at = lambda t, q=r, up=z: Vector(centre) + Vector((q * math.sin(t), -q * math.cos(t), up))
    ts = [-half + 2 * half * i / 6 for i in range(7)]; taper = [.10, .55, .88, 1, .88, .55, .10]
    k.plate([at(t) for t in ts], [wide * w for w in taper], [high * w for w in taper], mat, side=[Vector((math.sin(t), -math.cos(t), 0)) for t in ts], thick=thick, nu=nu, steps=steps, ridge=.22)
    for s in (-1, 1):  # horn tips
        k.tube([at(s * half * .82, up=z + high * .22), at(s * half * 1.02, up=z + high * .16), at(s * half * 1.26, r * .93, z)], [wide * .33, wide * .27, .004], claw, n)
    return at


def shard():
    root = empty("Shard"); k = Bio(); at = crescent(k, ARC, (0, HUB, 0), .32, .29, .20, math.radians(50))
    k.tube([at(t, ARC, .27) for t in (-.7, -.35, 0, .35, .7)], [.03, .09, .12, .09, .03], "flesh", 5)
    k.ball(at(0, ARC - .25, .40), (.14, .07, .06), "light", 6, 3)
    for t in (-.62, 0, .62): k.tube([at(t, ARC + .1, .24), at(t * 1.15, ARC + .32, .36), at(t * 1.3, ARC + .50, 0)], [.06, .05, .004], "claw", 4)
    k.object("ShardBody", root); return root


def trine():
    root = empty("Trine"); k = Bio()
    k.ball((0, 0, .36), (.30, .30, .24), "flesh", 12, 6, lobes=.14, twist=math.pi / 2)
    for i in range(3):
        a = math.pi / 2 + THIRD * i
        k.plate([around(a, .06, .60), around(a, .20, .56), around(a, .33, .42)], [.05, .13, .05], [.02, .04, .02], "shell", thick=.03, nu=4)
        b = a + THIRD / 2; k.tube([around(b, .02, .61), around(b, .17, .575), around(b, .30, .43)], [.035, .045, .012], "light", 5)
        k.tube([around(b, .22, .30), around(b, .42, .33), around(b, .60, .30)], [.08, .05, .05], "flesh", 5)  # cords that hold the shards
    k.object("Core", root); return root


def brooder():
    root = empty("Brooder"); k = Bio()
    k.tube([(0, -.55, .42), (0, -.1, .50), (0, .35, .48), (0, .60, .44)], [.20, .34, .32, .16], "flesh", 10, 6)
    # three broad plates over the shoulders
    k.plate([(0, -.42, .62), (0, -.22, .72), (0, .02, .76)], [.20, .46, .40], [.08, .20, .18], "shell", thick=.05, nu=8, steps=4, ridge=.1)
    k.plate([(0, -.16, .68), (0, .06, .78), (0, .30, .74)], [.30, .56, .46], [.12, .22, .18], "shell", thick=.05, nu=8, steps=4, ridge=.1)
    k.plate([(0, .12, .68), (0, .32, .74), (0, .52, .64)], [.30, .52, .36], [.12, .20, .14], "shell", thick=.05, nu=8, steps=4, ridge=.1)
    k.object("Body", root)
    head = empty("Head", root, (0, .56, .46))
    at = crescent(k, .46, (0, .34, 0), .06, .22, .13, math.radians(58), steps=10, nu=6, n=6)
    k.ball((0, .02, .02), (.20, .24, .15), "flesh", 8, 5)
    for x in (-.13, 0, .13): k.ball((x, .10 - abs(x) * .4, .15), (.045, .05, .035), "light", 6, 3)
    k.object("HeadShell", head)
    sac = empty("Sac", root, (0, -.62, .50))
    k.turned((0, -.12, 0), [(.10, -.62), (.34, -.52), (.55, -.24), (.60, .06), (.46, .36), (.18, .52)], "sac", 14, .05, 3, math.pi / 2, axis=Vector((0, 1, .10)), stretch=(1, .80))
    for i in range(3):  # the next three eggs, pressing out through the skin
        c = [(-.27, -.02, .30), (.27, -.02, .30), (0, -.40, .30)][i]; k.ball(c, (.21, .24, .19), "sac", 10, 5)
        k.tube([(c[0] - .16, c[1] + .10, c[2] + .10), (c[0], c[1], c[2] + .20), (c[0] + .16, c[1] - .10, c[2] + .10)], [.012, .026, .012], "flesh", 4)
    for y, r in ((.20, .56), (-.22, .60), (-.52, .47)):  # cords round it
        k.tube([(r * 1.0 * math.cos(t), y - .02, .02 + r * .80 * math.sin(t)) for t in [math.pi * q / 8 - .2 for q in range(10)]], [.028] * 10, "flesh", 4)
    k.turned((0, -.70, -.04), [(.17, -.04), (.21, .05), (.16, .13), (.10, .12)], "flesh", 10, axis=Vector((0, -1, 0)))
    k.object("SacSkin", sac); empty("Vent", sac, (0, -.85, -.10))
    for g, sides in (("LegsA", ((-1, 0), (1, 1), (-1, 2))), ("LegsB", ((1, 0), (-1, 1), (1, 2)))):
        legs = empty(g, root, (0, 0, .42))
        for s, i in sides:
            y, f = ((.34, .34), (.06, .02), (-.22, -.34))[i]; k.leg((s * .26, y, .06), (s * .72, y + f * .6, .22), (s * 1.02, y + f * 1.3, -.42), .085, n=6)
        k.object(g + "Mesh", legs)
    return root


def spire():
    root = empty("Spire"); k = Bio()
    k.turned((0, 0, 0), [(.80, 0), (.72, .10), (.52, .20), (.42, .42), (.36, .70)], "resin", 18, .16, 3, math.pi / 2)
    for i in range(3):
        a = math.pi / 2 + THIRD * (i + .5)
        for q, l in ((-.28, .92), (.28, .84)): k.tube([around(a + q * .5, .42, .16), around(a + q, .68, .13), around(a + q * 1.5, l, .01)], [.13, .09, .005], "resin", 6)
    k.object("SpireBase", root)
    throat = empty("Throat", root, (0, 0, .62))
    k.turned((0, 0, 0), [(.36, 0), (.42, .16), (.34, .34), (.30, .50), (.38, .68), (.34, .74), (.24, .66), (.18, .40)], "flesh", 15, .06, 3, math.pi / 2)
    k.ball((0, 0, .48), (.22, .22, .14), "light", 10, 4)
    k.object("ThroatSkin", throat); empty("Muzzle", throat, (0, 0, .90))
    for i in range(3):  # three blades that lean together and twist as they rise
        a = math.pi / 2 + THIRD * i; blade = empty("Blade%d" % (i + 1), root, around(a, .42, .16)); blade.rotation_euler.z = a - math.pi / 2
        turn = [0, .10, .26, .48, .78]; prof = [(.10, .0), (.40, .42), (.44, .90), (.24, 1.40), (.02, 1.86)]
        pts, side, ups = [], [], []
        for (r, z), t in zip(prof, turn):
            q = around(math.pi / 2 + t, r + .42, z) - Vector((0, .42, 0)); pts.append(q); ups.append(around(math.pi / 2 + t)); side.append(around(t))
        k.plate(pts, [.20, .30, .25, .15, .02], [.05, .10, .10, .06, .01], "shell", side=side, up=ups, thick=.06, nu=6, steps=10, ridge=.35)
        k.tube([pts[3] + ups[3] * .06 + UP * .12, pts[4] + UP * .0, pts[4] + around(math.pi / 2 + 1.5, .16) + UP * .20], [.08, .07, .004], "claw", 5)
        k.object("SpireBlade%d" % (i + 1), blade)
    return root


def matriarch():
    root = empty("Matriarch"); k = Bio(); front = math.pi / 2
    k.ball((0, 0, 1.0), (1.05, 1.05, .72), "flesh", 24, 10, lobes=.10, twist=front)
    k.turned((0, 0, 1.42), [(.74, -.05), (.70, .16), (.50, .34), (.26, .42)], "bossshell", 18, .12, 3, front)
    for i in range(3):  # a three-armed light on her back
        a = front + THIRD * i
        k.tube([around(a, .04, 1.86), around(a, .30, 1.82), around(a + .10, .62, 1.62), around(a + .22, .80, 1.42)], [.07, .09, .06, .01], "light", 6, 5)
        b = a + THIRD / 2; k.plate([around(b, .10, 1.86), around(b, .36, 1.80), around(b, .74, 1.52)], [.06, .26, .10], [.03, .08, .03], "bossshell", thick=.05, nu=6, steps=4, ridge=.3)
    k.object("Body", root)
    for i in range(3):
        a = front + THIRD * (i + .5); plate = empty("Plate%d" % (i + 1), root, around(a, .75, .95)); plate.rotation_euler.z = a + math.pi / 2  # open side towards the middle
        at = crescent(k, 1.50, (0, .75, 0), 0, .56, .42, math.radians(47), "bossshell", steps=14, nu=8, thick=.10, n=7)
        for t in (-.52, -.18, .18, .52):  # a crest of spines
            k.tube([at(t, 1.42, .34 - abs(t) * .28), at(t, 1.66, .52 - abs(t) * .3), at(t * 1.05, 2.02, .56 - abs(t) * .3)], [.11, .075, .004], "claw", 5)
        k.tube([at(t, 1.42, -.06) for t in (-.7, -.35, 0, .35, .7)], [.08, .24, .30, .24, .08], "flesh", 8, 6)
        k.object("PlateShell%d" % (i + 1), plate)
    head = empty("Head", root, (0, 1.05, 1.0))
    k.tube([(0, -.30, 0), (0, .20, .05), (0, .60, -.02)], [.40, .36, .22], "flesh", 10, 5)
    k.plate([(0, -.10, .26), (0, .24, .38), (0, .62, .26), (0, .92, .04)], [.26, .50, .42, .06], [.10, .20, .16, .02], "bossshell", thick=.07, nu=8, steps=8, ridge=.25)
    for s in (-1, 0, 1):  # crown
        k.tube([(s * .30, .12, .44 - abs(s) * .08), (s * .52, -.14, .74), (s * .66, -.62 + abs(s) * .16, .98)], [.12, .09, .004], "claw", 6, 4)
        k.ball((s * .20, .50 - abs(s) * .08, .36 - abs(s) * .05), (.075, .10, .055), "light", 7, 4)
        if s: k.tube([(s * .24, .56, -.02), (s * .62, .90, -.06), (s * .46, 1.34, -.16), (s * .12, 1.52, -.20)], [.13, .12, .08, .004], "claw", 6, 6)
    k.object("HeadShell", head)
    for i, n in ((1, "L"), (2, "R")):  # egg sacs out through the two rear gaps
        a = front + THIRD * i; sac = empty("Sac" + n, root, around(a, .95, .80)); sac.rotation_euler.z = a - math.pi / 2
        k.turned((0, .50, .02), [(.22, -.62), (.44, -.40), (.58, -.02), (.52, .36), (.30, .60), (.16, .68)], "sac", 14, axis=Vector((0, 1, -.12)), stretch=(1, .9))
        for y, r in ((.24, .55), (.60, .60), (.92, .44)): k.tube([(r * math.cos(t), y, r * .92 * math.sin(t)) for t in [math.pi * q / 9 - .3 for q in range(12)]], [.045] * 12, "flesh", 5)
        k.turned((0, 1.14, -.08), [(.20, -.06), (.26, .06), (.20, .16), (.12, .14)], "flesh", 12, axis=Vector((0, 1, -.12)))
        k.object("SacSkin" + n, sac); empty("Vent" + n, sac, (0, 1.36, -.2))
    for g, start_ in (("LegsA", 0), ("LegsB", 1)):
        legs = empty(g, root, (0, 0, .85))
        for i in range(3):
            c = front + THIRD * (i + .5); a = c + (-.42 if start_ else .42)
            k.leg(around(a, .80, -.08), around(a * .5 + c * .5 + (a - c) * .4, 1.95, .42), around(c + (a - c) * 1.25, 2.55, -.85), .20, n=7)
        k.object(g + "Mesh", legs)
    return root


begin()
small = dict(hatchling=hatchling(), egg=egg(), shard=shard(), trine=trine(), brooder=brooder(), spire=spire()); boss = matriarch()
trim(list(small.values()) + [boss]); drop_hidden([small["hatchling"], small["shard"]])
bake("alien_enemies", list(small.values()), 1024 if QUICK else 2048, ground=[small[n] for n in ("hatchling", "egg", "shard", "brooder", "spire")])
bake("alien_boss", [boss], 1024 if QUICK else 2048, ground=[boss])
finish(small["hatchling"], "hatchling", "alien_enemies", "Hatchling", "enemy", "Hatchling. One mesh with no joints, because dozens are alive at once: bob and rock the whole model to walk it.")
finish(small["egg"], "egg", "alien_enemies", "Egg", "enemy", "Rotate Petal1 to Petal3 about X, by up to about -75 degrees in Godot, to hatch. Yolk is the glowing middle: hide it once open.")
finish(small["shard"], "shard", "alien_enemies", "Shard", "enemy", "A third of a trine, on its own legs. One mesh with no joints.")
finish(small["trine"], "trine", "alien_enemies", "Trine", "enemy", "The model file is only the core. The scene adds three shards, named Shard1 to Shard3, so swapping it for three real shards doesn't show. About 1,500 triangles in all.")
finish(small["brooder"], "brooder", "alien_enemies", "Brooder", "enemy", "Swell Sac, then drop an egg at Vent. Swing LegsA and LegsB in turn. Head turns.")
finish(small["spire"], "spire", "alien_enemies", "Spire", "enemy", "Fixed in place. Rotate Blade1 to Blade3 about X to open, then lob an egg from Muzzle.")
finish(boss, "matriarch", "alien_boss", "Matriarch", "enemy", "Boss, about 5 m across. Plate1 to Plate3 come off one at a time. Lays from VentL and VentR. Has its own texture sheet.")

# the whole trine: the core with three shards locked round it
out = ['[gd_scene format=3]\n', '[ext_resource type="PackedScene" path="res://assets/factions/aliens/trine/trine.glb" id="core"]', '[ext_resource type="PackedScene" path="res://assets/factions/aliens/shard/shard.glb" id="shard"]\n', '[node name="Trine" instance=ExtResource("core")]']
for i in range(3):
    t = THIRD * i; out.append('\n[node name="Shard%d" parent="." instance=ExtResource("shard")]\nposition = Vector3(%.4f, 0, %.4f)\nrotation = Vector3(0, %.5f, 0)' % (i + 1, HUB * math.sin(t), HUB * math.cos(t), t))
open(os.path.join(FACTION, "trine", "trine.tscn"), "w").write("\n".join(out) + "\n")
