#!/usr/bin/env python3
"""The ship's deck with alien growth creeping over it: one 11 m square that repeats without a join.

    python3 assets/factions/aliens/source/make_floor.py
"""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(HERE, "..", "..", "..", "..", "art", "hifi"))
import materials as m
m.OUT = os.path.join(HERE, "..", "materials")
step, noise, mix, tone, rgb = m.step, m.noise, m.mix, m.tone, m.rgb

# steel plates, about 1.4 m wide
rects = []
for row in range(8):
    x = (row % 2) / 16
    rects += [(x + i / 8, row / 8, x + (i + 1) / 8, (row + 1) / 8) for i in range(8)]
plate, who, edge = m.blocks(rects, .002, 5, .0006)
grime = noise(11, 3, 300, 1.3)
steel_h = plate * .6 + noise(12, 6, 40) * .3
steel = tone("1d1f22", "44464a", .25 + noise(13, 4, m.N, 1.2) * .5 + m.per(who, 3, -.13, .13))
steel = mix(steel, rgb("0c0d0f"), np.clip(1 - plate + step(grime, .5, .7) * .6, 0, 1))
steel = mix(steel, rgb("7d8286"), np.clip(m.worn(steel_h, 2, 4) * .3, 0, .4))

# growth: scales grown edge to edge, thickest where the cover blobs are
field = noise(21, 2, 9, 1.0) * .8 + noise(22, 9, 60, 1.2) * .2
cover = step(field, .475, .515)
near = step(field, .41, .50)
crack, cell = m.cracks(30, 900, .24, .012)
small, _ = m.cracks(31, 6400, .3, .006)
dome = (1 - crack) * (.75 + .25 * (1 - small))
growth_h = 1.2 + dome * 1.5 + noise(24, 4, 30) * 1.2
growth = tone("0d0d13", "2a2935", .15 + dome * .45 + m.per(cell, 6, -.16, .22) + noise(25, 20, 300) * .2)
growth = mix(growth, rgb("2f2033"), step(noise(26, 2, 8), .5, .64) * .45)  # flushed in places
growth = mix(growth, rgb("050508"), crack * .6)

height = steel_h * (1 - cover) + growth_h * cover
colour = mix(mix(steel, rgb("0a0a0e"), (near - cover).clip(0, 1) * .75), growth, cover)
rough = (.52 + grime * .25) * (1 - cover) + (.34 + crack * .35 + noise(27, 5, 60) * .15) * cover
m.finish("alien_floor", 11, height, colour, rough, .6 * (1 - cover) * plate)
