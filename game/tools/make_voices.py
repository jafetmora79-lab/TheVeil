#!/usr/bin/env python3
"""THE VEIL - the voices of the people: a language that is none, spoken by a speech model (Kokoro 82M, Apache-2.0: its voices may be used freely), so it breathes and rises and falls like a person.
  pip install kokoro-onnx soundfile ; kokoro-v1.0.onnx + voices-v1.0.bin: github.com/thewh1teagle/kokoro-onnx, release model-files-v1.0
  python3 game/tools/make_voices.py <folder with the two model files> [voice ...]   -> game/audio/voices/<voice>.ogg (one sheet) + voices.json (where each clause is, how many syllables, . ? or !)
Played by game/audio/npc_voices.gd."""
import json, os, random, sys, zlib
import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro
from scipy.signal import butter, sosfilt

SR = 24000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "voices")
#          speaker(s) of the model and how much of each, speed, tape speed (under 1: lower and heavier; over 1: smaller, younger), breath under the voice
VOICES = {
    "eddie":   ({"am_puck": .7, "am_echo": .3}, 1.56, .96, .0),
    "marcus":  ({"am_onyx": .6, "am_fenrir": .4}, 1.90, .90, .0),
    "ruth":    ({"bf_emma": .6, "bf_isabella": .4}, 1.95, .90, .10),
    "sarah":   ({"af_bella": .5, "af_kore": .5}, 1.56, .94, .0),
    "noah":    ({"am_puck": .5, "af_sky": .5}, 1.36, 1.24, .0),
    "david":   ({"bm_lewis": .6, "am_adam": .4}, 1.72, .95, .14),
    "officer": ({"am_michael": .6, "am_onyx": .4}, 1.90, .94, .0),
    "woman":   ({"af_nova": .6, "af_sarah": .4}, 1.85, .97, .0),
    "man":     ({"am_liam": .6, "am_eric": .4}, 1.95, .95, .0),
    "clerk":   ({"af_river": .6, "am_adam": .4}, 1.88, .97, .0),
    "radio":   ({"bm_george": 1.0}, 1.85, .92, .0),
    "far":     ({"af_nicole": 1.0}, 1.75, .84, .3),
}
MAIN = ["eddie", "marcus", "ruth", "sarah", "noah"]
ON = ["m", "n", "b", "d", "ɡ", "v", "z", "ʒ", "ʃ", "s", "h", "l", "ɹ", "w", "j", "k", "t", "ð", "θ", "bɹ", "dɹ", "ʃl", "zl", "vɹ", "kw", ""]
VO = ["ɑ", "ʌ", "ɛ", "ɪ", "i", "u", "ʊ", "ɔ", "æ", "O", "A", "I", "W"]
CO = ["", "", "", "", "n", "m", "ʃ", "k", "l", "z", "v", "ɹ", "ŋ", "s"]
LITTLE = ["nə", "zə", "ʌ", "vɛ", "dʊ", "mə", "ʃi", "jɑ", "lə", "ən"]


def clause(n, end, r):
    """n syllables of words that do not exist, with the little words between them that every language has."""
    out = []; left = n
    while left > 0:
        if left > 1 and out and r.random() < .34: out.append(r.choice(LITTLE)); left -= 1; continue
        k = min(left, r.choice([1, 2, 2, 3])); st = r.randrange(k); w = ""
        for i in range(k): w += r.choice(ON) + ("ˈ" if i == st else "") + (r.choice(VO) if i == st else r.choice(["ə", "ə", "ɪ", r.choice(VO)])) + (r.choice(CO) if i == k - 1 else "")
        out.append(w); left -= k
    return " ".join(out) + end


def filt(x, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=SR, output="sos"), x)


def trim(x):
    h = 120; e = np.sqrt((x[:len(x) // h * h].reshape(-1, h) ** 2).mean(1)); on = np.where(e > e.max() * .035)[0]
    a = max(0, on[0] * h - 240); x = x[a:min(len(x), on[-1] * h + 720)].copy(); x[:120] *= np.linspace(0, 1, 120); x[-480:] *= np.linspace(1, 0, 480); return x


def shape(x, name, tape, breath, R):
    x = np.interp(np.arange(int(len(x) / tape)) * tape, np.arange(len(x)), x)
    if breath:                                                                  # air that follows the voice
        e = filt(np.abs(x), "low", 25); x = x + filt(R.standard_normal(len(x)), "band", [900, 5200], 1) * np.clip(e, 0, None) * breath * 4
    x = filt(x, "high", 85)
    if name == "radio":
        x = np.tanh(filt(x / np.abs(x).max(), "band", [380, 2900], 2) * 4) + R.standard_normal(len(x)) * .012; x = filt(x, "band", [340, 3300])
    else:
        x = filt(x, "low", 6200, 1)
    d = int(.021 * SR); low = np.interp(np.arange(len(x)) * .84, np.arange(len(x)), x)             # somebody else, much further down, says something like it: hardly there
    y = x.copy(); y[d:] += filt(low, "low", 900)[:-d] * .10
    e = np.sqrt(filt(y ** 2, "low", 6).clip(1e-9)); y = y / (e + .25 * e.max())                       # every word equally near
    y = np.tanh(y / np.sqrt((y ** 2).mean()) * .13 * 1.3) / 1.3
    y[:60] *= np.linspace(0, 1, 60); y[-480:] *= np.linspace(1, 0, 480)
    return y


def main():
    folder = sys.argv[1]; want = sys.argv[2:] or list(VOICES); k = Kokoro(os.path.join(folder, "kokoro-v1.0.onnx"), os.path.join(folder, "voices-v1.0.bin"))
    J = os.path.join(OUT, "voices.json"); book = json.load(open(J)) if len(sys.argv) > 2 and os.path.exists(J) else {}; os.makedirs(OUT, exist_ok=True)
    for name in want:
        mix, speed, tape, breath = VOICES[name]; r = random.Random(zlib.crc32(name.encode())); R = np.random.default_rng(zlib.crc32(name.encode()))
        style = sum(k.get_voice_style(v) * w for v, w in mix.items()); m = 1 if name in MAIN else 0
        jobs = [(n, ".") for n in (1, 2, 3, 4, 5, 6, 8, 10) for _ in range(3 + 2 * m)] + [(n, "?") for n in (2, 4, 6, 9) for _ in range(2 + m)] + [(n, "!") for n in (1, 2, 4, 6) for _ in range(2 + m)]
        sheet = [np.zeros(1200)]; at = 1200; rows = []; tot = 0; syl = 0
        for n, end in jobs:
            x, sr = k.create(clause(n, end, r), voice=style, speed=speed * (1.08 if end == "!" else 1.0), is_phonemes=True); assert sr == SR
            x = shape(trim(np.asarray(x, float).ravel()), name, tape, breath, R); rows.append([round(at / SR, 4), round(len(x) / SR, 3), n, end]); sheet += [x, np.zeros(1920)]; at += len(x) + 1920; tot += len(x) / SR; syl += n
        sf.write(os.path.join(OUT, name + ".ogg"), np.clip(np.concatenate(sheet), -1, 1), SR, format="OGG", subtype="VORBIS"); book[name] = rows
        print("%-8s %d clauses %.0f s, %.1f syllables a second" % (name, len(rows), tot, syl / tot), flush=True)
    json.dump(book, open(J, "w"), ensure_ascii=False)


if __name__ == "__main__":
    main()
