"""Makes the look-test textures. Run: python3 art/lookdev/make_textures.py

Textures hold no colour. Red is brightness, green picks the second material
(rust, metal inlay, moss), blue is glow. The look's colour ramps do the rest.
64 pixels cover 4 metres, so one pixel is 1/16 m, about 3 screen pixels.
"""
import os, struct, zlib
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")
N = 64
r = np.random.default_rng(5)
yy, xx = np.mgrid[0:N, 0:N]


def save(name, v, mask=None, glow=None):
    z = np.zeros((N, N))
    write_png(name, np.stack([v, z if mask is None else mask, z if glow is None else glow], -1))


def write_png(name, im):
    im = np.round(np.clip(im, 0, 1) * 255).astype(np.uint8)
    h, w = im.shape[:2]
    raw = b"".join(b"\0" + row.tobytes() for row in im)
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(os.path.join(OUT, name + ".png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def noise(c):
    g = r.random((c, c)); x = np.arange(N) * c / N; i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f)
    a, b = g[i % c], g[(i + 1) % c]
    row = a * (1 - f[:, None]) + b * f[:, None]
    return row[:, i % c] * (1 - f) + row[:, (i + 1) % c] * f


def grime(amount=.22):
    return (.5 * noise(4) + .3 * noise(12) + .08 * r.random((N, N)) - .44) * amount * 2


def plate(v, x0, y0, x1, y1, k=.16):
    """Raised slab: light top and left edge, dark bottom and right, black joint."""
    v[y0:y1, x0:x1] += (r.random() - .5) * .10
    v[y0, x0:x1] += k; v[y0:y1, x0] += k
    v[y1 - 1, x0:x1] = .06; v[y0:y1, x1 - 1] = .06
    v[y1 - 2, x0:x1 - 1] -= k * .7; v[y0:y1 - 1, x1 - 2] -= k * .7


def rivets(v, x0, y0, x1, y1):
    for x in (x0 + 3, x1 - 5):
        for y in (y0 + 3, y1 - 5):
            v[y, x] += .3; v[y + 1, x + 1] -= .25


# --- slag: riveted iron plates, treads, rust
v = .42 + grime(); m = np.clip((noise(6) * .6 + noise(16) * .4 - .57) * 6, 0, 1)
for x, y in ((0, 0), (32, 0), (0, 32), (32, 32)):
    plate(v, x, y, x + 32, y + 32); rivets(v, x, y, x + 32, y + 32)
for x in range(6, 27, 5):
    for y in range(6, 27, 4):
        v[y, x:x + 2] += .14; v[y + 32, x + 32:x + 34] += .14
save("slag_floor", v, m)
v = .45 + grime(.3)
for x, y, w, h in ((0, 0, 40, 32), (40, 0, 24, 32), (0, 32, 24, 32), (24, 32, 40, 32)):
    plate(v, x, y, x + w, y + h, .2); rivets(v, x, y, x + w, y + h)
v[8:24, 46:58] = .1; v[9:24:3, 46:58] = .5
save("slag_wall", v, np.clip((noise(8) - .5) * 5, 0, 1))

# --- hull: long flooded planks, drips and mineral stains
v = .38 + grime(.26)
for i, y in enumerate(range(0, 64, 16)):
    o = (i % 2) * 32
    for x in (o, o - 64):
        if x + 64 > 0:
            plate(v, max(x, 0), y, min(x + 64, 64), y + 16, .1)
save("hull_floor", v, np.clip((noise(5) - .74) * 7, 0, 1))
v = .42 + grime(.2)
for x in range(0, 64, 16):
    plate(v, x, 0, x + 16, 64, .18); v[4:60, x + 7:x + 9] -= .16
streak = np.repeat(r.random(64)[None], 64, 0) > .72
save("hull_wall", v, np.where(streak & (yy < 20 + 30 * r.random(64)[None]), .9, 0))

# --- reliquary: big worn flagstones, thin metal inlay on the diagonals
v = .40 + grime(.2)
for y, cuts in ((0, (0, 26, 64)), (22, (0, 40, 64)), (43, (0, 18, 47, 64))):
    for a, b in zip(cuts, cuts[1:]):
        plate(v, a, y, b, {0: 22, 22: 43, 43: 64}[y], .13)
for _ in range(5):  # cracks
    x, y = r.integers(0, 64, 2)
    for _ in range(14):
        v[y % 64, x % 64] = .1; x += r.integers(-1, 2); y += 1
save("reliquary_floor", v)
v = .44 + grime(.2)
for i, y in enumerate(range(0, 64, 16)):
    for x in range(-(i % 2) * 11, 64, 22):
        plate(v, max(x, 0), y, min(x + 22, 64), y + 16, .16)
save("reliquary_wall", v)

# --- bone: clean ceramic tiles with ink joints, a few smashed
v = .74 + grime(.2)
for y in range(0, 64, 16):
    for x in range(0, 64, 16):
        plate(v, x, y, x + 16, y + 16, .09)
        if r.random() < .10:
            v[y:y + 15, x:x + 15] -= .3 * (r.random((15, 15)) > .45)
save("bone_floor", v)
v = .80 + grime(.08)
for x in range(0, 64, 32):
    plate(v, x, 0, x + 32, 64, .06); v[26:28, x:x + 31] = .1
save("bone_wall", v)

# --- shared trim: heavy cut stone or cast metal
v = .5 + grime(.16)
plate(v, 0, 0, 32, 32, .14); plate(v, 32, 0, 64, 32, .14); plate(v, 0, 32, 32, 64, .14); plate(v, 32, 32, 64, 64, .14)
save("trim", v)
