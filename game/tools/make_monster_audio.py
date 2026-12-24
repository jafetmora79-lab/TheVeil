#!/usr/bin/env python3
"""THE VEIL - the sounds of the monsters, their steps and the people's, made from RECORDINGS (public domain, monster_sources/SOURCES.txt): dogs, pigs, bulls, snoring, cracking wood, crows,
thunder, somebody eating. Slowed down, layered, roughened, put in a room.
  python3 game/tools/make_monster_audio.py [name ...]      (names: beginnings of file names; none = all)
Every sound keeps its file, its length and the moments its hits fall on (monster_sources/slots.json), so no scene and no code has to change. Two rules (the owner's): nothing shrill (`dark`: hardly
anything over 4 kHz), nothing louder than the rest (`LOUD`)."""
import json, os, re, subprocess, sys, zlib
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, "..", ".."); SRC = os.path.join(HERE, "monster_sources")
SR = 44100
SLOTS = json.load(open(os.path.join(SRC, "slots.json")))
R = np.random.default_rng(1)
_c = {}


# ------------------------------------------------------------------ tools
def filt(x, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=SR, output="sos"), x)
def low(x, f, n=2): return filt(x, "low", f, n)
def high(x, f, n=2): return filt(x, "high", f, n)
def band(x, a, b, n=2): return filt(x, "band", [a, b], n)
def N(s): return max(1, int(round(s * SR)))
def noise(n): return R.standard_normal(n)
def lvl(x, r=.1):
    h = 441; m = len(x) // h
    if m < 2: return x / (np.sqrt((x ** 2).mean()) + 1e-9) * r
    e = np.sqrt((x[:m * h].reshape(m, h) ** 2).mean(1)); a = e[e > e.max() * .15]
    return x / (np.sqrt((a ** 2).mean()) + 1e-9) * r


