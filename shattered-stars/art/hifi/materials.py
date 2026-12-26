"""Makes the realistic materials. Run: python3 art/hifi/materials.py [name ...]

Each material is painted as a height map first. Relief, shading in cracks, worn edges
and dirt are all worked out from that height, so they agree with each other.
Writes to textures/, all tileable, sRGB colour:
  <name>_a.png  colour            <name>_n.png  surface relief (OpenGL normal map)
  <name>_m.png  red: shading in cracks, green: roughness, blue: metal
  <name>_e.png  glow, for the few that need it
"""
import os, struct, sys, zlib
import numpy as np

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "textures")
N = 1024
Y, X = np.mgrid[0:N, 0:N].astype(np.float32) / N
FY, FX = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.rfftfreq(N) * N, indexing="ij")
FR = np.hypot(FX, FY)
MATERIALS = {}


def write(name, im):
    im = np.round(np.clip(im, 0, 1) * 255).astype(np.uint8)
    h, w, c = im.shape
    raw = b"".join(b"\0" + row.tobytes() for row in im)
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    with open(os.path.join(OUT, name + ".png"), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, {3: 2, 4: 6}[c], 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


# ---- building blocks, all wrapping at the edges
def noise(seed, low=2, high=N, falloff=1.6):
    """Cloudy noise, 0 to 1. low and high are the coarsest and finest detail, in waves per tile."""
    r = np.random.default_rng(seed)
    f = np.fft.rfft2(r.standard_normal((N, N)))
    f *= np.where((FR >= low) & (FR <= high), np.maximum(FR, 1) ** -falloff, 0)
    a = np.fft.irfft2(f, (N, N)); a = (a - a.mean()) / a.std()
    return np.clip(a * .2 + .5, 0, 1).astype(np.float32)


def blur(a, px):
    return np.fft.irfft2(np.fft.rfft2(a) * np.exp(-2 * (np.pi * FR * px / N) ** 2), (N, N)).astype(np.float32)


def step(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def cells(seed, count):
    """Distance to the nearest and second nearest of some scattered points, and which was nearest."""
    r = np.random.default_rng(seed); side = int(count ** .5)
    pts = (np.stack(np.meshgrid(range(side), range(side)), -1).reshape(-1, 2) + r.random((side * side, 2))) / side
    d1 = np.full((N, N), 9., np.float32); d2 = d1.copy(); who = np.zeros((N, N), int)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(X - px); dy = np.abs(Y - py)
        d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy))
        near = d < d1
        d2 = np.where(near, d1, np.minimum(d2, d)); who[near] = i; d1 = np.where(near, d, d1)
    return d1 * side, d2 * side, who


def cracks(seed, count, width, wobble=.02):
    global X, Y
    ox, oy = X, Y
    X, Y = (X + (noise(seed + 1, 3) - .5) * wobble * 4) % 1, (Y + (noise(seed + 2, 3) - .5) * wobble * 4) % 1
    d1, d2, who = cells(seed, count); X, Y = ox, oy
    return 1 - step(d2 - d1, 0, width), who


def blocks(rects, bevel, seed, wear=.004):
    """Raised blocks. rects: (x0, y0, x1, y1) in tile units. Returns height, block number, distance to its edge."""
    wx = X + (noise(seed, 6, 200, 1.3) - .5) * wear; wy = Y + (noise(seed + 1, 6, 200, 1.3) - .5) * wear
    edge = np.full((N, N), -1., np.float32); who = np.zeros((N, N), int)
    for i, (x0, y0, x1, y1) in enumerate(rects):
        for sx in (-1, 0, 1):
            for sy in (-1, 0, 1):
                d = np.minimum.reduce([wx - x0 - sx, x1 + sx - wx, wy - y0 - sy, y1 + sy - wy])
                in_ = d > edge; edge = np.where(in_, d, edge); who[in_] = i
    return step(edge, .001, bevel), who, edge


