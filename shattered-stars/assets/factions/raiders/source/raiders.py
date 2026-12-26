"""The ship set's modelling tools (../../ship/source/ship.py), pointed at the raiders' folder, plus the raiders' own surfaces."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(HERE)), "ship", "source"))
import ship
from ship import *

HERE = os.path.dirname(os.path.abspath(__file__))  # again, because ship.py has its own
ship.FACTION = os.path.dirname(HERE)
ship.SHARED = os.path.join(ship.FACTION, "materials")
ship.RES = "res://assets/factions/raiders/"
os.makedirs(ship.SHARED, exist_ok=True)


def save(root, name, sheet, title, kind, notes="", solid=None):
    ship.save(root, name, sheet, title, kind, notes, solid)
    path = os.path.join(ship.FACTION, name, "asset.json"); data = json.load(open(path)); data["faction"] = "raiders"
    open(path, "w").write(json.dumps(data, indent=2) + "\n")


def raider_surfaces():
    """Blackened steel, old leather, chalky white war paint and dull dark-red cloth."""
    surface("plate", "2c2f32", "54585a", .45, .5, bare=("73756f", .9, .38), wear=1., rust=.3, dirt=1.)
    surface("gun", "4c5052", "7d807e", .7, .36, bare=("9a9c97", .95, .3), wear=.7, rust=.12, dirt=.8)
    surface("chalk", "837b69", "b3aa93", 0, .75, bare=("35363a", .6, .5), wear=1., rust=.12, dirt=1.)
    surface("dazzle", "837b69", "b3aa93", 0, .7, bare=("5c5e5a", .8, .45), wear=1., rust=.2, dirt=1., pattern=stripes("a89f88", "17181a", .11))
    surface("oxblood", "30110f", "541f1c", 0, .9, wear=0, rust=0, dirt=1.2, bumps=.6)
    surface("cloth", "1c1d20", "3b3a39", 0, .92, wear=0, rust=0, dirt=.8, bumps=.6)
    surface("leather", "2c1e15", "58402c", 0, .65, bare=("7a5f45", 0, .7), wear=.6, rust=0, dirt=1.1, bumps=.5)
    surface("brass", "4a3519", "85652f", .8, .4, bare=("9c7d45", .95, .3), wear=.5, rust=.05)
    surface("glint", "20201c", "34332b", 0, .3, wear=0, rust=0, dirt=0, glow=("cdb98c", .9))  # visors, sights and lamps: pale, so never like a bullet
