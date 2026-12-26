"""Computers, lab equipment, cover and wreckage for the failing spaceship.

  blender -b --factory-startup -P assets/factions/ship/source/build_props.py -- [quick]

Each stands at the centre of its base and faces +Y (-Z in Godot). Those that block the way have a 2 m tall
collision box in their scene, so bullets bounce off them cleanly even where the model is lower.
Screens the rogue AI has taken over all show the same eye.
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import random
from ship import *
made = []


def prop(name, title, kind="prop", notes="", solid=None):
    def wrap(f, solid=solid):
        root = empty("".join(w.capitalize() for w in name.split("_"))); k = Kit(); f(k, random.Random(name), root)
        if k.parts: k.object(root.name + "Mesh", root)
        for o in meshes([root]) + meshes([root], True): o.data.transform(Matrix.Rotation(math.pi, 4, "Z"))  # modelled facing the camera, stored facing away
        if solid: solid = [(-b[0], -b[1], *b[2:]) for b in solid] if isinstance(solid, list) else solid
        made.append((root, name, title, kind, notes, solid)); return f
    return wrap


start()
surface("cream", "46463e", "7d7b6b", .05, .55, bare=("5c5e5a", .9, .42), wear=1., rust=.3, dirt=1.3)
surface("panel", "2a3331", "56625c", .15, .55, bare=("6b6e68", .9, .42), wear=1., rust=.28, dirt=1.2)
surface("teal", "16302f", "335a57", .1, .5, wear=1., rust=.25, dirt=1.)
surface("copper", "33251d", "66483a", .8, .42, bare=("80604c", .95, .3), wear=.8, rust=.1)
surface("wire", "3c1a14", "5c2a1e", 0, .6, wear=0, rust=0, bumps=.2)
surface("cloth", "2c3230", "545b52", 0, .9, wear=0, rust=0, bumps=.5)
surface("flesh", "4a4640", "77706a", 0, .5, wear=0, rust=0, dirt=.8)
surface("keys", "1a1c1d", "55584f", 0, .6, wear=0, rust=0, pattern=lambda c, colour, h, r, m: (mix(c["nt"], "0a0b0b", colour, (((c["x"] / .05).fract() - .5).abs().step(.4, .34)) * (((c["y"] / .05).fract() - .5).abs().step(.4, .34))), h, r, m))
surface("eye", "1c1c18", "2c2c26", 0, .3, wear=0, rust=0, dirt=0, glow=("d8d4b8", 1.))   # the AI: a pale eye
surface("led", "0c1812", "14261c", 0, .3, wear=0, rust=0, dirt=0, glow=("3f7c62", 1.))
surface("amber", "2c1c08", "4c3010", 0, .4, wear=0, rust=0, dirt=0, glow=("b0641a", 1.))
surface("dead", "0a0d0d", "131918", .1, .18, wear=0, rust=0, dirt=.5, bumps=.1)
surface("fluid", "0c1714", "1f3530", 0, .25, wear=0, rust=0, dirt=0, bumps=.1, glow=lambda c: mix(c["nt"], "060f0c", "2a4a3e", (c["mid"] * .6 + c["fine"] * .1 + c["z"] * .12).step(.25, .6)))
def written(c):  # lines of text, too small to read
    nt = c["nt"]; up = c["y"] * .8 + c["z"]; row = ((up / .042).fract() - .5).abs().step(.30, .22)
    n = nt.nodes.new("ShaderNodeTexWhiteNoise"); n.noise_dimensions = "2D"; v = nt.nodes.new("ShaderNodeCombineXYZ")
    nt.links.new((c["x"] / .026)._math("FLOOR").s, v.inputs[0]); nt.links.new((up / .042)._math("FLOOR").s, v.inputs[1]); nt.links.new(v.outputs[0], n.inputs["Vector"])
    return mix(nt, "081410", "4c8470", row * S(nt, n.outputs["Value"]).step(.42, .45))
surface("screen", "0a1410", "101c16", 0, .2, wear=0, rust=0, dirt=0, bumps=0, glow=written)


def frame(at, turn=0., tilt=0.):
    """Places parts on a tilted face: returns a function from (across, up, out) to a point, and the rotation."""
    R = Matrix.Rotation(turn, 3, "Z") @ Matrix.Rotation(tilt, 3, "X"); at = Vector(at)
    return (lambda x, y, z=0.: at + R @ Vector((x, y, z))), R


def put(k, bm, mat, at, R, bevel=.008):
    k.add(bm, mat, bevel, 1, Matrix.Translation(at) @ R.to_4x4())


def slab(k, P, R, x, y, z, w, h, d, mat, bevel=.008):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bm.transform(Matrix.Diagonal((w, h, d, 1))); put(k, bm, mat, P(x, y, z), R, bevel)


def monitor(k, at, w, h, turn=0., tilt=0., show="screen"):
    """A screen lying in its own flat plane: across x, up the picture y, facing out z."""
    P, R = frame(at, turn, tilt)
    slab(k, P, R, 0, 0, -.045, w + .10, h + .10, .09, "dark", .02); slab(k, P, R, 0, 0, .003, w, h, .01, "dead" if show == "dead" else "screen", 0)
    if show == "eye":
        slab(k, P, R, 0, 0, .012, h * .86, h * .86, .006, "dead", 0)
        ring = [P(h * .33 * math.cos(i * math.tau / 20), h * .33 * math.sin(i * math.tau / 20), .02) for i in range(20)]
        k.tube(ring, h * .035, "eye", 4, closed=True); bm = bmesh.new(); bmesh.ops.create_circle(bm, cap_ends=True, segments=14, radius=h * .13); bm.transform(Matrix.Diagonal((.55, 1.2, 1, 1))); bm.transform(Matrix.Translation(P(0, 0, .02)) @ R.to_4x4()); k.add_flat(bm, "eye")


@prop("console", "Control desk", solid=(1.9, 1.0))
def _(k, r, root):
    k.box((0, 0, .36), (1.7, .72, .72), "panel", .05, top=(1.04, 1.06)); k.box((0, 0, .06), (1.8, .82, .12), "dark", .03)
    for x in (-.52, 0, .52): k.box((x, -.365, .38), (.44, .03, .42), "cream", .015); k.box((x, .37, .38), (.44, .03, .42), "grille", .01)
    k.box((0, -.08, .80), (1.78, .74, .10), "cream", .035, 0, ("X", .16)); P, R = frame((0, -.18, .87), 0, .16)
    slab(k, P, R, -.42, 0, 0, .62, .26, .02, "keys", .004); slab(k, P, R, .30, .0, 0, .50, .30, .02, "dark", .006)
    for i in range(8): slab(k, P, R, .12 + (i % 4) * .12, -.07 + (i // 4) * .13, .02, .06, .06, .03, ("led", "steel", "amber", "steel", "steel", "led", "steel", "steel")[i], .004)
    monitor(k, (-.45, .24, 1.10), .66, .42, 0, .95, "eye"); monitor(k, (.42, .24, 1.10), .70, .42, 0, .95)
    k.box((0, .34, 1.0), (.10, .12, .4), "steel", .02); k.tube([(.7, .36, .7), (.8, .52, .3), (.75, .7, .03), (.95, .85, .02)], .025, "rubber", 6); k.tube([(.2, .38, .3), (.15, .6, .02), (-.1, .8, .02)], .02, "wire", 6)


@prop("console_bank", "Command station", notes="Curved desk for the middle of a control room.", solid=[(0, .05, 2.2, 1.0), (-1.35, -.35, .9, 1.1), (1.35, -.35, .9, 1.1)])
def _(k, r, root):
    for i, (x, y, t) in enumerate(((0, .12, 0), (-1.32, -.30, .62), (1.32, -.30, -.62))):
        P, R = frame((x, y, 0), t); w = 1.5 if not i else 1.15
        b = lambda px, py, pz, s, m, bev=.03, tilt=None, top=(1, 1): k.box(P(px, py, pz), s, m, bev, t, tilt, top)
        b(0, 0, .06, (w + .1, .9, .12), "dark"); b(0, .05, .38, (w, .72, .66), "panel", .05); b(0, -.10, .78, (w + .06, .72, .10), "cream", .035, ("X", .16)); b(0, .36, .95, (w, .20, .60), "dark", .04)
        b(0, .475, .8, (w * .8, .03, .5), "grille", .01); b(0, .36, 1.27, (w * .9, .26, .06), "panel", .02)
        Q, _r = frame(P(0, -.14, .85), t, .16); q = _r
        slab(k, Q, q, -w * .22, -.02, 0, w * .4, .24, .02, "keys", .004)
        for j in range(6): slab(k, Q, q, w * .10 + (j % 3) * .13, -.08 + (j // 3) * .13, .01, .07, .07, .03, ("led", "steel", "amber")[(i + j * 2) % 3], .004)
        if i: monitor(k, P(0, .22, 1.08), w * .8, .40, t, 1.0, "dead" if i == 2 else "screen")
        else: monitor(k, P(0, .20, 1.10), 1.0, .50, t, .95, "eye"); monitor(k, P(-.0, .36, 1.32), 1.2, .10, t, 0)
    k.tube([(-.9, .5, .5), (-1.0, .9, .04), (-.6, 1.15, .02), (.2, 1.05, .02), (.5, 1.3, .02)], .03, "rubber", 6); k.tube([(.8, .5, .4), (.9, .85, .03), (.6, 1.1, .02)], .022, "wire", 6)


@prop("terminal", "Wall terminal", notes="A free-standing public screen.", solid=(.8, .7))
def _(k, r, root):
    k.box((0, 0, .05), (.74, .60, .10), "dark", .03); k.box((0, .02, .55), (.44, .34, .92), "panel", .05, top=(1.1, .9)); k.box((0, -.02, 1.22), (.66, .34, .74), "cream", .05, 0, ("X", -.28))
    monitor(k, (0, -.19, 1.30), .46, .40, 0, 1.29, "eye"); P, R = frame((0, -.27, .90), 0, .35); slab(k, P, R, 0, 0, -.02, .5, .24, .05, "dark", .015); slab(k, P, R, 0, 0, .01, .42, .16, .02, "keys", .003)
    k.box((0, .08, 1.63), (.4, .16, .05), "teal", .015, 0, ("X", -.28)); k.box((0, .1, 1.67), (.10, .06, .03), "led", .006); k.box((0, .215, .6), (.3, .03, .5), "grille", .01); k.tube([(.1, .2, .3), (.2, .4, .03), (.5, .5, .02)], .025, "rubber", 6)


@prop("server_rack", "Computer rack", solid=(1.0, 1.0))
def _(k, r, root):
    k.box((0, 0, 1.02), (.92, .90, 2.0), "dark", .035); k.box((0, 0, .05), (.98, .98, .10), "steel", .02)
    for s in (-1, 1): k.box((s * .465, 0, 1.05), (.03, .7, 1.6), "panel", .012)
    for i in range(8):
        z = .24 + i * .215; m = r.choice(("cream", "panel", "grille", "panel")); k.box((0, -.455, z), (.80, .05, .18), m, .012)
        if m != "grille":
            for j in range(r.randint(3, 6)): k.box((-.3 + j * .07, -.485, z + .04), (.028, .012, .022), r.choice(("led", "led", "amber", "dead")), 0)
            k.box((.27, -.485, z), (.18, .012, .08), "grille", .003)
    for x in (-.22, .22): k.lathe((x, .1, 2.02), [(.18, 0), (.18, .03), (.15, .035)], "steel", 14); k.lathe((x, .1, 2.03), [(.145, 0), (.145, .015)], "grille", 14); k.box((x, .1, 2.055), (.27, .02, .01), "steel", 0); k.box((x, .1, 2.055), (.02, .27, .01), "steel", 0)
    k.box((0, -.32, 2.04), (.7, .12, .05), "teal", .015)
    for x in (-.28, 0, .28): k.box((x, -.32, 2.07), (.06, .05, .02), "led", .004)
    for i in range(4): k.tube([(-.25 + i * .15, .38, 2.02), (-.25 + i * .15, .46, 2.14), (-.3 + i * .18, .56, 1.6), (-.35 + i * .22, .60, .05)], .025, ("rubber", "wire", "rubber", "copper")[i], 5)


@prop("core", "AI core", notes="A node of the rogue AI. The glass is a separate see-through part.", solid=(2.2, 2.2))
def _(k, r, root):
    k.ngon((0, 0), 1.25, 0, .16, "dark", 12, .03); k.ngon((0, 0), 1.08, .14, .34, "panel", 12, .04); k.lathe((0, 0, 0), [(.80, .32), (.84, .40), (.84, .52), (.74, .58)], "steel", 24)
    k.lathe((0, 0, 0), [(.30, .5), (.30, .7), (.12, .85), (.12, 1.25), (.05, 1.3)], "copper", 14); k.ball((0, 0, 1.5), .24, "dead", detail=2)
    for i in range(3):  # the eye, seen from above and all round
        a = i * math.pi / 3; k.tube([(.40 * math.cos(q) * math.cos(a), .40 * math.cos(q) * math.sin(a), 1.5 + .40 * math.sin(q)) for q in [j * math.tau / 28 for j in range(28)]], .018, "eye" if i == 0 else "steel", 5, closed=True)
    k.lathe((0, 0, 1.5), [(.09, .235), (.09, .25), (.02, .26)], "eye", 14)
    for i in range(6):
        t = i * math.tau / 6 + .26; f = Vector((math.cos(t), math.sin(t), 0)); k.box(f * .94 + Vector((0, 0, 1.15)), (.16, .14, 1.9), "panel", .03, t); k.box(f * 1.02 + Vector((0, 0, .5)), (.22, .30, .5), "cream", .04, t); k.box(f * 1.12 + Vector((0, 0, .62)), (.05, .16, .10), "led" if i % 2 else "amber", .006, t)
        k.tube([f * .25 + Vector((0, 0, .75)), f * .5 + Vector((0, 0, .62)), f * .78 + Vector((0, 0, .56))], .03, "rubber", 5)
    ring = lambda q, z0, z1, m, n=24: k.tube([(q * math.cos(i * math.tau / n), q * math.sin(i * math.tau / n), (z0 + z1) / 2) for i in range(n)], 0, m, closed=True, box=(.22, z1 - z0))
    ring(.92, 2.08, 2.24, "cream"); ring(.92, 2.22, 2.27, "dark")
    for i in range(3): t = i * math.tau / 3 + .8; f = Vector((math.cos(t), math.sin(t), 0)); k.tube([f * 1.0 + Vector((0, 0, .4)), f * 1.35 + Vector((0, 0, .25)), f * 1.5 + Vector((0, 0, .05)), f * 1.9 + Vector((.1, 0, .04))], .06, "rubber", 7)
    g = Kit(); g.lathe((0, 0, 0), [(.72, .56), (.74, .7), (.74, 2.0), (.72, 2.1)], "glass", 24); clear(g, "CoreGlass", root)


@prop("specimen_tank", "Specimen tank", notes="Something grew in it. The glass is a separate see-through part.", solid=(1.1, 1.1))
def _(k, r, root):
    k.ngon((0, 0), .56, 0, .14, "dark", 8, .03); k.ngon((0, 0), .50, .12, .46, "cream", 8, .04); k.box((0, -.47, .30), (.34, .06, .18), "dark", .015); k.box((0, -.505, .30), (.26, .012, .10), "screen", 0)
    k.lathe((0, 0, 0), [(.40, .44), (.44, .47), (.44, .54), (.38, .56)], "steel", 18); k.lathe((0, 0, 0), [(.33, .55), (.34, .6), (.34, 1.55), (.05, 1.56)], "fluid", 16)
    k.lathe((0, 0, 0), [(.42, 1.72), (.45, 1.76), (.45, 1.92), (.38, 1.98), (.12, 2.0)], "cream", 18); k.lathe((0, 0, 1.98), [(.14, 0), (.14, .08), (.08, .1)], "steel", 10); k.box((.24, 0, 2.0), (.10, .16, .04), "led", .008)
    for i in range(4): t = i * math.pi / 2 + .78; k.rod((.43 * math.cos(t), .43 * math.sin(t), .5), (.43 * math.cos(t), .43 * math.sin(t), 1.76), .025, "steel", 6)
    k.tube([(0, .1, 2.04), (0, .5, 1.95), (0, .62, 1.0), (.1, .66, .05)], .05, "rubber", 7)
    g = Kit(); g.lathe((0, 0, 0), [(.385, .55), (.385, 1.74)], "glass", 18); clear(g, "TankGlass", root)


@prop("specimen_tank_broken", "Broken specimen tank", notes="Whatever was inside has gone.", solid=(1.1, 1.1))
def _(k, r, root):
    k.ngon((0, 0), .56, 0, .14, "dark", 8, .03); k.ngon((0, 0), .50, .12, .46, "cream", 8, .04); k.box((0, -.47, .30), (.34, .06, .18), "dark", .015); k.box((0, -.505, .30), (.26, .012, .10), "dead", 0)
    k.lathe((0, 0, 0), [(.40, .44), (.44, .47), (.44, .54), (.38, .56)], "steel", 18); k.lathe((0, 0, 0), [(.33, .5), (.33, .555)], "fluid", 16)
    for i in range(4): t = i * math.pi / 2 + .78; h = (1.76, .9, 1.76, 1.2)[i]; k.rod((.43 * math.cos(t), .43 * math.sin(t), .5), (.43 * math.cos(t) * (1 + .1 * (i % 2)), .43 * math.sin(t), h), .025, "steel", 6)
    k.box((.72, -.55, .16), (.8, .8, .2), "cream", .06, .5, ("X", .35)); k.lathe((.72, -.55, .26), [(.14, 0), (.14, .08), (.08, .1)], "steel", 10)
    k.lathe((.25, -.75, 0), [(.62, .002), (.50, .008), (.1, .012)], "fluid", 14)
    g = Kit()
    for i in range(18):
        t = i * math.tau / 18; h = .62 + abs(math.sin(i * 2.3)) * .55 * (1 if i % 6 else .3); u = t + math.tau / 18
        bm = bmesh.new(); bm.faces.new([bm.verts.new(p) for p in ((.385 * math.cos(t), .385 * math.sin(t), .55), (.385 * math.cos(u), .385 * math.sin(u), .55), (.385 * math.cos(u), .385 * math.sin(u), .55 + (h - .55) * .5), (.385 * math.cos(t), .385 * math.sin(t), h))]); g.add_flat(bm, "glass")
    for i in range(14):
        c = Vector((.3 + r.gauss(0, .4), -.7 + r.gauss(0, .3), .02)); a = r.random() * 6; bm = bmesh.new(); bm.faces.new([bm.verts.new(c + Vector((math.cos(a + q) * s, math.sin(a + q) * s, 0))) for q, s in ((0, .14), (2.2, .07), (4, .09))]); g.add_flat(bm, "glass")
    clear(g, "TankGlass", root)


@prop("lab_bench", "Lab bench", solid=(2.2, .95))
def _(k, r, root):
    k.box((0, 0, .84), (2.1, .84, .08), "steel", .02); k.box((0, .34, .92), (2.1, .06, .16), "panel", .015); k.box((0, 0, .06), (2.0, .76, .12), "dark", .02)
    for x in (-.68, .68): k.box((x, 0, .45), (.62, .74, .72), "cream", .03); [k.box((x, -.38, z), (.5, .03, .18), "panel", .012) for z in (.25, .46, .67)]; [k.box((x, -.405, z), (.16, .02, .03), "steel", .005) for z in (.25, .46, .67)]
    # microscope, centrifuge, flasks, tray, a small screen
    k.box((-.72, 0, .91), (.24, .32, .05), "dark", .015); k.box((-.72, .11, 1.08), (.08, .08, .34), "cream", .02); k.tube([(-.72, .12, 1.24), (-.72, -.06, 1.14)], .05, "cream", 10); k.tube([(-.72, -.03, 1.15), (-.72, -.03, 1.0)], .03, "steel", 8); k.tube([(-.72, .10, 1.24), (-.72, .20, 1.36)], .035, "dark", 8)
    k.lathe((-.20, .06, .88), [(.17, 0), (.18, .03), (.18, .14), (.15, .19), (.08, .21)], "cream", 16); k.box((-.20, .06, 1.10), (.12, .04, .03), "teal", .008); k.box((-.2, -.13, .93), (.06, .02, .03), "led", 0)
    for i in range(5): x = .12 + i * .085; k.lathe((x, .17 + .03 * (i % 2), .88), [(.035, 0), (.035, .08), (.015, .11), (.015, .16)], ("fluid", "dead", "fluid", "copper", "dead")[i], 8)
    k.box((.30, -.16, .895), (.42, .28, .03), "dark", .01); [k.box((.16 + i * .07, -.16, .92), (.02, .2, .03), "steel", .003) for i in range(5)]
    monitor(k, (.80, .12, 1.12), .40, .28, -.25, 1.15); k.box((.80, .2, .94), (.12, .12, .14), "dark", .02); k.box((.80, -.18, .90), (.34, .14, .025), "keys", .004)


@prop("cryo_pod", "Cryo pod", notes="Frosted lid. Someone is still inside.", solid=(1.2, 2.4))
def _(k, r, root):
    k.box((0, 0, .10), (1.0, 2.2, .20), "dark", .04); k.prism([(-.48, -1.0), (.48, -1.0), (.54, -.5), (.54, .7), (.34, 1.08), (-.34, 1.08), (-.54, .7), (-.54, -.5)], .18, .56, "cream", .07)
    k.prism([(-.34, -.82), (.34, -.82), (.38, -.4), (.38, .62), (.22, .90), (-.22, .90), (-.38, .62), (-.38, -.4)], .53, .575, "fluid", 0)
    k.ball((0, .60, .58), (.12, .15, .09), "flesh"); k.ball((0, .18, .56), (.26, .34, .10), "cloth"); k.limb((0, 0, .57), (0, -.70, .56), [(0, .20, .08), (.5, .17, .08), (1, .12, .07)], "cloth")
    edge = [(-.36, -.84), (.36, -.84), (.41, -.4), (.41, .64), (.24, .93), (-.24, .93), (-.41, .64), (-.41, -.4)]
    k.tube([(x, y, .60) for x, y in edge], 0, "panel", closed=True, box=(.09, .08)); k.box((0, -.94, .62), (.7, .16, .14), "panel", .03); P, R = frame((0, -.96, .70), 0, .2); slab(k, P, R, 0, 0, 0, .34, .10, .01, "screen", 0)
    for s in (-1, 1): k.tube([(s * .57, -.8, .3), (s * .57, .6, .3)], .06, "copper", 8); k.box((s * .54, .2, .42), (.05, .3, .12), "teal", .01); k.box((s * .54, -.3, .46), (.04, .08, .04), "led", .004)
    k.tube([(.2, 1.05, .35), (.3, 1.3, .2), (.6, 1.4, .04)], .05, "rubber", 7)
    g = Kit(); bm = bmesh.new(); n = len(edge); lo = [bm.verts.new((x * .96, y * .97, .62)) for x, y in edge]; hi = [bm.verts.new((x * .62, y * .78, .80)) for x, y in edge]; bm.faces.new(hi)
    for i in range(n): bm.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i]))
    g.add(bm, "glass", .02); clear(g, "PodGlass", root)


@prop("chart_table", "Chart table", notes="Shows a plan of the ship, with the AI's eye over it.", solid=(1.9, 1.9))
def _(k, r, root):
    k.ngon((0, 0), .70, 0, .14, "dark", 8, .03); k.ngon((0, 0), .46, .12, .72, "panel", 8, .04); k.ngon((0, 0), 1.0, .70, .88, "cream", 8, .04); k.ngon((0, 0), .80, .86, .895, "dead", 8, 0)
    for i in range(8): t = i * math.pi / 4; k.box((.90 * math.cos(t), .90 * math.sin(t), .89), (.07, .28, .02), "keys" if i % 2 else "teal", .004, t)
    z = .90; k.box((0, -.02, z), (.16, 1.1, .008), "led", 0)  # the ship: a spine with ribs and engines
    for y, w in ((-.42, .5), (-.24, .9), (-.06, .62), (.12, .8), (.30, .44)): k.box((0, y, z), (w, .05, .008), "led", 0); [k.box((s * w / 2, y, z), (.07, .12, .008), "led", 0) for s in (-1, 1)]
    k.tube([(.30 * math.cos(i * math.tau / 24), .02 + .30 * math.sin(i * math.tau / 24), z + .015) for i in range(24)], .014, "eye", 4, closed=True); k.lathe((0, .02, z), [(.08, 0), (.08, .015)], "eye", 12)


@prop("generator", "Backup generator", solid=(2.3, 1.4))
def _(k, r, root):
    k.box((0, 0, .09), (2.2, 1.3, .18), "dark", .03); k.tube([(-.95, 0, .72), (.45, 0, .72)], .50, "panel", 18)
    for x in (-.85, -.45, -.05, .35): k.tube([(x - .05, 0, .72), (x + .05, 0, .72)], .56, "steel", 18)
    k.box((-.25, 0, 1.24), (.9, .34, .12), "cream", .03); k.box((-.25, 0, 1.31), (.7, .22, .03), "grille", .008); k.box((.80, 0, .72), (.56, 1.1, 1.1), "cream", .05); k.box((.80, 0, 1.29), (.4, .8, .05), "hazard", .012)
    k.box((.80, -.56, .85), (.4, .04, .4), "dark", .012); [k.box((.68 + i * .12, -.59, .95), (.06, .02, .05), ("amber", "led", "dead")[i], 0) for i in range(3)]
    for y in (-.32, .32): k.tube([(-1.0, y, .5), (-1.12, y, .5), (-1.12, y, 1.1), (-.8, y, 1.25), (-.5, y * .5, 1.25)], .06, "copper", 8)
    for x in (-.7, .2): k.box((x, 0, .28), (.16, 1.1, .3), "steel", .02)


@prop("crate", "Supply crate", solid=(1.3, 1.3))
def _(k, r, root):
    k.box((0, 0, .60), (1.12, 1.12, 1.12), "teal", .03)
    for a in (-1, 1):
        for b in (-1, 1): k.box((a * .54, b * .54, .62), (.16, .16, 1.22), "steel", .02); k.box((0, a * .56, .62 + b * .53), (.94, .10, .14), "panel", .015); k.box((a * .56, 0, .62 + b * .53), (.10, .94, .14), "panel", .015)
    for s in (-1, 1): k.box((0, s * .575, .62), (.44, .03, .34), "cream", .008); k.box((s * .575, 0, .62), (.03, .44, .34), "cream", .008)
    k.box((0, 0, 1.18), (.74, .74, .05), "panel", .015); k.box((0, 0, 1.21), (.50, .14, .03), "hazard", .006); k.box((0, .26, 1.21), (.3, .05, .05), "steel", .01); k.box((0, -.26, 1.21), (.3, .05, .05), "steel", .01)


@prop("canister", "Coolant canister", solid=(.7, .7))
def _(k, r, root):
    k.lathe((0, 0, 0), [(.27, 0), (.31, .03), (.31, .12), (.29, .14), (.29, .86), (.31, .88), (.31, .96), (.24, 1.06), (.10, 1.12)], "cream", 16); k.lathe((0, 0, 0), [(.295, .40), (.30, .41), (.30, .62), (.295, .63)], "teal", 16); k.lathe((0, 0, 1.1), [(.07, 0), (.07, .08), (.11, .09), (.11, .13), (.05, .14)], "copper", 8)
    k.tube([(.20 * math.cos(i * math.tau / 12), .20 * math.sin(i * math.tau / 12), 1.20) for i in range(12)], .02, "steel", 5, closed=True); [k.rod((.2 * math.cos(t), .2 * math.sin(t), 1.2), (.24 * math.cos(t), .24 * math.sin(t), 1.0), .018, "steel", 5) for t in (.5, 2.07, 3.64, 5.2)]


@prop("girder_fallen", "Fallen girder", notes="Ceiling wreckage. It blocks the way.", solid=[(0, 0, 3.4, .7)])
def _(k, r, root):
    def beam(c, L, turn, tilt):
        P, R = frame(c, turn, 0); R = R @ Matrix.Rotation(tilt, 3, "Y"); Q = lambda x, y, z: Vector(c) + R @ Vector((x, y, z))
        slab(k, Q, R, 0, 0, .15, L, .34, .05, "panel", .01); slab(k, Q, R, 0, 0, -.15, L, .34, .05, "panel", .01); slab(k, Q, R, 0, 0, 0, L, .05, .28, "steel", .008)
        for i in range(int(L / .5)): slab(k, Q, R, -L / 2 + .3 + i * .5, 0, 0, .04, .28, .26, "steel", .006)
    beam((0, 0, .55), 3.4, .10, .24); beam((.5, -.35, .22), 1.8, -.5, -.05)
    k.box((-.9, .5, .10), (.9, .7, .05), "cream", .015, .4, ("X", .15)); k.box((1.0, .55, .08), (.7, .5, .05), "panel", .015, -.7, ("Y", .2))
    k.tube([(-1.3, -.1, .95), (-1.0, -.5, .5), (-.7, -.8, .05), (-.2, -1.0, .03)], .03, "wire", 6); k.tube([(-1.4, .1, .95), (-1.5, .5, .4), (-1.2, .8, .03)], .03, "rubber", 6)
    for i in range(12): s = r.choice((.05, .08, .12)); k.rock((r.gauss(0, .9), r.gauss(0, .5), s * .4), s, r.choice(("panel", "steel", "dark")), i)


@prop("rubble", "Loose wreckage", notes="Lies flat, so it doesn't block anything.")
def _(k, r, root):
    for i in range(6): k.box((r.gauss(0, .4), r.gauss(0, .4), .03 + i * .015), (r.uniform(.2, .55), r.uniform(.15, .4), .03), r.choice(("cream", "panel", "dark")), .008, r.random() * 6, ("X", r.uniform(-.12, .12)))
    for i in range(16): s = r.choice((.03, .05, .07)); k.rock((r.gauss(0, .5), r.gauss(0, .5), s * .4), s, r.choice(("panel", "steel", "dark")), i)
    for i in range(3): x, y = r.gauss(0, .3), r.gauss(0, .3); k.tube([(x, y, .03), (x + r.uniform(-.4, .4), y + .3, .05), (x + r.uniform(-.6, .6), y + .7, .025)], .018, ("wire", "rubber", "copper")[i], 5)


@prop("cables", "Floor cables", notes="2 m long, front to back. Repeats end to end.")
def _(k, r, root):
    for i in range(5):
        x = -.2 + i * .1; k.tube([(x, -1, .03), (x + r.uniform(-.09, .09), -.5, .03), (x + r.uniform(-.09, .09), 0, .035 + .03 * (i % 2)), (x + r.uniform(-.09, .09), .5, .03), (x, 1, .03)], .03 + .01 * (i % 2), ("rubber", "wire", "rubber", "copper", "rubber")[i], 6)
    k.box((0, .1, .05), (.62, .12, .08), "steel", .015)


bpy.context.view_layer.update()
drop_hidden([m[0] for m in made])
bake("ship_props", [m[0] for m in made], 2048 if QUICK else 4096, ground=[m[0] for m in made], sizes={"steel": .8, "rubber": .6, "eye": .5, "led": .5})
for root, name, title, kind, notes, solid in made: save(root, name, "ship_props", title, kind, notes, solid)