def per(who, seed, lo=0, hi=1):
    return np.random.default_rng(seed).uniform(lo, hi, 4096)[who].astype(np.float32)


def dots(points, radius):
    """Domed bolts."""
    h = np.zeros((N, N), np.float32)
    for x, y in points:
        dx = np.abs(X - x % 1); dy = np.abs(Y - y % 1)
        d = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy)) / radius
        h = np.maximum(h, np.sqrt(np.clip(1 - d * d, 0, 1)))
    return h


def scratches(seed, count, length=.12):
    r = np.random.default_rng(seed); a = np.zeros((N, N), np.float32)
    for _ in range(count):
        x, y, t = r.random(2).tolist() + [r.normal(0, .8)]; n = int(length * N * r.random()) + 4
        k = np.arange(n); a[(y * N + k * np.sin(t)).astype(int) % N, (x * N + k * np.cos(t)).astype(int) % N] = r.uniform(.3, 1)
    return blur(a, .7) * 2


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def mix(a, b, t):
    t = t[..., None] if getattr(t, "ndim", 0) == 2 else t
    return a * (1 - t) + b * t


def tone(low, high, t):
    return mix(rgb(low), rgb(high), np.clip(t, 0, 1))


def finish(name, metres, height, colour, rough, metal=0., relief=1., glow=None):
    """height is in centimetres."""
    px = metres * 100 / N
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / (2 * px) * relief
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / (2 * px) * relief
    n = np.stack([-dx, dy, np.ones_like(dx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    depth = sum(np.clip(blur(height, s) - height, 0, None) / (s * px) for s in (3, 9, 24))
    ao = np.exp(-depth * 1.6)
    full = lambda v: np.broadcast_to(np.asarray(v, np.float32), (N, N))
    write(name + "_a", colour); write(name + "_n", n * .5 + .5)
    write(name + "_m", np.stack([ao, np.clip(full(rough), .05, 1), full(metal)], -1))
    if glow is not None:
        write(name + "_e", glow)


def worn(height, px=5, gain=3.):
    """Raised edges, where paint and dirt rub off first."""
    return np.clip((height - blur(height, px)) * gain, 0, 1)


def material(f):
    MATERIALS[f.__name__] = f
    return f


# ---- Star reliquary
@material
def flagstone():  # 4 m
    rects = [(0, 0, .3, .24), (.3, 0, .68, .24), (.68, 0, 1, .24), (.12, .24, .45, .52), (.45, .24, .74, .52), (.74, .24, 1.12, .52),
             (0, .52, .4, .76), (.4, .52, .66, .76), (.66, .52, 1, .76), (.2, .76, .52, 1), (.52, .76, .86, 1), (.86, .76, 1.2, 1)]
    b, who, edge = blocks(rects, .006, 10)
    cr, _ = cracks(20, 30, .035); cr = cr * step(noise(23, 2, 8), .62, .74) * .6
    pits = step(noise(24, 40, 300, .8), .70, .82); lumps = noise(25, 4, 60)
    h = b * 1.6 + per(who, 1, -.25, .25) * b + lumps * .9 + noise(26, 60, N, 1.) * .25 - cr * 1.0 - pits * .28
    c = tone("2c2830", "7b737c", .25 + lumps * .55 + per(who, 2, -.18, .18) + (noise(27, 30, N, .8) - .5) * .5)
    c = mix(c, rgb("4b5560"), step(noise(28, 2, 12), .55, .8) * .5)
    dirt = np.clip((1 - b) * .8 + cr * .5 + step(noise(29, 2, 20), .55, .8) * .45, 0, 1)
    c = mix(c, rgb("1b171c"), dirt * .62); c = mix(c, rgb("a69ea2"), worn(h, 4, 1.2) * .4)
    damp = step(noise(30, 2, 14), .5, .66)
    finish("flagstone", 4, h, c * (1 - .2 * damp[..., None]), .80 - .5 * damp + (noise(31, 30) - .5) * .25)


@material
def ashlar():  # 3 m
    rects = []
    for i in range(6):
        w = [.34, .28, .38] if i % 2 else [.25, .4, .35]; x = .17 * (i % 3)
        for k in w:
            rects.append((x, i / 6, x + k, (i + 1) / 6)); x += k
    b, who, edge = blocks(rects, .008, 40, .006)
    cr, _ = cracks(41, 20, .03); cr *= step(noise(42, 2, 8), .6, .7)
    lumps = noise(43, 4, 80); chip = step(noise(44, 12, 120, 1.2), .66, .74) * step(.05 - edge, 0, .04)
    h = b * 2.0 + per(who, 3, -.5, .5) * b + lumps * 1.1 + noise(45, 80, N, 1.) * .3 - cr - chip * 1.0
    c = tone("2c2834", "777080", .25 + lumps * .5 + per(who, 4, -.2, .2) + (noise(46, 30, N, .8) - .5) * .4)
    streak = blur(np.repeat(noise(47, 6, 200, .9)[:1], N, 0), 1) * noise(48, 1, 10)
    c = mix(c, rgb("1a161c"), np.clip((1 - b) * .8 + step(streak, .3, .5) * .4, 0, 1)); c = mix(c, rgb("a29a9e"), worn(h, 4) * .35)
    finish("ashlar", 3, h, c, .82 + (noise(49, 20) - .5) * .25)


@material
def stone():  # 2 m, plain dressed stone for columns and tombs
    lumps = noise(400, 3, 60); fine = noise(401, 60, N, 1.); pits = step(noise(402, 40, 300, .8), .68, .80); cr, _ = cracks(403, 14, .012); cr *= step(noise(404, 2, 8), .55, .65)
    veins = 1 - step(np.abs(noise(405, 2, 60, 1.4) - .5), .0, .03)
    h = lumps * 1.0 + fine * .22 - pits * .22 - cr * .7
    c = tone("35303a", "857c86", .2 + lumps * .55 + (noise(406, 30, N, .8) - .5) * .5); c = mix(c, rgb("a09498"), veins * .22)
    c = mix(c, rgb("1d181e"), np.clip(cr * .8 + step(noise(407, 2, 30), .56, .8) * .5, 0, 1)); c = mix(c, rgb("b0a8aa"), worn(h, 4) * .35)
    finish("stone", 2, h, c, .72 + (noise(408, 20) - .5) * .3)


@material
def carved():  # 1 m, a band of four-lobed tracery
    u = (X * 2) % 1 - .5; v = (Y * 2) % 1 - .5
    lobes = np.minimum.reduce([np.hypot(u - a, v - b) for a, b in ((.17, 0), (-.17, 0), (0, .17), (0, -.17))]) - .17
    ring = np.abs(np.hypot(u, v) - .42); inner = np.hypot(u, v) - .07
    h = step(lobes, -.02, .03) * 2.2 + (1 - step(ring, .015, .04)) * 1.0 + (1 - step(inner, 0, .05)) * 2.0
    h += (1 - step(np.minimum(np.abs(u - .5), np.minimum(np.abs(u + .5), np.minimum(np.abs(v - .5), np.abs(v + .5)))), .01, .04)) * .8
    lumps = noise(50, 6, 200, 1.3); h = blur(h, 2) + lumps * .5
    c = tone("322c36", "8d858f", .2 + lumps * .55); c = mix(c, rgb("151015"), np.clip((blur(h, 14) - h) * .8, 0, 1)); c = mix(c, rgb("b1aab0"), worn(h, 6) * .45)
    finish("carved", 1, h, c, .74 + (lumps - .5) * .3)


@material
def bronze():  # 1.5 m
    lumps = noise(60, 5, 90); ham = noise(61, 18, 60, .6)
    h = lumps * .35 + ham * .3 + noise(62, 100, N, .8) * .06 - step(noise(63, 20, 200, 1.), .7, .8) * .15
    green = np.clip(step(noise(64, 2, 60, 1.3), .42, .62) + step(blur(h, 8) - h, 0, .06) * .5, 0, 1)
    c = mix(tone("3a2a1c", "8a6a42", lumps), tone("1f4a42", "5f9a86", noise(65, 8, 300, 1.)), green * .85)
    c = mix(c, rgb("b08a58"), worn(h, 4, 5) * .3 * (1 - green)[...])
    finish("bronze", 1.5, h + green * .05, c, .34 + green * .42 + (noise(66, 20) - .5) * .2, 1 - green * .85)


@material
def glass():  # 1 m, leaded panes, lit from behind
    d1, d2, who = cells(70, 64); lead = 1 - step(d2 - d1, .06, .12)
    shade = per(who, 5) * .8 + noise(71, 3, 40) * .4
    c = tone("3a0a28", "e8648c", shade); pale = per(who, 6) > .84
    c = np.where(pale[..., None], rgb("f0c8c0"), c)
    glow = c * (1 - lead)[..., None] * (.6 + .8 * noise(72, 2, 30))[..., None]
    finish("glass", 1, lead * .8 + noise(73, 8, 60) * .15, mix(c * .4, rgb("17141a"), lead), .18 + lead * .4, lead * .8, glow=glow)


# ---- Slagworks
@material
def deck():  # 4 m, steel floor plates
    rects = [(0, 0, .5, .25), (.5, 0, 1, .25), (.25, .25, .75, .5), (.75, .25, 1.25, .5), (0, .5, .5, .75), (.5, .5, 1, .75), (.25, .75, .75, 1), (.75, .75, 1.25, 1)]
    b, who, edge = blocks(rects, .005, 80, .0012)
    bolts = dots([(x + sx, y + sy) for x0, y0, x1, y1 in rects for x, sx in ((x0, .018), (x1, -.018)) for y, sy in ((y0, .018), (y1, -.018))], .007)
    u = (X * 40) % 1 - .5; v = (Y * 40) % 1 - .5; flip = ((X * 40).astype(int) + (Y * 40).astype(int)) % 2
    a = np.where(flip, u + v, u - v); q = np.where(flip, u - v, u + v)
    tread = (1 - step(np.hypot(a * .55, q * 2.6), .22, .32)) * (per(who, 7) > .4) * step(edge, .03, .035)
    dents = noise(81, 3, 20); rust = step(noise(82, 3, 200, 1.4) + (1 - step(edge, 0, .05)) * .12, .56, .70)
    h = b * .8 + bolts * .7 + tread * .28 + dents * .5 + rust * noise(83, 60, N, .7) * .25
    steel = tone("26231f", "6a6055", .3 + noise(84, 3, N, 1.2) * .5 + per(who, 8, -.12, .12))
    c = mix(steel, tone("2c1408", "8a4a22", noise(85, 10, N, 1.)), rust * .9)
    c = mix(c, rgb("0e0b09"), np.clip((1 - b) + step(noise(86, 2, 20), .6, .74) * .7, 0, 1)); shine = worn(h, 4, 3)
    c = mix(c, rgb("a89c8c"), np.clip(shine * .5 + scratches(87, 500) * .35, 0, .6))
    oil = step(noise(88, 2, 10), .6, .68)
    finish("deck", 4, h, c, .48 + rust * .4 - shine * .15 - oil * .3 + (noise(89, 20) - .5) * .2, .85 * (1 - rust * .85))


@material
def panel():  # 3 m, machine wall
    rects = [(0, 0, .42, .3), (.42, 0, .7, .3), (.7, 0, 1, .55), (0, .3, .26, .75), (.26, .3, .7, .62), (.7, .55, 1, .8), (.26, .62, .7, .75), (0, .75, .55, 1), (.55, .8, 1, 1), (.55, .75, .7, .8)]
    b, who, edge = blocks(rects, .006, 90, .0012)
    inner = step(edge, .024, .030) * (per(who, 9) > .35)
    slot = ((Y * 48) % 1 < .5) * step(edge, .05, .055) * (per(who, 10) > .62)
    bolts = dots([(x + sx, y + sy) for x0, y0, x1, y1 in rects for x, sx in ((x0, .014), (x1, -.014)) for y, sy in ((y0, .014), (y1, -.014))], .006)
    rust = step(noise(91, 3, 200, 1.4) + (1 - step(edge, 0, .04)) * .14, .57, .70)
    h = b * 1.8 + per(who, 11, -.6, .6) * b - inner * .7 - slot * 1.6 + bolts * .8 + noise(92, 3, 30) * .3 + rust * noise(93, 60, N, .7) * .25
    c = tone("2a2622", "6c5e4e", .3 + noise(94, 3, N, 1.2) * .5 + per(who, 12, -.2, .2))
    paint = (per(who, 13) > .7) * (1 - rust) * step(noise(95, 10, 300, 1.2), .40, .46)
    c = mix(c, tone("6a2a10", "a8501e", noise(96, 4)), paint * .8); c = mix(c, tone("2a1206", "86431c", noise(97, 10, N, 1.)), rust * .9)
    streak = blur(np.repeat(noise(98, 6, 200, .9)[:1], N, 0), 1) * noise(99, 1, 10)
    c = mix(c, rgb("0c0907"), np.clip((1 - b) * .9 + slot * .8 + step(streak, .28, .5) * .55, 0, 1)); c = mix(c, rgb("b0a08c"), worn(h, 4, 2) * .45)
    finish("panel", 3, h, c, .5 + rust * .38 + paint * .1 + (noise(100, 20) - .5) * .2, .8 * (1 - rust * .85) * (1 - paint))


@material
def iron():  # 2 m, cast blackened metal
    lumps = noise(110, 6, 120, 1.2); rust = step(noise(111, 3, 200, 1.4), .58, .74)
    h = lumps * .35 + noise(112, 80, N, .7) * .14 + rust * noise(113, 50, N, .7) * .25 - step(noise(114, 14, 90), .7, .78) * .2
    c = mix(tone("1d1c1d", "55524f", lumps * .7 + noise(115, 40, N, .8) * .4), tone("2a1408", "7a4220", noise(116, 10, N, 1.)), rust * .8)
    c = mix(c, rgb("9a948c"), np.clip(worn(h, 4, 5) * .3 + scratches(117, 260) * .4, 0, .6))
    finish("iron", 2, h, c, .46 + rust * .38 + (noise(118, 10) - .5) * .25, .9 * (1 - rust * .8))


@material
def slag():  # 4 m, molten metal under a broken crust
    cr, who = cracks(120, 64, .16, .02); fine, _ = cracks(121, 256, .10, .01)
    heat = np.clip(cr * 1.1 + fine * .4 * step(noise(122, 2, 12), .4, .6) + step(noise(123, 2, 8),   .64, .80) * .55, 0, 1)
    h = (1 - heat) * 2.5 + noise(124, 8, 200) * 1.2 * (1 - heat)
    hot = np.where((heat < .5)[..., None], mix(rgb("000000"), rgb("7a1a04"), heat * 2), mix(rgb("7a1a04"), rgb("ff9a30"), np.clip(heat * 2 - 1, 0, 1)))
    finish("slag", 4, h, tone("0c0a0a", "2c2420", noise(125, 8, N, 1.)), .7, 0, glow=hot)


@material
def hazard():  # 1 m
    stripe = ((X + Y) * 4) % 1 < .5; gone = step(noise(130, 4, 300, 1.2), .5, .56)
    base = tone("26221e", "5c4a38", noise(131, 6, N, 1.1))
    c = mix(np.where(stripe[..., None], rgb("8a5c1a"), rgb("151311")) * (.7 + .5 * noise(132, 5))[..., None], base, gone)
    finish("hazard", 1, (1 - gone) * .08 + noise(133, 10, N, 1.) * .15, c, .55 + gone * .15, gone * .6)


@material
def grate():  # 1 m
    u = np.abs((X * 5) % 1 - .5); v = np.abs((Y * 12) % 1 - .5); bar = np.maximum(step(u, .38, .42), step(v, .26, .32))
    c = mix(rgb("050404"), tone("2a2622", "6e6254", noise(140, 5, N, 1.1)), bar)
    finish("grate", 1, bar * 2.5 + noise(141, 20) * .1, c, .5, bar * .8)


# ---- characters
@material
def flesh():  # 0.6 m, stretched over muscle; tinted per faction
    veins, _ = cracks(150, 36, .10, .05); fibre = noise(151, 4, 60) ; pores = noise(152, 90, N, .4)
    veins *= step(noise(153, 2, 10), .42, .6)
    h = fibre * .5 + veins * .16 + pores * .05 - step(noise(154, 10, 80), .68, .78) * .14
    c = tone("5a3a34", "c89a84", .2 + fibre * .7 + (pores - .5) * .4); c = mix(c, rgb("5a2030"), veins * .45); c = mix(c, rgb("4a1512"), step(noise(155, 4, 60), .6, .8) * .3)
    finish("flesh", .6, h, c, .42 + (noise(156, 8) - .5) * .4)


def plated(name, low, high, seed, metal):
    rects = [(0, 0, .5, .34), (.5, 0, 1, .5), (0, .34, .3, .7), (.3, .34, .5, .7), (.5, .5, 1, .8), (0, .7, .5, 1), (.5, .8, 1, 1)]
    b, who, edge = blocks(rects, .008, seed, .001); chip = step(noise(seed + 2, 8, 300, 1.2) + (1 - step(edge, 0, .03)) * .12, .69, .73)
    h = b * .16 + noise(seed + 3, 3, 30) * .06 - chip * .05
    c = tone(low, high, .45 + noise(seed + 4, 3, N, 1.2) * .5 + per(who, seed, -.1, .1)); c = mix(c, rgb("77716a"), chip * .85)
    grime = np.clip((1 - b) * .9 + step(noise(seed + 5, 2, 60), .54, .76) * .6, 0, 1); c = mix(c, rgb("1c1815"), grime * .75); c = mix(c, rgb("c0b8ac"), scratches(seed + 6, 300) * .3)
    finish(name, .8, h, c, .40 + grime * .3 - chip * .1 + (noise(seed + 7, 20) - .5) * .15, np.clip(metal + chip * .8, 0, 1))


@material
def plate_pale(): plated("plate_pale", "7a848c", "ccd4d8", 160, .1)
@material
def plate_blue(): plated("plate_blue", "142c48", "3a6c9c", 170, .3)
@material
def plate_foe(): plated("plate_foe", "4a423e", "b0a49a", 180, .4)


@material
def cloth():  # 0.3 m
    weave = np.sin(X * 2 * np.pi * 64) * np.sin(Y * 2 * np.pi * 64); fold = noise(190, 2, 12)
    finish("cloth", .3, weave * .02 + fold * .3, tone("14161a", "3e424a", .3 + weave * .15 + noise(191, 3) * .4), .85)


@material
def bone():  # 0.4 m
    grain = noise(200, 6, 200, 1.); cr, _ = cracks(201, 40, .05)
    finish("bone", .4, grain * .1 - cr * .08, mix(tone("6a5a44", "d8ccb0", .3 + grain * .6), rgb("2a1c12"), cr * .7), .5)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or MATERIALS:
        MATERIALS[name](); print(name, flush=True)
