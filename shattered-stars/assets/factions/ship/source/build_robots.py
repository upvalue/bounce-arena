"""Robots for the wave game: ones that touch you, ones that leave bombs, and their boss.
What each does is in art/ship/ENEMIES.md.

  blender -b --factory-startup -P assets/factions/ship/source/build_robots.py -- [quick]

Moving parts are separate objects, found by name:
  mite          LegsA, LegsB (swing opposite ways about the upright axis)
  minelayer     Drum (turns about the upright axis), Drop (where a bomb appears)
  bomb          Lamp
  walking_bomb  LegL, LegR (swing forward and back), Lamp
  rammer        Ram (slides back while it warns), WheelL, WheelR (roll about the sideways axis)
  hauler        Plough, HatchL, HatchR (swing up about the front-to-back axis), Engine, Drop
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ship import *


def ring(r, z, n=20, c=(0, 0)):
    return [(c[0] + r * math.cos(i * math.tau / n), c[1] + r * math.sin(i * math.tau / n), z) for i in range(n)]


def tracks(k, x, y0, y1, w, h, teeth):
    """A crawler track running front to back at x."""
    k.prism([(x - w / 2, y0), (x + w / 2, y0), (x + w / 2, y1), (x - w / 2, y1)], .02, h, "rubber", .06)
    step = (y1 - y0 - .08) / teeth
    for i in range(teeth): k.box((x, y0 + .04 + step * (i + .5), h + .004), (w * 1.04, step * .5, .03), "dark", .006)


def bombshell(k, c, r, lamp=False):
    """The bomb, also seen loaded in the minelayer's drum and on the boss."""
    c = Vector(c); k.ball(c, (r, r, r * .82), "shell", detail=1); k.lathe(c, [(r * 1.0, -r * .14), (r * 1.08, -r * .10), (r * 1.08, r * .10), (r * 1.0, r * .14)], "hazard", 16)
    for i in range(6):
        t = i * math.tau / 6; k.rod(c + Vector((math.cos(t), math.sin(t), .55)) * r * .72, c + Vector((math.cos(t), math.sin(t), .60)) * r * .98, r * .13, "steel", 6)
    k.lathe(c, [(r * .42, r * .70), (r * .42, r * .86), (r * .34, r * .90)], "dark", 12)
    if lamp: k.lathe(c, [(r * .24, r * .88), (r * .24, r * 1.0), (r * .14, r * 1.06)], "eye", 10)


def mite():
    root = empty("Mite"); k = Kit()
    k.prism([(-.13, -.24), (.13, -.24), (.21, -.06), (.17, .16), (.07, .25), (-.07, .25), (-.17, .16), (-.21, -.06)], .13, .27, "shell", .04)
    k.prism([(-.09, -.19), (.09, -.19), (.14, -.05), (.10, .10), (-.10, .10), (-.14, -.05)], .26, .34, "paint", .035)
    k.box((0, -.05, .345), (.05, .14, .02), "hazard", .005)
    k.box((0, .235, .22), (.15, .05, .06), "dark", .012); k.box((0, .15, .285), (.13, .06, .025), "eye", .008)
    for s in (-1, 1):  # biting jaws
        k.box((s * .075, .32, .17), (.045, .18, .05), "steel", .012, s * .30, top=(.7, .9)); k.box((s * .045, .41, .17), (.03, .08, .04), "blade", .006, s * .75)
    k.tube([(-.10, -.25, .22), (.10, -.25, .22)], .06, "dark", 10); k.rod((.08, -.18, .32), (.13, -.26, .48), .007, "dark", 5)
    k.object("MiteBody", root)
    for name, legs in (("LegsA", ((1, .55), (-1, 0), (1, -.6))), ("LegsB", ((-1, .55), (1, 0), (-1, -.6)))):
        g = empty(name, root, (0, 0, .20)); k = Kit()
        for s, t in legs:
            d = Vector((s * math.cos(t), math.sin(t), 0)); a = d * .15; b = d * .30 + Vector((0, 0, .10)); c = d * .43 + Vector((0, 0, -.19))
            k.rod(a, b, .028, "dark", 6); k.ball(b, .038, "paint", detail=0); k.limb(b, c, [(0, .032, .032), (.5, .028, .028), (1, .010, .010)], "steel", 6)
        k.object("Mite" + name, g)
    return root


