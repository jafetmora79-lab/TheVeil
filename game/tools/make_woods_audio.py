#!/usr/bin/env python3
"""game/audio/woods_LOOP.wav: the woods as long as nothing is wrong in them: wind in the leaves and small birds with a crow far off (recording 3-117293-A, CC0: game/tools/monster_sources/SOURCES.txt).
When it stops, the player has to stand still (game/world/forest_trail.gd). python3 game/tools/make_woods_audio.py > --import"""
import os
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__))
SR, L = 22050, 20.0


def rec(name):
    raw = subprocess.run(["ffmpeg", "-v", "quiet", "-i", os.path.join(HERE, "monster_sources", name + ".ogg"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout
    return np.frombuffer(raw, np.float32)


def band(x, a, b):
    return sosfilt(butter(2, [a, b], "bandpass", fs=SR, output="sos"), x)


def loop(x, n, fade):
    y = x[:n].copy()
    k = np.linspace(0, 1, fade)
    y[:fade] = y[:fade] * np.sqrt(k) + x[n:n + fade] * np.sqrt(1 - k)
    return y


rng = np.random.default_rng(44)
n = int(SR * L)
f = SR * 2
t = np.arange(n + f) / SR
gust = lambda p: 0.55 + 0.45 * np.interp(t, np.arange(0, L + 4, 1.7), p.random(len(np.arange(0, L + 4, 1.7))))
wind = loop(band(rng.standard_normal(n + f), 160, 620) * gust(rng) ** 2 * 0.5 + band(rng.standard_normal(n + f), 1800, 5200) * gust(rng) ** 3 * 0.11, n, f)
b = band(rec("3-117293-A"), 700, 8000)
b /= np.abs(b).max()
k = SR // 5
b[:k] *= np.linspace(0, 1, k)
b[-k:] *= np.linspace(1, 0, k)
birds = np.zeros(n)
for at, g in ((0.6, 0.5), (7.3, 0.32), (13.6, 0.44)):              # farther and nearer, never a row of the same
    i = int(at * SR)
    m = min(len(b), n - i)
    birds[i:i + m] += b[:m] * g
y = wind + birds
y = y / np.abs(y).max() * 0.7
import wave
with wave.open(os.path.join(HERE, "..", "audio", "woods_LOOP.wav"), "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((y * 32767).astype("<i2").tobytes())
rms = lambda v: 20 * np.log10(np.sqrt(np.mean(v ** 2)) + 1e-9)
print("%.1f s, wind %.1f dB, birds %.1f dB, source %.1f s" % (n / SR, rms(wind), rms(birds), len(b) / SR))
