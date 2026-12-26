"""Models the marine, gunman and clawer at the higher level of detail.

  blender -b --factory-startup -P art/hifi/build_characters.py

Same joints and overall shapes as the game's characters (assets/source/room/build_room.py),
so scripts/character_visual.gd could move these too. All face +Y here, which is -Z in Godot.
"""
import sys; sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from kit import *


def empty(name, parent=None, loc=(0, 0, 0)):
    o = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(o); o.parent, o.location = parent, loc
    return o


def bolts(k, pts, r=.012, mat="iron"):
    for p in pts:
        k.ball(p, (r, r, r), mat, detail=0)


def armoured_leg(name, parent, side, plate, trim, skin):
    k = Kit(); r = .105
    k.limb((0, 0, .06), (0, 0, -.46), [(0, .10, .115), (.25, .122, .135), (.6, .108, .118), (1, .082, .09)], skin)
    k.limb((side * .02, .03, -.05), (side * .012, .035, -.36), [(0, .095, .10), (.12, .118, .122), (.75, .10, .108), (1, .085, .09)], plate, sq=.75, bevel=.008)
    k.box((side * .118, .02, -.20), (.035, .13, .20), trim, .014); k.box((side * .135, .02, -.20), (.02, .07, .12), "iron", .008)
    k.limb((0, 0, -.375), (0, 0, -.40), [(0, .107, .11), (1, .107, .11)], "iron")
    thigh = k.object(name + "Thigh", parent, (side * .13, 0, 0)); k = Kit()
    k.limb((0, 0, .05), (0, 0, -.40), [(0, .08, .085), (.3, .10, .11), (1, .07, .075)], skin)
    k.ball((0, .055, .0), (.088, .075, .10), trim, cut=((0, 1, 0), -.1)); k.ball((0, .095, .0), (.045, .045, .055), "iron")
    k.limb((0, .02, -.07), (0, .012, -.36), [(0, .098, .10), (.15, .112, .118), (.8, .092, .098), (1, .098, .104)], plate, sq=.75, bevel=.008)
    k.box((0, .125, -.21), (.05, .03, .22), trim, .01)
    k.box((0, .02, -.395), (.19, .23, .10), "iron", .03); k.box((0, .10, -.415), (.185, .30, .09), plate, .035, top=(.8, .72)); k.box((0, .05, -.455), (.20, .40, .035), "iron", .012)
    for y in (-.1, 0, .1, .2):
        k.box((0, y, -.467), (.205, .04, .02), "iron", .004)
    shin = k.object(name + "Shin", thigh, (0, 0, -.43))


