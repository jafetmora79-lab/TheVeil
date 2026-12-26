#!/usr/bin/env python3
"""The score of THE VEIL (2026-12-26): one theme, a real (sampled) piano, strings, choir, low brass and drums, written here note by note.

    apt-get install fluidsynth musescore-general-soundfont ffmpeg      (the instruments: MuseScore General, MIT / CC0)
    python3 game/tools/make_music.py [name ...] > --import             writes game/audio/score/<name>.ogg

Every loop has no seam: the tail of its reverb is laid over its own beginning. LOUD is each piece's level (dB RMS), close to that of the piece it took the place of, so the mix
of the game stays as it was. The owner's rule: nothing bouncy, silly or shrill: melody no higher than E5, the bright instruments always soft and far back.
"""
import os
import struct
import subprocess
import sys
import tempfile
import wave

import numpy as np

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "game", "audio", "score")
SF = "/usr/share/sounds/sf3/MuseScore_General_Full.sf3"
SR = 44100
N = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
PIANO, CELESTA, BOX, CELLO, BASS, TREM, PIZZ, HARP, TIMP, STR, SLOW, CHOIR, OOH = 0, 8, 10, 42, 43, 44, 45, 46, 47, 48, 49, 52, 53
TROMB, TUBA, HORN, OBOE, CLAR, WARM, TAIKO = 57, 58, 60, 68, 71, 89, 116
VIOLA = 41


def p(s):
    """'C#4' -> 61"""
    k = N[s[0]]
    i = 1
    while s[i] in "#b":
        k += 1 if s[i] == "#" else -1
        i += 1
    return k + 12 * (int(s[i:]) + 1)


def ps(s):
    return [p(x) for x in s.split()]


class Part:
    """one instrument: notes in beats, its swells (cc 11), where it sits, how much of the hall it gets"""

    def __init__(self, prog, gain=0.0, pan=0.0, hall=0.3, dark=0.0, seed=1):
        self.prog, self.gain, self.pan, self.hall, self.dark = prog, gain, pan, hall, dark
        self.notes, self.cc = [], []
        self.rng = np.random.default_rng(seed + prog * 7)

    def n(self, t, d, note, v=70, loose=0.012):
        for k in ([p(x) for x in note.split()] if isinstance(note, str) else (note if isinstance(note, (list, tuple)) else [note])):
            self.notes.append((max(t + self.rng.normal(0, loose), 0.0), d, k, int(np.clip(v + self.rng.normal(0, 4), 8, 124))))
        return self

    def swell(self, t, d, a, b, c=None):
        """expression from a to b (and back to c) over d beats"""
        for i in range(25):
            f = i / 24
            y = a + (b - a) * f if c is None else (a + (b - a) * f * 2 if f < 0.5 else b + (c - b) * (f * 2 - 1))
            self.cc.append((t + d * f, int(np.clip(y, 0, 127))))
        return self

    def midi(self, bpm):
        ev = [(0.0, 0, bytes([0xC0, self.prog]))]
        ev += [(t, 1, bytes([0xB0, 11, v])) for t, v in self.cc]
        for t, d, k, v in self.notes:
            ev += [(t, 3, bytes([0x90, k, v])), (t + max(d, 0.05), 2, bytes([0x80, k, 0]))]
        ev.sort(key=lambda e: (e[0], e[1]))
        T = 960
        out = b"\x00\xff\x51\x03" + struct.pack(">I", int(60e6 / bpm))[1:]
        last = 0
        for t, _, b in ev:
            k = int(round(t * T))
            dt = max(k - last, 0)
            last = max(k, last)
            var = bytes([dt & 0x7F])
            dt >>= 7
            while dt:
                var = bytes([(dt & 0x7F) | 0x80]) + var
                dt >>= 7
            out += var + b
        out += b"\x00\xff\x2f\x00"
        return b"MThd" + struct.pack(">IHHH", 6, 0, 1, T) + b"MTrk" + struct.pack(">I", len(out)) + out


