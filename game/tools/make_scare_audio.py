#!/usr/bin/env python3
"""THE VEIL - the jumpscare shriek and the spider that gets on top of the player. Synthesised, original. No sliding low tones and no slow wobble: those read as a "boing", not as a fright.
  python3 game/tools/make_scare_audio.py   -> game/audio/library/scare_shriek.wav, spider_scare.wav, spider_near.wav, spider_on_you_LOOP.wav"""
import os
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "library")
R = np.random.default_rng(1131)


def band(x, lo, hi, n=2): return sosfilt(butter(n, [lo, hi], "band", fs=SR, output="sos"), x)
def low(x, f, n=2): return sosfilt(butter(n, f, "low", fs=SR, output="sos"), x)
def noise(n): return R.standard_normal(n)


def save(name, x, peak=.97, drive=1.6):
    x = np.tanh(x / np.abs(x).max() * drive); x = x / np.abs(x).max() * peak
    wavfile.write(os.path.join(OUT, name), SR, (x * 32767).astype(np.int16))
    print(name, "%.2f s rms %.3f" % (len(x) / SR, np.sqrt((x ** 2).mean())))


def jitter(n, hz, depth):
    j = low(noise(n), hz); return 1 + depth * j / np.abs(j).max()


def shriek(secs, bases, hold):
    """many high strings scraped at once, a semitone and less apart: they beat against each other; each unsteady on its own."""
    n = int(secs * SR); t = np.arange(n) / SR; x = np.zeros(n)
    for f in bases:
        for d in (1, 1.021, 1.062, .973):
            ph = np.cumsum(f * d * R.uniform(.995, 1.005) * jitter(n, 55, .03)) / SR + R.random()
            x += (2 * (ph % 1) - 1) * jitter(n, 25, .5)
    x = band(x, 900, 9500)
    return x / np.abs(x).max() * np.minimum(t / .002, 1) * np.where(t < hold, 1, np.exp(-(t - hold) * 5.5))


def throat(secs, hold):
    """an animal's scream torn to pieces: noise through a mouth, broken up by an irregular rasp."""
    n = int(secs * SR); t = np.arange(n) / SR
    ph = np.cumsum(88 * jitter(n, 30, .5)) / SR
    gate = (ph % 1 < .42).astype(float); gate = low(gate, 900)
    x = (band(noise(n), 1100, 1900) * 1.2 + band(noise(n), 2600, 3900) + band(noise(n), 5200, 9000) * .6) * (.12 + gate)
    return x / np.abs(x).max() * np.minimum(t / .004, 1) * np.where(t < hold, 1, np.exp(-(t - hold) * 5))


def slam(secs):
    """a body hits: dead and dry, one low note that does not move, gone in a quarter second."""
    n = int(secs * SR); t = np.arange(n) / SR
    return np.sin(2 * np.pi * 43 * t) * np.exp(-t * 9) + low(noise(n), 260) * 3.2 * np.exp(-t * 15) + band(noise(n), 900, 6000) * np.exp(-t * 70) * .9


def legs(n, per_s, wrap=False):
    """hard feet, never in time with each other."""
    x = np.zeros(n + SR)
    at = 0.0
    while at < n / SR:
        m = int(R.uniform(.006, .02) * SR); k = np.arange(m) / m
        f = R.uniform(1800, 5200); c = band(noise(m + 64), f, f * 1.9)[64:] * np.exp(-k * 5)
        i = int(at * SR); x[i:i + m] += c * R.uniform(.3, 1)
        at += R.exponential(1 / per_s)
    if wrap: x[:SR] += x[n:n + SR]
    return x[:n] / np.abs(x[:n]).max()


def room(x, secs=.6, g=.22):
    m = int(secs * SR); ir = low(noise(m) * np.exp(-np.arange(m) / SR * 8), 5200)
    w = fftconvolve(x, ir)[:len(x)]; return x + w / np.abs(w).max() * g


# any jumpscare: the strings alone
save("scare_shriek.wav", room(shriek(1.7, (1180, 1760, 2480), .45)))
# the spider in the face: the hit, the strings, its scream over them, its legs all over
n = int(2.6 * SR); x = slam(2.6) * 1.0 + shriek(2.6, (1240, 1870, 2630, 3310), .7) * .8 + throat(2.6, 1.0) * .95
l = legs(n, 55); t = np.arange(n) / SR
x += l * .5 * np.exp(-((t - .9) / .9) ** 2)
save("spider_scare.wav", room(x), drive=2.2)
# before it: something in the grass, very near: a few dry feet, then a wet breath in
n = int(1.7 * SR); t = np.arange(n) / SR
x = legs(n, 14) * np.where(t < .8, .8, .15) + band(noise(n), 500, 2600) * .22 * np.clip((t - .55) / .9, 0, 1) ** 2 * (t < 1.55) * jitter(n, 40, .7)
save("spider_near.wav", room(x), peak=.8, drive=1.1)
# on top of the player: feet scrabbling on a coat, and the throat right at the ear, in tearing bursts. No seam.
n = int(3.2 * SR); t = np.arange(n) / SR; N = 2 * n
th = throat(N / SR, 99)[SR // 4:]; fade = int(.15 * SR)
a = th[:n].copy(); a[:fade] = a[:fade] * np.linspace(0, 1, fade) + th[n:n + fade] * np.linspace(1, 0, fade)
e = np.zeros(n)
for c, w in ((.35, .26), (1.05, .2), (1.75, .33), (2.6, .28)): e += np.exp(-((t - c) / w) ** 2)
x = legs(n, 42, True) * .8 + a * (.18 + e * .8) + np.sin(2 * np.pi * 45 * t) * .25
save("spider_on_you_LOOP.wav", x, peak=.9)
