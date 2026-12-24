#!/usr/bin/env python3
"""THE VEIL - the voices of the people: speech that is no language. Synthesised, original (a throat, a mouth, no recordings).
  python3 game/tools/make_voices.py [out.wav]   -> game/audio/voices/<voice>.wav (one sheet: SYL syllables, one every SLOT s) + voices.json (how long each one is)
Played by game/audio/npc_voices.gd. With a file name it also writes a sample of every voice to it (to listen to without the game).
What makes it wrong: a second, lower throat says the same a moment late, every eighth syllable is said backwards, and it is all heard through a worn tape."""
import json, os, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, resample_poly

SR = 22050
SLOT = .36
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "voices")
#          pitch Hz, size of the mouth (1 = a man), breath, creak, shake (Hz, depth), speed
VOICES = {
    "eddie":    (126, 1.00, .10, .10, (0, 0), 1.00),
    "marcus":   (84, .90, .10, .30, (0, 0), 1.16),
    "ruth":     (168, 1.12, .22, .34, (5.6, .035), 1.14),
    "sarah":    (186, 1.15, .13, .08, (0, 0), 1.00),
    "noah":     (246, 1.27, .16, .05, (0, 0), .94),
    "david":    (108, .97, .26, .16, (0, 0), 1.10),
    "officer":  (96, .94, .08, .20, (0, 0), 1.02),
    "woman":    (208, 1.18, .16, .08, (0, 0), .96),
    "man":      (118, 1.02, .14, .14, (0, 0), 1.04),
    "clerk":    (152, 1.07, .18, .10, (0, 0), 1.00),
    "radio":    (110, 1.00, .08, .12, (0, 0), 1.04),
    "far":      (132, 1.04, 1.0, .20, (3.1, .05), 1.34),
}
#            F1, F2, F3 of an adult man
VOWEL = {"a": (730, 1120, 2450), "e": (540, 1780, 2480), "i": (300, 2200, 2900), "o": (540, 860, 2420), "u": (320, 900, 2250), "@": (500, 1380, 2450), "A": (660, 1650, 2400)}
#            where F2 comes from, kind, burst / hiss band
CONS = {"b": (850, "stop", (300, 1100)), "d": (1750, "stop", (2300, 4300)), "g": (1500, "stop", (1200, 2300)), "k": (1500, "hard", (1300, 2600)), "t": (1750, "hard", (2800, 5600)),
        "m": (900, "nasal", None), "n": (1650, "nasal", None), "l": (1150, "glide", None), "w": (650, "glide", None), "r": (1050, "glide", None), "y": (2250, "glide", None),
        "s": (1700, "hiss", (3800, 8200)), "sh": (1850, "hiss", (1900, 4800)), "h": (0, "breath", None), "v": (900, "buzz", (900, 3800))}
WORDS = ["ba", "do", "gu", "ka", "ti", "ma", "ne", "lo", "wA", "re", "ya", "s@", "she", "ho", "va", "mu", "di", "no", "g@", "lA", "wo", "br@", "mi", "dA", "hu", "na", "ro", "ke", "vi", "shu", "@m", "on"]
SYL = len(WORDS)


def band(x, lo, hi, n=2): return sosfilt(butter(n, [lo, min(hi, SR * .48)], "band", fs=SR, output="sos"), x)
def low(x, f, n=2): return sosfilt(butter(n, f, "low", fs=SR, output="sos"), x)


def resonate(src, freq, bw):
    """a resonance whose pitch moves: one sample after the other."""
    r = np.exp(-np.pi * bw / SR); c1 = 2 * r * np.cos(2 * np.pi * freq / SR); g = (1 - r) * np.sqrt(1 - 2 * r * np.cos(4 * np.pi * freq / SR) + r * r)
    y = np.empty(len(src)); a = b = 0.0; r2 = r * r
    for i, (s, c, k) in enumerate(zip(src.tolist(), c1.tolist(), g.tolist())):
        v = k * s + c * a - r2 * b; y[i] = v; b = a; a = v
    return y