def bomb():
    root = empty("Bomb"); k = Kit(); bombshell(k, (0, 0, .30), .32)  # large for its kind: it has to be spotted in a crowd
    for i in range(3):
        t = i * math.tau / 3 + .5; f = Vector((math.cos(t), math.sin(t), 0)); k.rod(f * .26 + Vector((0, 0, .20)), f * .41 + Vector((0, 0, .02)), .035, "steel", 6); k.lathe(f * .41, [(.075, 0), (.06, .035)], "dark", 8)
    k.object("BombShell", root)
    lamp = empty("Lamp", root, (0, 0, .57)); k = Kit(); k.lathe((0, 0, 0), [(.12, 0), (.12, .045), (.07, .085)], "eye", 14); k.object("BombLamp", lamp)
    return root


def minelayer():
    root = empty("Minelayer"); k = Kit()
    for s in (-1, 1): tracks(k, s * .48, -.50, .50, .20, .30, 11); k.box((s * .59, 0, .16), (.03, .62, .10), "steel", .012)
    k.prism([(-.38, -.58), (.38, -.58), (.38, .36), (.22, .62), (-.22, .62), (-.38, .36)], .12, .40, "shell", .05)
    k.prism([(-.30, .20), (.30, .20), (.18, .54), (-.18, .54)], .38, .54, "paint", .045); k.box((0, .575, .30), (.30, .06, .11), "dark", .02); k.box((0, .612, .31), (.22, .012, .035), "eye", .004); k.box((0, .42, .55), (.20, .07, .03), "eye", .008)
    k.lathe((0, -.12, 0), [(.42, .38), (.44, .40), (.44, .45), (.40, .47)], "steel", 24)
    k.box((0, -.64, .18), (.40, .22, .05), "hazard", .015, 0, ("X", .35))  # the chute they roll down
    for s in (-1, 1): k.box((s * .21, -.64, .23), (.03, .26, .10), "dark", .01, 0, ("X", .35)); k.box((s * .34, -.42, .42), (.08, .22, .05), "grille", .01)
    k.rod((.26, .22, .5), (.32, .14, .95), .009, "dark", 5); k.ball((.32, .14, .95), .025, "eye", detail=0)
    k.object("MinelayerHull", root)
    drum = empty("Drum", root, (0, -.12, .47)); k = Kit()
    k.lathe((0, 0, 0), [(.40, 0), (.40, .05), (.38, .06)], "dark", 24); k.lathe((0, 0, 0), [(.10, .05), (.10, .30), (.07, .33)], "steel", 12)
    for i in range(5):  # one gap: the bomb it has just dropped
        t = -math.pi / 2 + (i + 1) * math.tau / 6; f = Vector((math.cos(t), math.sin(t), 0)); bombshell(k, f * .27 + Vector((0, 0, .15)), .125, True)
    for i in range(6): t = -math.pi / 2 + (i + .5) * math.tau / 6; f = Vector((math.cos(t), math.sin(t), 0)); k.box(f * .24 + Vector((0, 0, .11)), (.28, .02, .12), "paint", .006, t)
    k.object("MinelayerDrum", drum); empty("Drop", root, (0, -.95, 0))
    return root


