"""The ship's automatons, now run by the rogue AI: a fixed turret, a walking guard and a floor scrubber.

  blender -b --factory-startup -P assets/factions/ship/source/build_enemies.py -- [quick]

Moving parts are separate objects, found by name:
  turret    Head (turns left and right), Barrels (slides back when firing), MuzzleL, MuzzleR
  guard     Hips, Torso, Head, LThigh, LShin, RThigh, RShin, as scripts/character_visual.gd expects, and Muzzle
  scrubber  Body, SawL, SawR (spin about their upright axis), Lamp
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ship import *


def turret():
    root = empty("Turret"); k = Kit()
    k.ngon((0, 0), .66, 0, .10, "dark", 8, .025); k.ngon((0, 0), .56, .09, .17, "hazard", 8, .02); k.ngon((0, 0), .46, .16, .30, "shell", 8, .03)
    for i in range(4):  # clamped to the deck
        t = math.pi / 4 + i * math.pi / 2; f = Vector((math.cos(t), math.sin(t), 0))
        k.box(f * .62 + Vector((0, 0, .10)), (.34, .24, .16), "shell", .03, t, top=(.7, .85)); k.box(f * .78 + Vector((0, 0, .05)), (.16, .30, .10), "steel", .02, t)
        k.bolts([f * .78 + Vector((-f.y, f.x, 0)) * s + Vector((0, 0, .10)) for s in (-.09, .09)], .026)
        k.box(f * .36 + Vector((0, 0, .46)), (.16, .07, .42), "steel", .015, t, ("Y", -.22))
    k.lathe((0, 0, 0), [(.30, .28), (.30, .36), (.20, .42), (.20, .72), (.27, .76), (.34, .80), (.34, .88)], "dark", 14)
    for z in (.48, .56, .64): k.lathe((0, 0, 0), [(.20, z), (.235, z + .01), (.235, z + .035), (.20, z + .045)], "rubber", 14)
    k.tube([(-.18, -.10, .80), (-.42, -.28, .66), (-.50, -.40, .30), (-.52, -.60, .05), (-.40, -.90, .035)], .035, "rubber", 6)
    k.tube([(.10, -.20, .80), (.22, -.44, .60), (.28, -.52, .25), (.20, -.74, .04), (.26, -.95, .03)], .025, "wire", 6)
    k.object("TurretBase", root)
    head = empty("Head", root, (0, 0, .88)); k = Kit()
    k.lathe((0, 0, 0), [(.33, 0), (.36, .02), (.36, .08), (.30, .10)], "steel", 16)
    k.prism([(-.30, -.36), (.30, -.36), (.38, -.10), (.34, .26), (.16, .40), (-.16, .40), (-.34, .26), (-.38, -.10)], .08, .42, "shell", .05)
    k.prism([(-.22, -.30), (.22, -.30), (.26, -.06), (.20, .22), (-.20, .22), (-.26, -.06)], .40, .54, "paint", .05)
    k.box((0, -.16, .55), (.26, .20, .05), "grille", .01); k.box((0, .08, .55), (.12, .20, .05), "hazard", .012)
    k.box((0, .37, .24), (.24, .10, .17), "dark", .025); k.box((0, .425, .24), (.15, .02, .06), "eye", .008)  # its one eye
    k.box((0, .235, .515), (.10, .06, .05), "dark", .012); k.box((0, .22, .546), (.055, .05, .02), "eye", .006)  # and a light that reads from above
    for s in (-1, 1):
        k.box((s * .43, .02, .28), (.16, .46, .26), "shell", .04, top=(.8, .85)); k.box((s * .515, .02, .28), (.03, .26, .13), "grille", .008)
        k.box((s * .43, .04, .42), (.09, .24, .03), "steel", .008); k.bolts([(s * .36, y, .435) for y in (-.12, .2)], .016)
    k.tube([(-.20, -.42, .30), (.20, -.42, .30)], .15, "steel", 14)  # ammunition drum as a counterweight
    for x in (-.14, 0, .14): k.tube([(x - .02, -.42, .30), (x + .02, -.42, .30)], .165, "dark", 14)
    k.rod((-.24, -.24, .5), (-.30, -.30, .92), .010, "dark", 5); k.ball((-.30, -.30, .92), .022, "eye", detail=0)
    k.object("TurretHead", head)
    guns = empty("Barrels", head, (0, .10, .32)); k = Kit()  # 1.2 m up, where bullets fly
    for s in (-1, 1):
        x = s * .43; k.box((x, .22, 0), (.12, .26, .13), "dark", .02)
        k.rod((x, .30, 0), (x, .86, 0), .040, "steel", 12)
        for i in range(4): k.rod((x, .38 + i * .085, 0), (x, .42 + i * .085, 0), .062, "dark", 12)
        k.rod((x, .78, 0), (x, .94, 0), .066, "dark", 10); k.rod((x, .935, 0), (x, .945, 0), .036, "eye", 10)
        k.rod((x, .30, -.055), (x, .62, -.055), .018, "steel", 8)
    k.object("TurretBarrels", guns)
    for s, n in ((-1, "MuzzleL"), (1, "MuzzleR")): empty(n, guns, (s * .43, .98, 0))
    return root


def guard():
    root = empty("Guard"); hips = empty("GuardHips", root, (0, 0, .90)); k = Kit()
    k.box((0, 0, .02), (.34, .24, .14), "dark", .03); k.tube([(-.24, 0, -.02), (.24, 0, -.02)], .085, "steel", 12); k.box((0, .13, .01), (.16, .05, .16), "paint", .02)
    k.object("GuardPelvis", hips)
    for s, t in ((-1, "L"), (1, "R")):
        k = Kit(); k.tube([(-.07, 0, 0), (.07, 0, 0)], .12, "paint", 12); k.tube([(-.085, 0, 0), (.085, 0, 0)], .06, "steel", 10)
        k.box((0, .02, -.21), (.13, .16, .30), "shell", .03, top=(1, 1.15)); k.box((s * .07, .02, -.20), (.03, .10, .20), "dark", .01)
        k.rod((-s * .05, -.09, -.06), (-s * .05, -.08, -.36), .022, "steel", 8)
        thigh = k.object("Guard%sThighMesh" % t, None); holder = empty("Guard%sThigh" % t, hips, (s * .22, 0, -.02)); thigh.parent = holder
        k = Kit(); k.tube([(-.08, 0, 0), (.08, 0, 0)], .085, "steel", 12)
        k.box((0, -.01, -.20), (.10, .11, .30), "dark", .02); k.box((0, .06, -.18), (.13, .05, .24), "shell", .02, top=(1.1, 1))
        k.rod((s * .06, -.07, -.05), (s * .06, -.05, -.34), .018, "steel", 8)
        k.box((0, .05, -.405), (.20, .36, .07), "shell", .025, top=(.75, .7)); k.box((0, .05, -.44), (.22, .40, .04), "rubber", .01)
        for x in (-.07, .07): k.box((x, .25, -.43), (.07, .10, .06), "steel", .015)
        shin = k.object("Guard%sShinMesh" % t, None); holder2 = empty("Guard%sShin" % t, holder, (0, 0, -.42)); shin.parent = holder2
    torso = empty("GuardTorso", hips, (0, 0, .10)); k = Kit()
    k.lathe((0, 0, 0), [(.12, -.02), (.12, .10)], "rubber", 12)
    k.box((0, 0, .28), (.56, .36, .40), "paint", .06, top=(1.16, 1.05)); k.box((0, .17, .30), (.36, .08, .28), "dark", .03); k.box((0, .215, .34), (.26, .02, .12), "grille", .005)
    k.box((.09, .22, .22), (.05, .02, .03), "eye", .004)
    k.box((0, -.23, .30), (.42, .16, .36), "dark", .04); k.box((0, -.24, .485), (.30, .12, .03), "grille", .006)  # cooling unit
    for x in (-.14, .14): k.lathe((x, -.24, .46), [(.05, 0), (.05, .12), (.035, .13)], "steel", 10)
    k.box((0, .02, .495), (.30, .24, .05), "hazard", .015)
    for s in (-1, 1):  # slab shoulders
        k.box((s * .42, 0, .42), (.22, .38, .20), "paint", .05, tilt=("Y", s * .16), top=(.85, .85)); k.box((s * .43, 0, .525), (.12, .22, .03), "steel", .01, tilt=("Y", s * .16))
        k.bolts([(s * .43, y, .545) for y in (-.15, .15)], .018); k.tube([(s * .30, 0, .36), (s * .44, 0, .36)], .09, "steel", 12)
    # right arm is the gun: muzzle 1.2 m up, where bullets fly
    k.box((.43, .06, .24), (.17, .30, .20), "dark", .03); k.box((.43, .26, .20), (.20, .38, .20), "shell", .035); k.box((.43, .26, .31), (.08, .26, .04), "steel", .01)
    k.rod((.43, .42, .20), (.43, .80, .20), .048, "steel", 12); k.rod((.43, .70, .20), (.43, .86, .20), .072, "dark", 10); k.rod((.43, .855, .20), (.43, .865, .20), .04, "eye", 10)
    for y in (.50, .57, .64): k.rod((.43, y, .20), (.43, y + .03, .20), .066, "dark", 12)
    k.tube([(.34, .10, .16), (.26, .16, .06), (.24, -.05, .02), (.20, -.20, .14)], .025, "wire", 6)
    # left arm is a loader's clamp
    k.box((-.43, .02, .22), (.13, .15, .26), "dark", .025); k.tube([(-.51, .03, .08), (-.35, .03, .08)], .08, "steel", 12); k.box((-.43, .20, .07), (.14, .30, .13), "shell", .03)
    for s in (-1, 1): k.box((-.43 + s * .07, .42, .07), (.035, .20, .11), "steel", .012, s * -.14); k.box((-.43 + s * .045, .53, .07), (.03, .10, .10), "hazard", .01, s * .4)
    k.object("GuardChest", torso); empty("Muzzle", torso, (.43, .90, .20))
    head = empty("GuardHead", torso, (0, .06, .50)); k = Kit()
    k.lathe((0, 0, 0), [(.08, 0), (.08, .05)], "rubber", 10); k.box((0, .02, .13), (.30, .26, .17), "shell", .045, top=(.82, .8)); k.box((0, .13, .12), (.27, .06, .09), "dark", .015); k.box((0, .163, .125), (.20, .012, .030), "eye", .004)
    k.box((0, .03, .225), (.05, .17, .03), "eye", .008); k.box((-.165, 0, .13), (.04, .12, .10), "steel", .012); k.rod((.14, -.06, .16), (.17, -.10, .40), .008, "dark", 5)
    k.object("GuardSkull", head)
    return root


def scrubber():
    root = empty("Scrubber"); k = Kit()
    for s in (-1, 1):  # tracks
        k.prism([(s * .40 - .09, -.36), (s * .40 + .09, -.36), (s * .40 + .09, .28), (s * .40 - .09, .28)], .02, .26, "rubber", .05)
        for i in range(9): k.box((s * .40, -.34 + i * .075, .262), (.19, .034, .025), "dark", .006)
        k.box((s * .50, -.04, .14), (.03, .44, .10), "steel", .012)
    k.object("ScrubberTracks", root)
    body = empty("Body", root, (0, 0, .16)); k = Kit()
    k.prism([(-.34, -.42), (.34, -.42), (.38, -.10), (.34, .30), (.16, .44), (-.16, .44), (-.34, .30), (-.38, -.10)], 0, .24, "shell", .05)
    k.prism([(-.24, -.30), (.24, -.30), (.24, .10), (.12, .24), (-.12, .24), (-.24, .10)], .22, .36, "paint", .045)
    k.box((0, .02, .37), (.14, .30, .03), "hazard", .008); k.box((0, .40, .16), (.30, .10, .10), "dark", .02); k.box((0, .455, .17), (.22, .012, .03), "eye", .004)
    k.tube([(-.22, -.34, .32), (.22, -.34, .32)], .12, "steel", 14)
    for x in (-.15, .15): k.tube([(x - .02, -.34, .32), (x + .02, -.34, .32)], .132, "dark", 14)
    k.tube([(.10, -.24, .40), (.30, -.10, .34), (.33, .12, .24), (.30, .34, .16)], .025, "wire", 6)
    for s in (-1, 1): k.box((s * .27, .44, .08), (.12, .30, .08), "steel", .02, -s * .35); k.lathe((s * .32, .60, .04), [(.06, 0), (.06, .12), (.04, .14)], "dark", 12)
    k.object("ScrubberBody", body)
    for s, n in ((-1, "SawL"), (1, "SawR")):
        saw = empty(n, body, (s * .32, .60, .06)); k = Kit(); pts = []
        for i in range(14):
            a = i * math.tau / 14; pts += [(.20 * math.cos(a), .20 * math.sin(a)), (.265 * math.cos(a + .10), .265 * math.sin(a + .10))]
        k.prism(pts, -.012, .012, "blade", .004); k.lathe((0, 0, 0), [(.09, .008), (.09, .03), (.05, .04)], "paint", 12); k.object(n + "Disc", saw)
    lamp = empty("Lamp", body, (0, -.16, .36)); k = Kit(); k.lathe((0, 0, 0), [(.07, 0), (.07, .03)], "dark", 12); k.lathe((0, 0, .03), [(.05, 0), (.05, .05), (.03, .08)], "eye", 12); k.object("ScrubberLamp", lamp)
    return root


start()
surface("paint", "4a2a18", "8a4e2e", .1, .6, bare=("5c5a55", .9, .42), wear=1., rust=.45, dirt=1.1)  # worn orange service paint
surface("shell", "3c3e40", "74756c", .35, .55, bare=("85857d", .9, .36), wear=1., rust=.3, dirt=1.1)
surface("wire", "401a12", "6a2c1c", 0, .6, wear=0, rust=0, bumps=.2)
surface("blade", "585c5e", "9a9e9e", .9, .28, wear=.5, rust=.3)
surface("eye", "1c0c04", "2c1408", 0, .3, wear=0, rust=0, dirt=0, glow=("e8560e", 1.))
turret_, guard_, scrubber_ = turret(), guard(), scrubber()
models = [turret_, guard_, scrubber_]
bake("ship_enemies", models, 1024 if QUICK else 2048, ground=models)
save(turret_, "turret", "ship_enemies", "Sentry turret", "enemy", "Turn Head to aim, slide Barrels back to recoil. Fires from MuzzleL and MuzzleR, 1.2 m up.")
save(guard_, "guard", "ship_enemies", "Guard", "enemy", "Walking gun robot. Same joint names as the gunman. Fires from Muzzle, 1.2 m up.")
save(scrubber_, "scrubber", "ship_enemies", "Floor scrubber", "enemy", "Low melee robot. Spin SawL and SawR about their upright axis.")
