#!/usr/bin/env python3
"""THE VEIL - the Grimtalons' own screech (4 takes) and two frantic chase loops (the run home with Noah, the spiders in the tunnels). Synthesised, original.
  python3 game/tools/make_run_audio.py      -> game/audio/library/grimtalon_screech_0N.wav, music_run_home_LOOP.wav, music_spider_run_LOOP.wav"""
import os
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "library")


def band(x, lo, hi, n=2):
    return sosfilt(butter(n, [lo, hi], "band", fs=SR, output="sos"), x)


def low(x, f, n=2):
    return sosfilt(butter(n, f, "low", fs=SR, output="sos"), x)


def save(name, x, peak):
    x = np.tanh(x / np.abs(x).max() * 1.4)
    x = x / np.abs(x).max() * peak
    wavfile.write(os.path.join(OUT, name), SR, (x * 32767).astype(np.int16))
    print(name, "%.1f s" % (len(x) / SR), "rms %.3f" % np.sqrt((x ** 2).mean()))


def screech(seed, secs, f0, f1, rasp):
    """a raptor's cry torn by something bigger underneath: a bent, rasping harmonic stack, breath noise, a low throat."""
    r = np.random.default_rng(seed)
    n = int(secs * SR); t = np.arange(n) / SR; k = t / secs
    f = f0 + (f1 - f0) * k ** 0.7 + 380 * np.exp(-((k - .12) / .07) ** 2)
    f = f * (1 + .035 * np.sin(2 * np.pi * 31 * t) + .02 * low(r.standard_normal(n), 60) * 12)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(a * np.sin(ph * h) for h, a in ((1, 1.0), (1.5, .35), (2, .6), (3, .42), (4, .2)))
    x = np.tanh(x * 1.6) * (1 - rasp + rasp * np.abs(np.sin(2 * np.pi * (74 + 40 * k) * t)) ** .6)
    x += band(r.standard_normal(n), 1800, 7000) * (.9 + .9 * k)
    th = 2 * np.pi * np.cumsum(f * .125) / SR
    x += .55 * np.tanh(3 * np.sin(th)) * np.exp(-((k - .35) / .3) ** 2)
    env = np.minimum(t / .018, 1) * np.where(k < .55, 1, np.exp(-(k - .55) * 7)) * np.minimum((secs - t) / .03, 1)
    x *= env
    tail = np.concatenate([x, np.zeros(int(.7 * SR))])
    ir = r.standard_normal(int(.7 * SR)) * np.exp(-np.arange(int(.7 * SR)) / SR * 6); ir = low(ir, 4200)
    wet = fftconvolve(tail, ir)[:len(tail)]
    return tail + wet / np.abs(wet).max() * .28


def chase(name, bpm, root, bars, seed, spider):
    r = np.random.default_rng(seed)
    beat = 60 / bpm; n = int(round(bars * 4 * beat * SR)); out = np.zeros((n, 2))
    six = beat / 4

    def put(at, s, g, pan=0.0):
        i = int(at * SR)
        ix = (i + np.arange(len(s))) % n                       # wraps round: the loop has no seam
        np.add.at(out[:, 0], ix, s * g * np.sqrt((1 - pan) / 2)); np.add.at(out[:, 1], ix, s * g * np.sqrt((1 + pan) / 2))

    def drum(f, d, noise):
        t = np.arange(int(d * 5 * SR)) / SR
        x = np.sin(2 * np.pi * (f * t + f * .09 * (1 - np.exp(-t * 28)))) * np.exp(-t / d)
        return np.tanh(2 * x) + noise * band(r.standard_normal(len(t)), 700, 5000) * np.exp(-t * 60)

    def bow(f, d, cut, det=.006):
        t = np.arange(int(d * SR)) / SR
        x = sum(((t * f * (1 + det * q) + r.random()) % 1) * 2 - 1 for q in (-1, 0, 1))
        return low(x, cut) * np.minimum(t / .006, 1) * np.exp(-t / d * 2.6) * np.minimum((d - t) / .008, 1)

    hz = lambda s: root * 2 ** (s / 12)
    riff = [0, 0, 1, 0, 0, 6, 0, 1, 0, 0, 1, 0, 7, 6, 3, 1] if not spider else [0, 1, 0, 6, 0, 1, 0, 7, 0, 1, 0, 6, 8, 7, 6, 1]
    steps = [0, 0, 1, 1, 0, 0, 3, 6] if not spider else [0, 1, 0, 1, 3, 4, 6, 7]
    tick = lambda: band(r.standard_normal(int(.045 * SR)), 3500, 11000) * np.exp(-np.arange(int(.045 * SR)) / SR * 110)
    for b in range(bars):
        up = steps[b * len(steps) // bars]; heat = .7 + .3 * b / bars
        for s in range(16):
            at = (b * 4 + s / 4) * beat; acc = 1.0 if s % 4 == 0 else .72
            put(at, bow(hz(riff[s] + up), six * 1.15, 900 + 1500 * heat), .34 * acc, -.15)       # the low strings never let go
            if b % 4 >= 1:
                put(at, bow(hz(riff[(s * 3) % 16] + up + 24), six * .9, 5200), .10 * acc * heat, .45 if s % 2 else -.45)
            if spider or s % 2 == 0:
                put(at + r.uniform(0, .004), tick(), (.2 if s % 4 else .34) * (1.4 if spider else 1), r.uniform(-.8, .8))   # legs, claws
        for s in ((0, 3, 6, 8, 11, 14) if not spider else (0, 2, 4, 6, 8, 10, 12, 14)):
            put((b * 4 + s / 4) * beat, drum(52 if s % 8 == 0 else 74, .15, .5), .95 if s % 8 == 0 else .55, 0)
        put((b * 4 + 1) * beat, drum(150, .07, 1.6), .5, .2); put((b * 4 + 3) * beat, drum(150, .07, 1.6), .62, -.2)
        if b % 4 == 3:
            for s in range(8):
                put((b * 4 + 3 + s / 8) * beat, drum(95 + 9 * s, .07, .9), .3 + .06 * s, (-1) ** s * .5)       # the fill
        if b % 4 == 0:                                                       # a cluster screams in, and slides up over the four bars
            d = 4 * 4 * beat; t = np.arange(int(d * SR)) / SR
            for q, p in ((24, -.7), (25, 0.), (30, .7), (31, .3)):
                f = hz(q + up) * 2 ** (t / d * (2 if spider else 3) / 12)
                x = ((np.cumsum(f) / SR + r.random()) % 1) * 2 - 1
                trem = .55 + .45 * np.abs(np.sin(np.pi * t / six))
                put(b * 4 * beat, low(x, 3800) * trem * (t / d) ** 1.4 * np.minimum((d - t) / .05, 1), .11, p)
            m = np.arange(int(1.6 * SR)) / SR                                # struck iron
            put(b * 4 * beat, sum(np.sin(2 * np.pi * f * m) for f in (311, 517, 833, 1391)) * np.exp(-m * 3.2), .13, .3)
    save(name, out, .82)


for i, a in enumerate([(3, 1.05, 2350, 1500, .75), (8, .8, 2700, 1900, .6), (14, 1.35, 2100, 1150, .85), (21, .62, 2900, 2200, .7)]):
    save("grimtalon_screech_%02d.wav" % (i + 1), screech(*a), .85)
chase("music_run_home_LOOP.wav", 172, 43.65, 16, 5, False)
chase("music_spider_run_LOOP.wav", 184, 49.0, 16, 9, True)