def walking_bomb():
    root = empty("WalkingBomb"); k = Kit(); c = Vector((0, 0, .82))
    k.ball(c, (.36, .36, .34), "paint", detail=2); k.lathe(c, [(.355, -.07), (.385, -.05), (.385, .05), (.355, .07)], "hazard", 22)
    for i in range(8): t = i * math.tau / 8 + .39; k.rod(c + Vector((math.cos(t) * .24, math.sin(t) * .24, .22)), c + Vector((math.cos(t) * .29, math.sin(t) * .29, .28)), .04, "steel", 8)
    k.lathe(c, [(.17, .30), (.17, .35), (.13, .37)], "dark", 14)
    k.box((0, .33, .80), (.26, .10, .15), "dark", .03); k.box((0, .385, .80), (.18, .012, .05), "eye", .005)
    k.box((0, -.34, .80), (.24, .14, .26), "shell", .03); k.box((0, -.415, .80), (.16, .02, .16), "grille", .005)
    k.tube([(-.08, -.36, .92), (-.16, -.30, 1.10), (-.10, -.12, 1.17)], .022, "wire", 6); k.tube([(.08, -.36, .92), (.17, -.28, 1.08), (.11, -.10, 1.17)], .022, "rubber", 6)
    k.tube([(-.24, 0, .56), (.24, 0, .56)], .08, "steel", 12); k.object("WalkingBombBody", root)
    for s, n in ((-1, "LegL"), (1, "LegR")):
        leg = empty(n, root, (s * .28, 0, .56)); k = Kit(); k.tube([(-.05, 0, 0), (.05, 0, 0)], .10, "shell", 12)
        k.box((s * .02, -.10, -.12), (.09, .12, .28), "shell", .025, 0, ("X", -.7)); k.tube([(-.05, -.19, -.23), (.07, -.19, -.23)], .055, "steel", 10)
        k.rod((s * .02, -.19, -.23), (s * .02, .02, -.49), .035, "steel", 8); k.rod((s * .05, -.12, -.20), (s * .05, .03, -.42), .018, "dark", 6)
        for a in (-.45, 0, .45): k.box((s * .02 + math.sin(a) * .12, .04 + math.cos(a) * .12, -.53), (.06, .22, .05), "dark", .015, -a, top=(.8, .8))
        k.box((s * .02, -.09, -.53), (.06, .14, .05), "dark", .015); k.object("WalkingBomb" + n, leg)
    lamp = empty("Lamp", root, (0, 0, 1.19)); k = Kit(); k.lathe((0, 0, 0), [(.10, 0), (.10, .05), (.06, .09)], "eye", 14); k.object("WalkingBombLamp", lamp)
    return root


def rammer():
    root = empty("Rammer"); k = Kit()
    k.prism([(-.24, -.72), (.24, -.72), (.32, -.40), (.30, .22), (-.30, .22), (-.32, -.40)], .22, .58, "shell", .05)
    k.prism([(-.18, -.60), (.18, -.60), (.24, -.36), (.20, .12), (-.20, .12), (-.24, -.36)], .56, .72, "paint", .045)
    k.box((0, -.10, .73), (.12, .34, .03), "hazard", .008); k.box((0, .06, .74), (.22, .06, .035), "eye", .008)
    for s in (-1, 1):  # exhausts and pistons that drive the ram
        k.tube([(s * .16, -.46, .66), (s * .20, -.66, .80), (s * .22, -.86, .84)], .055, "steel", 10); k.tube([(s * .22, -.84, .84), (s * .223, -.90, .845)], .065, "dark", 10)
        k.rod((s * .20, .16, .40), (s * .20, .40, .40), .075, "dark", 12); k.box((s * .30, -.20, .62), (.10, .40, .06), "grille", .01)
    k.tube([(-.44, -.12, .40), (.44, -.12, .40)], .07, "steel", 10); k.box((0, -.74, .38), (.30, .10, .22), "dark", .02)
    k.lathe((0, -.66, .02), [(.05, 0), (.10, .05), (.10, .12), (.05, .17)], "rubber", 12); k.object("RammerHull", root)
    for s, n in ((-1, "WheelL"), (1, "WheelR")):
        w = empty(n, root, (s * .50, -.12, .40)); k = Kit(); k.tube([(-.11, 0, 0), (.11, 0, 0)], .385, "rubber", 20); k.tube([(-.125, 0, 0), (.125, 0, 0)], .24, "paint", 14); k.tube([(-.145, 0, 0), (.145, 0, 0)], .10, "steel", 8)
        for i in range(12): t = i * math.tau / 12; k.box((0, .385 * math.cos(t), .385 * math.sin(t)), (.23, .07, .05), "dark", .01, 0, ("X", t - math.pi / 2))
        for i in range(5): t = i * math.tau / 5; k.bolts([(x, .17 * math.cos(t), .17 * math.sin(t)) for x in (-.125, .125)], .025, axis=(1, 0, 0))
        k.object("Rammer" + n, w)
    ram = empty("Ram", root, (0, .40, .40)); k = Kit()
    for s in (-1, 1): k.rod((s * .20, -.26, 0), (s * .20, .10, 0), .045, "steel", 10)
    k.prism([(-.50, .06), (.50, .06), (.46, .26), (.16, .44), (-.16, .44), (-.46, .26)], -.28, .20, "shell", .05); k.prism([(-.42, .10), (.42, .10), (.38, .24), (.13, .37), (-.13, .37), (-.38, .24)], .19, .26, "hazard", .02)
    for x, y, a in ((-.34, .36, .52), (0, .47, 0), (.34, .36, -.52)): k.limb((x, y - .06, 0), (x - math.sin(a) * .22, y - .06 + math.cos(a) * .22, 0), [(0, .10, .10), (.4, .07, .07), (1, .012, .012)], "blade", 8)
    k.bolts([(x, .11, .26) for x in (-.36, 0, .36)], .026); k.object("RammerRam", ram)
    return root


