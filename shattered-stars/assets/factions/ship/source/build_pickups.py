"""Things to pick up. They look the same in every faction's arena.

  blender -b --factory-startup -P assets/factions/ship/source/build_pickups.py -- [quick]

Unlike the other models, the front faces -Y here (+Z in Godot), towards the game's camera, because
scenes/pickup.tscn tips it up to show the lid.
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ship import *


def medkit():
    """An enamelled field case, 1 m wide. The lid carries a big lit cross, since that is what the camera sees."""
    root = empty("Medkit"); k = Kit(); w, d = 1.0, .74
    k.box((0, 0, .12), (w, d, .22), "enamel", .06); k.box((0, 0, .245), (w - .03, d - .03, .04), "rubber", .01); k.box((0, 0, .33), (w, d, .14), "enamel", .06)
    for x in (-1, 1):  # steel corners and straps
        for y in (-1, 1):
            k.box((x * (w / 2 - .065), y * (d / 2 - .065), .335), (.16, .16, .15), "steel", .03); k.box((x * (w / 2 - .065), y * (d / 2 - .065), .10), (.16, .16, .20), "steel", .03)
        k.bolts([(x * (w / 2 - .065), y * (d / 2 - .065), .412) for y in (-1, 1)], .026)
        k.box((x * .27, -d / 2 - .012, .25), (.11, .05, .15), "steel", .012); k.box((x * .27, -d / 2 - .035, .23), (.07, .03, .07), "dark", .008)  # latches
        k.rod((x * (w / 2 + .035), -.17, .2), (x * (w / 2 + .035), .17, .2), .05, "vial", 10)  # a vial clipped to each end
        for y in (-.19, 0, .19): k.box((x * (w / 2 + .03), y, .2), (.10, .045, .13), "steel", .01)
    k.tube([(-.16, -d / 2 + .01, .26), (-.16, -d / 2 - .11, .28), (.16, -d / 2 - .11, .28), (.16, -d / 2 + .01, .26)], .028, "rubber", 8)
    k.box((0, 0, .402), (.60, .60, .03), "inset", .012)
    arm, long = .17, .50; a, b = arm / 2, long / 2
    k.prism([(-a, -b), (a, -b), (a, -a), (b, -a), (b, a), (a, a), (a, b), (-a, b), (-a, a), (-b, a), (-b, -a), (-a, -a)], .41, .445, "cross", .012)
    k.object("MedkitMesh", root)
    return root


start()
surface("enamel", "7c7e76", "a8a99c", .05, .42, bare=("74766f", .9, .36), wear=.8, rust=.12, dirt=.7)
surface("inset", "0c1a13", "16291e", .1, .5, wear=.3, rust=0, dirt=.5)
surface("cross", "0c2a16", "123a20", 0, .4, wear=0, rust=0, dirt=0, bumps=.1, glow=("3cd666", 1.))
surface("vial", "0c2a16", "123a20", 0, .2, wear=0, rust=0, dirt=0, bumps=.1, glow=("2f9e52", 1.))
made = [medkit()]
bpy.context.view_layer.update(); drop_hidden(made, ground=False)
bake("ship_pickups", made, 1024 if QUICK else 2048, sizes={"rubber": .6, "dark": .7})
save(made[0], "medkit", "ship_pickups", "Medkit", "pickup", "The front faces +Z, towards the camera. scenes/pickup.tscn tips it up and adds the ring.")