def play(part, bpm, secs):
    with tempfile.TemporaryDirectory() as d:
        open(d + "/a.mid", "wb").write(part.midi(bpm))
        subprocess.run(["fluidsynth", "-ni", "-g", "0.6", "-R", "0", "-C", "0", "-r", str(SR), "-F", d + "/a.wav", SF, d + "/a.mid"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        w = wave.open(d + "/a.wav")
        a = np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, 2) / 32768.0
    n = int(secs * SR)
    return np.vstack([a, np.zeros((max(n - len(a), 0), 2))])[:n]


def shape(a, lo=None, hi=None, order=2):
    """a gentle high / low cut in the frequency domain"""
    F = np.fft.rfft(a, axis=0)
    f = np.fft.rfftfreq(len(a), 1 / SR)[:, None]
    if hi:
        F = F / np.sqrt(1 + (f / hi) ** (2 * order))
    if lo:
        F = F * (f / lo) ** order / np.sqrt(1 + (f / lo) ** (2 * order))
    return np.fft.irfft(F, len(a), axis=0)


def hall(secs, bright, seed):
    """a hall made of noise: the high part dies away sooner than the low one"""
    r = np.random.default_rng(seed)
    n = int(secs * SR)
    t = np.arange(n)[:, None] / SR
    out = np.zeros((n, 2))
    for lo, hi, k in ((60, 350, 1.0), (350, 1400, 0.8), (1400, bright, 0.42)):
        out += shape(r.normal(size=(n, 2)), lo, hi) * np.exp(-6.9 * t / (secs * k))
    out[: int(0.022 * SR)] = 0
    return out / np.sqrt((out ** 2).sum(0))


def conv(a, h):
    n = 1 << int(np.ceil(np.log2(len(a) + len(h))))
    return np.fft.irfft(np.fft.rfft(a, n, axis=0) * np.fft.rfft(h, n, axis=0), n, axis=0)[: len(a)]


def mix(parts, bpm, beats, loop, loud, room=3.4, bright=6500, tail=7.0, seed=5):
    secs = beats * 60.0 / bpm
    full = secs + tail
    dry, wet = np.zeros((int(full * SR), 2)), np.zeros((int(full * SR), 2))
    for q in parts:
        a = play(q, bpm, full) * 10 ** (q.gain / 20)
        m = a.mean(1)
        a = 0.55 * a + 0.45 * np.stack([m, m], 1)
        a = a * [np.cos((q.pan + 1) * np.pi / 4) * 1.41, np.sin((q.pan + 1) * np.pi / 4) * 1.41]
        if q.dark:
            a = shape(a, None, q.dark * 1.7, 1)
        dry += a * (1 - 0.6 * q.hall)
        wet += a * q.hall
    a = dry + conv(wet, hall(room, bright, seed)) * 1.5
    n = int(round(secs * SR))
    if loop:
        out = a[:n].copy()
        rest = a[n:]
        for i in range(0, len(rest), n):                # what still rings at the end is heard at the beginning
            c = rest[i:i + n]
            out[: len(c)] += c
        out = shape(np.vstack([out, out, out]), 32, None)[n:2 * n]
    else:
        out = shape(a, 32, None)
        f = int(2.5 * SR)
        out[-f:] *= np.linspace(1, 0, f)[:, None] ** 2
    out *= 10 ** (loud / 20) / np.sqrt((out ** 2).mean())
    pk = np.abs(out).max()
    if pk > 0.5:                                         # the peaks are rounded, not cut
        out = np.where(np.abs(out) > 0.5, np.sign(out) * (0.5 + 0.42 * np.tanh((np.abs(out) - 0.5) / 0.42)), out)
    return out


# ------------------------------------------------------------------ the theme: (beat, length, note), eight bars of four
THEME = [(0, 3, "A4"), (3, 1, "D5"), (4, 2.5, "F4"), (6.5, 0.5, "E4"), (7, 1, "F4"), (8, 3, "D5"), (11, 1, "Bb4"), (12, 4, "C#5"),
         (16, 3, "A4"), (19, 1, "D5"), (20, 2, "E5"), (22, 1, "D5"), (23, 1, "C5"), (24, 3, "Bb4"), (27, 1, "A4"), (28, 4, "A4")]
CHORDS = [("D2", "A2 D3 F3"), ("Bb1", "F2 Bb2 D3"), ("G1", "D2 G2 Bb2"), ("A1", "E2 A2 C#3"), ("D2", "A2 D3 F3"), ("C2", "G2 C3 E3"), ("Bb1", "F2 Bb2 D3"), ("A1", "E2 A2 D3")]


def theme(q, t0, v=62, up=0, only=None, stretch=1.0):
    for i, (t, d, k) in enumerate(THEME):
        if only is None or i in only:
            q.n(t0 + t * stretch, d * stretch * 0.98, p(k) + up, v + (6 if t % 8 == 0 else 0))


def menu():
    """the front door of the game: the theme, first alone at a piano, then the cello and the strings, then the piano again with something wrong under it"""
    pi, st, ce, ch, ba, bx = Part(PIANO, 0, -0.1, 0.38, 3600), Part(SLOW, -7, 0.1, 0.5, 2600), Part(CELLO, -4, 0.25, 0.42, 3000), Part(CHOIR, -13, 0, 0.7, 1800), Part(BASS, -7, 0.1, 0.3, 900), Part(BOX, -17, -0.4, 0.75, 2600)
    for r in range(3):
        for b in range(8):
            t, (lo, up) = (r * 8 + b) * 4, CHORDS[b]
            u = ps(up)
            v = (46, 52, 42)[r]
            pi.n(t, 4, p(lo), v + 6)
            for i, k in enumerate([u[0], u[1], u[2], u[1], u[2] + 12 if r == 1 else u[2], u[1]]):
                pi.n(t + 0.5 + i * 0.5, 1.6, k, v - 8 + (4 if i == 2 else 0))
            if r > 0:
                st.n(t, 4.1, [k + 12 for k in u], 58 if r == 1 else 44)
                st.swell(t, 4, 50, 78, 54)
                ba.n(t, 4, p(lo) + 12 if p(lo) < 28 else p(lo), 52)
            if r == 1:
                ch.n(t, 4.1, [u[1] + 12, u[2] + 12], 44)
    theme(pi, 0, 60)
    theme(ce, 32, 74, -12)
    ce.swell(32, 32, 62, 96, 62)
    theme(pi, 32, 44, 0, (0, 1, 4, 8, 9, 10))
    theme(pi, 64, 52, 0, (0, 1, 2, 5, 6, 7, 8, 9, 13, 15))
    theme(bx, 66, 40, 0, (0, 1, 5, 8, 9))
    ba.n(88, 8, "Bb1", 46).n(90, 6, "A1", 40)
    return [pi, st, ce, ch, ba, bx], 63, 96, True


def town():
    """an ordinary Friday evening in autumn: warm, a little tired, nothing wrong yet - except one note at the very end of the round"""
    pi, ha, st, cl, ba, w = Part(PIANO, -1, -0.15, 0.34, 3400), Part(HARP, -9, 0.35, 0.45, 3000), Part(SLOW, -10, 0.1, 0.5, 2300), Part(CLAR, -11, -0.25, 0.5, 2200), Part(BASS, -9, 0, 0.25, 800), Part(WARM, -17, 0, 0.5, 1500)
    prog = ["F2 C3 F3 A3", "D2 A2 D3 F3", "Bb1 F2 Bb2 D3", "C2 G2 C3 E3", "F2 C3 F3 A3", "A1 E2 A2 C3", "Bb1 F2 Bb2 D3", "C2 G2 Bb2 E3"]
    mel = [(0, 1.5, "C5"), (1.5, .5, "A4"), (2, 2, "F4"), (4, 1.5, "A4"), (5.5, .5, "G4"), (6, 2, "F4"), (8, 2, "D4"), (10, 1, "F4"), (11, 1, "G4"), (12, 4, "G4"),
           (16, 1.5, "C5"), (17.5, .5, "A4"), (18, 2, "F4"), (20, 1.5, "E4"), (21.5, .5, "G4"), (22, 2, "A4"), (24, 2, "Bb4"), (26, 1, "A4"), (27, 1, "F4"), (28, 4, "G4")]
    for r in range(3):
        for b, c in enumerate(prog):
            t, u = (r * 8 + b) * 4, ps(c)
            ba.n(t, 3.8, u[0], 46)
            pi.n(t, 3.5, u[1], 44)
            for i, k in enumerate((u[2], u[3], u[2] + 12, u[3])):
                (pi if r != 1 else ha).n(t + 0.5 + i * 0.75, 2, k, 40)
            if r:
                st.n(t, 4.1, [u[1] + 12, u[2] + 12, u[3] + 12], 46)
                st.swell(t, 4, 60, 84, 62)
            w.n(t, 4.1, u[1:], 40)
    for t, d, k in mel:
        pi.n(t, d, k, 56)
        cl.n(32 + t, d * 0.97, k, 52)
        if t >= 16:
            pi.n(64 + t, d, k, 50)
        elif t < 8:
            pi.n(64 + t + 0.5, d, p(k) - 12, 44)
    cl.swell(32, 32, 70, 96, 64)
    ba.n(92, 4, "Db2", 30)
    return [pi, ha, st, cl, ba, w], 70, 96, True


def veil():
    """the town in the mist: hardly any music. A low D that never quite holds still, strings that lean on each other a semitone apart, and now and then a few notes of the theme from a piano somewhere"""
    ba, ce, tr, st, ch, pi, ti = Part(BASS, -2, 0, 0.35, 700), Part(CELLO, -7, 0.3, 0.55, 1200), Part(TREM, -12, -0.4, 0.65, 1700), Part(SLOW, -9, 0.2, 0.65, 1500), Part(OOH, -12, 0, 0.85, 1300), Part(PIANO, -5, -0.2, 0.75, 1900), Part(TIMP, -12, 0.1, 0.8, 700)
    for t, k, d in ((0, "D1 D2", 17), (16, "D1 Eb2", 9), (24, "D1 D2", 17), (40, "C2 G2", 9), (48, "Bb1 F2", 13), (60, "A1 E2", 9), (68, "D1 D2", 13), (80, "D1 D2", 16)):
        ba.n(t, d, k, 54)
        ba.swell(t, d, 50, 96, 50)
    for t, d, a, b in ((4, 10, "F3", "E3"), (18, 9, "Eb3", "D3"), (34, 10, "A3", "G#3"), (50, 10, "D3", "C#3"), (66, 11, "Bb3", "A3"), (82, 10, "F3", "E3")):
        st.n(t, d, a, 50)
        st.n(t + d * 0.45, d * 0.8, b, 50)
        st.swell(t, d * 1.25, 14, 92, 10)
    for t, d, k in ((12, 8, "D4 Eb4"), (42, 8, "C4 Db4"), (74, 8, "A3 Bb3 E4")):
        tr.n(t, d, k, 46)
        tr.swell(t, d, 6, 84, 4)
    for t, d, k in ((26, 10, "D4 F4"), (58, 10, "C#4 E4"), (86, 8, "D4")):
        ch.n(t, d, k, 44)
        ch.swell(t, d, 6, 88, 4)
    for t, k, v in ((8, "A4", 38), (11, "D5", 34), (12.6, "F4", 36), (30, "A3", 34), (33, "D4", 32), (46, "D5", 32), (49, "Bb4", 32), (51, "C#5", 34), (64, "A4", 36), (67, "D5", 30), (70, "Eb4", 34), (90, "F4", 30), (92, "E4", 30)):
        pi.n(t, 5, k, v, 0.03)
    for t in (22, 23.1, 56, 78, 79.1):
        ti.n(t, 3, "D2", 34)
    for t, d in ((36, 6), (62, 6)):
        ce.n(t, d, "D2", 46)
        ce.swell(t, d, 10, 84, 8)
    return [ba, ce, tr, st, ch, pi, ti], 50, 96, True


def shelter():
    """behind a shut door: the theme at half its pace, warm, close, nobody else in the room"""
    pi, st, ce, w = Part(PIANO, 0, -0.1, 0.3, 2600), Part(SLOW, -11, 0.2, 0.5, 1800), Part(CELLO, -9, 0.3, 0.45, 1900), Part(WARM, -15, 0, 0.45, 1200)
    prog = ["D2 A2 F3", "Bb1 F2 D3", "F2 C3 A3", "C2 G2 E3", "G1 D2 Bb2", "D2 A2 F3", "E2 Bb2 G3", "A1 E2 C#3"]
    for r in range(2):
        for b, c in enumerate(prog):
            t, u = (r * 8 + b) * 4, ps(c)
            pi.n(t, 3.9, u[0], 44).n(t + 1, 3, u[1], 38).n(t + 2, 2, u[2], 40)
            w.n(t, 4.1, [k + 12 if k < 45 else k for k in u], 40)
            if r:
                st.n(t, 4.1, [u[1] + 12, u[2] + 12], 42)
                st.swell(t, 4, 54, 78, 54)
    for t, d, k in ((0, 2, "A4"), (3, 1, "D5"), (4, 3, "F4"), (8, 2, "A4"), (11, 1, "C5"), (12, 3, "G4"), (16, 2, "Bb4"), (19, 1, "A4"), (20, 3, "F4"), (24, 2, "G4"), (27, 1, "F4"), (28, 4, "E4")):
        pi.n(t, d + 0.5, k, 50)
        if t < 16:
            ce.n(32 + t, d, p(k) - 12, 56)
        else:
            pi.n(32 + t, d + 0.5, k, 44)
    ce.swell(32, 16, 60, 96, 40)
    return [pi, st, ce, w], 58, 64, True


def colossus():
    """the thing that is taller than the houses: steps far apart, brass that climbs by semitones, voices, and then only the steps"""
    ta, ti, tb, tr, ho, ch, st, ba = Part(TAIKO, 1, 0, 0.55, 1600), Part(TIMP, -2, 0.1, 0.5, 1500), Part(TUBA, -4, 0.15, 0.4, 1100), Part(TROMB, -7, 0.25, 0.45, 1500), Part(HORN, -6, -0.3, 0.55, 1500), Part(CHOIR, -5, 0, 0.7, 2200), Part(TREM, -8, -0.1, 0.5, 2200), Part(BASS, -2, 0, 0.3, 800)
    for i, v in enumerate((60, 74, 90, 104, 118, 122, 120, 96, 72, 52)):
        ta.n(i * 4, 3, "C2", v, 0.0)
        ti.n(i * 4, 3, "D2", v - 6, 0.0)
        if i in (3, 4, 5, 6):
            ta.n(i * 4 + 3.5, 0.5, "C2", v - 40, 0.0)
    ba.n(0, 41, "D1 D2", 90).swell(0, 40, 40, 124, 20)
    for t, d, k in ((8, 4, "D2"), (12, 4, "Eb2"), (16, 4, "F2"), (20, 4, "F#2"), (24, 7, "D2")):
        tb.n(t, d, k, 92)
        tr.n(t, d, p(k) + 12, 88)
        ho.n(t, d, [p(k) + 12, p(k) + 19 if t != 20 else p(k) + 18], 88)
    for q in (tb, tr, ho):
        q.swell(8, 14, 40, 122).swell(22, 9, 122, 6)
    for t, d, k in ((10, 6, "D4 F4"), (16, 4, "C4 F4 A4"), (20, 4, "C4 F#4 A4"), (24, 10, "D4 F4 A4 Bb4")):
        ch.n(t, d, k, 90)
        st.n(t, d, [x - 12 for x in ps(k)] + ps(k)[:1], 84)
    for q in (ch, st):
        q.swell(10, 14, 20, 124).swell(24, 10, 120, 2)
    return [ta, ti, tb, tr, ho, ch, st, ba], 56, 40, False


def explore():
    """out there with something about: a heart under a held breath"""
    ta, ba, st, tr, ce = Part(TAIKO, -9, 0, 0.45, 500), Part(BASS, -2, 0, 0.35, 700), Part(SLOW, -9, 0.2, 0.6, 1300), Part(TREM, -11, -0.3, 0.6, 1500), Part(CELLO, -8, 0.3, 0.5, 1200)
    for b in range(16):
        ta.n(b * 4, 1, "A1", 56 if b % 2 == 0 else 44).n(b * 4 + 0.7, 1, "A1", 36)
    for t, k in ((0, "D1 D2"), (16, "D1 D2"), (32, "Eb2 Bb1"), (48, "D1 D2")):
        ba.n(t, 16.5, k, 60)
        ba.swell(t, 16, 60, 100, 60)
    for t, a, b in ((6, "D3", "Eb3"), (22, "F3", "E3"), (38, "Bb2", "A2"), (52, "D3", "C#3")):
        st.n(t, 9, a, 56).n(t + 3, 7, b, 56)
        st.swell(t, 10, 8, 100, 6)
    for t, k in ((14, "A3 Bb3"), (46, "G3 Ab3")):
        tr.n(t, 7, k, 56)
        tr.swell(t, 7, 4, 96, 4)
    for t, k in ((30, "D2"), (31, "Eb2"), (60, "D2"), (61, "C#2")):
        ce.n(t, 1.4, k, 64)
    return [ta, ba, st, tr, ce], 60, 64, True


def nearby():
    """it is close and has not seen you"""
    ba, tr, ce, vi = Part(BASS, -3, 0, 0.3, 600), Part(TREM, -7, -0.25, 0.5, 1500), Part(CELLO, -5, 0.3, 0.45, 1100), Part(VIOLA, -9, 0.1, 0.55, 1300)
    ba.n(0, 32.5, "C#1 C#2", 62)
    for t in range(0, 32, 8):
        ce.n(t, 4, "C#2", 60).n(t + 4, 4, "D2" if t % 16 == 0 else "C2", 60)
        ce.swell(t, 8, 40, 108, 40)
        tr.n(t, 8.2, "G#3 A3" if t % 16 == 0 else "G3 A3", 56)
        tr.swell(t, 8, 26, 82, 26)
        vi.n(t + 5, 3, "E3" if t % 16 == 0 else "Eb3", 54)
        vi.swell(t + 5, 3, 10, 96, 8)
    return [ba, tr, ce, vi], 60, 32, True


def search():
    """it has lost you and is looking: careful feet, four notes round and round"""
    pz, ba, st, ta, ce = Part(PIZZ, -3, 0.15, 0.4, 1500), Part(BASS, -6, 0, 0.3, 600), Part(SLOW, -10, -0.2, 0.6, 1300), Part(TAIKO, -11, 0, 0.5, 500), Part(CELLO, -7, 0.3, 0.45, 1300)
    for b in range(16):
        r = ps(("D2", "D2", "Eb2", "D2", "D2", "F2", "E2", "Eb2")[b % 8])[0]
        for i, k in enumerate((0, 7, 8, 7)):
            if not (b % 4 == 3 and i > 1):
                pz.n(b * 4 + i, 0.7, r + k, 58 - i * 5)
        ta.n(b * 4, 1, "A1", 42)
        if b % 2 == 0:
            ba.n(b * 4, 8.2, r - 12 if r > 38 else r, 52)
    for t, a, b in ((8, "A3", "Bb3"), (24, "Ab3", "G3"), (40, "A3", "C4"), (54, "Bb3", "A3")):
        st.n(t, 6, a, 50).n(t + 3, 5, b, 50)
        st.swell(t, 8, 6, 98, 6)
    for t in (14, 30, 46):
        ce.n(t, 0.4, "D3 Eb3", 74).n(t + 1, 0.8, "D3", 66)
    return [pz, ba, st, ta, ce], 80, 64, True


def _run(bpm, bars, cell, roots, brass, push, seed=3):
    """a chase: low strings that never stop, drums under them, brass that closes in"""
    lo, up, ta, ti, tr, ho, tm, ba = Part(STR, 0, 0.25, 0.22, 2200, seed), Part(STR, -5, -0.3, 0.28, 2600, seed + 1), Part(TAIKO, 0, 0, 0.3, 1800, seed), Part(TIMP, -6, 0.15, 0.35, 1500, seed), Part(TROMB, -5, 0.3, 0.35, 1700, seed), Part(HORN, -6, -0.3, 0.4, 1700, seed), Part(TREM, -9, 0, 0.45, 2000, seed), Part(BASS, -3, 0, 0.2, 900, seed)
    for b in range(bars):
        r = p(roots[b % len(roots)])
        full = b >= bars // 2
        for i, k in enumerate(cell):
            if k is None:
                continue
            t = b * 4 + i * 4 / len(cell)
            hit = i % 4 == 0
            lo.n(t, 0.24, r + k, 104 if hit else 82, 0.006)
            ba.n(t, 0.24, r - 12 + k if r + k > 40 else r + k, 90 if hit else 62, 0.006)
            if full:
                up.n(t, 0.2, r + 12 + k, 92 if hit else 70, 0.006)
        for t, v in push:
            ta.n(b * 4 + t, 0.6, "C2", v, 0.004)
        ti.n(b * 4, 0.8, max(r, 36), 92, 0.004)
        if b % 2 == 1:
            ti.n(b * 4 + 3, 0.4, max(r, 36), 70).n(b * 4 + 3.5, 0.4, max(r, 36), 84)
        for t, d, k in brass.get(b, ()):
            tr.n(b * 4 + t, d, k, 100)
            ho.n(b * 4 + t, d, [x + 12 for x in ps(k)], 92)
        if full:
            tm.n(b * 4, 4.1, [r + 24, r + 25], 80)
    tm.swell(bars * 2, bars * 2 - 1, 30, 116)
    return [lo, up, ta, ti, tr, ho, tm, ba], bpm, bars * 4, True


PUSH_A = ((0, 112), (0.75, 70), (1.5, 88), (2, 104), (2.75, 66), (3.25, 78), (3.5, 86))


def hound():
    return _run(148, 16, (0, 0, 12, 0, 0, 10, 0, 8, 0, 0, 12, 0, 1, 0, 3, 1), ("D2", "D2", "Eb2", "D2", "F2", "E2", "Eb2", "C#2"),
                {3: ((0, 1.5, "Eb3 A3"),), 7: ((2, 2, "C#3 G3"),), 11: ((0, 3, "Eb3 A3"),), 13: ((0, 3, "E3 Bb3"),), 15: ((0, 1, "C#3 G3"), (2, 1.8, "D3 Ab3"))}, PUSH_A)


def skitter():
    return _run(156, 12, (0, 1, 0, None, 6, 5, 0, 1, None, 0, 1, 3, 1, 0), ("E2", "E2", "F2", "E2", "G2", "F#2"),
                {5: ((0, 2, "F3 B3"),), 9: ((0, 1, "F3 B3"), (2, 1, "F#3 C4")), 11: ((0, 3, "E3 Bb3"),)}, ((0, 104), (1.14, 72), (2, 92), (2.86, 70), (3.43, 82)), 9)


def spider_run():
    return _run(164, 16, (0, 0, 7, 0, 0, 8, 0, 0, 7, 0, 3, 1), ("C2", "C2", "Db2", "C2", "Eb2", "D2", "Db2", "B1"),
                {3: ((0, 2, "Db3 G3"),), 7: ((0, 3, "B2 F3"),), 11: ((0, 2, "Db3 G3"),), 14: ((0, 3, "D3 Ab3"),), 15: ((0, 3, "Eb3 A3"),)}, ((0, 112), (1.33, 74), (2, 98), (2.67, 72), (3.33, 84)), 13)


def crab():
    """heavy and slow and it does not stop"""
    return _run(100, 12, (0, None, 0, None, 1, None, 0, None, 0, None, 0, None, 6, 5, 3, 1), ("C2", "C2", "Db2", "C2", "Eb2", "Db2"),
                {1: ((0, 3.5, "C2 G2"),), 3: ((0, 3.5, "C2 Gb2"),), 5: ((0, 3.5, "Db2 Ab2"),), 7: ((0, 3.5, "C2 G2"),), 9: ((0, 3.5, "C2 Gb2"),), 10: ((0, 3.5, "Eb2 A2"),), 11: ((0, 3.5, "Db2 G2"),)},
                ((0, 122), (1, 60), (2, 110), (3.5, 74)), 17)


def grabbed():
    lo, ta, tm, tr = Part(STR, 0, 0.2, 0.2, 2200), Part(TAIKO, 0, 0, 0.25, 1800), Part(TREM, -5, 0, 0.35, 2300), Part(TROMB, -7, 0.2, 0.3, 1500)
    for i in range(64):
        lo.n(i * 0.25, 0.2, p("D2") + (0, 0, 1, 0, 6, 5, 1, 0)[i % 8], 108 if i % 4 == 0 else 84, 0.004)
        if i % 2 == 0:
            ta.n(i * 0.25, 0.4, "C2", 116 if i % 8 == 0 else 78, 0.004)
    tm.n(0, 16.1, "D3 Eb3 A3 Bb3", 96)
    for t in (0, 4, 8, 12):
        tr.n(t, 2, "D2 Ab2", 96)
    return [lo, ta, tm, tr], 160, 16, True


def grab_sting():
    a = [Part(STR, 0, 0, 0.35, 2600), Part(TROMB, -3, 0.2, 0.35, 1900), Part(TAIKO, 2, 0, 0.35, 1800), Part(TREM, -5, 0, 0.45, 2200)]
    a[0].n(0, 0.7, "D2 Eb2 A2 D3 Eb3 Ab3", 122, 0)
    a[1].n(0, 0.9, "D2 Ab2 Eb3", 118, 0)
    a[2].n(0, 1, "C2 A1", 124, 0)
    a[3].n(0, 1.6, "Eb3 A3 D4", 108, 0).swell(0, 1.6, 124, 10)
    return a, 60, 2, False


def escape():
    """out of its grip: it lets the air back in"""
    st, pi, ta, ba = Part(SLOW, -2, 0.1, 0.5, 1900), Part(PIANO, -2, -0.1, 0.5, 2400), Part(TAIKO, -3, 0, 0.5, 900), Part(BASS, -4, 0, 0.3, 700)
    ta.n(0, 1, "C2", 100)
    st.n(0, 2.5, "Bb2 D3 G3", 80).n(2.3, 5, "A2 D3 F3", 66).swell(0, 7, 116, 30)
    ba.n(0, 2.4, "G1", 76).n(2.3, 5, "D2", 64)
    pi.n(2.4, 4, "A4", 46).n(4, 3, "D5", 38)
    return [st, pi, ta, ba], 60, 5, False


def danger_ends():
    st, pi, ce, ba = Part(SLOW, -3, 0.1, 0.55, 1700), Part(PIANO, -2, -0.1, 0.55, 2300), Part(CELLO, -6, 0.3, 0.5, 1700), Part(BASS, -5, 0, 0.3, 700)
    for t, k, b in ((0, "D3 F3 Bb3", "Bb1"), (4, "D3 G3 Bb3", "G1"), (8, "D3 F3 A3", "D2")):
        st.n(t, 4.3 if t < 8 else 5, k, 62)
        ba.n(t, 4.2, b, 56)
    st.swell(0, 13, 100, 20)
    for t, d, k in ((1, 2, "D5"), (3, 1, "Bb4"), (5, 2, "A4"), (7, 1, "G4"), (8.5, 4, "F4")):
        pi.n(t, d + 1, k, 44)
    ce.n(8, 5, "D3", 54).swell(8, 5, 70, 10)
    return [st, pi, ce, ba], 60, 12, False


# name: (piece, the piece it took the place of); its level is LOUD or that piece's own
SET = {"menu": menu, "town": town, "veil": veil, "shelter": shelter, "colossus": colossus, "explore": explore, "nearby": nearby, "search": search, "hound": hound, "skitter": skitter,
       "spider_run": spider_run, "crab": crab, "grabbed": grabbed, "grab_sting": grab_sting, "escape": escape, "danger_ends": danger_ends}
LOUD = {"menu": -19, "town": -20.5, "veil": -21, "shelter": -20.5, "colossus": -19, "explore": -22, "nearby": -18, "search": -21, "hound": -15, "skitter": -15.5, "spider_run": -15, "crab": -14.5, "grabbed": -15,
        "grab_sting": -15, "escape": -18, "danger_ends": -23}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or SET:
        parts, bpm, beats, loop = SET[name]()
        a = mix(parts, bpm, beats, loop, LOUD[name], tail=7.0 if loop else 4.0)
        raw = (np.clip(a, -0.99, 0.99) * 32767).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], input=raw, check=True)
        third = len(a) // 3
        F = np.abs(np.fft.rfft(a.mean(1))) ** 2
        f = np.fft.rfftfreq(len(a), 1 / SR)
        print("%-12s %5.1f s  peak %.2f  rms by thirds %s dB  centre %4.0f Hz  over 3 kHz %.2f%%  seam %.3f" % (name, len(a) / SR, np.abs(a).max(), [round(float(20 * np.log10(np.sqrt((a[i * third:(i + 1) * third] ** 2).mean()) + 1e-9)), 1) for i in range(3)],
              (F * f).sum() / F.sum(), 100 * F[f > 3000].sum() / F.sum(), np.abs(a[0] - a[-1]).max() if loop else 0))


if __name__ == "__main__":
    main()