def hauler():
    root = empty("Hauler"); k = Kit()
    for s in (-1, 1):
        tracks(k, s * 1.14, -1.70, 1.10, .56, .72, 20); k.box((s * 1.43, -.30, .36), (.06, 2.2, .34), "steel", .02)
        for i in range(5): k.tube([(s * 1.44, -1.25 + i * .48, .34), (s * 1.49, -1.25 + i * .48, .34)], .17, "paint", 12)
        k.box((s * 1.16, -.30, .82), (.66, 2.5, .10), "shell", .03); k.box((s * 1.16, -.30, .885), (.50, 2.2, .03), "grille", .01)
        for y in (-1.35, .75): k.box((s * 1.16, y, .89), (.60, .16, .05), "hazard", .012)
    k.prism([(-.86, -1.60), (.86, -1.60), (.86, 1.10), (.60, 1.42), (-.60, 1.42), (-.86, 1.10)], .24, 1.10, "shell", .07)
    # the cab: a hunched head with one wide eye
    k.prism([(-.62, .50), (.62, .50), (.70, .84), (.40, 1.34), (-.40, 1.34), (-.70, .84)], 1.08, 1.62, "paint", .08); k.box((0, 1.33, 1.34), (.70, .10, .24), "dark", .03); k.box((0, 1.385, 1.36), (.54, .02, .08), "eye", .008)
    k.box((0, 1.10, 1.63), (.62, .12, .05), "eye", .012); k.box((0, .80, 1.635), (.26, .30, .04), "hazard", .01); k.bolts([(x, y, 1.63) for x in (-.48, .48) for y in (.62, .86)], .035)
    for s in (-1, 1):
        k.box((s * .74, .86, 1.34), (.16, .50, .34), "shell", .04, top=(.8, .85)); k.rod((s * .50, .56, 1.6), (s * .58, .40, 2.15), .014, "dark", 5)
        k.box((s * .50, 1.45, .66), (.24, .50, .22), "dark", .03); k.rod((s * .50, 1.4, .80), (s * .50, 1.86, .62), .07, "steel", 10)  # arms that hold the plough
    k.box((0, -.30, 1.11), (1.36, 1.42, .06), "dark", .02)  # the bay under the hatches
    for x in (-.4, 0, .4):
        for y in (-.75, -.30, .15): k.ball((x, y, 1.13), (.13, .15, .09), "shell", detail=1); k.box((x, y + .09, 1.20), (.09, .035, .02), "eye", .004)
    k.box((0, -.30, 1.20), (.05, 1.44, .14), "steel", .012)
    for s in (-1, 1): k.box((s * .74, -.30, 1.18), (.10, 1.5, .16), "shell", .03)
    k.tube([(-.70, -1.0, 1.1), (-.84, -1.3, 1.24), (-.60, -1.62, 1.12)], .05, "rubber", 7); k.tube([(.70, -1.0, 1.1), (.86, -1.25, 1.22), (.62, -1.62, 1.12)], .04, "wire", 7)
    k.box((0, -1.74, .28), (1.0, .34, .06), "hazard", .02, 0, ("X", .35)); k.object("HaulerHull", root)
    for s, n in ((-1, "HatchL"), (1, "HatchR")):
        h = empty(n, root, (s * .71, -.30, 1.28)); k = Kit(); k.box((-s * .345, 0, 0), (.67, 1.40, .07), "paint", .025); k.box((-s * .33, 0, .045), (.44, 1.0, .03), "shell", .012); k.box((-s * .62, 0, .042), (.07, 1.30, .02), "hazard", .006)
        for y in (-.5, .5): k.tube([(0, y - .10, .02), (0, y + .10, .02)], .06, "steel", 10)
        k.bolts([(-s * x, y, .04) for x in (.12, .52) for y in (-.62, .62)], .03); k.object("Hauler" + n, h)
    e = empty("Engine", root, (0, -1.50, 1.10)); k = Kit()  # the weak spot, glowing from above and behind
    k.box((0, 0, .12), (1.20, .56, .34), "dark", .05)
    for i in range(5): k.box((-.42 + i * .21, 0, .30), (.11, .42, .03), "eye", .006); k.box((-.42 + i * .21, -.285, .12), (.11, .02, .22), "eye", .006)
    for i in range(6): k.box((-.525 + i * .21, 0, .31), (.06, .54, .07), "steel", .012); k.box((-.525 + i * .21, -.29, .12), (.06, .05, .30), "steel", .012)
    for s in (-1, 1): k.tube([(s * .70, .05, 0), (s * .70, .05, .50), (s * .74, -.12, .66)], .085, "steel", 12); k.tube([(s * .737, -.10, .645), (s * .745, -.15, .69)], .10, "dark", 12)
    k.object("HaulerEngine", e)
    p = empty("Plough", root, (0, 1.80, .10)); k = Kit(); out = [(-1.60, -.16), (-.60, .22), (.60, .22), (1.60, -.16)]
    for z0, z1, back, m in ((-.04, .30, .20, "steel"), (.29, .86, .10, "shell"), (.85, 1.08, .0, "hazard")):  # leans back towards the top
        k.prism([(x, y + back) for x, y in out] + [(x, y - .16) for x, y in out[::-1]], z0, z1, m, .04)
    for i in range(9): x = -1.4 + i * .35; y = .22 - max(0, abs(x) - .6) * .38; k.box((x, y + .26, .06), (.16, .24, .16), "blade", .03, -math.copysign(.36, x) if abs(x) > .6 else 0, top=(.7, .5))
    for x in (-1.1, -.38, .38, 1.1): y = .22 - max(0, abs(x) - .6) * .38; k.box((x, y + .10, .56), (.10, .10, .56), "dark", .02, -math.copysign(.36, x) if abs(x) > .6 else 0)
    k.object("HaulerPlough", p); empty("Drop", root, (0, -2.25, 0))
    return root


