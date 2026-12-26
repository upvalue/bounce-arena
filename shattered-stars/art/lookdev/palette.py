"""Makes the game's 256-colour palette. Run: python3 art/lookdev/palette.py

16 rows of 16 shades, dark to light, sRGB. Writes to textures/:
  palette.png       the palette itself, 16x16
  snap_<faction>.png  for the screen shader: any colour -> nearest allowed colour
The last row is reserved for bullets, so nothing else can be drawn in it.
"""
import os
import numpy as np
from make_textures import OUT, write_png

# Six hand-picked colours per row; the shades between them are blended in Oklab.
SHARED = {
    "iron": "060709 16191c 32383b 566062 87938f ccd4cc",
    "player": "060a14 14264a 24508c 4a8cc8 98c8ee f2f8ff",
    "flesh": "0c0605 2e1610 5e3223 96604a c79a7a f0dcc0",
}
FACTIONS = {
    "slagworks": {"plate": "0b0908 1f1914 3b3026 5c4b3a 857055 b39c78",
                  "rust": "100805 2a160d 4e2a17 774424 a06637 c99257",
                  "molten": "160403 480d05 921f08 dc4410 ff8126 ffc478"},
    "drowned": {"hull": "03090b 08191d 123236 235350 468072 86b89c",
                "copper": "100b09 2a1b14 5a3522 935a34 c48a58 ecc99a",
                "phosphor": "04100e 06302a 0a5f50 14997c 52d3a4 b6f7cf"},
    "reliquary": {"stone": "08060f 191128 2e2145 4a3965 745f90 b2a0c0",
                  "metal": "05100f 0e2826 1d4a44 3a7567 6fa58c b0d3b4",
                  "rose": "1a0614 4c0f34 921c54 d83c78 ff86a4 ffd4d8"},
    "bonefield": {"bone": "15131a 36323a 625b5c 938a7e c4b89f ece2c8",
                  "ink": "050508 101016 1d1d26 30303c 4a4a58 74747f",
                  "blood": "140306 420812 84121c c4262a ee5c48 ffa888"},
}
BULLETS = ["8ff0ff", "c8f8ff", "ffffff", "3aa8c8", "0c2a38",   # yours
           "fff01f", "fff890", "ffffe0", "c8a800", "302600",   # yours, after a bounce
           "ff4436", "ff9080", "ffe0d8", "b01810", "300504", "000000"]  # theirs, outline


def rgb(names):
    return np.array([[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] for h in names])


M1 = np.array([[.4122214708, .5363325363, .0514459929], [.2119034982, .6806995451, .1073969566], [.0883024619, .2817188376, .6299787005]])
M2 = np.array([[.2104542553, .7936177850, -.0040720468], [1.9779984951, -2.4285922050, .4505937099], [.0259040371, .7827717662, -.8086757660]])


def to_lab(c):
    c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    return np.cbrt(c @ M1.T) @ M2.T


def to_rgb(lab):
    c = (lab @ np.linalg.inv(M2).T) ** 3 @ np.linalg.inv(M1).T
    c = np.clip(c, 0, 1)
    return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)


def ramp(text):
    six = to_lab(rgb(text.split()))
    at = np.linspace(0, 5, 16)
    return to_rgb(np.stack([np.interp(at, range(6), six[:, i]) for i in range(3)], -1))


rows, owner = [], []
for text in SHARED.values():
    rows.append(ramp(text)); owner.append("shared")
for name, ramps in FACTIONS.items():
    for text in ramps.values():
        rows.append(ramp(text)); owner.append(name)
rows.append(rgb(BULLETS)); owner.append("bullets")
palette = np.round(np.stack(rows) * 255) / 255
write_png("palette", palette)

flat, lab = palette.reshape(-1, 3), to_lab(palette.reshape(-1, 3))
scenery = lab[:240]
for kind, colour in zip(("your shot", "after a bounce", "enemy shot"), (240, 245, 250)):
    print(kind, "distance to nearest other colour: %.3f" % np.linalg.norm(scenery - lab[colour], axis=1).min())
print("distinct colours:", len({tuple(c) for c in flat}))

# 64 steps per channel. Colours of the room's own faction win near ties, so another
# faction's colours only show up when something of theirs is in the room.
S = 64
g = np.arange(S) / (S - 1)
cube = to_lab(np.stack(np.meshgrid(g, g, g, indexing="ij"), -1).reshape(-1, 3))  # b, g, r order below
for name in FACTIONS:
    cost = np.array([1.0 if o == name else 1.0 if i in (0, 2) else 2.5 for i, o in enumerate(owner[:15])]).repeat(16)
    nearest = np.concatenate([((part[:, None] - scenery[None]) ** 2).sum(-1).__mul__(cost).argmin(1)
                              for part in np.array_split(cube, 64)])
    table = flat[nearest].reshape(S, S, S, 3)          # [r][g][b]
    write_png("snap_" + name, table.transpose(1, 2, 0, 3).reshape(S, S * S, 3))  # rows g, then b slices of r
    print(name, "can use", len(np.unique(nearest)), "colours")
