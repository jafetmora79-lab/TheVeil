"""THE VEIL - people crying out, in their own voices.   python3 game/tools/make_yells.py [voice ...] [--judge <folder of the sherpa-onnx audio tagger>]
Made out of the syllables they talk with (game/audio/voices/<voice>_0..5.wav) with the WORLD vocoder (pip install pyworld): the vowel is held, the pitch driven up as a shout does, the throat pressed and rough.
Written: game/audio/yells/<voice>_fear_0..1.wav, <voice>_pain_0..1.wav (mono, 22050 Hz). --judge tries TAKES of each and keeps the two a recogniser hears most as yelling or screaming (kept in yells.json: without --judge those
are made again). Played by game/audio/yells.gd."""
import json, os, sys, zlib
import numpy as np, pyworld as pw, soundfile as sf
import scipy.ndimage as nd, scipy.signal as ss
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")); SRC = os.path.join(R, "game/audio/voices"); OUT = os.path.join(R, "game/audio/yells"); SR = 22050; FP = 3.0
VOICES = "youngman sheriff widow craftswoman kid hiker trapper mercer collector drifter decorator peddler".split(); KEEP = os.path.join(OUT, "yells.json"); TAKES = 48
GOOD = {"fear": {"Screaming": 1.0, "Yell": 1.0, "Shout": 1.0, "Children shouting": .8, "Wail, moan": .4, "Groan": .2}, "pain": {"Screaming": .8, "Yell": 1.0, "Shout": 1.0, "Grunt": .7, "Groan": .7, "Gasp": .3, "Children shouting": .8}}
BAD = "Music|Singing|Animal|Dog|Cat|Meow|Bark|Vehicle|Car|Synthesizer|Beep, bleep|Horn|Vehicle horn, car horn, honking|Burping, eructation|Fart|Boing|Whoop|Laughter|Cattle, bovinae|Moo|Goat|Sheep|Bleat|Speech synthesizer|Sine wave|Theremin|Crying, sobbing|Baby cry, infant cry|Duck|Quack|Honk|Goose|Bird|Crow|Caw|Oink|Pig".split("|")


def make(voice, kind, take):
    g = np.random.default_rng([zlib.crc32((voice + kind).encode()), take]); x, r = sf.read(os.path.join(SRC, "%s_%d.wav" % (voice, take % 6))); x = (x if x.ndim == 1 else x.mean(1)).astype(float)
    f0, t = pw.harvest(x, r, f0_floor=55, f0_ceil=600, frame_period=FP); sp = pw.cheaptrick(x, f0, t, r); ap = pw.d4c(x, f0, t, r); base = float(np.median(f0[f0 > 0])); fr = np.linspace(0, r / 2, sp.shape[1])
    n = int(g.uniform(.75, 1.15) * 1000 / FP) if kind == "fear" else int(g.uniform(.38, .6) * 1000 / FP); e = np.where(f0 > 0, sp[:, fr < 1500].sum(1), 0); m = int(np.argmax(e)); a = max(m - 6, 0); b = min(m + 7, len(f0)); on = min(m, 14)
    at = np.concatenate([np.linspace(m - on, m, on), m + (np.interp(np.arange(n - on), np.arange(0, n + 40, 24), g.uniform(a - m, b - 1 - m, len(np.arange(0, n + 40, 24)))) * np.linspace(0, 1, n - on) ** .5)]); at = np.clip(at, 0, len(f0) - 1)
    lo = np.log(sp + 1e-12); S = lo[np.round(at).astype(int)]; S = nd.gaussian_filter1d(S, 3, axis=0); u = np.linspace(0, 1, n)
    # the mouth wide open: everything a little higher, the first formant most of all; pressed: the upper half louder
    wide = g.uniform(1.04, 1.18); f1 = g.uniform(120, 330); opened = np.interp(u, [0, .18, .8, 1], [0, 1, .9, .3]); T = np.zeros_like(S); want = {"m": 820., "f": 950.}["m" if base < 150 else "f"]
    for i in range(n):
        w = 1 + (wide - 1) * opened[i]; src = fr / w - f1 * opened[i] * np.exp(-((fr - want) / 520) ** 2); T[i] = np.interp(np.clip(src, 60, r / 2), fr, S[i])
    tilt = g.uniform(5, 11) * np.clip(np.log2(np.maximum(fr, 50) / 500), -1, 2.2); tilt -= 9 * np.clip(np.log2(np.maximum(fr, 50) / 4200), 0, 2); form = 7 * np.exp(-((fr - want) / 260) ** 2) + 5 * np.exp(-((fr - want * 1.75) / 330) ** 2) + 4 * np.exp(-((fr - 2900) / 500) ** 2)
    T += (tilt + form) * opened[:, None] * np.log(10) / 10
    top = np.clip(base * (g.uniform(2.5, 3.6) if base < 150 else g.uniform(2.1, 2.8) if base < 235 else g.uniform(1.7, 2.1)), 0, 640)
    c = np.interp(u, [0, .12, .35, .7, 1], [.62, .93, 1, g.uniform(.86, .98), g.uniform(.5, .68)]) if kind == "fear" else np.interp(u, [0, .1, .3, 1], [.7, 1, .88, g.uniform(.4, .52)]) * g.uniform(.72, .9)
    F = top * c * np.exp(nd.gaussian_filter1d(g.normal(size=n), 6) * .05 + nd.gaussian_filter1d(g.normal(size=n), 1.2) * .022)
    A = nd.gaussian_filter1d(ap[np.round(at).astype(int)], 3, axis=0); A = np.clip(A + (np.interp(fr, [0, 1500, 4000, 11025], [.02, .10, .35, .6]) * g.uniform(.5, 1.2)), 0, 1); A[-int(n * .22):] = np.clip(A[-int(n * .22):] + np.linspace(0, .5, int(n * .22))[:, None], 0, 1)
    y = pw.synthesize(np.ascontiguousarray(F), np.ascontiguousarray(np.exp(T)), np.ascontiguousarray(A), r, FP); k = np.arange(len(y)) / len(y)
    ph = np.cumsum(np.interp(k, u, F)) / r; rough = g.uniform(.12, .4) * np.interp(k, [0, .15, .5, 1], [0, 1, .8, .4]); y *= 1 - rough * (.5 + .5 * np.cos(np.pi * ph * (1 + 0 * k)))             # every other beat of the cords weaker: hoarse
    env = np.interp(k, [0, .05, .3, .72, 1], [0, .85, 1, .8, 0]) if kind == "fear" else np.interp(k, [0, .04, .25, 1], [0, 1, .8, 0]); y /= np.abs(y).max() + 1e-9
    q = np.sqrt(nd.uniform_filter1d(y * y, 700)) + .05; y = y / q ** .6 * env; y = np.tanh(y / np.abs(y).max() * 2.0); y = ss.sosfilt(ss.butter(2, [140, 7000], "band", fs=r, output="sos"), y)
    d = np.zeros(int(.22 * r)); d[0] = 1; tail = g.normal(size=len(d)) * np.exp(-np.arange(len(d)) / (.045 * r)); d += tail * .02; y = np.convolve(np.concatenate([y, np.zeros(200)]), d); y[-400:] *= np.linspace(1, 0, 400)
    L = np.sqrt(np.mean(y[: int(len(env))] ** 2)); y *= .17 / L; return np.clip(y * min(1, .89 / np.abs(y).max()), -1, 1), r


