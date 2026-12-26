#!/usr/bin/env python3
"""THE VEIL - doors, boxes, wood, metal, glass, feet: everything the player does by hand, out of RECORDINGS (game/tools/monster_sources, CC0; the game's own footsteps).
   python3 game/tools/make_work_audio.py [name ...]     (then --import)
The owner's rule (2026-12-26): nothing high-pitched, ever. Every sound here is slowed, darkened (`top`: nothing over it) and measured at the end: `!!` = too bright, do not ship it.
They are played by the names in Sfx.ID_BANK / VeilCarSounds; a take more or less only needs the number in SET and game/data/audio_banks.json (written here too)."""
import json, os, sys
import numpy as np
from scipy.io import wavfile
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); sys.dont_write_bytecode = True
import make_monster_audio as M
from make_monster_audio import SR, N, g, tex, low, high, put, room, thud, lvl, raw
OUT = os.path.join(HERE, "..", "audio", "library"); BANKS = os.path.join(HERE, "..", "data", "audio_banks.json")
R = np.random.default_rng(3)
PLANE = [("4-251645-A", .55, .95), ("4-251645-A", 1.05, 1.45), ("4-251645-A", 2.35, 2.75), ("4-251645-B", 1.1, 1.6), ("4-251645-B", 3.8, 4.3)]
CRACK = [("3-103401-A", .2, .75), ("3-103401-A", 1.45, 2.2), ("3-103401-A", 3.2, 4.1), ("3-103401-B", .5, 1.4), ("3-103401-D", 0, .9), ("3-103401-C", 1.0, 1.9)]
WOOD = [("1-223162-A", 0, .3), ("4-198962-B", .05, .4), ("4-198962-B", 1.2, 1.55), ("4-198962-B", 2.44, 2.8), ("4-198962-A", .92, 1.25)]
DOOR = [("2-118624-A", .07, .28), ("2-118624-A", .27, .49), ("2-118624-A", .48, .85), ("2-118625-A", .06, .27), ("2-118625-A", .47, .85)]
KNOCK = [("2-133889-A", .2, .7), ("2-133889-A", .78, 1.05), ("2-133889-A", 1.03, 1.33), ("4-261068-A", .82, 1.07), ("4-261068-A", 1.33, 1.6)]
CLICK = [("2-119139-A", .28, .4), ("2-119139-A", .39, .56), ("2-119139-A", .55, .75)]
CAN = [("5-252248-A", .06, .26), ("5-252248-A", .48, .6), ("5-252248-A", .59, .9), ("1-69165-A", .77, .9), ("1-69165-A", .88, 1.3)]
CARPET = [("5-234855-A", 2.4, 2.75), ("5-234855-A", 3.1, 3.42), ("5-234855-A", 3.8, 4.15)]
GLASS = [("2-112213-A", .68, 1.4), ("2-112213-B", .96, 1.9), ("2-112213-A", 3.5, 4.3)]
POUR = [("4-182839-A", .9, 2.6), ("4-182839-A", 2.6, 4.4), ("5-207781-A", .3, 1.6)]
of = lambda L, i: L[i % len(L)]
def Z(s): return np.zeros(N(s))
def hump(s, a=.2, b=.35): t = np.arange(N(s)) / SR; return np.minimum(1, t / a) ** 1.2 * np.minimum(1, (s - t) / b)


def rub(s, i):
    """something heavy dragged over a hard floor: wood on grit, far down, that catches and gives, and the floor under it"""
    x = low(tex([of(PLANE, i), of(PLANE, i + 2)], s, .42, .5), 520) + .5 * low(tex([of(CRACK, i)], s, .5, .4), 420) + .8 * low(M.noise(N(s)), 110, 3) * 2.2
    j = low(M.noise(N(s) + 9000), 5)[9000:]; return x * (.72 + .28 * np.clip(j / (np.abs(j).max() + 1e-9) * 1.6, -1, 1))


