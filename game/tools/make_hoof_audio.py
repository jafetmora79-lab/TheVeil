"""THE VEIL - the deer's hooves (the owner, 2026-12-26: no high little clops).   python3 game/tools/make_hoof_audio.py
Out of the game's recorded footsteps: single steps, slowed to a bit over half (heavier, duller), all the bright part taken off, a short soft push of air under them. deer_hoof_01..06.wav in game/audio/library."""
import os, wave
import numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio"))
rng = np.random.default_rng(7)


def low(x, hz, r, n=2):
    f = np.fft.rfftfreq(len(x), 1 / r)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (f / hz) ** (2 * n)), len(x))


w = wave.open(os.path.join(R, "the_veil_run_footsteps.wav")); r = w.getframerate()
a = np.frombuffer(w.readframes(-1), np.int16).reshape(-1, w.getnchannels()).mean(1) / 32768
for k, at in enumerate((0.48, 1.22, 2.28, 3.36, 4.44, 5.52)):
    s = a[int((at - .05) * r):int((at + .19) * r)]
    p = .56 + .03 * (k % 3)
    x = np.interp(np.arange(0, len(s) - 1, p), np.arange(len(s)), s)
    x = low(np.pad(x, (0, 2000)), 620, r)
    x /= np.abs(x).max()
    t = np.arange(len(x)) / r; hit = np.argmax(np.abs(x)) / r
    env = np.where(t < hit, np.exp((t - hit) * 160), np.exp(-(t - hit) * 26))
    x = x * .8 + low(rng.standard_normal(len(x)), 95, r, 3) * 3.2 * env * .5
    x *= np.minimum(1, t / .012) * np.minimum(1, (t[-1] - t) / .06)
    x *= .62 / np.abs(x).max()
    f = np.fft.rfftfreq(len(x), 1 / r); m = np.abs(np.fft.rfft(x)) ** 2
    o = wave.open(os.path.join(R, "library", "deer_hoof_%02d.wav" % (k + 1)), "w"); o.setnchannels(1); o.setsampwidth(2); o.setframerate(r); o.writeframes((x * 32767).astype("<i2").tobytes()); o.close()
    print("deer_hoof_%02d  %.2f s  centre %.0f Hz  above 1 kHz %.2f%%" % (k + 1, len(x) / r, (f * m).sum() / m.sum(), 100 * m[f > 1000].sum() / m.sum()))
