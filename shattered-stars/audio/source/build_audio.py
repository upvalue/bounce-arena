# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "scipy", "soundfile"]
# ///
"""Makes every sound in audio/ from scratch. No recordings or samples are used.

Run with:  uv run audio/source/build_audio.py
It overwrites sfx/*.wav, ambient/*.ogg and source/preview_mix.wav.
Add names, such as  bomb_fuse win , to make only those effects.
"""
from pathlib import Path
import sys
import zlib

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

SR = 44100
AUDIO = Path(__file__).resolve().parent.parent
TAU = 2 * np.pi


# ---------- building blocks ----------

def rng(name):
    """Fixed random numbers per sound, so rebuilding gives the same result."""
    return np.random.default_rng(zlib.crc32(name.encode()))


def t(seconds):
    return np.arange(int(seconds * SR)) / SR


def sweep(seconds, start, end, speed):
    """Phase of a tone that slides from start to end Hz. Higher speed slides faster."""
    x = t(seconds)
    return TAU * np.cumsum(end + (start - end) * np.exp(-x * speed)) / SR


def decay(seconds, half_life, attack=0.001):
    x = t(seconds)
    return np.minimum(x / attack, 1.0) * 0.5 ** (x / half_life)


def band(x, low=None, high=None, order=2):
    if low and high:
        return sosfilt(butter(order, [low, high], "bandpass", fs=SR, output="sos"), x)
    if low:
        return sosfilt(butter(order, low, "highpass", fs=SR, output="sos"), x)
    return sosfilt(butter(order, high, "lowpass", fs=SR, output="sos"), x)


def square(phase, harmonics=9):
    """Soft square wave made from a few harmonics, so it doesn't alias."""
    return sum(np.sin(phase * k) / k for k in range(1, harmonics + 1, 2))


def saw(phase, harmonics=14):
    return sum(np.sin(phase * k) / k for k in range(1, harmonics + 1)) * 0.6


def ring(seconds, freq, partials):
    """Struck metal: (frequency ratio, level, half-life) for each partial."""
    x = t(seconds)
    return sum(level * np.sin(TAU * freq * ratio * x) * 0.5 ** (x / half)
               for ratio, level, half in partials) * np.minimum(x / 0.0005, 1.0)


def mix(seconds, *layers):
    """Each layer is (start time, level, samples)."""
    out = np.zeros(int(seconds * SR))
    for start, level, samples in layers:
        i = int(start * SR)
        n = min(len(samples), len(out) - i)
        out[i:i + n] += level * samples[:n]
    return out


def drive(x, amount):
    """Soft clipping at 4x rate, to keep the added harmonics clean."""
    up = resample_poly(x / (np.abs(x).max() + 1e-9), 4, 1)
    return resample_poly(np.tanh(up * amount), 1, 4)[:len(x)]


def room(x, wet, size=0.22, name="room"):
    """Baked reverb: a small, hard-walled metal room."""
    r = rng(name)
    n = int(size * 2 * SR)
    ir = r.standard_normal(n) * 0.5 ** (np.arange(n) / SR / (size / 6))
    ir[:int(0.006 * SR)] = 0
    for ms, level in ((7, 9), (11, -7), (17, 6), (23, -5), (31, 4)):
        ir[int(ms / 1000 * SR)] += level
    ir = band(band(ir, low=250), high=6500)
    ir /= np.sqrt(np.sum(ir ** 2))
    tail = fftconvolve(x, ir)
    return np.concatenate([x, np.zeros(n - 1)]) + wet * tail


def loudest_rms(x, window=0.05):
    """Level of the loudest 50 ms, in dB. Closer to how loud a hit seems than its peak is."""
    n = int(window * SR)
    power = np.convolve(x ** 2, np.ones(n) / n)
    return 10 * np.log10(power.max() + 1e-12)