def judge(tag, y, r, kind):
    x = ss.resample_poly(y, 320, 441).astype("float32"); x /= np.abs(x).max() / .7; x = np.concatenate([np.zeros(6000, "float32"), x, np.zeros(max(8000, 28000 - len(x)), "float32")]); s = tag.create_stream(); s.accept_waveform(16000, x); t = [(e.name, e.prob) for e in tag.compute(s)]
    return sum(GOOD[kind].get(a, 0) * p for a, p in t) - 1.3 * sum(p for a, p in t if a in BAD), ", ".join("%s %.2f" % q for q in t[:4])


if __name__ == "__main__":
    want = sys.argv[1:]; tag = None; os.makedirs(OUT, exist_ok=True)
    if "--judge" in want:
        i = want.index("--judge"); d = want[i + 1]; del want[i:i + 2]; import sherpa_onnx as so
        tag = so.AudioTagging(so.AudioTaggingConfig(model=so.AudioTaggingModelConfig(zipformer=so.OfflineZipformerAudioTaggingModelConfig(model=os.path.join(d, "model.int8.onnx")), num_threads=1), labels=os.path.join(d, "class_labels_indices.csv"), top_k=8))
    for v in want or VOICES:
        kept = json.load(open(KEEP)) if os.path.exists(KEEP) else {}
        for kind in ("fear", "pain"):
            if tag:
                got = sorted([(judge(tag, *make(v, kind, t), kind), t) for t in range(TAKES)], reverse=True); two = [got[0]] + [q for q in got[1:] if q[1] % 6 != got[0][1] % 6][:1]
                kept = json.load(open(KEEP)) if os.path.exists(KEEP) else {}; kept.setdefault(v, {})[kind] = [q[1] for q in two]; json.dump(kept, open(KEEP, "w"), indent=1, sort_keys=True); print(v, kind, ["%.2f (%s)" % q[0] for q in two], flush=True)
            for i, t in enumerate(kept[v][kind]): y, r = make(v, kind, t); sf.write(os.path.join(OUT, "%s_%s_%d.wav" % (v, kind, i)), y, r, subtype="PCM_16")