def trooper(name, enemy=False):
    plate, trim, light, skin = ("plate_foe", "iron", "foe_light", "cloth") if enemy else ("plate_pale", "plate_blue", "visor", "cloth")
    root = empty(name); hips = empty(name + "Hips", root, (0, 0, .92)); k = Kit()
    k.limb((0, 0, -.12), (0, 0, .15), [(0, .13, .12), (.4, .20, .155), (1, .17, .135)], skin, sq=.8)
    k.limb((0, 0, .055), (0, 0, .11), [(0, .205, .165), (1, .205, .165)], "iron", sq=.7, bevel=.01); k.box((0, .165, .08), (.10, .03, .07), trim, .012)
    for x, y in ((-.19, .08), (.19, .08), (-.205, -.05), (.205, -.05), (-.09, -.17), (.09, -.17)):
        k.box((x, y, .015), (.085, .085, .11), "cloth" if not enemy else "iron", .018); k.box((x, y, .062), (.092, .092, .028), trim, .01)
    k.box((0, .135, -.05), (.15, .06, .17), plate, .025, top=(1.25, 1))
    k.object(name + "Pelvis", hips)
    armoured_leg(name + "L", hips, -1, plate, trim, skin); armoured_leg(name + "R", hips, 1, plate, trim, skin)
    torso = empty(name + "Torso", hips, (0, 0, .12)); k = Kit()
    k.limb((0, 0, -.02), (0, 0, .57), [(0, .16, .125), (.3, .19, .145), (.75, .25, .175), (1, .12, .10)], skin, sq=.85)
    for z in (.03, .085, .14):  # ribbed belly plates
        k.limb((0, .012, z), (0, .012, z + .045), [(0, .185, .15), (.5, .195, .16), (1, .185, .15)], "iron", sq=.75)
    for s in (-1, 1):  # breastplates
        k.box((s * .112, .125, .355), (.215, .19, .29), plate, .05, tilt=("Y", s * .10), top=(.92, .66), segments=3); k.box((s * .115, .165, .225), (.17, .10, .05), trim, .015)
        bolts(k, [(s * .19, .215, .29), (s * .05, .225, .29)])
    k.box((0, .20, .35), (.045, .07, .24), "iron", .012); k.box((0, .238, .39), (.024, .01, .12), light, .003)
    k.limb((0, 0, .50), (0, 0, .60), [(0, .19, .155), (.5, .165, .14), (1, .15, .13)], "iron", sq=.85)
    # backpack: reactor, two tanks, hoses
    k.box((0, -.20, .34), (.36, .17, .42), trim, .04, top=(.85, .8), segments=3); k.box((0, -.295, .36), (.15, .05, .26), "iron", .02)
    for z in (.27, .32, .37, .42):
        k.box((0, -.322, z), (.11, .02, .018), light if z == .42 else "iron", .004)
    for x in (-.135, .135):
        k.limb((x, -.32, .10), (x, -.32, .57), [(0, .035, .035), (.08, .068, .068), (.92, .068, .068), (1, .035, .035)], plate)
        for z in (.2, .45):
            k.limb((x, -.32, z), (x, -.32, z + .03), [(0, .076, .076), (1, .076, .076)], "iron")
        k.tube([(x, -.32, .58), (x * 1.1, -.30, .66), (x * 1.0, -.16, .66), (x * .7, -.08, .58)], .02, "iron", 8)
    sh = {-1: Vector((-.32, 0, .45)), 1: Vector((.32, 0, .45))}; grip = {-1: Vector((.02, .62, .24)), 1: Vector((.15, .28, .20))}; elbow = {-1: Vector((-.32, .30, .16)), 1: Vector((.40, .02, .13))}
    arm = "flesh" if enemy else "cloth"
    for s in (-1, 1):
        a, e, g = sh[s], elbow[s], grip[s]
        k.limb(a, e, [(0, .085, .085), (.45, .098, .098), (1, .07, .07)], arm); k.ball(e, (.075, .075, .075), "iron")
        k.limb(e.lerp(g, .08), e.lerp(g, .82), [(0, .082, .082), (.3, .10, .10), (.9, .072, .072), (1, .078, .078)], plate, sq=.8, bevel=.006)
        k.limb(e.lerp(g, .80), e.lerp(g, .86), [(0, .082, .082), (1, .082, .082)], trim); m = e.lerp(g, .45); k.box(m + Vector((s * .02, 0, .09)), (.07, .12, .03), trim, .012)
        k.ball(g, (.062, .062, .055), "iron" if not enemy else "flesh")
        for f in range(4):
            q = g + Vector((-.045 + f * .03, .045, .02)); k.limb(q, q + Vector((0, -.01, -.075)), [(0, .017, .017), (1, .014, .014)], "iron" if not enemy else "flesh", n=8)
        # layered shoulder armour
        c = a + Vector((s * .035, 0, .055))
        for i, (rr, dz) in enumerate(((1.0, 0), (.92, -.055), (.84, -.10))):
            k.ball(c + Vector((s * .012 * i, 0, dz)), (.165 * rr, .19 * rr, .15 * rr), plate if i != 1 else trim, tilt=("Y", s * .45), cut=((0, 0, 1), .01))
        bolts(k, [c + Vector((s * .11, y, .09)) for y in (-.09, .09)])
        if enemy:
            for i in range(3):
                q = c + Vector((s * .06, -.09 + i * .09, .10)); k.limb(q, q + Vector((s * .09, 0, .15)), [(0, .026, .026), (1, .003, .003)], "bone", n=8)
        else:
            k.box(c + Vector((s * .10, 0, .118)), (.05, .14, .012), "bone", .004, tilt=("Y", s * .62))
    # the gun
    gx, gz = .13, .27
    k.box((gx, .36, gz), (.10, .52, .13), "iron", .02); k.box((gx, .38, gz + .02), (.115, .34, .09), trim, .018); k.box((gx, .06, gz - .015), (.075, .24, .12), "iron", .02, top=(.9, .8)); k.box((gx, .42, gz + .10), (.045, .34, .04), "iron", .008)
    for i in range(7):
        k.box((gx, .29 + i * .045, gz + .127), (.05, .02, .015), "iron", .003)
    k.box((gx, .40, gz - .14), (.055, .10, .19), plate, .012, tilt=("X", -.2)); k.box((gx, .27, gz - .10), (.045, .06, .12), "iron", .012, tilt=("X", .25))
    k.limb((gx, .60, gz + .01), (gx, .98, gz + .01), [(0, .036, .036), (1, .034, .034)], "iron"); k.limb((gx, .62, gz - .045), (gx, .84, gz - .045), [(0, .024, .024), (1, .024, .024)], "iron")
    for y in (.64, .70, .76, .82):
        k.limb((gx, y, gz + .01), (gx, y + .025, gz + .01), [(0, .055, .055), (1, .055, .055)], "iron", n=12)
    k.limb((gx, .92, gz + .01), (gx, 1.04, gz + .01), [(0, .05, .05), (.2, .058, .058), (.9, .058, .058), (1, .05, .05)], "iron", n=12); k.limb((gx, 1.035, gz + .01), (gx, 1.043, gz + .01), [(0, .032, .032), (1, .032, .032)], light, n=12)
    k.box((gx + .06, .40, gz + .02), (.008, .20, .022), light, .002); k.box((gx - .06, .40, gz + .02), (.008, .20, .022), light, .002)
    if enemy:
        k.melt("flesh", .011, 3000, .008, 3)
    k.object(name + "Chest", torso)
    head = empty(name + "Head", torso, (0, .03, .56)); k = Kit()
    if enemy:  # a skull with the skin stretched over it, wired eyes
        k.ball((0, 0, .17), (.115, .14, .13), "flesh"); k.limb((0, -.02, -.06), (0, 0, .10), [(0, .075, .08), (1, .07, .085)], "flesh"); k.ball((0, .08, .07), (.075, .07, .06), "flesh")
        for s in (-1, 1):
            k.ball((s * .06, .10, .115), (.045, .03, .022), "flesh"); k.ball((s * .052, .118, .19), (.05, .025, .02), "flesh")
        k.melt("flesh", .009, 2200, .007, 5)
        for s in (-1, 1):
            k.ball((s * .05, .125, .155), (.026, .02, .019), "ember"); k.limb((s * .05, .115, .155), (s * .05, .137, .155), [(0, .036, .032), (1, .033, .03)], "iron", n=12); k.ball((s * .05, .14, .155), (.022, .012, .018), "ember")
            k.tube([(s * .09, .10, .15), (s * .135, .03, .14), (s * .12, -.09, .08), (s * .07, -.13, -.03)], .012, "iron", 8)
        k.box((0, .115, .025), (.11, .08, .045), "bone", .015)
        for i in range(6):
            k.limb((-.045 + i * .018, .15, .04), (-.045 + i * .018, .155, .072), [(0, .008, .008), (1, .003, .003)], "bone", n=6)
        k.box((0, -.03, .285), (.045, .22, .05), "iron", .012); bolts(k, [(0, y, .312) for y in (-.1, -.03, .04)])
    else:
        k.limb((0, 0, -.05), (0, 0, .02), [(0, .12, .115), (1, .13, .13)], "iron")
        k.ball((0, -.005, .16), (.165, .19, .185), plate, cut=((0, 0, 1), -.13)); k.box((0, -.01, .325), (.055, .30, .06), trim, .022, top=(.7, .85)); k.box((0, .12, .24), (.30, .12, .05), trim, .02, tilt=("X", -.25))
        k.ball((0, .055, .155), (.138, .15, .075), "visor", cut=((0, 1, 0), .02)); k.box((0, .155, .045), (.15, .10, .10), "iron", .03, top=(1.2, 1))
        for s in (-1, 1):
            k.limb((s * .06, .16, .04), (s * .075, .225, .03), [(0, .03, .03), (1, .036, .036)], "iron", n=12); k.limb((s * .145, 0, .13), (s * .195, 0, .13), [(0, .075, .075), (.6, .07, .07), (1, .05, .05)], trim, bevel=.005); k.box((s * .155, .09, .07), (.035, .11, .10), plate, .015)
        k.limb((.19, -.03, .16), (.20, -.07, .42), [(0, .007, .007), (1, .004, .004)], "iron", n=6)
    k.object(name + "Skull", head)
    return root