def finish(x, level, longest):
    """Remove rumble, trim, set the level, keep peaks under -1 dB and end in silence."""
    x = band(x, low=45)
    loud = np.nonzero(np.abs(x) > np.abs(x).max() * 10 ** (-55 / 20))[0]
    x = x[:min(loud[-1] + 1, int(longest * SR))]
    fade = min(int(0.03 * SR), len(x) // 4)
    x[-fade:] *= np.linspace(1, 0, fade) ** 2
    x *= 10 ** ((level - loudest_rms(x)) / 20)
    peak = np.abs(x).max()
    limit = 10 ** (-1 / 20)
    if peak > limit:  # round off only the tips
        knee = limit * 0.6
        over = np.abs(x) > knee
        x[over] = np.sign(x[over]) * (
            knee + (limit - knee) * np.tanh((np.abs(x[over]) - knee) / (limit - knee)))
    return x


# ---------- effects ----------
# The player's sounds are clean and tonal. The enemies' are low and rough.

def player_shot(i):
    """Short and light, since it repeats seven times a second."""
    r = rng(f"shot{i}")
    p = (1.0, 0.95, 1.05)[i]
    d = 0.16
    body = square(sweep(d, 1500 * p, 330 * p, 42)) * decay(d, 0.022)
    thump = np.sin(sweep(d, 420, 150, 50)) * decay(d, 0.025)
    snap = band(r.standard_normal(len(t(d))), 2500, 8000) * decay(d, 0.005, 0.0003)
    return finish(room(mix(d, (0, .55, body), (0, .7, thump), (0, .4, snap)), 0.16), -19, 0.2)


def bullet_bounce(i):
    """Metallic ping. The pitches belong to one chord, so quick ricochets sound good together."""
    r = rng(f"bounce{i}")
    f = (1175, 1319, 1568, 1760)[i]
    d = 0.35
    ping = ring(d, f, [(1, 1, .045), (1.52, .5, .03), (2.41, .45, .022), (3.83, .25, .012)])
    zip_ = np.sin(sweep(d, f * 2.4, f * 1.1, 30)) * decay(d, 0.02)
    tick = band(r.standard_normal(len(t(d))), 3000, 9000) * decay(d, 0.003, 0.0002)
    return finish(room(mix(d, (0, .7, ping), (0, .3, zip_), (0, .6, tick)), 0.25), -20, 0.4)


def bullet_arm():
    """'This one can hurt you now.' A rising double buzz that starts just after the ping."""
    d = 0.30
    one = saw(sweep(0.075, 480, 720, 30)) * decay(0.075, 0.05, 0.004)
    two = saw(sweep(0.16, 720, 1080, 25)) * decay(0.16, 0.05, 0.004)
    flutter = 0.65 + 0.35 * np.sign(np.sin(TAU * 55 * t(d)))
    flutter = band(flutter, high=700, order=1)
    tones = drive(mix(d, (0.03, .8, one), (0.105, 1, two)), 1.8) * flutter
    return finish(room(band(tones, high=5500), 0.14), -18, 0.36)


def player_hit():
    """The one sound that must never be missed: heavy thud, then a falling alarm."""
    r = rng("player_hit")
    d = 0.5
    thud = np.sin(sweep(d, 330, 75, 22)) * decay(d, 0.07)
    crunch = band(r.standard_normal(len(t(d))), 500, 3500) * decay(d, 0.028)
    x = t(d)
    alarm_pitch = TAU * np.cumsum(np.where(x < 0.11, 880, 622)) / SR
    alarm = square(alarm_pitch) * np.minimum(x / 0.004, 1) * 0.5 ** (x / 0.09)
    return finish(room(drive(mix(d, (0, 1, thud), (0, .55, crunch), (0.02, .5, alarm)), 2.0), 0.18), -11, 0.6)


def enemy_hit(i):
    """Dull dent in a metal shell."""
    r = rng(f"enemy_hit{i}")
    p = (1.0, 0.91, 1.1)[i]
    d = 0.2
    clank = ring(d, 310 * p, [(1, 1, .025), (1.71, .7, .02), (2.63, .5, .014), (4.2, .3, .008)])
    noise = band(r.standard_normal(len(t(d))), 700, 3200) * decay(d, 0.011, 0.0004)
    return finish(room(drive(mix(d, (0, .8, clank), (0, .8, noise)), 1.8), 0.13), -17, 0.25)


def enemy_death(i):
    """Growl winding down, a burst, then bits of shell landing."""
    r = rng(f"enemy_death{i}")
    p = (1.0, 0.87)[i]
    d = 0.75
    burst = band(r.standard_normal(len(t(d))), 180, 2600) * decay(d, 0.06)
    wobble = 1 + 0.12 * np.sin(TAU * 31 * t(d))
    growl = saw(np.cumsum((85 + 430 * p * np.exp(-t(d) * 7)) * wobble) * TAU / SR) * decay(d, 0.1)
    boom = np.sin(sweep(d, 260 * p, 62, 16)) * decay(d, 0.09)
    layers = [(0, .8, burst), (0, .75, growl), (0, 1, boom)]
    for k in range(6):
        bit = ring(0.12, r.uniform(900, 2600), [(1, 1, .012), (1.6, .6, .009), (2.7, .3, .006)])
        layers.append((0.14 + 0.07 * k + r.uniform(0, .04), 0.3 * 0.8 ** k, bit))
    return finish(room(drive(mix(d, *layers), 2.0), 0.28), -13, 0.9)


def door(unlock):
    """Lock: slide, heavy clunk, two falling notes. Unlock: clunk, slide, two rising notes."""
    r = rng("door")
    d = 0.95
    clunk = mix(0.35,
                (0, 1, np.sin(sweep(0.35, 210, 78, 30)) * decay(0.35, 0.05)),
                (0, .5, ring(0.35, 190, [(1, 1, .05), (2.32, .7, .035), (3.9, .5, .02), (6.1, .3, .01)])),
                (0, .5, band(r.standard_normal(int(.35 * SR)), 600, 4000) * decay(0.35, 0.008, 0.0004)))
    n = int(0.28 * SR)
    shape = np.sin(np.pi * np.arange(n) / n) ** 0.7
    servo = np.linspace(230, 420, n) if unlock else np.linspace(420, 230, n)
    slide = (0.5 * band(r.standard_normal(n), 900, 4200)
             + 0.35 * saw(TAU * np.cumsum(servo) / SR, 8)) * shape

    def note(freq):
        return square(TAU * freq * t(0.2), 5) * decay(0.2, 0.05, 0.003)

    if unlock:
        layers = [(0, .75, clunk), (0.07, .4, slide), (0.36, .4, note(587)), (0.46, .45, note(880))]
    else:
        layers = [(0, .4, slide), (0.24, 1.1, clunk), (0.36, .35, note(440)), (0.47, .4, note(294))]
    return finish(room(drive(mix(d, *layers), 1.4), 0.32, size=0.34), -15, 1.1)


def bell(freq, seconds, half):
    x = t(seconds)
    wobble = 1.6 * 0.5 ** (x / 0.03) * np.sin(TAU * freq * 2 * x)
    return np.sin(TAU * freq * x + wobble) * decay(seconds, half, 0.002)


def pickup():
    """Two quick rising notes."""
    x = mix(0.4, (0, .7, bell(1047, .15, .04)), (0.065, 1, bell(1568, .33, .06)))
    return finish(room(x, 0.2), -18, 0.45)


def upgrade():
    """A longer rising chord with shimmer, so it clearly outranks a pickup."""
    d = 1.2
    layers = [(k * 0.085, 0.8, bell(f, 0.7, 0.13))
              for k, f in enumerate((523, 659, 784, 1047, 1319))]
    r = rng("upgrade")
    n = int(0.5 * SR)
    air = band(r.standard_normal(n), 4000, 9000) * np.sin(np.pi * np.arange(n) / n) ** 2
    pad = sum(np.sin(TAU * f * t(0.8)) for f in (523, 526, 784, 787)) * decay(0.8, 0.18, 0.06)
    return finish(room(mix(d, *layers, (0.1, .12, air), (0.3, .16, pad)), 0.35, size=0.4), -15, 1.4)


# ---------- bombs, enemy guns, abilities and waves ----------

def bomb_fuse():
    """Five beeps, rising and in step with the bomb's flashes. It goes off as they end."""
    d = 0.6
    beeps = [(k * 0.12, 0.6 + 0.1 * k,
              square(TAU * 620 * 1.09 ** k * t(0.07), 7) * decay(0.07, 0.03, 0.002)) for k in range(5)]
    return finish(room(drive(mix(d, *beeps), 1.6), 0.12), -17, 0.62)


def bomb_blast(i):
    """A deep burst with debris. Shorter than a real explosion, since they come in chains."""
    r = rng(f"bomb_blast{i}")
    p = (1.0, 0.88)[i]
    d = 0.8
    noise = r.standard_normal(len(t(d)))
    crack = band(noise, 900, 6000) * decay(d, 0.018, 0.0004)
    body = band(noise, 90, 900) * decay(d, 0.09)
    boom = np.sin(sweep(d, 240 * p, 58 * p, 14)) * decay(d, 0.12)
    return finish(room(drive(mix(d, (0, .7, crack), (0, 1.2, body), (0, 1.2, boom)), 2.4), 0.25), -12, 0.95)


def enemy_shot(i):
    """Lower and rougher than the player's, so the two are easy to tell apart."""
    r = rng(f"enemy_shot{i}")
    p = (1.0, 0.92, 1.08)[i]
    d = 0.18
    bark = saw(sweep(d, 520 * p, 130 * p, 30)) * decay(d, 0.03)
    grit = band(r.standard_normal(len(t(d))), 500, 2600) * decay(d, 0.014, 0.0004)
    return finish(room(drive(mix(d, (0, .8, bark), (0, .6, grit)), 2.2), 0.14), -18, 0.22)


def enemy_warn():
    """Something is about to shoot or charge: a rough whine winding up."""
    d = 0.34
    x = t(d)
    whine = saw(TAU * np.cumsum(170 + 330 * (x / d) ** 1.6) / SR, 9)
    shape = np.minimum(x / 0.05, 1) * np.minimum((d - x) / 0.03, 1) * (0.4 + 0.6 * x / d)
    flutter = 0.75 + 0.25 * np.sin(TAU * 38 * x)
    return finish(room(band(drive(whine, 1.8) * shape * flutter, high=3500), 0.12), -20, 0.4)


def player_death():
    """The hit's thud, then everything running down."""
    r = rng("player_death")
    d = 1.4
    thud = np.sin(sweep(d, 300, 55, 14)) * decay(d, 0.12)
    crunch = band(r.standard_normal(len(t(d))), 300, 3000) * decay(d, 0.06)
    down = saw(sweep(d, 620, 48, 3.2), 10) * decay(d, 0.28, 0.02)
    return finish(room(drive(mix(d, (0, 1, thud), (0, .6, crunch), (0.05, .5, down)), 2.0), 0.3, size=0.34), -11, 1.6)


def boss_death():
    """Small bursts, then a big one."""
    r = rng("boss_death")
    d = 2.2
    layers = []
    for at, level in ((0, .5), (.18, .45), (.34, .55), (.55, .5), (.8, 1.3)):
        length = 1.2 if level > 1 else 0.35
        half = 0.16 if level > 1 else 0.045
        layers.append((at, level, band(r.standard_normal(int(length * SR)), 90, 1800) * decay(length, half)))
        layers.append((at, level, np.sin(sweep(length, 220, 45, 10)) * decay(length, half * 1.3)))
    layers.append((.1, .3, saw(sweep(1.0, 400, 60, 2.5), 10) * decay(1.0, 0.4, 0.05)))
    return finish(room(drive(mix(d, *layers), 2.2), 0.3, size=0.4), -11, 2.4)


def ability_ready():
    """Two soft notes, the second higher. Quiet, since it comes round every few seconds."""
    x = mix(0.4, (0, .6, bell(784, .2, .05)), (0.08, 1, bell(1175, .3, .07)))
    return finish(room(x, 0.2), -20, 0.45)


def ability_shield():
    """A hum swelling up around you."""
    d = 0.6
    x = t(d)
    hum = sum(np.sin(TAU * f * x + k) for k, f in enumerate((196, 197.5, 294, 392.6)))
    rise = np.sin(sweep(d, 300, 1200, 9)) * decay(d, 0.09, 0.03)
    shape = np.minimum(x / 0.06, 1) * 0.5 ** (x / 0.2)
    return finish(room(mix(d, (0, .4, hum * shape), (0, .5, rise)), 0.25), -16, 0.7)


def ability_warp():
    """Sucked in, then out again somewhere else."""
    r = rng("ability_warp")
    n = int(0.12 * SR)
    suck = band(r.standard_normal(n), 600, 5000) * np.linspace(0, 1, n) ** 2
    pop = np.sin(sweep(0.35, 1500, 180, 24)) * decay(0.35, 0.05)
    air = band(r.standard_normal(int(.35 * SR)), 1200, 7000) * decay(0.35, 0.03)
    return finish(room(mix(0.5, (0, .5, suck), (0.1, 1, pop), (0.1, .35, air)), 0.25), -16, 0.55)


def ability_pulse():
    """A ring of force going outwards."""
    r = rng("ability_pulse")
    d = 0.5
    push = np.sin(sweep(d, 520, 95, 12)) * decay(d, 0.09)
    air = band(r.standard_normal(len(t(d))), 400, 2500) * decay(d, 0.07, 0.02)
    shine = bell(1319, 0.4, 0.06)
    return finish(room(mix(d, (0, 1, push), (0, .5, air), (0.02, .2, shine)), 0.25), -15, 0.6)


def wave_start():
    """Two low blasts of a ship's horn."""
    d = 0.95

    def horn(freq, seconds):
        x = t(seconds)
        tone = saw(TAU * freq * x, 12) + saw(TAU * freq * 1.006 * x, 12)
        return band(tone, high=1600) * np.minimum(x / 0.02, 1) * np.minimum((seconds - x) / 0.06, 1)

    x = mix(d, (0, .7, horn(147, .22)), (0.3, 1, horn(220, .5)))
    return finish(room(drive(x, 1.5), 0.3, size=0.34), -16, 1.2)


def wave_clear():
    """The horn's notes turned upwards and brighter: it's over, breathe out."""
    x = mix(1.1, *((k * 0.13, .8, square(TAU * f * t(.6), 5) * decay(.6, .11, .006))
                   for k, f in enumerate((294, 440, 587))))
    return finish(room(band(x, high=4000), 0.35, size=0.4), -16, 1.3)


def win():
    """A longer version of the wave being cleared."""
    d = 2.6
    notes = [(k * 0.16, .7, square(TAU * f * t(.9), 5) * decay(.9, .16, .006))
             for k, f in enumerate((294, 440, 587, 740, 880))]
    x = t(1.7)
    chord = sum(square(TAU * f * x, 5) for f in (294, 440, 587, 740)) * decay(1.7, .4, .03)
    return finish(room(band(mix(d, *notes, (.8, .35, chord)), high=4500), 0.35, size=0.45), -14, 2.8)


# ---------- ambience ----------

def ambient_station(seconds=24):
    """Stereo station hum. Everything repeats exactly every `seconds`, so there is no join:
    tones fit a whole number of cycles, and noise and reverb wrap around from end to start."""
    n = seconds * SR
    x = np.arange(n) / SR
    r = rng("ambient")

    def tone(freq, phase=0.0):
        return np.sin(TAU * round(freq * seconds) / seconds * x + phase)

    def slow(cycles, phase, depth):
        return 1 - depth / 2 + depth / 2 * np.sin(TAU * cycles * x / seconds + phase)

    freqs = np.fft.rfftfreq(n, 1 / SR)

    def noise(low, high, tilt=1.0):
        spectrum = np.exp(1j * r.uniform(0, TAU, len(freqs)))
        f = np.maximum(freqs, 1)
        shape = (1 / (1 + (low / f) ** 4)) * (1 / (1 + (f / high) ** 4)) * f ** (-tilt / 2)
        out = np.fft.irfft(spectrum * shape, n)
        return out / out.std()

    hum = (.5 * tone(55) + .5 * tone(110) + .3 * tone(110.25, 1) + .22 * tone(165, 2)
           + .12 * tone(220.2, .5) + .06 * tone(330.4, 1.2))
    channels = []
    for side in (0, 1):
        air = noise(180, 1100) * slow(2, side * 1.3, .45)
        hiss = noise(1500, 5000, 0) * slow(3, 2 + side * 2, .6)
        pad = sum(tone(f + side * .17, k + side) * slow(k + 1, k * 1.7 + side * 1.5, 1)
                  for k, f in enumerate((220, 277.2, 329.6)))
        channels.append(.55 * hum * slow(1, side * .6, .25) + .30 * air + .035 * hiss + .07 * pad)
    out = np.stack(channels, 1)

    # Quiet, far-off events, placed so they don't form an obvious rhythm.
    events = np.zeros_like(out)

    def add(at, samples, pan, level):
        index = (int(at * SR) + np.arange(len(samples))) % n
        events[index, 0] += level * np.cos(pan * np.pi / 2) * samples
        events[index, 1] += level * np.sin(pan * np.pi / 2) * samples

    for at, freq, pan, level in ((3.7, 145, .25, .5), (14.9, 118, .8, .6), (20.6, 171, .55, .3)):
        add(at, ring(1.5, freq, [(1, 1, .16), (2.76, .5, .1), (5.4, .2, .05)]), pan, level)
    for at, pan in ((8.3, .7), (8.52, .7), (17.8, .2)):
        add(at, np.sin(TAU * 1244 * t(.09)) * np.hanning(int(.09 * SR)), pan, .10)

    # Large-hall reverb for those events, wrapped around the loop.
    m = int(3.5 * SR)
    for side in (0, 1):
        ir = np.zeros(n)
        ir[:m] = band(r.standard_normal(m) * 0.5 ** (np.arange(m) / SR / .32), 120, 2200)
        ir /= np.sqrt(np.sum(ir ** 2))
        wet = np.fft.irfft(np.fft.rfft(events[:, side]) * np.fft.rfft(ir), n)
        out[:, side] += .25 * events[:, side] + .8 * wet

    out *= 10 ** (-27 / 20) / np.sqrt(np.mean(out ** 2))
    return out


# ---------- output ----------

def write_ogg(path, x):
    """Written in blocks: encoding a long file in one call can crash libsndfile."""
    with sf.SoundFile(path, "w", SR, x.shape[1], format="OGG", subtype="VORBIS",
                      compression_level=0.4) as f:
        for i in range(0, len(x), 4096):
            f.write(x[i:i + 4096])


def preview(sounds, loop):
    """A mock fight for judging the balance by ear. Not used by the game."""
    r = rng("preview")
    out = loop[:14 * SR].copy()

    def play(at, name, pan=.5):
        s = sounds[name]
        i = int(at * SR)
        s = s[:len(out) - i]
        out[i:i + len(s), 0] += s * np.cos(pan * np.pi / 2)
        out[i:i + len(s), 1] += s * np.sin(pan * np.pi / 2)

    play(.6, "door_lock")
    for k in range(50):
        at = 2 + k * .14
        play(at, f"player_shot_{k % 3 + 1}")
        if k % 3 == 0:
            pan = r.uniform(.15, .85)
            play(at + .25, f"bullet_bounce_{r.integers(4) + 1}", pan)
            play(at + .25, "bullet_arm", pan)
        elif k % 3 == 1:
            play(at + .2, f"enemy_hit_{r.integers(3) + 1}", r.uniform(.2, .8))
        if k in (14, 27, 45):
            play(at + .2, f"enemy_death_{k % 2 + 1}", r.uniform(.2, .8))
    play(5.2, "player_hit")
    play(7.4, "player_hit")
    play(9.8, "door_unlock")
    play(11, "pickup")
    play(12, "upgrade")
    return out


def main():
    sounds = {f"player_shot_{i + 1}": player_shot(i) for i in range(3)}
    sounds |= {f"bullet_bounce_{i + 1}": bullet_bounce(i) for i in range(4)}
    sounds |= {"bullet_arm": bullet_arm(), "player_hit": player_hit()}
    sounds |= {f"enemy_hit_{i + 1}": enemy_hit(i) for i in range(3)}
    sounds |= {f"enemy_death_{i + 1}": enemy_death(i) for i in range(2)}
    sounds |= {"door_lock": door(False), "door_unlock": door(True),
               "pickup": pickup(), "upgrade": upgrade()}
    sounds |= {f"bomb_blast_{i + 1}": bomb_blast(i) for i in range(2)}
    sounds |= {f"enemy_shot_{i + 1}": enemy_shot(i) for i in range(3)}
    for make in (bomb_fuse, enemy_warn, player_death, boss_death, ability_ready, ability_shield,
                 ability_warp, ability_pulse, wave_start, wave_clear, win):
        sounds[make.__name__] = make()
    only = sys.argv[1:]
    if only:
        for name in only:
            sf.write(AUDIO / "sfx" / f"{name}.wav", sounds[name], SR, subtype="PCM_16")
            print(f"{name}: {len(sounds[name]) / SR:.2f} s, {loudest_rms(sounds[name]):.1f} dB, "
                  f"peak {20 * np.log10(np.abs(sounds[name]).max()):.1f} dB")
        return
    for folder in ("sfx", "ambient"):
        (AUDIO / folder).mkdir(exist_ok=True)
    for name, x in sounds.items():
        sf.write(AUDIO / "sfx" / f"{name}.wav", x, SR, subtype="PCM_16")
    loop = ambient_station()
    write_ogg(AUDIO / "ambient" / "ambient_station.ogg", loop)
    mixed = preview(sounds, loop)
    print(f"preview peak before limiting: {20 * np.log10(np.abs(mixed).max()):.1f} dB")
    sf.write(AUDIO / "source" / "preview_mix.wav", np.clip(mixed, -1, 1), SR, subtype="PCM_16")


if __name__ == "__main__":
    main()