def throat(n, f0, R, creak, shake):
    """the vocal folds: a pulse that opens slowly and shuts hard, never twice the same."""
    t = np.arange(n) / SR
    wob = low(R.standard_normal(n + 400), 24)[400:]; wob = wob / (np.abs(wob).max() + 1e-9)
    f = f0 * (1 + .022 * wob + shake[1] * np.sin(2 * np.pi * shake[0] * t + R.random() * 6))
    f = f * (1 + .07 * np.exp(-((t - .05) / .05) ** 2) - .10 * t / (n / SR))                       # up on the stress, down after
    ph = np.cumsum(f) / SR; k = np.floor(ph).astype(int); p = ph - k
    amp = 1 + R.uniform(-1, 1, k[-1] + 2) * (.10 + creak * .5); amp[1::2] *= 1 - creak * .55       # creak: every second pulse is weak
    x = np.where(p < .62, .5 - .5 * np.cos(np.pi * p / .62), np.where(p < .74, np.cos(np.pi * .5 * (p - .62) / .12), 0)) * amp[k]
    return np.diff(x, prepend=x[0]) * 9, p


def syllable(word, voice, R, deep=1.0):
    f0, size, breath, creak, shake, speed = voice
    cons = [c for c in ("sh", "br") if word.startswith(c)] or ([word[0]] if word[0] in CONS else [])
    c = cons[0] if cons else ""; rest = word[len(c):]; tail = ""
    if len(rest) > 1: rest, tail = rest[0], rest[1]
    if c == "br": c, second = "b", "r"
    else: second = ""
    kind = CONS[c][1] if c else ""
    on = {"stop": .035, "hard": .05, "nasal": .065, "glide": .05, "hiss": .085, "breath": .055, "buzz": .06, "": 0}[kind] * speed
    body = R.uniform(.115, .165) * speed; end = (.075 if tail else 0) * speed
    n = int((on + body + end) * SR); t = np.arange(n) / SR
    F = [np.full(n, v * size) for v in VOWEL[rest]]
    glide = np.clip((t - on) / (.055 * speed), 0, 1); glide = glide * glide * (3 - 2 * glide)
    if c and CONS[c][0]:
        F[1] = CONS[c][0] * size * (1 - glide) + F[1] * glide
        F[0] = F[0] * (.45 + .55 * glide)
    if second or c == "r": F[2] = F[2] * (.66 + .34 * glide)
    # nobody holds a vowel still: it slides a little towards another one
    other = VOWEL["iu@"[R.integers(3)]]; late = np.clip((t - on - body * .45) / (body * .6), 0, 1) * .3
    for i in range(3): F[i] = F[i] * (1 - late) + other[i] * size * late
    if tail:
        to = np.clip((t - on - body) / .03, 0, 1); F[0] = F[0] * (1 - to) + 270 * size * to; F[1] = F[1] * (1 - to) + (900 if tail == "m" else 1600) * size * to
    src, p = throat(n, f0 * deep * R.uniform(.96, 1.05), R, creak, shake)
    air = R.standard_normal(n) * .5; air = np.diff(air, prepend=0)
    voiced = np.ones(n)
    if kind in ("hard", "hiss", "breath"): voiced = np.clip((t - on) / .018, 0, 1)
    if kind == "stop": voiced = .16 + .84 * np.clip((t - on) / .01, 0, 1)
    if kind == "nasal": voiced = .42 + .58 * np.clip((t - on) / .02, 0, 1)
    if kind in ("buzz", "glide"): voiced = .4 + .6 * np.clip(t / (on + .02), 0, 1)
    if tail: voiced = voiced * (1 - .5 * np.clip((t - on - body) / .03, 0, 1))
    whisper = breath >= 1
    puff = np.exp(-((t - on) / .03) ** 2) * (1 if kind in ("hard", "breath") else 0) * .8
    s = (src * voiced * (0 if whisper else 1) + air * ((1.1 if whisper else breath) * voiced * (.4 + .6 * (p < .7)) + puff) * .5)
    s = np.append(s[0], s[1:] - .86 * s[:-1])                              # the lips let the high part out: without it everybody talks into a pillow
    x = resonate(s, F[0], 80 * size) * 1.0 + resonate(s, F[1], 110 * size) * 1.0 - resonate(s, F[2], 170 * size) * .6 + resonate(s, np.full(n, 3500. * size), 260) * .3
    x = x / (np.abs(x).max() + 1e-9)
    if CONS.get(c, (0, 0, None))[2]:
        lo, hi = CONS[c][2]; h = band(R.standard_normal(n), lo, hi); h /= np.abs(h).max()
        if kind in ("stop", "hard"): x += h * np.where(t > on - .012, np.exp(-np.clip(t - on + .012, 0, 9) / (.007 if kind == "stop" else .016)), 0) * .45
        else: x += h * np.sin(np.pi * np.clip(t / (on * 1.25), 0, 1)) * (.36 if kind == "hiss" else .16)
    return x * np.minimum(t / .006, 1) * np.minimum((t[-1] - t) / (.045 * speed), 1)