def make(n, i):
    if n == "step":                                             # the same shoes one hears all the time, one step of them
        import wave
        w = wave.open(os.path.join(HERE, "..", "audio", "the_veil_walk_footsteps.wav")); r = w.getframerate(); a = np.frombuffer(w.readframes(-1), np.int16).reshape(-1, w.getnchannels()).mean(1) / 32768.
        e = np.convolve(np.abs(a), np.ones(r // 60) / (r // 60), "same"); on = []
        for k in range(r // 2, len(a) - r // 2, r // 4):                                        # the loudest moment of every quarter of a second, where it is a step
            q = k + int(np.argmax(e[k:k + r // 4]))
            if e[q] > .45 * e.max() and (not on or q - on[-1] > r // 4): on.append(q)
        k = on[(i * 2 + 1) % len(on)]; s = a[k - int(.06 * r):k + int(.2 * r)]; s = np.interp(np.arange(0, len(s) - 1, r / SR * .92), np.arange(len(s)), s); return s * hump(len(s) / SR, .012, .1)[:len(s)]
    if n == "drag": b = rub(.8, i) * hump(.8, .1, .3); put(b, g(*of(WOOD, i), .6), .06, .5); return b
    if n == "scrape": b = rub(2.6, i) * hump(2.6, .25, .6); put(b, g(*of(WOOD, i + 1), .55), .5, .7); put(b, g(*of(WOOD, i + 2), .55), 1.6, .6); return b
    if n == "thud": b = Z(.6); put(b, g(*of(WOOD, i), .55), 0, 1.0); put(b, thud(.3, 52, 420), 0, .9); return b
    if n == "heave": b = Z(.75); put(b, g(*of(CRACK, i), .55), 0, .7); put(b, g(*of(WOOD, i), .5), .12, .8); return b * hump(.75, .01, .2)
    if n == "creak": b = Z(1.5); put(b, g(*of(CRACK, i), .5), 0, .9); put(b, g(*of(CRACK, i + 3), .45), .55, .6); return b * hump(1.5, .1, .5)
    if n == "door_open": b = Z(.95); put(b, g(*of(DOOR, i), .8), 0, .8); put(b, g(*of(CRACK, i + 1), .48), .14, .35); put(b, low(tex([of(PLANE, i)], .7, .4), 300) * hump(.7), .15, .25); return b
    if n == "door_close": b = Z(.6); put(b, g(*of(DOOR, i + 2), .68), 0, 1.0); put(b, thud(.25, 58, 500), 0, .5); put(b, g(*of(DOOR, i), .9), .13, .3); return b
    if n == "knock": return g(*of(KNOCK, i), .85)
    if n == "rattle":                                           # a shut door shaken in its frame
        b = Z(1.4); t = 0.0
        while t < 1.15: put(b, g(*of(DOOR, R.integers(5)), R.uniform(.7, .9)), t, R.uniform(.4, 1) * (1 - t / 1.8)); t += R.uniform(.1, .21)
        return b
    if n == "pickup": b = Z(.42); put(b, g(*of(CARPET, i), .85), 0, .8); put(b, g(*of(WOOD, i), .9), .1, .25); return b * hump(.42, .02, .15)
    if n == "click": b = Z(.3); put(b, g(*of(CLICK, i), .42), 0, 1.0); put(b, thud(.12, 90, 500), .004, .35); return b
    if n == "tick": b = Z(.22); put(b, g(*of(CLICK, i + 1), .4), 0, 1.0); return b
    if n == "ratchet": b = Z(.3); put(b, g(*of(CLICK, i), .36), 0, .8); put(b, g(*of(WOOD, i), .8), .09, .5); return b
    if n == "metal": b = Z(.6); put(b, g(*of(CAN, i), .34), 0, .8); put(b, g(*of(WOOD, i), .6), .01, .6); return b
    if n == "clank": b = Z(1.2); put(b, g(*of(CAN, i), .24), 0, .7); put(b, thud(.35, 55, 420), 0, 1.0); put(b, g(*of(DOOR, i), .45), .05, .9); return room(b, .9, .4, 700)
    if n == "glass": b = Z(1.1); put(b, g(*of(GLASS, i), .62), 0, 1.0); put(b, thud(.2, 80, 700), 0, .5); return b * hump(1.1, .002, .5)
    if n == "slam": b = Z(.9); put(b, thud(.45, 48, 400), 0, 1.1); put(b, g(*of(DOOR, i + 2), .42), 0, 1.0); put(b, g(*of(CAN, i), .25), .03, .35); return b
    if n == "skid": return low(tex(PLANE, 1.2, .75, .3), 900) * hump(1.2, .03, .8)
    if n == "hiss": return low(tex(M.BREATH, 1.6, .7, .6), 1300) * hump(1.6, .1, 1.2)
    if n == "battery": b = Z(1.7); put(b, g(*CAN[2], .34), 0, .5); put(b, g(*CAN[1], .34), .16, .5); put(b, rub(.9, i) * hump(.9), .3, .5); put(b, g(*WOOD[0], .5), 1.12, 1.0); put(b, thud(.3, 50, 400), 1.12, .8); return b
    if n == "water": return low(tex(POUR, 2.2, .75, .6), 1500) * hump(2.2, .12, .3)
    if n == "splash": b = Z(.7); put(b, low(tex(POUR, .7, .6, .3), 1100) * hump(.7, .02, .6), 0, 1.0); put(b, thud(.2, 70, 500), 0, .5); return b
    if n == "liquid": x = low(tex(POUR, 2.4, .7, .6), 1200); return seam(x, .4)
    if n == "horn": return seam(low(raw("2-125520-A")[N(.75):N(1.75)], 1200), .12)
    if n == "alarm": h = np.resize(make("horn", 0), N(1.1)); t = np.arange(N(1.1)) / SR; return h * np.clip(np.minimum(t / .02, (.55 - t) / .04), 0, 1)


def seam(x, s):
    k = N(s); w = np.linspace(0, 1, k); y = x[:-k].copy(); y[:k] = y[:k] * np.sqrt(w) + x[-k:] * np.sqrt(1 - w); return y


# name: takes, loudest point, nothing over (Hz)
SET = {"step": (6, .16, 850), "drag": (5, .42, 600), "scrape": (3, .5, 600), "thud": (4, .62, 700), "heave": (4, .4, 700), "creak": (4, .3, 650), "door_open": (4, .38, 900), "door_close": (5, .48, 850), "knock": (4, .6, 700),
       "rattle": (3, .42, 750), "pickup": (4, .26, 900), "click": (3, .3, 850), "tick": (3, .16, 750), "ratchet": (4, .24, 800), "metal": (4, .3, 800), "clank": (4, .5, 650), "glass": (3, .42, 850), "slam": (3, .7, 700),
       "skid": (2, .4, 800), "hiss": (2, .2, 1100), "battery": (1, .5, 700), "water": (1, .25, 1300), "splash": (3, .35, 1000), "liquid": (1, .25, 1000), "horn": (1, .3, 700), "alarm": (1, .28, 700)}
HIGH = {"click": 220, "tick": 220, "ratchet": 200, "metal": 130, "step": 60}                    # (small things have no belly)
LOOPS = ("liquid", "horn", "alarm")

if __name__ == "__main__":
    want = sys.argv[1:]; d = json.load(open(BANKS)); bad = 0
    for n, (k, peak, top) in SET.items():
        d["wk_" + n] = ["res://game/audio/library/wk_%s_%02d%s.wav" % (n, i + 1, "_LOOP" if n in LOOPS else "") for i in range(k)]
        if want and n not in want: continue
        for i in range(k):
            M.R = np.random.default_rng([i, len(n), ord(n[0])]); x = make(n, i); x = low(high(x, HIGH.get(n, 40)), top, 3)
            if n not in LOOPS: f = N(.03); x[-f:] *= np.linspace(1, 0, f)
            x = x / np.abs(x).max() * peak; y = x[::2]
            wavfile.write(os.path.join(OUT, os.path.basename(d["wk_" + n][i])), SR // 2, (y * 32767).astype(np.int16))
            S = np.abs(np.fft.rfft(y)) ** 2; f = np.fft.rfftfreq(len(y), 2 / SR); c = (S * f).sum() / S.sum(); hi = 100 * S[f > 1000].sum() / S.sum(); vh = 100 * S[f > 2500].sum() / S.sum(); b = c > 750 or vh > 2; bad += b
            print("%-14s %.2f s  centre %4d Hz  over 1k %4.1f%%  over 2.5k %4.1f%%  rms %4.0f dB %s" % ("%s_%02d" % (n, i + 1), len(y) / SR * 2, c, hi, vh, 20 * np.log10(np.sqrt((y ** 2).mean())), "!!" if b else ""))
    json.dump(d, open(BANKS, "w"), indent=1, ensure_ascii=False); print("too bright:", bad)