def beast(name):
    root = empty(name); hips = empty(name + "Hips", root, (0, 0, .80)); k = Kit(); F = "flesh"
    k.limb((0, 0, -.13), (0, 0, .17), [(0, .10, .11), (.5, .20, .155), (1, .165, .14)], F)
    for s in (-1, 1):
        k.ball((s * .10, -.08, -.02), (.10, .10, .11), F)
    k.melt(F, .011, 1800, .010, 1)
    k.limb((0, 0, .03), (0, 0, .085), [(0, .205, .165), (1, .20, .16)], "iron"); k.box((0, .17, -.02), (.13, .04, .20), "plate_foe", .02, top=(1.3, 1))
    k.object(name + "Pelvis", hips)
    for s, t in ((-1, "L"), (1, "R")):
        k = Kit(); k.limb((0, 0, .05), (0, 0, -.41), [(0, .095, .11), (.3, .118, .135), (1, .065, .072)], F); k.ball((s * .04, .05, -.14), (.055, .06, .13), F); k.ball((0, -.055, -.18), (.06, .055, .12), F); k.melt(F, .010, 1500, .009, 2 + s)
        thigh = k.object(name + t + "Thigh", hips, (s * .135, 0, 0)); k = Kit()
        k.limb((0, 0, .04), (0, 0, -.38), [(0, .062, .07), (.3, .08, .095), (.75, .05, .055), (1, .055, .06)], F); k.ball((0, -.045, -.12), (.05, .055, .10), F); k.ball((0, .06, -.385), (.07, .13, .04), F); k.ball((0, .055, .01), (.045, .035, .05), F)
        k.melt(F, .010, 1500, .008, 7 + s); k.limb((0, .005, -.20), (0, .005, -.32), [(0, .078, .085), (1, .072, .078)], "iron")
        for c in (-1, 0, 1):
            k.limb((c * .04, .15, -.385), (c * .06, .26, -.41), [(0, .024, .024), (1, .003, .003)], "bone", n=8)
        k.object(name + t + "Shin", thigh, (0, 0, -.38))
    torso = empty(name + "Torso", hips, (0, 0, .1)); k = Kit()
    k.limb((0, 0, -.02), (0, .04, .56), [(0, .125, .11), (.3, .165, .145), (.72, .265, .20), (1, .11, .11)], F)
    for s in (-1, 1):
        k.ball((s * .115, .135, .38), (.115, .07, .085), F, ("Y", s * .2)); k.ball((s * .15, -.11, .40), (.13, .09, .15), F); k.ball((s * .19, .02, .50), (.13, .10, .075), F); k.ball((s * .20, 0, .28), (.05, .12, .14), F); k.limb((s * .20, .02, .50), (s * .04, .08, .60), [(0, .07, .07), (1, .06, .06)], F)
        for z in (.06, .125, .19, .255):
            k.ball((s * .052, .125 + z * .12, z), (.052, .04, .034), F)
    k.melt(F, .011, 5200, .011, 9)
    for i in range(6):  # spine
        z = .10 + i * .085; y = -.135 - .055 * math.sin(i * .6); k.limb((0, y, z), (0, y - .15 - .04 * math.sin(i * .6), z + .09), [(0, .042, .042), (.4, .026, .026), (1, .003, .003)], "bone", n=10); k.ball((0, y, z), (.055, .045, .035), "bone")
    # a scrap of armour bolted into the shoulder
    k.box((-.14, -.10, .515), (.30, .30, .05), "plate_foe", .02, tilt=("Y", -.32), top=(.92, .92)); k.box((-.15, -.10, .545), (.05, .31, .02), "iron", .008, tilt=("Y", -.32)); bolts(k, [(-.25, -.2, .50), (-.25, 0, .50), (-.05, -.2, .56), (-.05, 0, .56)], .016)
    k.limb((-.23, .07, .16), (.26, .10, .42), [(0, .03, .03), (1, .03, .03)], "iron", n=6); k.tube([(-.21, .13, .20), (0, .245, .31), (.22, .16, .43)], 0, "cloth", box=(.05, .02))
    k.object(name + "Chest", torso)
    for s, suffix in ((-1, ""), (1, "_001")):
        k = Kit(); k.limb((0, 0, .05), (0, 0, -.38), [(0, .075, .075), (.3, .092, .095), (1, .055, .055)], F); k.ball((s * .02, 0, .03), (.10, .105, .10), F); k.ball((0, .045, -.16), (.05, .05, .10), F); k.ball((0, -.045, -.18), (.048, .048, .11), F); k.melt(F, .010, 1700, .008, 12 + s)
        if s > 0:
            for i in range(3):
                k.ball((.035 + i * .012, 0, .055 - i * .05), (.14 - i * .012, .15 - i * .01, .11), "plate_foe" if i != 1 else "iron", tilt=("Y", .5), cut=((0, 0, 1), .01))
            for y in (-.07, .05):
                k.limb((.09, y, .12), (.19, y * 1.2, .30), [(0, .036, .036), (1, .003, .003)], "bone", n=10)
        upper = k.object(name + "UpperArm" + suffix, torso, (s * .31, .05, .44)); k = Kit()
        k.limb((0, 0, .03), (0, 0, -.37), [(0, .058, .058), (.3, .085, .088), (1, .048, .05)], F); k.ball((0, .01, -.39), (.068, .045, .065), F)
        for c in (-1, 0, 1):
            k.limb((c * .045, .02, -.40), (c * .065, .035, -.47), [(0, .026, .026), (1, .022, .022)], F, n=10)
        k.melt(F, .009, 1700, .007, 16 + s); k.limb((0, 0, -.24), (0, 0, -.29), [(0, .078, .08), (1, .074, .076)], "iron")
        for c in (-1, 0, 1):
            k.tube([(c * .062, .03, -.455), (c * .075, .045, -.55), (c * .085, .085, -.63)], .022, "bone", 8); k.limb((c * .085, .085, -.625), (c * .092, .16, -.72), [(0, .0225, .0225), (1, .002, .002)], "bone", n=8)
        k.object(name + "Forearm" + suffix, upper, (0, 0, -.36))
    head = empty(name + "Head", torso, (0, .14, .56)); k = Kit()
    k.ball((0, .0, .13), (.105, .14, .115), F); k.limb((0, -.05, -.08), (0, 0, .08), [(0, .085, .09), (1, .075, .09)], F); k.ball((0, .11, .10), (.075, .085, .055), F)
    for s in (-1, 1):
        k.ball((s * .062, .115, .165), (.05, .035, .022), F, ("Y", s * .35)); k.ball((s * .085, .05, .07), (.035, .07, .05), F)
    k.melt(F, .008, 2600, .007, 21)
    k.box((0, .13, -.015), (.13, .16, .04), "bone", .018, top=(1.1, 1.05))
    for i in range(7):
        x = -.054 + i * .018; k.limb((x, .195 - abs(x) * .5, .075), (x, .205 - abs(x) * .5, .025), [(0, .010, .010), (1, .002, .002)], "bone", n=6); k.limb((x, .195 - abs(x) * .5, 0), (x, .20 - abs(x) * .5, .04), [(0, .010, .010), (1, .002, .002)], "bone", n=6)
    for s in (-1, 1):
        k.ball((s * .056, .152, .135), (.022, .016, .016), "ember"); k.tube([(s * .085, -.01, .19), (s * .15, -.05, .25), (s * .17, .02, .33)], .024, "bone", 8); k.limb((s * .17, .018, .325), (s * .15, .10, .40), [(0, .024, .024), (1, .002, .002)], "bone", n=8)
    k.object(name + "Skull", head)
    return root


bpy.ops.wm.read_factory_settings(use_empty=True)
glow("visor", (.2, .85, 1), 1); glow("foe_light", (1, .35, .1), 1); glow("ember", (1, .5, .15), 1)
for name, root in (("marine", trooper("Marine")), ("gunman", trooper("Gunman", True)), ("clawer", beast("Clawer"))):
    export([root, *root.children_recursive], name)