def wrong(word, voice, R, i):
    """the syllable, and a lower throat that says it a moment later."""
    a = syllable(word, voice, R); b = syllable(word, (voice[0], voice[1] * .9, voice[2], .45, voice[4], voice[5] * 1.05), R, .62)
    d = int(.014 * SR); n = min(max(len(a), len(b) + d), int((SLOT - .05) * SR)); x = np.zeros(n)
    m = min(n, len(a)); x[:m] += a[:m]; m = min(n - d, len(b)); x[d:d + m] += b[:m] * .3
    if i % 8 == 5: x = x[::-1].copy()
    x *= np.minimum(np.arange(n) / 90, 1) * np.minimum(np.arange(n)[::-1] / 300, 1)
    return x


def tape(x, name, R):
    x = np.tanh(x / np.abs(x).max() * 2.0)
    if name == "radio":
        x = band(np.tanh(band(x, 420, 2600, 3) * 5), 380, 3000)
    elif name == "far":
        x = low(x, 2600)
    else:
        x = band(x, 90, 4600)
    x = np.repeat(resample_poly(x, 1, 2), 2)[:len(x)]                       # 11 kHz, stepped: the sound of a 1998 disc
    x = np.round(x / np.abs(x).max() * 90) / 90
    return band(x, 420, 3200, 3) if name == "radio" else low(x, 6200)


def main():
    os.makedirs(OUT, exist_ok=True); lens = {}; sheets = {}
    for vi, (name, v) in enumerate(VOICES.items()):
        R = np.random.default_rng(900 + vi); slot = int(SLOT * SR); sheet = np.zeros(slot * SYL); lens[name] = []
        for i, w in enumerate(WORDS):
            x = tape(wrong(w, v, R, i), name, R)
            rms = np.sqrt((x ** 2).mean()); x = np.tanh(x / rms * .17 * 1.15) / 1.15            # every syllable equally loud
            sheet[i * slot:i * slot + len(x)] = x[:slot]; lens[name].append(round(len(x) / SR, 3))
        sheets[name] = sheet
        wavfile.write(os.path.join(OUT, name + ".wav"), SR, (np.clip(sheet, -1, 1) * 32000).astype(np.int16))
        print("%-8s mean %.2f s  peak %.2f" % (name, np.mean(lens[name]), np.abs(sheet).max()))
    json.dump({"slot": SLOT, "length": lens}, open(os.path.join(OUT, "voices.json"), "w"))
    if len(sys.argv) > 1:
        sample(sheets, lens, sys.argv[1])


def crc(w):
    h = 5381
    for c in w: h = (h * 33 + ord(c)) & 0xffffffff
    return h


LINES = [("eddie", "Did you hear that? It came from the roof."), ("marcus", "Stay close to me, and don't make a sound."), ("ruth", "I have lived here all my life. This is not fog."), ("sarah", "Put the light down. Slowly."),
         ("noah", "Is my mom coming back?"), ("david", "Please... don't open the door."), ("officer", "Everybody get inside, now!"), ("woman", "They were right behind me!"), ("clerk", "That will be nine dollars."),
         ("radio", "Do not go outside. Do not answer them."), ("far", "Come outside.")]


def sample(sheets, lens, path):
    """the same way of speaking as npc_voices.gd"""
    R = np.random.default_rng(4); out = [np.zeros(SR // 3)]
    for name, text in LINES:
        L = np.zeros(SR * 9); at = 0.0; words = text.split(); speed = VOICES[name][5]
        for wi, w in enumerate(words):
            bare = "".join(c for c in w.lower() if c.isalpha()); h = crc(bare)
            for k in range(max(1, min(4, round(len(bare) / 3.2)))):
                s = (h >> (k * 5)) % SYL; pit = 1.07 - .15 * wi / max(1, len(words) - 1) + R.uniform(-.03, .03)
                if w[-1] == "?": pit *= 1.12
                if text[-1] == "!": pit *= 1.09
                a = int(s * SLOT * SR); x = sheets[name][a:a + int(lens[name][s] * SR)]; m = int(len(x) / pit); x = np.interp(np.arange(m) * pit, np.arange(len(x)), x)
                i = int(at * SR); L[i:i + m] += x; at += lens[name][s] / pit * .82
            at += .05 + (.24 if w[-1] in ",.?!" else 0)
        out.append(L[:int((at + .5) * SR)])
    x = np.concatenate(out); wavfile.write(path, SR, (np.clip(x * .8, -1, 1) * 32000).astype(np.int16)); print("sample %.1f s" % (len(x) / SR))


if __name__ == "__main__":
    main()
