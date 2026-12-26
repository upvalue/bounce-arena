"""The raiders: six gunmen and their gun wagon.

  blender -b --factory-startup -P assets/factions/raiders/source/build_enemies.py -- [quick]

The six share the joints scripts/character_visual.gd looks for (Hips, Torso, Head, LThigh, LShin, RThigh, RShin). Both arms belong to
the torso, because both hands hold the gun. Muzzles are 1.2 m up, where bullets fly. Other moving parts:
  shield Plate    lobber Tube    spinner Barrels (turn about their length)
  broadside Ring (turns; Muzzle1-6), Cannons (turns; MuzzleL, MuzzleR), Captain, Engine
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from raiders import *
V = Vector


class Raider:
    """A body to hang things on. z values inside `chest` start 1 m above the floor."""
    def __init__(self, name, wide=.24, thick=.17, pants="cloth", vest="leather", scale=1.):
        self.name, self.wide = name, wide; self.root = empty(name); self.hips = empty(name + "Hips", self.root, (0, 0, .90)); k = Kit()
        k.limb((0, 0, -.10), (0, 0, .14), [(0, .15, .12), (.5, .19, .14), (1, .17, .13)], pants, 10); k.tube([(.185 * math.cos(i * math.tau / 12), .145 * math.sin(i * math.tau / 12), .07) for i in range(12)], .03, "leather", 5, closed=True)
        k.box((0, .15, .07), (.09, .03, .07), "brass", .01)
        for s in (-1, 1): k.box((s * .20, -.02, .0), (.07, .14, .15), "leather", .02, tilt=("Y", s * .15))
        self.pelvis = k
        for s, t in ((-1, "L"), (1, "R")):
            thigh = empty(name + t + "Thigh", self.hips, (s * .12, 0, -.02)); k = Kit()
            k.limb((0, 0, .04), (s * .02, .01, -.44), [(0, .10, .11), (.4, .10, .11), (1, .075, .085)], pants, 10); k.box((s * .07, .02, -.20), (.05, .13, .17), "plate", .02)
            k.object(name + t + "ThighMesh", thigh); shin = empty(name + t + "Shin", thigh, (0, 0, -.42)); k = Kit()
            k.ball((0, .06, .0), (.075, .05, .08), "plate", detail=1); k.limb((0, 0, .02), (0, -.01, -.36), [(0, .075, .08), (.35, .085, .10), (1, .065, .075)], "leather", 10)
            k.box((0, .05, -.40), (.14, .32, .10), "leather", .035, top=(.8, .75)); k.box((0, .05, -.445), (.15, .34, .03), "rubber", .008)
            for z in (-.10, -.24): k.box((0, .0, z), (.18, .20, .03), "cloth", .008)
            k.object(name + t + "ShinMesh", shin)
        self.torso = empty(name + "Torso", self.hips, (0, 0, .10)); k = self.chest = Kit()
        k.limb((0, 0, -.02), (0, 0, .50), [(0, .16, .13), (.35, wide * .86, thick * .92), (.75, wide, thick), (1, wide * .55, thick * .6)], vest, 14)
        k.box((0, thick * .80, .30), (wide * 1.3, .10, .26), "plate", .035, top=(.9, .8)); k.box((0, -thick * .85, .28), (wide * 1.35, .08, .32), "plate", .03)
        self.head = empty(name + "Head", self.torso, (0, .03, .50)); self.skull = Kit(); self.skull.limb((0, -.02, -.06), (0, 0, .06), [(0, .07, .07), (1, .06, .06)], "cloth", 8)
        self.scale = scale

    def arm(self, s, elbow, hand, sleeve="cloth", fat=1.):
        k = self.chest; a = V((s * self.wide * .98, 0, .40)); e, h = V(elbow), V(hand)
        k.ball(a, .095 * fat, sleeve, detail=1); k.limb(a, e, [(0, .085 * fat, .085 * fat), (.5, .08 * fat, .08 * fat), (1, .062 * fat, .062 * fat)], sleeve, 9)
        k.ball(e, .068 * fat, "leather", detail=1); k.limb(e, h, [(0, .062 * fat, .062 * fat), (.4, .066 * fat, .066 * fat), (1, .045 * fat, .045 * fat)], "leather", 9); k.ball(h, .058 * fat, "rubber", detail=1)

    def pad(self, s, mat="plate", size=1., spikes=0):
        k = self.chest; c = V((s * (self.wide + .05), 0, .44)); q = .17 * size
        k.ball(c, (q, q * 1.15, q * .75), mat, ("Y", s * .35), 1, ((0, 0, 1), -.03)); k.tube([c + V((q * .98 * math.cos(i * math.tau / 12), q * 1.13 * math.sin(i * math.tau / 12), -.03 - s * math.cos(i * math.tau / 12) * q * .34)) for i in range(12)], .014, "gun", 4, closed=True)
        if mat != 'dazzle':  # straps and paint, so a pad never looks like a plain ball
            other = 'leather' if mat == 'chalk' else 'chalk'
            for f in (-.45, .45): k.tube([c + V((q * 1.03 * math.cos(t) * (1 - f * f) ** .5, q * 1.18 * f, q * .78 * math.sin(t) * (1 - f * f) ** .5)) for t in [(.12 + j * .11) * math.pi for j in range(8)]], 0, other, box=(.045, .018))
        for i in range(spikes):
            a = (i - (spikes - 1) / 2) * .75; d = V((s * .75, math.sin(a) * .9, .65)).normalized(); b = c + V((d.x * q, d.y * q * 1.15, d.z * q * .75)); k.limb(b - d * .02, b + d * .20, [(0, .035, .035), (1, .004, .004)], "gun", 6)

    def bandolier(self, s=1):
        k = self.chest; w = self.wide; pts = [V((s * w * .75, -.02, .50)), V((s * w * .45, .19, .40)), V((0, .235, .25)), V((-s * w * .7, .16, .06))]
        k.tube(pts, 0, "leather", box=(.07, .02))
        for a, b in zip(pts, pts[1:]):
            for i in range(4): p = a.lerp(b, (i + .5) / 4) + V((0, .025, 0)); k.rod(p + V((0, 0, -.035)), p + V((0, 0, .035)), .013, "brass", 6)

    def finish(self):
        self.pelvis.object(self.name + "Pelvis", self.hips); self.chest.object(self.name + "Chest", self.torso); self.skull.object(self.name + "Skull", self.head); self.root.scale = (self.scale,) * 3
        return self.root


def helmet(k, mat="plate", crest=None, visor=True, r=.145):
    k.ball((0, .0, .13), (r, r * 1.12, r * 1.05), mat, detail=2); k.box((0, .12, .09), (.20, .09, .12), "plate", .025, top=(.9, .8))
    if visor: k.box((0, .168, .115), (.17, .012, .03), "glint", .004)
    for s in (-1, 1): k.tube([(s * .10, .12, .05), (s * .11, .19, .02)], .03, "gun", 8)  # breather
    if crest: k.box((0, -.01, .13 + r * .98), (.045, r * 2.0, .05), crest, .014)


def gunhand():
    b = Raider("Gunhand"); k = b.chest; b.pad(-1, "chalk", 1.12); b.bandolier(1)
    k.box((.26, 0, .47), (.10, .17, .06), "leather", .02); k.box((.0, -.20, .25), (.26, .12, .26), "cloth", .05); k.tube([(-.13, -.21, .41), (.13, -.21, .41)], .05, "oxblood", 8)
    b.arm(1, (.36, -.05, .16), (.17, .18, .17)); b.arm(-1, (-.27, .22, .18), (.08, .50, .19))
    x = .14; z = .20
    k.box((x, .24, z), (.085, .36, .12), "gun", .015); k.box((x, -.05, z - .01), (.05, .26, .09), "leather", .02, top=(1, 1)); k.rod((x, .40, z), (x, 1.02, z), .036, "gun", 10); k.box((x, .55, z), (.06, .28, .07), "leather", .02)
    k.rod((x, .90, z), (x, 1.08, z), .056, "chalk", 10); k.box((x, .24, z - .11), (.045, .09, .17), "plate", .012, 0, ("X", .2)); k.tube([(x, .14, z + .085), (x, .34, z + .085)], .024, "plate", 8); k.box((x, .3, z + .06), (.02, .05, .04), "plate", .004)
    empty("Muzzle", b.torso, (x, 1.12, z)); h = b.skull; helmet(h, "plate"); h.box((0, .02, .275), (.05, .22, .02), "chalk", .006)
    return b.finish()


def scatter():
    b = Raider("Scatter", .30, .20, vest="cloth"); k = b.chest
    for s in (-1, 1): b.pad(s, "plate", 1.25, 3)
    k.box((0, -.215, .28), (.11, .03, .50), "chalk", .004, tilt=("Y", .7)); k.box((0, -.215, .28), (.11, .03, .50), "chalk", .004, tilt=("Y", -.7)); b.bandolier(1); b.bandolier(-1)
    b.arm(1, (.42, -.02, .14), (.17, .20, .16), fat=1.15); b.arm(-1, (-.38, .22, .14), (.02, .46, .17), fat=1.15); x, z = .10, .20
    k.box((x, .22, z), (.15, .28, .13), "gun", .02); k.box((x, .0, z - .02), (.07, .22, .10), "leather", .025)
    for s in (-1, 1): k.rod((x + s * .048, .34, z), (x + s * .056, .74, z), .056, "gun", 12); k.rod((x + s * .048, .66, z), (x + s * .056, .80, z), .070, "chalk", 12); k.rod((x + s * .048, .775, z), (x + s * .048, .785, z), .036, "rubber", 10)
    k.box((x, .50, z - .05), (.15, .22, .08), "leather", .025)
    for i in range(4): k.rod((x + .085, .13 + i * .055, z + .05), (x + .12, .13 + i * .055, z + .05), .02, "brass", 7)
    empty("Muzzle", b.torso, (x, .82, z)); h = b.skull; helmet(h, "plate", r=.15)
    for i in range(5): h.limb((0, .10 - i * .055, .25 - abs(i - 2) * .012), (0, .09 - i * .075, .42 - abs(i - 1.5) * .03), [(0, .02, .04), (1, .008, .02)], "oxblood", 6)  # a stiff crest
    h.box((0, .19, .03), (.14, .03, .06), "chalk", .008)
    return b.finish()


def shield():
    b = Raider("Shield", .29, .20); k = b.chest; b.pad(1, "chalk", 1.0); b.pad(-1, "plate", 1.1)
    b.arm(-1, (-.36, .22, .14), (-.20, .44, .12), fat=1.2); b.arm(1, (.44, .02, .22), (.42, .32, .24), fat=1.15); k.box((0, -.21, .22), (.40, .12, .34), "leather", .05); k.tube([(-.2, -.22, .43), (.2, -.22, .43)], .06, "cloth", 8)
    x, z = .42, .27; k.box((x, .42, z), (.09, .26, .12), "gun", .02); k.rod((x, .52, z), (x, .98, z), .038, "gun", 10); k.rod((x, .90, z), (x, 1.02, z), .055, "chalk", 10); k.rod((x + .0, .36, z - .02), (x, .36, z - .17), .03, "leather", 8)
    empty("Muzzle", b.torso, (x, 1.06, .20)); plate = empty("Plate", b.torso, (0, .62, 0)); q = Kit()
    # a hull panel bent round the front, notched on the right for the gun
    n = 7; R = 1.15; seg = lambda i: -.78 + i * (1.56 / n)
    for i in range(n):
        a0, a1 = seg(i) + .012, seg(i + 1) - .012; m = (a0 + a1) / 2; c = V((R * math.sin(m), R * math.cos(m) - R, 0)); top = (.56, .62, .66, .68, .66, .16, .16)[i]; low = -.86 + abs(i - 3) * .06; w = 2 * R * math.sin((a1 - a0) / 2)
        q.box(c + V((0, 0, (top + low) / 2)), (w, .07, top - low), ("dazzle", "plate", "dazzle", "plate", "dazzle", "plate", "dazzle")[i], .015, -m); q.box(c + V((0, 0, top)), (w, .11, .05), "chalk", .012, -m)
        q.bolts([c + V((math.cos(m) * dx, -math.sin(m) * dx, zz)) + V((math.sin(m), math.cos(m), 0)) * .04 for dx in (-.07, .07) for zz in (low + .08, top - .10)], .018, axis=(math.sin(m), math.cos(m), 0))
    for zz in (-.45, .05): q.tube([(R * .93 * math.sin(a), R * .93 * math.cos(a) - R, zz) for a in [-.75 + j * .25 for j in range(7)]], .025, "gun", 6)
    q.tube([(-.24, -.06, .0), (-.24, -.16, .06), (-.24, -.16, .20), (-.24, -.06, .26)], .02, "gun", 6); q.object("ShieldPlate", plate)
    h = b.skull; helmet(h, "plate", "chalk", r=.155)
    return b.finish()


def longshot():
    b = Raider("Longshot", .21, .15); k = b.chest; b.arm(1, (.34, -.06, .20), (.15, .14, .18)); b.arm(-1, (-.20, .28, .15), (.09, .56, .18))
    # a ragged cloak, hanging back so it makes a long tail from above
    bm = bmesh.new(); rows = []; r = __import__("random").Random(4)
    for j in range(7):
        t = j / 6; row = []
        for i in range(11):
            a = math.pi * (1.02 + .96 * i / 10); rx = .27 + .20 * t; ry = .20 + .62 * t ** 1.3; fold = 1 + .10 * t * math.cos(i * 2.4)
            row.append(bm.verts.new((rx * math.cos(a) * fold, ry * math.sin(a) * fold - .01, .50 - .98 * t + (r.uniform(-.10, .10) if j == 6 else 0))))
        rows.append(row)
    for a, c in zip(rows, rows[1:]):
        for i in range(10): bm.faces.new((a[i], a[i + 1], c[i + 1], c[i]))
    res = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.025); k.add(bm, "oxblood", smooth=70)
    k.tube([(.24 * math.cos(i * math.tau / 14), .18 * math.sin(i * math.tau / 14), .48 + .02 * math.sin(i * 1.7)) for i in range(14)], .065, "oxblood", 7, closed=True)
    for i in range(3): k.box((-.10 + i * .10, -.40 - .03 * (i % 2), .27), (.035, .22, .012), "chalk", .003, tilt=("X", .72))
    x, z = .12, .20; k.box((x, .20, z), (.06, .42, .10), "gun", .015); k.box((x, -.10, z - .015), (.05, .28, .10), "leather", .02); k.rod((x, .38, z), (x, 1.62, z), .032, "gun", 9)
    for i in range(5): y = .66 + i * .17; k.rod((x, y, z), (x, y + .07, z), .047, "chalk" if i % 2 else "plate", 9)
    k.rod((x, 1.52, z), (x, 1.74, z), .062, "chalk", 10); k.box((x, 1.66, z), (.14, .04, .05), "plate", .008); k.tube([(x, .06, z + .10), (x, .44, z + .10)], .036, "plate", 10); k.rod((x, .435, z + .10), (x, .448, z + .10), .03, "glint", 10); [k.box((x, y, z + .065), (.03, .04, .05), "gun", .005) for y in (.14, .36)]
    empty("Muzzle", b.torso, (x, 1.80, z)); h = b.skull; h.ball((0, -.02, .12), (.155, .18, .165), "oxblood", ("X", .15), 2); h.ball((0, .10, .10), (.10, .09, .11), "plate", detail=1); [h.lathe((s * .045, 0, 0), [(.001, 0)] * 2, "gun", 3) for s in ()]
    h.rod((.045, .17, .125), (.045, .215, .12), .035, "gun", 9); h.rod((.045, .213, .12), (.045, .22, .12), .026, "glint", 9)
    return b.finish()


def lobber():
    b = Raider("Lobber", .28, .20, vest="cloth"); k = b.chest; b.pad(1, "plate"); b.pad(-1, "plate"); b.arm(1, (.40, .10, .16), (.20, .36, .10), fat=1.1); b.arm(-1, (-.40, .10, .16), (-.20, .36, .10), fat=1.1)
    k.box((0, -.27, .20), (.46, .16, .40), "plate", .04)
    for s in (-1, 1):  # shells carried on both hips and in both hands
        for i in range(2): k.lathe((s * (.17 + .115 * i), -.40, .02), [(.05, 0), (.055, .03), (.055, .22), (.03, .30), (.008, .34)], "brass" if i else "chalk", 9)
    k.lathe((0, .38, .0), [(.06, 0), (.085, .05), (.085, .20), (.05, .30), (.01, .35)], "chalk", 12); k.lathe((0, .38, .0), [(.088, .08), (.09, .09), (.09, .13), (.088, .14)], "oxblood", 12)
    tube = empty("Tube", b.torso, (0, -.30, .30)); q = Kit(); up = V((0, .20, 1)).normalized(); at = lambda d: up * d
    q.rod(at(-.28), at(.46), .125, "gun", 16); q.rod(at(.36), at(.50), .185, "chalk", 16); q.rod(at(.495), at(.503), .118, "rubber", 16); q.rod(at(-.32), at(-.22), .15, "plate", 14)
    for d in (.0, .16): q.rod(at(d), at(d + .05), .145, "plate", 16)
    q.object("LobberTube", tube); empty("Muzzle", tube, at(.54)); h = b.skull; helmet(h, "leather", r=.14); h.lathe((0, 0, .20), [(.18, 0), (.185, .02), (.12, .05), (.05, .07)], "dazzle", 12)
    return b.finish()


def spinner():
    S_ = 1.34; b = Raider("Spinner", .33, .23, scale=S_); k = b.chest; b.pad(1, "dazzle", 1.35, 2); b.pad(-1, "dazzle", 1.35, 2)
    z = 1.2 / S_ - 1.0; x = .20; b.arm(1, (.50, -.06, .06), (.30, .14, z + .06), fat=1.4); b.arm(-1, (-.40, .28, .06), (.06, .46, z + .13), fat=1.4)
    k.tube([(-.24, -.37, .26), (.24, -.37, .26)], .22, "plate", 18); [k.tube([(q - .025, -.37, .26), (q + .025, -.37, .26)], .24, "chalk", 18) for q in (-.17, .17)]  # drum
    belt = [V(p) for p in ((.26, -.34, .28), (.46, -.26, .18), (.52, -.06, -.02), (.42, .10, z - .02), (.30, .20, z))]; k.tube(belt, 0, "leather", box=(.09, .025))
    for a, c in zip(belt, belt[1:]):
        for i in range(4): p = a.lerp(c, (i + .5) / 4); d = (c - a).normalized(); n = d.cross(V((0, 0, 1))).normalized(); k.rod(p - n.cross(d) * .05, p + n.cross(d) * .05, .018, "brass", 6)
    k.box((x, .18, z), (.20, .34, .20), "gun", .03); k.box((x, .16, z + .13), (.05, .22, .05), "leather", .015); k.rod((x, .34, z), (x, .42, z), .12, "plate", 14); k.box((x, .02, z), (.12, .12, .14), "plate", .02)
    k.limb((0, 0, -.02), (0, 0, .12), [(0, .24, .19), (1, .28, .22)], "leather", 12)
    guns = empty("Barrels", b.torso, (x, .42, z)); q = Kit()
    for i in range(6): a = i * math.tau / 6; o = V((.066 * math.cos(a), 0, .066 * math.sin(a))); q.rod(o, o + V((0, .62, 0)), .026, "gun", 8)
    for y, m in ((.05, "plate"), (.30, "plate"), (.52, "chalk")): q.rod((0, y, 0), (0, y + .06, 0), .108, m, 14)
    q.object("SpinnerBarrels", guns); empty("Muzzle", b.torso, (x, 1.10, z)); h = b.skull; helmet(h, "plate", r=.15); h.box((0, .15, .08), (.22, .08, .18), "chalk", .02); h.box((0, .195, .115), (.17, .012, .03), "glint", .004); h.box((0, -.02, .275), (.20, .05, .03), "chalk", .008)
    return b.finish()


def broadside():
    root = empty("Broadside"); k = Kit(); r = __import__("random").Random(2)
    for s in (-1, 1):  # tracks
        k.prism([(s * 1.42 - .28, -1.75), (s * 1.42 + .28, -1.75), (s * 1.42 + .28, 1.75), (s * 1.42 - .28, 1.75)], .10, .74, "rubber", .12)
        for i in range(17): k.box((s * 1.42, -1.62 + i * .2025, .75), (.58, .10, .05), "plate", .012)
        for i in range(5): k.tube([(s * 1.68, -1.3 + i * .65, .38), (s * 1.74, -1.3 + i * .65, .38)], .24, "gun", 12)
        for i in range(3): k.box((s * 1.73, -1.1 + i * 1.1, .78), (.06, 1.02, .46), ("dazzle", "plate", "dazzle")[i], .02, tilt=("Y", s * -.10)); k.box((s * 1.45, -1.1 + i * 1.1, .97), (.56, 1.02, .06), ("plate", "dazzle", "plate")[i], .02)
    k.prism([(-1.12, -1.85), (1.12, -1.85), (1.12, 1.6), (.6, 2.0), (-.6, 2.0), (-1.12, 1.6)], .22, .96, "plate", .06); k.ngon((0, .15), 1.12, .94, 1.04, "gun", 20, .02)
    for i in range(5): x = -.8 + i * .4; k.limb((x, 1.86 - abs(x) * .3, .5), (x * 1.1, 2.4 - abs(x) * .3, .42), [(0, .09, .09), (1, .008, .008)], "chalk", 7)  # ram
    k.box((0, 1.90, .72), (1.2, .12, .40), "dazzle", .03, tilt=("X", -.3))
    for s in (-1, 1): k.box((s * .62, -1.25, 1.05), (.42, .50, .22), "leather", .05, s * .1); k.lathe((s * .95, -.95, .95), [(.10, 0), (.11, .02), (.11, .30), (.06, .34)], "brass", 10)
    for s in (-1, 1): k.box((s * .9, 1.52, 1.04), (.18, .12, .14), "plate", .02); k.rod((s * .9, 1.58, 1.05), (s * .9, 1.60, 1.05), .055, "glint", 10)
    k.object("BroadsideHull", root)
    e = empty("Engine", root, (0, -1.85, .75)); k = Kit(); k.box((0, -.08, .02), (1.5, .5, .62), "gun", .05); k.box((0, -.345, .02), (1.2, .03, .40), "grille", .01)
    for i in range(6): x = -.55 + i * .22; k.tube([(x, -.05, .30), (x, -.05, .46), (x * 1.1, -.25, .56)], .055, "brass", 8); k.rod((x * 1.1, -.25, .56), (x * 1.12, -.29, .58), .066, "chalk", 8)
    k.object("BroadsideEngine", e)
    ring = empty("Ring", root, (0, .15, 1.2)); k = Kit(); k.ngon((0, 0), .98, -.16, .14, "plate", 12, .04); k.ngon((0, 0), .80, .12, .20, "dazzle", 12, .02)
    for i in range(6):
        a = i * math.tau / 6; f = V((-math.sin(a), math.cos(a), 0)); k.box(f * .98, (.32, .34, .30), "gun", .04, a); k.rod(f * 1.1, f * 1.62, .062, "gun", 12); k.rod(f * 1.50, f * 1.70, .092, "chalk", 12); k.rod(f * 1.695, f * 1.703, .055, "rubber", 10); k.box(f * .95 + V((0, 0, .17)), (.14, .22, .05), "brass", .012, a)
        for y in (1.18, 1.28, 1.38): k.rod(f * y, f * (y + .05), .080, "plate", 12)
        m = empty("Muzzle%d" % (i + 1), ring, f * 1.76); m.rotation_euler = (0, 0, a)
    k.object("BroadsideRing", ring)
    top = empty("Cannons", root, (0, .15, 1.42)); k = Kit(); k.lathe((0, 0, 0), [(.52, -.04), (.55, 0), (.55, .06), (.46, .10)], "gun", 18); k.prism([(-.50, -.55), (.50, -.55), (.58, -.1), (.40, .50), (-.40, .50), (-.58, -.1)], .08, .46, "plate", .07)
    k.prism([(-.30, -.30), (.30, -.30), (.30, .10), (.18, .30), (-.18, .30), (-.30, .10)], .44, .52, "chalk", .02); k.ball((-.10, .02, .52), (.065, .085, .02), "rubber", detail=1); k.ball((.10, .02, .52), (.065, .085, .02), "rubber", detail=1); k.box((0, -.12, .525), (.05, .08, .015), "rubber", .003); [k.box((q, -.24, .525), (.025, .09, .015), "rubber", .002) for q in (-.12, -.04, .04, .12)]  # a skull on the roof, upright for the camera
    for s in (-1, 1): k.rod((s * .24, .40, .26), (s * .24, 1.42, .26), .092, "gun", 14); k.rod((s * .24, .40, .26), (s * .24, .72, .26), .13, "plate", 14); k.rod((s * .24, 1.24, .26), (s * .24, 1.52, .26), .14, "dazzle", 14); k.rod((s * .24, 1.515, .26), (s * .24, 1.525, .26), .09, "rubber", 12); empty("Muzzle" + ("L" if s < 0 else "R"), top, (s * .24, 1.58, .26))
    k.object("BroadsideCannons", top)
    cap = empty("Captain", root, (0, -1.35, .96)); b = Raider("Boss", .27, .18); q = b.chest; b.pad(1, "chalk", 1.2, 2); b.pad(-1, "chalk", 1.2, 2); b.arm(1, (.42, .12, .55), (.34, .30, .86), "oxblood", 1.1); b.arm(-1, (-.42, .06, .16), (-.22, .28, .08), "oxblood", 1.1); q.rod((.34, .28, .84), (.30, .60, 1.02), .035, "gun", 8)
    for s in (-1, 0, 1): q.box((s * .16, -.24, -.12), (.17, .04, .62), "oxblood", .015, s * .25, ("X", -.18))
    helmet(b.skull, "plate"); b.skull.prism([(-.24, -.05), (.24, -.05), (.10, .20), (-.10, .20)], .19, .25, "oxblood", .02); b.skull.prism([(-.24, -.05), (.24, -.05), (.12, -.16), (-.12, -.16)], .19, .30, "oxblood", .02); b.skull.box((0, .08, .26), (.12, .10, .02), "chalk", .006)
    b.finish().parent = cap
    k = Kit(); k.box((0, 0, .06), (.8, .62, .08), "plate", .02); k.tube([(-.42, .30, .06), (-.42, .30, .75), (.42, .30, .75), (.42, .30, .06)], .025, "gun", 6); k.object("BossStep", root, (0, -1.35, .92)); cap.location.z = .99
    return root


start(); raider_surfaces()
who = [("gunhand", gunhand, "Gunhand", "Common rifleman. Muzzle for character_visual.gd: (0.14, 0.2, -1.12)."),
       ("scatter", scatter, "Scatter", "Shotgunner who runs at you. Muzzle: (0.1, 0.2, -0.82)."),
       ("shield", shield, "Shield", "Carries a hull panel that should bounce shots back. Plate is a separate part, 1.6 m wide, 0.62 m in front. Muzzle: (0.42, 0.2, -1.06)."),
       ("longshot", longshot, "Longshot", "Sniper in a dark-red cloak. Muzzle: (0.12, 0.2, -1.8)."),
       ("lobber", lobber, "Lobber", "Carries a mortar on the back; Tube slides down to recoil. Muzzle is on Tube and points up."),
       ("spinner", spinner, "Spinner", "Heavy with a rotary gun. Turn Barrels about their length. The model is scaled by 1.34. Muzzle: (0.2, -0.104, -1.1)."),
       ("broadside", broadside, "The Broadside", "Boss: a gun wagon. Turn Ring (Muzzle1-6) and Cannons (MuzzleL, MuzzleR). Captain can be removed. Engine, at the back, is the weak spot.")]
models = [f() for _, f, _, _ in who]
bpy.context.view_layer.update(); drop_hidden(models)
bake("raider_enemies", models, 2048 if QUICK else 4096, ground=models, sizes={"rubber": .7})
for root, (name, _, title, notes) in zip(models, who): save(root, name, "raider_enemies", title, "enemy", notes)