def raw(name):
    """a source, its hiss taken out (what is in its quietest moments is subtracted, frequency by frequency)."""
    if name not in _c:
        f = [p for p in os.listdir(SRC) if p.startswith(name)]
        assert f, name
        x = np.frombuffer(subprocess.run(["ffmpeg", "-loglevel", "error", "-i", os.path.join(SRC, f[0]), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
        x = high(x, 35); W = 1024; H = 256; w = np.hanning(W); pad = np.concatenate([np.zeros(W), x, np.zeros(W)])
        k = (len(pad) - W) // H; S = np.array([np.fft.rfft(pad[i * H:i * H + W] * w) for i in range(k)]); M = np.abs(S)
        busy = M.sum(1) > 1e-3
        fl = np.percentile(M[busy], 8, axis=0) * 1.6; G = np.clip(1 - fl / (M + 1e-9), .06, 1)
        y = np.zeros(len(pad)); 
        for i in range(k): y[i * H:i * H + W] += np.fft.irfft(S[i] * G[i]) * w
        _c[name] = y[W:-W] / 1.5
    return _c[name]


def g(name, a, b, rate=1.0, fade=.012):
    """a piece of a source from a to b (s), played at `rate` (.5 = an octave down and twice as long)."""
    x = raw(name)[N(a):N(b)]
    if rate < 1: x = low(x, SR * .45)
    y = np.interp(np.arange(int(len(x) / rate)) * rate, np.arange(len(x)), x); f = min(N(fade), len(y) // 3)
    y[:f] *= np.linspace(0, 1, f); y[-f:] *= np.linspace(1, 0, f)
    return lvl(y)


def tex(parts, secs, rate=1.0, grain=.45, spread=.05):
    """a bed as long as wanted out of pieces [(name, a, b), ...]: overlapping grains, never the same twice, no edges."""
    out = np.zeros(N(secs) + N(grain * 2)); t = -grain * .5
    pool = [g(*p, rate) for p in parts]
    while t < secs:
        x = pool[R.integers(len(pool))]; L = N(grain * R.uniform(.8, 1.25)); L = min(L, len(x)); s = R.integers(0, len(x) - L + 1)
        q = lvl(x[s:s + L].copy()) * np.sin(np.pi * np.arange(L) / L) ** .8; i = N(max(t, 0))
        if t < 0: q = q[int(-t * SR):]
        q = q[:len(out) - i]; out[i:i + len(q)] += q * R.uniform(.8, 1.1); t += L / SR * .5 * R.uniform(1 - spread, 1 + spread)
    return out[:N(secs)]


def put(buf, x, t, gain=1.0):
    i = N(t) if t > 0 else 0; x = x[:max(0, len(buf) - i)]; buf[i:i + len(x)] += x * gain


def env(secs, pts):
    p = np.array(pts, float); return np.interp(np.arange(N(secs)) / SR, p[:, 0], p[:, 1])


def rough(x, hz=34, depth=.8):
    """a torn throat: the voice breaks up, irregularly (a steady rate would be an engine)."""
    n = len(x); j = low(noise(n + 6000), 9)[6000:]; j /= np.abs(j).max() + 1e-9
    ph = np.cumsum(hz * np.exp(.8 * j)) / SR; ph -= ph[0]; k = np.clip(.5 + .8 * np.cos(2 * np.pi * ph), 0, 1); a = R.uniform(.35, 1, int(ph[-1]) + 3)[ph.astype(int)]
    return x * (1 - depth + depth * k * a)


def dirt(x, k=2.2): return np.tanh(lvl(x, .25) * k) / k * .8
def body(x, *fs):
    """a bigger chest: a few wide resonances."""
    return x + sum(band(x, f * .8, f * 1.25, 1) * a for f, a in fs)


def room(x, secs=.5, wet=.2, bright=2500, keep=True):
    n = N(secs); h = noise(n) * np.exp(-np.arange(n) / n * 6.5); h = low(high(h, 120), bright); h[:N(.008)] = 0; h /= np.sqrt((h ** 2).sum())
    y = fftconvolve(x, h); y[:len(x)] = y[:len(x)] * wet + x
    if len(y) > len(x): y[len(x):] *= wet
    return y[:len(x)] if keep else y


def far(x, cut=900, secs=2.2, wet=1.2): return low(room(low(x, cut), secs, wet, 1200), cut * 1.3)


def thud(secs=.25, f=60, soft=900):
    """weight coming down: noise under a lid and ONE low note that does not slide (a sliding one is a rubber ball)."""
    t = np.arange(N(secs)) / SR; x = low(noise(len(t)), 170) * 4 * np.exp(-t * 22) + low(noise(len(t)), soft) * np.exp(-t * 55) * 1.1 + np.sin(2 * np.pi * f * t) * np.exp(-t * 26) * .3
    return lvl(x * np.minimum(t / .002, 1))


def run(secs, times, make):
    b = np.zeros(N(secs))
    for i, t in enumerate(times): put(b, make(i), t, R.uniform(.65, 1.05))
    return b


# ------------------------------------------------------------------ throats
SNORE = [("3-151557-B", 1.55, 2.95), ("4-183882-A", 1.9, 3.4), ("4-183882-A", .15, 1.25), ("5-234145-A", 2.05, 3.2)]
GRUNT = [("2-158746-A", 0, 2.0), ("2-158746-B", 2.0, 2.7), ("2-158746-C", 0, .9), ("2-158746-A", 4.0, 4.7)]
FIGHT = [("4-132383-A", .1, 1.9), ("4-132383-A", 2.0, 2.9), ("1-208757-E", 1.5, 3.8)]
MADCAT = [("4-133047-A", 1.1, 2.1), ("4-133047-A", 2.5, 3.4), ("4-133047-B", 2.4, 3.2), ("4-133047-C", 1.3, 2.3)]
BARKS = [("4-191687-A", .28, .56), ("4-191687-A", .78, 1.04), ("4-191687-A", 1.78, 2.05), ("2-118964-A", .2, .62), ("5-231762-A", .1, .5), ("1-32318-A", .08, .34), ("2-117271-A", 1.08, 1.34), ("2-117271-A", 2.0, 2.25)]
BULL = [("1-202111-A", .7, 1.9), ("1-202111-A", 3.1, 4.3)]
COW = [("3-163727-A", .05, 2.0), ("5-194899-B", 1.4, 2.5), ("5-194899-D", .3, 2.2), ("5-194899-C", .8, 2.5)]
BREATH = [("2-54961-A", .6, 2.7), ("2-54962-A", .1, 2.2), ("1-30709-A", 1.8, 2.7), ("1-30709-A", 3.4, 4.6)]
SAW = [("4-251645-A", .6, .9), ("4-251645-A", 1.1, 1.4), ("4-251645-A", 1.5, 1.8), ("4-251645-A", 2.4, 2.7), ("4-251645-B", 1.2, 1.5), ("4-251645-B", 3.9, 4.2)]
WET = [("5-207836-D", .5, .7), ("5-207836-D", 1.3, 1.6), ("5-207836-D", 1.7, 2.0), ("5-207836-B", 1.3, 2.0), ("5-207836-B", 4.2, 4.6), ("3-169907-A", 1.9, 2.3), ("3-169907-A", 2.7, 3.4), ("2-122763-B", 1.5, 2.4)]
MUNCH = [("5-127990-A", .5, 2.5), ("5-127990-A", 2.6, 3.3), ("5-127990-A", 3.4, 4.1)]
CROW = [("4-188287-A", .08, .32), ("4-188287-A", 1.18, 1.42), ("4-188287-A", 2.48, 2.72), ("4-188287-A", 3.2, 3.5), ("1-75162-A", .1, .9), ("1-75162-A", 1.2, 1.7), ("3-117293-A", .6, .92)]
SCREAMS = [("3-233151-A", 0, 1.55), ("1-260640-A", .1, 1.9), ("1-260640-C", .7, 2.6), ("4-132383-B", 1.7, 3.0)]
THUNDER = [("5-156999-B", .8, 4.8), ("5-156999-C", .4, 4.8), ("5-156999-D", .1, 4.6)]
# (what a sound recogniser took for a lion's roar, a snake, a howl, somebody chewing: the raw pieces that work as they are, at the speed given with them)
ROAR = [("1-208757-D", 2.6, 3.9), ("1-208757-D", 0, 1.3), ("1-208757-D", 1.3, 2.6)]                                          # at .65
ROARL = [("1-208757-E", 1.8, 2.7), ("2-158746-A", 1.8, 2.7), ("1-202111-A", 1.8, 2.7), ("5-207836-B", .9, 1.8), ("1-37226-A", 1.55, 2.4), ("1-260640-A", 2.7, 3.6)]   # at .45
ANGRY = [("3-146972-A", .15, .75), ("1-260640-B", 2.7, 3.6), ("2-117271-A", .9, 1.8)]
SNAKE = [("3-108160-A", 0, .95), ("2-54962-A", .1, 2.2), ("2-54961-A", .6, 2.7)]
HOWL = [("4-208021-A", .9, 2.6), ("2-71162-A", 1.8, 2.7), ("3-154957-A", .9, 1.8), ("1-51805-D", 0, .95)]
CHEW = [("3-169907-A", 1.3, 2.6), ("5-204114-A", 1.3, 2.6), ("5-204114-A", 2.6, 3.9), ("5-207836-A", 1.3, 2.6), ("5-207836-D", 2.0, 4.0)]
GURGLE = [("4-210593-A", 3.9, 5.0), ("3-145387-A", .2, 1.9), ("4-194808-A", .9, 1.8), ("1-87565-A", 3.6, 4.5), ("5-207836-C", 2.6, 3.9)]
GRIT = [("3-94344-A", 0, .4), ("3-94344-A", .5, 1.0), ("3-94344-A", 1.2, 1.7), ("3-94344-A", 2.0, 4.6), ("4-117627-A", .1, .5), ("4-117627-A", 3.7, 4.0), ("5-263491-A", 1.1, 1.6), ("5-263491-A", 2.0, 2.8)]
LEAVES = [("3-94342-A", 0, 1.7), ("3-94342-A", 1.9, 3.8)]
def pick(L): return L[R.integers(len(L))]


def growl(secs, deep=.72, anger=.3):
    """a big dog that is ill."""
    k = deep / .72; x = lvl(tex(ROAR, secs, .64 * k, 1.2)) + lvl(tex(SNORE, secs, deep, .7)) * .4 + lvl(tex(ANGRY, secs, .5 * k, .6)) * anger
    return lvl(dirt(body(x, (130, .6)), 1.7))


def snarl(secs, deep=.75):
    k = deep / .75; x = lvl(tex(ROAR, secs, .70 * k, 1.1)) + lvl(tex(ANGRY, secs, .56 * k, .9)) * .55 + lvl(tex(SNAKE, secs, .8, .9)) * .2
    return lvl(dirt(x + high(x, 900, 1) * .9, 2.0))


def bark(rate=.74, tail=.18):
    p = pick(BARKS); a = g(*p, rate * R.uniform(.95, 1.05)); n = len(a) + N(tail); x = np.zeros(n); put(x, a, 0); put(x, g(*pick(FIGHT[:2]), .55)[:len(a)] * np.linspace(1, .3, len(a)), 0, .5)
    put(x, growl(n / SR, .7) * np.linspace(.9, 0, n) ** 1.5, 0, .5)
    x = body(x, (150, .7), (480, .5))
    return lvl(dirt(x + high(x, 900, 1) * .8, 2.4))


def hiss(secs, rate=.62):
    """air through a wet hole, a throat behind it: dark, not a steam whistle."""
    x = lvl(high(tex(SNAKE, secs, rate * .85, .9), 300)) + lvl(rough(high(tex(ANGRY, secs, .6, .5), 250), 40, .6)) * .28 + lvl(rough(tex(SNORE, secs, 1.0, .5), 23, .8)) * .16
    return lvl(dirt(low(x, 6000), 1.3))


def screech(secs, rate=.5):
    """something hurt and furious: a pig's scream slowed down, a child's under it."""
    k = rate / .5; x = np.zeros(N(secs))
    put(x, lvl(tex([pick(SCREAMS[:3])], secs, .62 * k, max(.9, secs))), 0, 1.0); put(x, lvl(tex([("1-34119-B", 1.3, 2.6)], secs, .55 * k, max(.8, secs * .8))), 0, .55); put(x, lvl(tex([("5-151085-A", .9, 1.7), ("4-167077-C", 1.3, 2.6)], secs, .45 * k, .8)), 0, .4)
    x = lvl(rough(x, 45, .35)) + lvl(tex(ROAR, secs, .7, .6)) * .45
    return lvl(dirt(low(high(x, 180), 4800), 1.9))


def rattle(secs, rate=22, pitch=.8):
    """a throat that shakes, wet. (Never dry knocks close together: that is a crab in a cartoon.)"""
    x = lvl(rough(tex(ANGRY, secs, .5 * pitch / .8, .8), rate, .85)) + lvl(rough(tex(SNORE, secs, .9, .8), rate * .8, .9)) * .7 + lvl(tex(SNAKE, secs, .55, .9)) * .5
    return lvl(dirt(high(x, 200), 1.6))


def leg(k=1.0):
    """a hooked foot drags over the ground: grit with a soft beginning, no knock."""
    L = N(R.uniform(.09, .17)); q = band(g(*pick(GRIT + LEAVES), R.uniform(.6, .85)), 350, 4200); i = R.integers(0, max(1, len(q) - L)); q = q[i:i + L]; e = np.linspace(0, 1, len(q))
    x = np.zeros(N(.2)); put(x, lvl(q) * np.minimum(e / .22, 1) * (1 - e) ** 1.2, 0, 1.0); put(x, low(thud(.12, 62, 260), 260), .012, .3 * k); return x


def crawl(secs, k=.8, loop=False):
    """eight of them at once: one moving rustle that swells and falls, never a row of ticks."""
    x = lvl(tex(GRIT, secs, .7, .2)) + lvl(tex(LEAVES, secs, .65, .3)) * .8; m = low(noise(N(secs) + 9000), 5)[9000:]; m = np.clip(.62 + .5 * m / np.abs(m).max(), .12, 1.1); x = band(x, 300, 4200) * m
    t = R.uniform(0, .1)
    while k > 0 and t < secs - .22: put(x, leg(k), t, R.uniform(.4, .9)); t += R.uniform(.12, .34)
    return lvl(x)


def paw():
    """a heavy paw on the road."""
    x = np.zeros(N(.28)); put(x, low(thud(.22, 58, 380), 600), 0, 1); q = band(g(*pick(GRIT), .75), 300, 3000)[:N(.17)]; e = np.linspace(0, 1, len(q)); put(x, lvl(q) * np.minimum(e / .15, 1) * (1 - e), .008, .5); return x


def bone(k=.55):
    """bone or shell gives way: something crunched, not something knocked."""
    x = np.zeros(N(.45))
    for j in range(2):
        q = g(*pick(CHEW), k * R.uniform(1.0, 1.3)); e = low(np.abs(q), 40); i = int(np.argmax(e * R.uniform(.5, 1, len(e) // 3000 + 1).repeat(3000)[:len(e)])); q = q[max(0, i - N(.012)):][:N(.32)]
        put(x, lvl(q) * np.exp(-np.arange(len(q)) / N(.12)) * np.minimum(np.arange(len(q)) / 60, 1), j * R.uniform(.02, .06), 1.2 - j * .5)
    return x


def smack(rate=.7):
    """wet meat."""
    x = np.zeros(N(.45)); put(x, g(*pick(WET[:3]), rate), 0, 1); put(x, thud(.2, 80, 1200), 0, .8); return x


def stone(k=1.0):
    """a tonne of shell set down on the road and dragged on: weight and gravel, no knock."""
    x = np.zeros(N(.95)); put(x, low(thud(.6, 38, 300), 420), 0, 1.2); q = band(g("3-94344-A", *pick([(2.0, 2.9), (2.9, 3.8), (3.6, 4.6)]), .5), 110, 2200)[:N(.85)]; e = np.linspace(0, 1, len(q)); put(x, lvl(q) * np.minimum(e / .08, 1) * (1 - e) ** 1.4, .012, .75 * k); return x


def shell(secs, rate=.3):
    """big plates grinding on each other: a pier, gravel, very slowly."""
    x = lvl(tex([("5-191497-A", 3.1, 4.0), ("5-191497-A", .1, .7), ("2-91912-B", 2.4, 3.3)], secs, rate, .8)) * .8 + lvl(tex([("4-117630-A", 0, 1.7), ("5-244310-A", 1.5, 3.5)], secs, rate * 1.2, .5)) * .6
    return lvl(dirt(low(x, 1700), 1.5))


def bellow(secs, rate=.42):
    x = lvl(tex(ROARL, secs, rate, max(.9, secs * .6))) + lvl(tex(ROAR, secs, rate * 1.1, .9)) * .5
    return lvl(dirt(body(x, (110, .5)), 1.9))


def slime(secs, rate=.55): return lvl(low(lvl(tex(GURGLE, secs, rate, .45)) + lvl(tex(CHEW, secs, rate, .35)) * .5, 3000))


def whoosh(secs, at=.6):
    n = N(secs); t = np.arange(n) / n; x = band(noise(n), 140, 900) + band(noise(n), 400, 1500) * .5
    return lvl(x * np.exp(-((t - at) / .2) ** 2))


def quake(secs, rate=.62): return lvl(low(tex(THUNDER, secs, rate, max(1.2, secs * .7)), 420))


def colossus(secs, rate=.26, rage=0.0):
    """as big as a church: a lion's roar and cattle, whale-slow, breath in it (nothing that rings: that is a gong)."""
    k = rate / .26; a = tex(ROARL, secs, .30 * k, max(1.6, secs * .4)); c = tex(COW, secs, .30 * k, max(1.8, secs * .5)); w = tex(SNAKE, secs, .28, 2.0)
    x = lvl(rough(low(a, 1800), 19, .45)) + lvl(low(c, 1100)) * .4 + lvl(band(w, 120, 1500)) * .3 + quake(secs, .5) * .3
    if rage: x = x + lvl(tex(ROAR, secs, .36, 1.6)) * rage * 1.1
    return lvl(dirt(x, 1.8 + rage * .6))



def bird(secs, rate=.5):
    """a crow the size of a man."""
    n = N(secs); x = np.zeros(n); t = 0.0; k = rate / .5; C = [("4-173865-B", .05, 1.25), ("1-75162-A", .1, .9), ("4-138344-A", 4.4, 4.85), ("4-188287-A", 3.15, 3.55), ("1-75162-A", 1.2, 1.7)]
    while t < secs * .75:
        a = g(*pick(C), .56 * k * R.uniform(.92, 1.08)); put(x, a, t, 1 if t == 0 else .85); t += len(a) / SR * .85
    e = low(np.abs(x), 12); e = e / e.max(); y = lvl(tex([("1-34119-B", 1.3, 2.6), SCREAMS[0]], secs, .5 * k, max(.8, secs))) * .5 + lvl(tex(ROAR, secs, .7, .5)) * .3
    return lvl(dirt(low(high(lvl(x) + y * e, 200), 5000), 1.8))


def strike(secs, hard=1.0):
    x = np.zeros(N(secs)); put(x, thud(.45, 48, 900), 0, 1.3 * hard); put(x, smack(.55), .004, .9); put(x, band(g("3-94344-A", 1.2, 1.7, .6), 200, 2200), .03, .5); return x


# ------------------------------------------------------------------ what goes into which file
def make(n, s, on, loop):
    """s: length, on: the moments the old hits fell on."""
    b = np.zeros(N(s)); has = lambda *k: any(n.startswith(p) for p in k); hits = on or [0.0]; fade = env(s, [(0, 1), (s * .6, .9), (s, 0)])
    # --- the Hound
    if has("hound_bark_distant"):
        for t in ([.05, .62, 1.15] if n[-1] in "13" else [.05, .9, 1.35, 2.2]): put(b, bark(.68), t, R.uniform(.7, 1))
        return far(b, 850, 2.6, 1.3)
    if has("hound_attack_bark"):
        put(b, bark(.72), 0, 1); put(b, bark(.78), .39 if s > .85 else .3, .8) if n[-1] in "13" else put(b, snarl(s, .8) * fade, .12, .45); return room(b, .35, .15)
    if has("hound_growl", "hound_warning"): return room(growl(s, .74 if "short" in n else .68, .35) * env(s, [(0, 0), (.12, .7), (s * .5, 1), (s * .85, .8), (s, 0)]), .3, .12)
    if has("hound_snarl"): return room(snarl(s) * env(s, [(0, 0), (.04, .8), (s * .55, 1), (s, 0)]), .3, .12)
    if has("hound_struggle_01"): put(b, bark(.78), 0, 1); put(b, whoosh(.35, .3), 0, .4); return b
    if has("hound_struggle_02"): put(b, thud(.3, 62, 1200), 0, 1.3); put(b, snarl(s, .85) * fade, .01, .8); return b
    if has("hound_bite", "hound_leg_bite"): put(b, bone(.62), .0, 1.0); put(b, smack(.7), .006, .9); put(b, snarl(s, .8) * fade, .02, 1.0); return b
    if has("hound_struggle_03"):
        put(b, bone(.7), 0, .8); put(b, lvl(tex(CHEW, s, .7, .3)) * fade, .03, .8); put(b, snarl(s, .8) * env(s, [(0, .6), (.3, 1), (s, 0)]), 0, .8); put(b, slime(s, .7) * fade, .05, .4); return b
    if has("hound_struggle_04", "hound_struggle_loop"):
        return snarl(s, .72) * (1 + .3 * np.sin(2 * np.pi * np.arange(N(s)) / N(s) * round(s * 1.6))) + growl(s, .68) * .6 + lvl(tex(CHEW, s, .65, .9)) * .25
    if has("hound_struggle_05", "hound_pushed_off"): put(b, thud(.25, 70, 1300), 0, 1.1); put(b, bark(.85, .05), .02, .8); return b
    if has("hound_pain", "hound_struggle_06"): put(b, g(*[("3-170015-A", 1.2, 1.4), ("1-100032-A", 2.28, 2.42), ("4-199261-A", .28, .5), ("5-203128-A", .2, .42)][zlib.crc32(n.encode()) % 4], .7), 0, 1); put(b, growl(s, .9) * fade, 0, .35); return low(b, 2800)
    if has("hound_injured"): return room(low(tex([("4-149940-A", 3.6, 4.5), ("4-149940-A", 2.5, 3.3)], s, .48, .8), 1700) * env(s, [(0, 0), (.1, 1), (s * .7, .7), (s, 0)]) + tex(BREATH, s, .8, .6) * .25, .4, .15)
    if has("hound_struggle_07", "hound_head_shake"):
        put(b, snarl(s) * env(s, [(0, .8), (s * .3, 1), (s * .7, .5), (s, .2)]), 0, .9)
        for t in np.arange(.05, min(s, .75), .11): put(b, band(g(*pick(WET), .8)[:N(.12)], 200, 2200), t, .5)
        for t in [q for q in hits if q > .8]: put(b, paw(), t, .9)
        return b
    if has("hound_struggle_08", "hound_chase_restart"):
        put(b, bark(.76), 0, .9)
        for t in ([q for q in hits if q > .15] or list(np.arange(.3, s - .1, .17))): put(b, paw(), t, .9)
        put(b, growl(s, .74) * env(s, [(0, 0), (.3, .8), (s, .5)]), 0, .4); return b
    if has("hound_stalk_steps"): return room(run(s, hits, lambda i: paw()), .25, .12) + tex(BREATH, s, .7, .8) * .12
    if has("hound_stalk_search"): return room(run(s, hits, lambda i: paw()), .25, .12) + tex([("5-261464-A", 0, 1.5), ("5-261464-A", 2.4, 4.0)], s, .85, .5) * .5 + growl(s, .8, .6) * env(s, [(0, .3), (s * .5, .9), (s, .1)]) * .8
    if has("hound_sniff"):
        for t in hits: put(b, band(g(*pick([("3-112557-A", 2.62, 2.9), ("3-112557-A", 3.0, 3.2), ("3-112557-A", 3.3, 3.6), ("4-205526-A", .1, .5)]), .72), 250, 2600), t, .9)
        return b + growl(s, .7) * .15
    if has("hound_run"):
        ts = []; t = 0.0
        while t < s - .02:                                   # a gallop: four feet close together, then the leap
            ts += [t, t + .075, t + .165, t + .235]; t += s / round(s / .54)
        for q in ts:
            x = paw(); put(b, x, q, R.uniform(.7, 1))
            over = N(q) + len(x) - len(b)
            if over > 0: b[:over] += x[-over:] * .8
        return b + tex(BREATH, s, .85, .27) * .22 + growl(s, .74) * .12
    # --- the Skitter
    if has("skitter_chitter"): return room(rattle(s, 26, .8) * env(s, [(0, .4), (s * .3, 1), (s * .8, .8), (s, 0)]) + rough(tex(SNORE, s, 1.05, .4), 26, .95) * .35, .3, .12)
    if has("skitter_hiss", "skitter_struggle_04", "skitter_struggle_07"):
        if "leap" in n: return screech(s) * fade
        b = hiss(s, .6) * env(s, [(0, 0), (.05, .9), (s * .35, 1), (s * .7, .7), (s, 0)]); return room(b + rattle(s, 24, .7) * .35 * fade, .25, .1)
    if has("skitter_rattle"): return rattle(s, 25, .75) * fade + hiss(s, .6) * .35 * fade
    if has("skitter_leap", "skitter_injured"): return room(screech(s, .5 if "leap" in n else .44) * env(s, [(0, .3), (.04, 1), (s * .5, .8), (s, 0)]) + rattle(s, 20, .7) * .25, .35, .15)
    if has("skitter_jump_prepare"): return hiss(s, .52) * env(s, [(0, .1), (s * .8, 1), (s, .2)]) * .8 + rattle(s, 34, .8) * env(s, [(0, .1), (s, 1)]) * .8
    if has("skitter_move", "skitter_rooftop"):
        b = crawl(s, 0 if "roof" in n else .8)
        if "roof" in n: b = low(lvl(tex(LEAVES, s, .5, .7)), 2600) + lvl(low(tex(ROAR, s, .5, .9), 900)) * .3 + (hiss(s) * .4 if "scramble" in n else 0)       # (over their heads: through boards)
        return b
    if has("skitter_stalk"):
        for t in hits:
            put(b, leg(.5), t, R.uniform(.5, 1))
        return room(b + crawl(s) * .25 + rough(tex(SNORE, s, .9, .5), 19, .95) * .18, .3, .15)
    if has("skitter_struggle_01"): put(b, screech(s, .55) * env(s, [(0, .2), (s * .5, 1), (s, .3)]), 0, .8); put(b, whoosh(s, .55), 0, .7); return b
    if has("skitter_struggle_02"): put(b, thud(.3, 58, 1100), 0, 1.4); put(b, smack(.7), 0, .6); put(b, leg(), .05, .6); put(b, leg(), .09, .5); return b
    if has("skitter_struggle_03", "skitter_on_player", "spider_on_you"):
        b = crawl(s)
        k = .8 if "struggle" in n else 1.0
        return b * .45 + hiss(s, .62) * .9 * k + snarl(s, .85) * .35 * k + lvl(tex(CHEW, s, .7, .9)) * .45
    if has("skitter_struggle_05", "skitter_throw"): put(b, screech(s, .6) * fade, 0, .9); put(b, whoosh(s, .5), 0, .6); return b
    if has("skitter_struggle_06"): put(b, thud(.25, 74, 1000), 0, 1.3); put(b, bone(.7), 0, .7); put(b, leg(), .08, .5); return b
    if has("skitter_struggle_08", "skitter_zigzag"): 
        b = crawl(s) * env(s, [(0, 1), (s, .15)])
        return b + hiss(s, .66) * .4 * env(s, [(0, 1), (.4, .3), (s, 0)])
    if has("spider_near"):
        b = crawl(s) * .7
        return b + hiss(s, .5) * .45 * env(s, [(0, 0), (s * .75, 1), (s, 0)])
    # --- the shocks: a hit, a throat, then the air going out of the room
    if has("spider_scare", "skitter_stinger", "hound_stinger", "crab_stinger", "scare_shriek"):
        e = env(s, [(0, 1), (min(.5, s * .3), .9), (s * .65, .35), (s, 0)])
        if "shriek" in n: x = screech(s, .52) + screech(s, .47) * .7 + lvl(rough(tex([("4-107117-A", 0, 5)], s, .5, .6), 45, .6)) * .2; put(b, thud(.5, 41, 700), 0, 1.6)
        elif "hound" in n: x = snarl(s, .8) + screech(s, .4) * .4; put(b, bark(.7), 0, 1.3); put(b, thud(.5, 44, 800), 0, 1.3)
        elif "crab" in n: x = bellow(s, .5) + shell(s, .4) * .6; put(b, stone(), 0, 1.6); put(b, bone(.4), .01, 1)
        else: x = screech(s, .55) * .9 + hiss(s, .66) * .7; put(b, thud(.5, 47, 900), 0, 1.5); put(b, rattle(min(s, 1.4), 30, .7) * env(min(s, 1.4), [(0, 1), (1.4, 0)]), .1, .7)
        return room(low(b + x * e, 5000), .8, .22, 2200)
    # --- the Shellcrawler
    if has("crab_claw_snap", "crab_struggle_02"): t = hits[0]; put(b, shell(max(t, .05), .5)[:N(t)] * np.linspace(.1, .7, N(max(t, .05)))[:N(t)], 0, .5); put(b, bone(.45), t, 1.3); put(b, thud(.2, 70, 1200), t, .8); return b
    if has("crab_claw_grab", "crab_struggle_03"): put(b, stone(.6), 0, 1); put(b, bone(.4), 0, 1.0); put(b, shell(s, .4) * fade, .04, .6); return b
    if has("crab_grip", "crab_struggle_04"): 
        b = growl(s, .5, .5) + lvl(tex(CHEW, s, .45, .9)) * .6 + shell(s, .45) * .35
        for q in [q for q in hits if q < s - .4]: put(b, bone(.42), q, .5)
        return b
    if has("crab_struggle_06", "crab_release", "crab_struggle_07"): put(b, bone(.4), .02, 1); put(b, shell(s, .5) * fade, 0, .8); put(b, bellow(s, .5) * fade, .1, .6); return b
    if has("crab_walk", "crab_struggle_08", "crab_step", "crab_heavy", "crab_burst", "crab_pursuit", "crab_struggle_09"):
        ts = []
        for q in (hits if len(hits) > 2 else list(np.arange(0, s - .15, .45))):                      # it is heavy: a step takes its time
            if not ts or q - ts[-1] > .36: ts.append(q)
        for i, q in enumerate(ts):
            x = stone(); put(b, x, q, 1 if i % 3 == 0 else .55); over = N(q) + len(x) - len(b)
            if loop and over > 0: b[:over] += x[-over:] * .7
        b = b + shell(s, .3) * .28
        return b + (bellow(s, .44) * .4 * env(s, [(0, .3), (s * .5, 1), (s, .3)]) if has("crab_burst", "crab_pursuit", "crab_struggle_09") else 0)
    if has("crab_exo"): return room(shell(s, .24) * env(s, [(0, .1), (s * .4, 1), (s, 0)]), .4, .15)
    if has("crab_threat", "crab_angry"): return room(bellow(s, .4) * env(s, [(0, 0), (.12, .8), (s * .5, 1), (s, 0)]) + slime(s, .5) * .2, .45, .15)
    if has("crab_injured"): 
        for q in hits: put(b, bone(.42), q, .9)
        return b + bellow(s, .52) * .7 * fade
    # --- the Grimtalons
    if has("grimtalon"): return room(bird(s, .5) * env(s, [(0, 1), (s * .8, .9), (s, 0)]), 1.1, .3, 1800)
    # --- the Colossus
    if has("colossus_footstep"):
        t = .22; put(b, quake(s, .55) * env(s, [(0, .0), (.2, .1), (.3, 1), (1.2, .5), (s, 0)]), 0, 1.0); put(b, thud(1.2, 33, 380), t, 3.2); put(b, low(g("5-51149-A", 2.28, 2.6, .3), 600), t, 1.2)
        for k in range(26): put(b, band(g("3-94344-A", *pick([(0, .35), (.55, .95), (1.25, 1.65)]), R.uniform(.5, .8)), 200, 1800), t + .1 + R.exponential(.7), R.uniform(.03, .16))
        return room(b, 1.8, .25, 700)
    if has("colossus_groan"): return room(colossus(s, .27) * env(s, [(0, 0), (1.2, .7), (s * .4, 1), (s * .75, .6), (s, 0)]), 2.5, .4, 900)
    if has("colossus_roar"): return room(colossus(s, .3, .9) * env(s, [(0, 0), (.9, .5), (2.4, 1), (s * .6, .9), (s, 0)]), 2.5, .4, 1100)
    if has("colossus_call"): return far(colossus(s, .25) * env(s, [(0, 0), (1.5, 1), (s * .5, .8), (s, 0)]), 480, 3.0, 1.4)
    # --- the tentacles
    if has("tentacle_sudden"): t = max(hits[-1], .24); put(b, whoosh(t + .1, .8), 0, .9); put(b, slime(s, .6) * env(s, [(0, .3), (t, 1), (s, 0)]), 0, .7); put(b, strike(s - t), t, 1.1); put(b, lvl(rough(bellow(s, .6), 40, .8)) * fade, .05, .35); return b
    if has("tentacle_strike"): t = hits[-1]; put(b, whoosh(t + .06, .8), 0, .6); put(b, strike(s - t, 1.3), t, 1.2); return b
    if has("tentacle_search", "tentacle_retreat"): return room(slime(s, .45) * (.55 + .45 * np.abs(low(noise(N(s)), 1.2)) / .02).clip(.2, 1.2) + lvl(low(tex(ROARL, s, .3, 1.8), 700)) * .3, .8, .25, 1500) * env(s, [(0, 0), (.6, 1), (s * .6 if "retreat" in n else s - .8, .9), (s, 0)])
    if has("tentacle_wet"): return slime(s, .5) * env(s, [(0, .2), (s * .4, 1), (s, 0)])
    # --- what is only heard
    if has("distant_unidentified"): return far(colossus(s, {"1": .36, "2": .5, "3": .66}[n[-1]]) * env(s, [(0, 0), (.6, .8), (2.4, 1), (4.0, 0), (s, 0)]), 620, 2.8, 1.4)
    if has("distant_metal"): put(b, low(g("5-197118-A", 0, .5, .5), 900), .04, .5); put(b, thud(.5, 52, 400), .04, 1); put(b, low(g("5-197118-A", .5, 2.0, .35), 700), .3, .3); return far(b, 700, 2.6, 1.0)
    if has("rooftop_unexplained"): 
        for q in hits: put(b, leg(1.8), q, 1); put(b, low(thud(.2, 85, 500), 500), q, .9)
        return low(b + shell(s, .5) * .2, 1500)
    if has("veil_impact"): put(b, thud(.5, 57, 1100), 0, 1.4); put(b, low(g(*pick([("1-223162-A", *STEP["1-223162-A"][0]), ("5-51149-A", .6, .8), ("5-51149-A", 1.1, 1.3)]), .5, .003), 2200), 0, .9); return room(b, .5, .2, 1200)
    if has("veil_hurt"): put(b, thud(.25, 72, 900), 0, 1.2); put(b, smack(.8), 0, .6); return low(b, 2200)
    raise SystemExit("no recipe for " + n)


STEP = {"1-155858-A": [(0, .3)], "1-223162-A": [(0, .3)]}
def find_steps():
    """where in the footstep recordings the steps are."""
    for n in ["1-155858-A", "1-155858-B", "1-155858-C", "1-155858-D", "1-155858-E", "1-223162-A", "4-218304-A", "4-218304-B", "5-244310-A", "4-117627-A"]:
        x = raw(n); h = 441; m = len(x) // h; e = np.sqrt((x[:m * h].reshape(m, h) ** 2).mean(1)); q = []
        for i in np.argsort(-e)[:200]:
            if e[i] > e.max() * .35 and all(abs(i - j) > 22 for j in q) and 3 < i < m - 30: q.append(int(i))
        STEP[n] = [(max(0, i * .01 - .03), i * .01 + .24) for i in q] or [(0, .3)]


def footsteps(n, s, ch, running):
    """people: a shoe on asphalt, heel and sole, no two alike and not on a metronome (the beat stays where the walk of the figures has it, give or take 14 ms)."""
    gap = .36 if running else .56; out = np.zeros((N(s), 2)); shoes = ["4-218304-A", "4-218304-B", "4-117627-A", "1-155858-D"]
    k = 0; t = .09
    while t < s - .05:
        x = np.zeros(N(.34)); a = pick(shoes); d = .0
        put(x, band(g(a, *pick(STEP[a]), .82 if running else .78, .006), 170, 3000), 0, .75)                         # the sole on grit
        put(x, thud(.12, 95, 420), .006, .5 if running else .38)                                                      # the weight, short
        if not running: put(x, band(g(pick(shoes), .3, .6, .7), 300, 1800)[:N(.12)] * np.linspace(1, 0, N(.12))[:N(.12)], .10, .12)
        x = np.tanh(low(x, 3400) * 5) / 5 * R.uniform(.8, 1.08); q = t + R.uniform(-.014, .014); pan = .42 if k % 2 else .58
        i = N(max(q, 0))
        for c, w in ((0, 1 - pan), (1, pan)): e = min(len(x), len(out) - i); out[i:i + e, c] += x[:e] * w * 1.4
        t += gap; k += 1
    return out if ch == 2 else out.mean(1)


LOUD = {"scare_shriek": .17, "spider_scare": .19, "hound_stinger": .17, "crab_stinger": .17, "skitter_stinger": .17, "colossus_footstep": .22, "colossus_roar": .17, "colossus_groan": .13, "skitter_on": .15, "spider_on_you": .15,
        "the_veil_walk": .10, "the_veil_run": .115, "veil_": .17, "grimtalon": .13}


# where the middle of a sound should lie (Hz): bright enough to have teeth, far under the 5 - 6 kHz that hurt. First match counts; not named = as it comes.
BRIGHT = [("skitter_hiss|struggle_04_close|struggle_07_threat|jump_prepare", 2100), ("skitter_rattle|chitter", 2000), ("leap|injured_0|throw|thrown|skitter_on|spider_on|scratch", 1600), ("spider_scare|shriek|skitter_stinger", 1500), ("grimtalon", 1450),
          ("skitter_move_c|stalk_quiet|retreat_v|zigzag|spider_near", 1500), ("skitter_move_r|scramble|rooftop_un", 600), ("whimper", 800), ("yelp|pushed", 1200), ("hound_sniff", 1300), ("bite|teeth", 1050), ("snarl|bark_lunge|attack_bark|HOLD|struggle_loop|head_shake|hold_growl", 850),
          ("hound_stinger", 900), ("growl", 380), ("hound_stalk|hound_run", 520), ("claw_snap|claw_grab|release|forced", 1000), ("shell_crack|grab_impact", 700), ("crab_stinger|crab_threat|crab_angry", 420), ("tentacle_wet|tentacle_search|tentacle_sudden", 850),
          ("strike_ground", 600), ("the_veil_", 950), ("veil_impact", 420), ("veil_hurt", 480)]


def middle(x):
    S = np.abs(np.fft.rfft(x)) ** 2; return float((S * np.fft.rfftfreq(len(x), 1 / SR)).sum() / S.sum())


def lift(x, want):
    f = min(want, 1500) * .9; h = high(x, f, 1); a, b = 0.0, 9.0
    if middle(x) > want:
        lo = low(x, want * 1.2, 1); h = lo - x; b = 1.0                                                                  # too bright: towards the lidded one
        for _ in range(9): m = (a + b) / 2; a, b = (m, b) if middle(x + h * m) > want else (a, m)
        return x + h * b
    for _ in range(9): m = (a + b) / 2; a, b = (m, b) if middle(x + h * m) < want else (a, m)
    return x + h * a


def finish(x, n, slot, loop):
    x = np.nan_to_num(x); x = high(x, 28)
    for k, v in BRIGHT:
        if re.search(k, n): x = lift(x, v); break
    x = x - .5 * high(x, 5000, 1)                                                                # dark: the top is taken down for good
    want = next((v for k, v in LOUD.items() if n.startswith(k)), min(slot["rms"] * .85, .145))
    x = lvl(x, want); p = np.abs(x).max()
    x = np.where(np.abs(x) > .5, np.sign(x) * (.5 + .32 * np.tanh((np.abs(x) - .5) / .32)), x)                         # the peaks are leaned on, not cut
    if loop:                                                                                                            # no seam: the end is mixed into the beginning
        f = N(.09); w = np.linspace(0, 1, f); y = x.copy(); y[:f] = x[:f] * np.sqrt(w) + x[-f:] * np.sqrt(1 - w); y[-f:] = x[-f:]; x = np.concatenate([y[f // 2:], y[:f // 2]])
        m = len(x) - f // 2; k = N(.012); d = np.linspace(1, 0, k); j = x[m] - x[m - 1]; x[m:m + k] -= j * d[:len(x[m:m + k])]
    else:
        f = N(.012); x[:N(.0015)] *= np.linspace(0, 1, N(.0015)); x[-f:] *= np.linspace(1, 0, f)
    return x


# what a sound should be taken for, and what never (labels of AudioSet)
LIKE = [("hound.*(bark|lunge|yelp|pushed|restart)", "Dog|Bark|Bow-wow|Growling|Animal|Roar|Yip"), ("hound_(run|stalk_steps)", "Run|Walk, footsteps|Animal|Thump, thud|Dog"), ("whimper", "Whimper (dog)|Whimper|Animal|Dog"), ("hound_sniff|stalk_search", "Animal|Breathing|Sniff|Dog|Growling|Pant"),
        ("bite|teeth", "Biting|Crunch|Chewing, mastication|Growling|Roar|Animal|Roaring cats (lions, tigers)"), ("hound", "Growling|Roar|Roaring cats (lions, tigers)|Animal|Dog|Wild animals"),
        ("hiss|threat_hiss|jump_prepare|rattle", "Hiss|Snake|Roaring cats (lions, tigers)|Animal|Growling|Rattle|Sigh"), ("chitter", "Animal|Snake|Hiss|Growling|Roar|Roaring cats (lions, tigers)"), ("skitter_(move|stalk|struggle_08|zigzag|rooftop)|spider_near|rooftop_un", "Rustle|Rustling leaves|Scratch|Scrape|Animal|Snake|Crunch|Walk, footsteps"),
        ("impact|hits_ground|strike_ground|hurt", "Thump, thud|Slap, smack|Smash, crash|Thunk|Slam|Breaking"), ("grimtalon", "Screaming|Caw|Crow|Bird|Roar|Animal|Roaring cats (lions, tigers)"), ("shriek|stinger|scare|leap|injured|thrown|throw|on_player|on_you", "Screaming|Roar|Roaring cats (lions, tigers)|Growling|Hiss|Animal|Snake"),
        ("colossus_(groan|roar|call)|unidentified", "Roar|Howl|Animal|Groan|Bellow|Moo|Roaring cats (lions, tigers)|Rumble"), ("footstep_", "Explosion|Thump, thud|Rumble|Thunder"), ("the_veil_", "Walk, footsteps|Run"), ("crab.*(snap|grab|crack|forced|release)", "Crunch|Crack|Smash, crash|Breaking|Biting|Crushing|Roar"),
        ("crab.*(walk|step|burst|pursu)", "Thump, thud|Walk, footsteps|Rumble|Roar|Animal|Crushing"), ("crab", "Roar|Growling|Animal|Roaring cats (lions, tigers)|Creak|Groan|Crushing"), ("tentacle", "Squish|Slosh|Gurgling|Chewing, mastication|Animal|Roar|Growling|Whoosh, swoosh, swish")]
WORST = "Wood block|Clip-clop|Tap|Tick|Tick-tock|Ratchet, pawl|Marimba, xylophone|Percussion|Clicking|Typewriter|Castanets|Knock|Maraca|Basketball bounce|Boing|Plop|Rimshot|Snare drum|Coin (dropping)|Drum|Cutlery, silverware|Dishes, pots, and pans".split("|")      # knocks in a row, and what bounces
NEVER = "Vehicle|Car|Train|Rail transport|Railroad car, train wagon|Engine|Motorboat, speedboat|Boat, Water vehicle|Music|Drum|Bass drum|Plop|Boing|Basketball bounce|Fireworks|Firecracker|Gunshot, gunfire|Speech|Crowd|Cheering|Laughter|Coin (dropping)|Gears|Mechanisms|Buzzer|Whistle|Beep, bleep|Toot|Ping|Ding|Musical instrument|Sewing machine|Helicopter|Aircraft|Burping, eructation|Fart|Snoring|Oink|Pig|Moo|Chicken, rooster|Baby cry, infant cry".split("|")
_tag = None


def judge(x, n, folder):
    global _tag
    if _tag is None:
        import sherpa_onnx as so
        _tag = so.AudioTagging(so.AudioTaggingConfig(model=so.AudioTaggingModelConfig(zipformer=so.OfflineZipformerAudioTaggingModelConfig(model=os.path.join(folder, "model.int8.onnx")), num_threads=1), labels=os.path.join(folder, "class_labels_indices.csv"), top_k=25))
    x = x if x.ndim == 1 else x.mean(1); y = np.interp(np.arange(int(len(x) * 16000 / SR)) * SR / 16000, np.arange(len(x)), low(x, 7200)); q = y
    while len(q) < 19000: q = np.concatenate([q, np.zeros(4000), y])
    s = _tag.create_stream(); s.accept_waveform(16000, (q[:80000] / np.abs(q).max() * .7).astype(np.float32)); good = next((v for k, v in LIKE if re.search(k, n)), "Animal").split("|"); t = [(e.name, e.prob) for e in _tag.compute(s)]
    return sum(p for a, p in t if a in good) - 1.0 * sum(p for a, p in t if a in NEVER and a not in good) - 4.0 * sum(p for a, p in t if a in WORST), ", ".join("%s %.2f" % a for a in t[:4])


def main():
    """--judge <folder of sherpa-onnx-zipformer-small-audio-tagging-2024-04-15>: makes TAKES of each sound, keeps the one the recogniser likes best (its number is kept in slots.json)."""
    want = sys.argv[1:]; folder = ""
    if "--judge" in want: i = want.index("--judge"); folder = want[i + 1]; del want[i:i + 2]
    find_steps(); rep = []; chosen = {}
    for n, slot in SLOTS.items():
        if n.startswith(("player_", "window_", "the_veil_jumpscare", "the_veil_tentacle")) or (want and not n.startswith(tuple(want))): continue
        s = slot["frames"] / slot["sr"]; loop = bool(re.search("LOOP|loop", n)); best = None
        for take in (range(int(os.environ.get("TAKES", 8))) if folder else [slot.get("take", 0)]):
            global R; R = np.random.default_rng([zlib.crc32(n.encode()), take])
            if n.startswith("the_veil_"):
                x = footsteps(n, s, slot["ch"], "run" in n); x = np.stack([lift(x[:, 0], 950), lift(x[:, 1], 950)], 1) if x.ndim == 2 else x; r = lvl(x.mean(1), LOUD["the_veil_run" if "run" in n else "the_veil_walk"]); x = np.clip(x * (np.abs(r).max() / np.abs(x.mean(1)).max()), -.9, .9)
            else:
                x = finish(make(n, s, slot["on"], loop)[:N(s)], n, slot, loop)
            p, tags = judge(x, n, folder) if folder else (0, "")
            if best is None or p > best[0]: best = (p, tags, x, take)
        x = best[2]
        if folder: print("%-46s %5.2f  %s" % (n, best[0], best[1]), flush=True); chosen[n] = best[3]
        if slot["sr"] != SR:
            t = np.arange(slot["frames"]) * SR / slot["sr"]; x = low(x, slot["sr"] * .45) if slot["sr"] < SR and x.ndim == 1 else x; x = np.interp(t, np.arange(len(x)), x)
        x = x[:slot["frames"]] if len(x) >= slot["frames"] else np.concatenate([x, np.zeros((slot["frames"] - len(x),) + x.shape[1:])])
        wavfile.write(os.path.join(ROOT, slot["path"]), slot["sr"], (np.clip(x, -.98, .98) * 32767).astype(np.int16))
        m = x if x.ndim == 1 else x.mean(1); S = np.abs(np.fft.rfft(m)) ** 2; f = np.fft.rfftfreq(len(m), 1 / slot["sr"])
        rep.append((n, slot["cen"], int((S * f).sum() / S.sum()), 100 * S[f > 4000].sum() / S.sum(), slot["rms"], float(np.sqrt((m ** 2).mean())), float(np.abs(x).max())))
    if folder:
        import fcntl
        with open(os.path.join(SRC, "slots.json"), "r+") as f:                                                      # (several may be at work at once)
            fcntl.flock(f, fcntl.LOCK_EX); d = json.load(f)
            for n, t in chosen.items(): d[n]["take"] = t
            f.seek(0); f.truncate(); json.dump(d, f, indent=0)
    else:
        for r in rep: print("%-44s cen %5d -> %4d  over 4k %4.1f%%  rms %.3f -> %.3f  pk %.2f" % r)


if __name__ == "__main__":
    main()