start()
# the same paints as build_enemies.py
surface("paint", "4a2a18", "8a4e2e", .1, .6, bare=("5c5a55", .9, .42), wear=1., rust=.45, dirt=1.1)
surface("shell", "3c3e40", "74756c", .35, .55, bare=("85857d", .9, .36), wear=1., rust=.3, dirt=1.1)
surface("wire", "401a12", "6a2c1c", 0, .6, wear=0, rust=0, bumps=.2)
surface("blade", "585c5e", "9a9e9e", .9, .28, wear=.5, rust=.3)
surface("eye", "1c0c04", "2c1408", 0, .3, wear=0, rust=0, dirt=0, glow=("e8560e", 1.))
built = {f.__name__: f() for f in (mite, bomb, minelayer, walking_bomb, rammer, hauler)}
for r in built.values(): r["keep"] = True
bpy.context.view_layer.update(); trim(built.values()); drop_hidden(list(built.values()))
bake("ship_robots", list(built.values()), 1024 if QUICK else 4096, ground=list(built.values()), sizes={"rubber": .6, "dark": .75})
for name, title, notes in (
        ("mite", "Mite", "Tiny biter that comes in packs. Swing LegsA and LegsB opposite ways about the upright axis."),
        ("bomb", "Bomb", "Blink Lamp, faster before it goes off."),
        ("minelayer", "Minelayer", "Turn Drum a sixth of a turn as a bomb appears at Drop."),
        ("walking_bomb", "Walking bomb", "Swing LegL and LegR forward and back. Blink Lamp."),
        ("rammer", "Rammer", "Slide Ram back as a warning, forward for the charge. Roll WheelL and WheelR."),
        ("hauler", "Hauler", "Boss. Plough stops bullets, Engine is the weak spot, HatchL and HatchR open to let mites out, bombs appear at Drop.")):
    save(built[name], name, "ship_robots", title, "prop" if name == "bomb" else "enemy", notes)
