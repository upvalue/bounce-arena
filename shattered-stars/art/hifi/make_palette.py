"""Picks the 256 colours that suit this look best, from saved pictures of it, for the comparison in hifi.gd.

  python3 art/hifi/make_palette.py game.png close.png ...   (needs ImageMagick)

224 come from the pictures; 32 are kept for the three bullets so they always hold their colour.
Writes textures/snap256.png: the nearest palette colour for each of 64x64x64 colours.
"""
import os, subprocess, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import materials

hexes = subprocess.run(["magick", *sys.argv[1:], "+append", "-dither", "None", "-quantize", "Lab", "-colors", "224", "-unique-colors", "-colorspace", "sRGB", "-depth", "8", "txt:-"], capture_output=True, text=True, check=True).stdout
pal = [[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in (l.split("#")[1][:6] for l in hexes.splitlines()[1:])]
for r, g, b, n in ((1, .84, .05, 11), (1, .16, .07, 11), (.25, .74, 1, 10)):  # dark to colour to near white
    for i in range(n):
        t = i / (n - 1) * 2; c = np.array([r, g, b])
        pal.append(c * (.25 + .75 * t) if t < 1 else c + (np.array([1, 1, .92]) - c) * (t - 1))
pal = np.array(pal, np.float32)


def oklab(c):
    c = np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92)
    m = np.cbrt(c @ np.array([[.4122, .2119, .0883], [.5363, .6807, .2817], [.0514, .1074, .6300]], np.float32))
    return m @ np.array([[.2105, 1.978, .0259], [.7936, -2.4286, .7828], [-.0041, .4506, -.8087]], np.float32)


v = np.arange(64, dtype=np.float32) / 63
b, g, r = np.meshgrid(v, v, v, indexing="ij"); grid = oklab(np.stack([r, g, b], -1).reshape(-1, 3)); P = oklab(pal)
near = np.concatenate([((part[:, None] - P[None]) ** 2).sum(-1).argmin(1) for part in np.array_split(grid, 64)])
lut = pal[near].reshape(64, 64, 64, 3).transpose(1, 0, 2, 3).reshape(64, 4096, 3)
materials.write("snap256", lut); print(len(pal), "colours,", len(np.unique(near)), "used")
