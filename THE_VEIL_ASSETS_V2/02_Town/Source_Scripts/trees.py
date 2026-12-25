"""The trees of Greyhaven and the town bench, made anew (2026-12-25).

    python3 trees.py [--look]      (numpy, Pillow; --look prints the silhouettes as text)

A tree is one thing from the root to the last leaf: a trunk that tapers and leans a little, limbs that grow out of it, twigs out of the limbs,
and leaf cards that sit ON the twigs. Every vertex carries what the wind does to it (COLOR_0, read by game/world/tree_sway.gdshader):
  r  how far out on its branch it is (0 at the trunk, 1 at the tip): wood and leaves at the same spot have the same value, so they never part
  g  the beat of that branch (every limb has its own; what grows on it shares it)
  a  how free the leaf edge is (0 where the card sits on the twig)
How far the whole tree bends comes from the height alone and is the same for wood and leaves.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from veil_mesh.gltf import GLBWriter, res_of  # noqa: E402
from veil_mesh.kit import model, col_box, col_cyl  # noqa: E402
from veil_mesh.materials import MATS, TOWN, TOWN_MAT_SPECS, m01, mt, town_tres  # noqa: E402
from veil_mesh.mesh import MB  # noqa: E402

for n, a, dbl in (("LeafCards", "MASK", True), ("PineCards", "MASK", True)):
    TOWN_MAT_SPECS[n] = (n, 1.0, a, dbl, False, 0.95, 0.0, {})
BARK = m01("Grnd_TreeBark")
UP = np.array([0.0, 1.0, 0.0])


def unit(v):
    v = np.asarray(v, float)
    return v / (np.linalg.norm(v) + 1e-9)


# ------------------------------------------------------------------ textures
HEDGE = [(17, 32, 26), (25, 48, 31), (36, 67, 38), (51, 89, 46), (71, 111, 55), (95, 133, 68)]
DRY = [(43, 32, 24), (62, 42, 29), (87, 60, 40), (112, 80, 52), (135, 104, 64), (156, 124, 78)]
PINE = [(15, 29, 26), (21, 42, 34), (29, 58, 43), (40, 76, 53), (54, 95, 64), (74, 115, 73)]
WOOD = [(32, 28, 25), (48, 43, 38), (67, 59, 51)]


def leaf_cards():
    """2 x 2 sprays of leaves on their twigs, 128 px each; the twig comes in at the bottom middle. The last one is half dead."""
    S = 128
    img = np.zeros((S * 2, S * 2, 4), np.uint8)
    rng = np.random.default_rng(71)
    for q in range(4):
        ox, oy = (q % 2) * S, (q // 2) * S
        cell = np.zeros((S, S, 4), np.uint8)

        def px(x, y, c):
            if 1 <= x < S - 1 and 1 <= y < S - 1:
                cell[int(y), int(x)] = (*c, 255)

        ends = []

        def twig(x, y, a, length, w, depth):
            for s in range(int(length)):
                a2 = a + 0.25 * math.sin(s * 0.09 + q + depth)
                x += math.sin(a2)
                y -= math.cos(a2)
                for k in range(w):
                    px(x + k, y, WOOD[1 + (s + k) % 2])
                if s % 5 == 0 and (depth > 0 or s > 12):
                    ends.append((x, y))
            ends.append((x, y))
            if depth < 2:
                for k in (-1, 1, 0):
                    twig(x, y, a + k * rng.uniform(0.45, 0.85), length * rng.uniform(0.5, 0.72), max(1, w - 1), depth + 1)
        twig(S / 2, S - 2, rng.uniform(-0.1, 0.1), 44, 3, 0)
        for k, (yy, side) in enumerate(((S - 30, -1), (S - 40, 1), (S - 22, 1))):
            twig(S / 2, yy, side * rng.uniform(0.9, 1.2), 26, 2, 1)
        leaves = []
        for (x, y) in ends:
            for _ in range(7):
                lx, ly = x + rng.normal(0, 7.5), y + rng.normal(0, 7.5)
                if (lx - S / 2) ** 2 + (ly - S * 0.46) ** 2 < (S * 0.47) ** 2:
                    leaves.append((ly + rng.normal(0, 6), lx, ly))
        leaves.sort(key=lambda t: -t[0])                                # the lower ones lie behind
        n = len(leaves)
        for i, (_, lx, ly) in enumerate(leaves):
            pal = DRY if q == 3 and rng.random() < 0.55 else HEDGE
            lv = 1 + 3.0 * i / n + rng.normal(0, 0.55)                   # lighter towards the top and the front
            a = rng.uniform(0, 2 * math.pi)
            L, W = rng.uniform(4.2, 6.2), rng.uniform(1.8, 2.7)
            ca, sa = math.cos(a), math.sin(a)
            for yy in range(-7, 8):
                for xx in range(-7, 8):
                    u, v = xx * ca + yy * sa, -xx * sa + yy * ca
                    if (u / L) ** 2 + (v / (W * (1 - 0.35 * u / L))) ** 2 <= 1:
                        l2 = lv + (0.9 if v < -0.3 else 0) - (0.9 if abs(v) < 0.6 else 0)
                        px(lx + xx, ly + yy, pal[int(np.clip(round(l2), 0, 5))])
        img[oy:oy + S, ox:ox + S] = cell
    return Image.fromarray(img, "RGBA")


def pine_cards():
    """Two boughs side by side, 128 x 256 each: the stem comes in at the bottom, side twigs with needles hang from it."""
    W, H = 128, 256
    img = np.zeros((H, W * 2, 4), np.uint8)
    rng = np.random.default_rng(83)
    for q in range(2):
        cell = np.zeros((H, W, 4), np.uint8)

        def px(x, y, c):
            if 1 <= x < W - 1 and 1 <= y < H - 1:
                cell[int(y), int(x)] = (*c, 255)

        def needles(x, y, a, lv):
            for side in (-1, 1):
                b = a + side * rng.uniform(0.45, 0.95)
                L = rng.uniform(6, 11)
                for s in range(int(L)):
                    px(x + math.sin(b) * s, y - math.cos(b) * s, PINE[int(np.clip(round(lv + (1 if s > L * 0.6 else 0)), 0, 5))])
        twigs = []
        for y in range(H - 14, 14, -9):
            t = (H - y) / H
            reach = (W * 0.47) * math.sin(math.pi * min(1.0, 0.16 + t * 0.92)) ** 0.75
            for side in (-1, 1):
                twigs.append((y + rng.integers(-3, 4), side, max(8.0, reach * rng.uniform(0.75, 1.05))))
        rng.shuffle(twigs)
        for i, (y, side, reach) in enumerate(twigs):
            y, side, reach = float(y), float(side), float(reach)
            x = W / 2
            a = side * rng.uniform(0.95, 1.2)
            lv0 = 1.2 + 2.2 * i / len(twigs)
            for s in range(int(reach)):
                x += math.sin(a)
                y -= math.cos(a) * (1 - 0.5 * s / reach)
                px(x, y, WOOD[1])
                if s % 2 == 0:
                    needles(x, y, a, lv0 + rng.normal(0, 0.5))
        for y in range(H - 1, 8, -1):
            for k in (-1, 0, 1):
                if abs(k) <= (y / H) * 1.6:
                    px(W / 2 + k, y, WOOD[1 + (y // 3 + k) % 2])
            if y < H * 0.9 and y % 3 == 0:
                needles(W / 2, y, 0.0, 3.0 + rng.normal(0, 0.5))
        img[:, q * W:(q + 1) * W] = cell
    return Image.fromarray(img, "RGBA")


# ------------------------------------------------------------------ building
class Tree:
    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.mb = MB()

    def _add(self, mat, P, N, UV, C, I):
        g = self.mb._g(mat)
        g.setdefault("c", [])
        base = len(g["p"])
        g["p"] += [tuple(map(float, p)) for p in P]
        g["n"] += [tuple(map(float, unit(n))) for n in N]
        g["uv"] += [tuple(map(float, u)) for u in UV]
        g["c"] += [tuple(map(float, c)) for c in C]
        g["i"] += [base + int(i) for i in I]

    def wood(self, pts, radii, sides, reach=(0.0, 0.0), beat=0.0, mat=None, flare=0.0):
        """A round piece along `pts`, one ring at each. reach: COLOR.r at its start and end."""
        pts = [np.asarray(p, float) for p in pts]
        P, N, UV, C, I = [], [], [], [], []
        side = unit(np.cross(pts[1] - pts[0], [0.31, 0.12, 0.94]))
        run = 0.0
        for k, p in enumerate(pts):
            d = unit((pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]))
            side = unit(side - d * np.dot(side, d))
            other = np.cross(d, side)
            if k:
                run += np.linalg.norm(p - pts[k - 1])
            t = k / (len(pts) - 1)
            for s in range(sides + 1):
                a = 2 * math.pi * s / sides
                o = side * math.cos(a) + other * math.sin(a)
                r = radii[k]
                if flare and k == 0:                                     # the roots run out into the ground
                    r *= 1.0 + flare * (0.55 + 0.45 * math.cos(a * 3 + 0.7))
                P.append(p + o * r)
                N.append(o)
                UV.append((s / sides * max(1, round(radii[0] * 6)), -run * 0.8))
                C.append((reach[0] + (reach[1] - reach[0]) * t, beat, 0, 0))
        for k in range(len(pts) - 1):
            for s in range(sides):
                a, b = k * (sides + 1) + s, k * (sides + 1) + s + 1
                c, d = a + sides + 1, b + sides + 1
                I += [a, c, b, b, c, d]
        # winding: outward
        a, b, c = (np.asarray(P[i]) for i in I[:3])
        if np.dot(np.cross(b - a, c - a), N[I[0]]) < 0:
            I = [i for t in range(0, len(I), 3) for i in (I[t], I[t + 2], I[t + 1])]
        self._add(mat or BARK, P, N, UV, C, I)

    def spray(self, at, along, size, heart, reach, beat, cards=2, dead=False):
        """Leaves at a twig's end: crossed cards that all start at the twig, facing out from the heart of the crown for the light."""
        r = self.rng
        along = unit(along)
        turn = r.uniform(0, math.pi)
        for k in range(cards):
            q = 3 if dead else int(r.integers(0, 3))
            x = unit(np.cross(along, unit(r.normal(0, 1, 3))))
            z = np.cross(along, x)
            a = turn + math.pi * k / cards
            across = x * math.cos(a) + z * math.sin(a)
            tilt = unit(along + (UP * 0.15 + r.normal(0, 0.22, 3)))
            w, h = size * r.uniform(0.92, 1.1), size * r.uniform(0.92, 1.1)
            b = np.asarray(at) - tilt * h * 0.22
            P = [b - across * w / 2, b + across * w / 2, b + across * w / 2 + tilt * h, b - across * w / 2 + tilt * h]
            u0, v0 = (q % 2) * 0.5, (q // 2) * 0.5
            e = 0.5 / 256
            UV = [(u0 + e, v0 + 0.5 - e), (u0 + 0.5 - e, v0 + 0.5 - e), (u0 + 0.5 - e, v0 + e), (u0 + e, v0 + e)]
            N = [unit(np.asarray(p) - heart) + UP * 0.35 for p in P]
            self._add(mt("LeafCards"), P, N, UV, [(reach, beat, 0, 0), (reach, beat, 0, 0), (reach, beat, 0, 1), (reach, beat, 0, 1)], [0, 1, 2, 0, 2, 3])

    def bough(self, root, yaw, length, width, slope, beat, q):
        """A pine's bough: a bent card from the trunk outwards and down, its middle raised so that it is never seen edge on."""
        out = np.array([math.cos(yaw), 0, math.sin(yaw)])
        across = np.array([-math.sin(yaw), 0, math.cos(yaw)])
        P, N, UV, C = [], [], [], []
        for k, t in enumerate((0.0, 0.5, 1.0)):
            drop = -slope * length * (t * 0.8 + 0.35 * t * t)
            c = np.asarray(root) + out * length * t + UP * drop
            half = width * (0.36, 0.5, 0.24)[k]
            for s in (-1, 0, 1):
                P.append(c + across * half * s - UP * half * 0.62 * abs(s))
                N.append(out * 0.75 + UP * 0.8 + across * s * 0.5)
                UV.append(((q + 0.5 + s * (0.36, 0.5, 0.3)[k]) * 0.5, 1.0 - t * 0.985))
                C.append((t, beat, 0, 0.6 * t + 0.4 * abs(s) * t))
        I = []
        for k in range(2):
            for s in range(2):
                a = k * 3 + s
                I += [a, a + 1, a + 4, a, a + 4, a + 3]
        self._add(mt("PineCards"), P, N, UV, C, I)


def bent(p, d, length, n, rng, up=0.25, wild=0.12):
    """A line that grows from p along d and turns up a little as it goes."""
    out = [np.asarray(p, float)]
    d = unit(d)
    for _ in range(n):
        d = unit(d + UP * up / n + rng.normal(0, wild, 3))
        out.append(out[-1] + d * length / n)
    return out


def leafy(seed, height, crown0, crown_r, r0, limbs, subs, size, sides, cards, dead=0.0, squat=1.0):
    t = Tree(seed)
    r = t.rng
    lean = r.normal(0, 0.045, 2)
    top = height - size * 0.62
    line = [np.array([lean[0] * y + 0.05 * math.sin(y * 0.9 + seed), y, lean[1] * y + 0.05 * math.cos(y * 0.7)]) - np.array([0, 0.12 if y == 0 else 0, 0])
            for y in np.linspace(0, top, 7)]
    line[0] = np.array([0, -0.12, 0])

    def on(y):
        k = np.clip(y / top * 6, 0, 5.999)
        i = int(k)
        return line[i] + (line[i + 1] - line[i]) * (k - i), r0 * (1.0 - 0.86 * (y / top) ** 0.8)
    t.wood([on(y)[0] if y else line[0] for y in np.linspace(0, top, 7)], [r0 * 1.12] + [on(y)[1] for y in np.linspace(0, top, 7)[1:]], sides, flare=0.75)
    heart = np.array([0, crown0 + (height - crown0) * 0.45, 0])
    turn = r.uniform(0, 6.28)
    for i in range(limbs):
        f = (i + 0.35) / limbs
        y = crown0 + (top - crown0) * f * 0.86
        root, rad = on(y)
        a = turn + i * 2.39996 + r.normal(0, 0.18)
        # the crown: widest a third of the way up
        wide = crown_r * math.sin(math.pi * (0.24 + 0.68 * f)) ** 0.8
        rise = 0.25 + 0.75 * f
        d = np.array([math.cos(a), rise * squat, math.sin(a)])
        beat = float(r.uniform(0, 1))
        L = max(wide - size * 0.35, size * 0.4) * math.hypot(1, rise * squat) * 0.95
        pts = bent(root, d, L, 3, r, up=0.35)
        br = max(rad * 0.52, 0.035)
        t.wood(pts, [br, br * 0.72, br * 0.45, br * 0.16], 4, (0, 1), beat)
        t.spray(pts[-1], pts[-1] - pts[-2], size, heart, 1.0, beat, cards, r.random() < dead)
        for s in range(subs):
            k = 1.15 + 1.45 * (s + r.uniform(0.1, 0.9)) / subs
            i0 = int(k)
            p = pts[i0] + (pts[min(i0 + 1, 3)] - pts[i0]) * (k - i0)
            ax = unit(pts[i0] - pts[i0 - 1])
            sd = unit(np.cross(ax, UP)) * (1 if s % 2 else -1)
            dd = unit(ax * 0.55 + sd * 0.9 + UP * r.uniform(-0.1, 0.7))
            sl = L * r.uniform(0.3, 0.46)
            sp = bent(p, dd, sl, 1, r, up=0.2)
            t.wood(sp, [br * 0.34, br * 0.12], 3, (k / 3, min(1.0, k / 3 + 0.25)), beat)
            t.spray(sp[-1], sp[-1] - sp[0], size * r.uniform(0.8, 1.0), heart, min(1.0, k / 3 + 0.25), beat, cards, r.random() < dead)
    # the leader
    for k in range(3):
        d = unit(np.array([math.cos(turn + k * 2.1) * 0.7, 1.0, math.sin(turn + k * 2.1) * 0.7]))
        t.spray(line[-1] - UP * size * 0.12 * k, d, size * 0.95, heart, 0.35, 0.5, cards, r.random() < dead)
    return t


def tree_small():
    t = leafy(11, 5.1, 1.75, 1.55, 0.115, 7, 2, 1.25, 6, 2)
    return model("VG_Tree_DeciduousSmall", t.mb, col_cyl((0, 0, 0), 0.15, 2.4, 6), "convcolonly")


def tree_large():
    t = leafy(23, 10.2, 3.5, 3.6, 0.33, 10, 3, 2.35, 8, 2, squat=0.9)
    return model("VG_Tree_DeciduousLarge", t.mb, col_cyl((0, 0, 0), 0.36, 3.8, 8), "convcolonly")


def tree_overgrown():
    t = leafy(37, 7.9, 2.5, 3.1, 0.29, 9, 3, 2.05, 7, 2, dead=0.3, squat=0.75)
    r = t.rng
    iv = mt("Ivy")
    for k in range(5):                                                  # ivy up the trunk
        a = k * 2 * math.pi / 5
        o, s = np.array([math.cos(a), 0, math.sin(a)]), np.array([-math.sin(a), 0, math.cos(a)])
        h = r.uniform(1.5, 2.7)
        P = [o * 0.36 - s * 0.24, o * 0.36 + s * 0.24, o * 0.27 + s * 0.2 + UP * h, o * 0.27 - s * 0.2 + UP * h]
        t._add(iv, P, [o] * 4, [(0, h * 0.8), (0.4, h * 0.8), (0.4, 0), (0, 0)], [(0, 0, 0, 0)] * 4, [0, 2, 1, 0, 3, 2])
    return model("VG_Tree_Overgrown", t.mb, col_cyl((0, 0, 0), 0.32, 3.0, 8), "convcolonly")


def tree_pine():
    t = Tree(53)
    r = t.rng
    H = 8.0
    ys = [-0.12, 1.4, 3.4, 5.6, H - 0.15]
    line = [np.array([0.035 * math.sin(y), y, 0.03 * math.cos(y * 1.3)]) for y in ys]
    t.wood(line, [0.2, 0.15, 0.115, 0.07, 0.015], 6, flare=0.6)
    y, k = 1.75, 0
    while y < H - 0.75:
        f = (y - 1.75) / (H - 1.75)
        L = 2.25 * (1 - f) ** 0.82 + 0.28
        n = 6 if f < 0.2 else 5 if f < 0.72 else 4
        a0 = k * 0.9 + r.uniform(0, 0.5)
        for i in range(n):
            a = a0 + 2 * math.pi * i / n + r.normal(0, 0.12)
            l = L * r.uniform(0.84, 1.12)
            t.bough((0.0, y + r.uniform(-0.14, 0.14), 0.0), a, l, l * 0.86 + 0.25, 0.42 + 0.22 * f + r.uniform(-0.06, 0.08), float(r.uniform(0, 1)), i % 2)
        y += 1.02 - 0.34 * f
        k += 1
    for i in range(3):                                                   # the tip
        t.bough((0, H - 0.02, 0), i * 2.094, 0.5, 0.42, 1.25, 0.5, i % 2)
    return model("VG_Tree_Pine", t.mb, col_cyl((0, 0, 0), 0.22, 3.0, 6), "convcolonly")


def tree_dead():
    t = Tree(67)
    r = t.rng
    line = [np.array([0, -0.12, 0]), np.array([0.04, 1.3, 0.03]), np.array([-0.08, 2.7, 0.1]), np.array([0.05, 4.1, 0.02]), np.array([0.22, 5.3, -0.12]), np.array([0.3, 6.3, -0.1])]
    rad = [0.27, 0.215, 0.17, 0.12, 0.07, 0.015]
    t.wood(line, rad, 7, flare=0.8)
    for i in range(9):
        y = 1.9 + i * 0.44
        k = np.searchsorted([p[1] for p in line], y) - 1
        p = line[k] + (line[k + 1] - line[k]) * ((y - line[k][1]) / (line[k + 1][1] - line[k][1]))
        a = i * 2.39996 + r.normal(0, 0.2)
        beat = float(r.uniform(0, 1))
        L = (2.5 - 0.2 * i) * r.uniform(0.7, 1.1)
        if i in (0, 4):
            L = 0.5                                                     # broken off
        br = 0.085 - 0.006 * i
        pts = bent(p, (math.cos(a), 0.55 + 0.07 * i, math.sin(a)), L, 3, r, up=0.45, wild=0.2)
        t.wood(pts, [br, br * 0.7, br * 0.42, br * (0.5 if L < 0.6 else 0.1)], 4, (0, min(1, L / 2)), beat)
        if L < 0.6:
            continue
        for s in range(3):
            m = 1 + s % 2
            q = pts[m] + (pts[m + 1] - pts[m]) * r.uniform(0.1, 0.9)
            d = unit(pts[m + 1] - pts[m]) + unit(np.cross(pts[m + 1] - pts[m], UP)) * (1 if s % 2 else -1) * r.uniform(0.6, 1.0) + UP * r.uniform(0, 0.5)
            tw = bent(q, d, L * r.uniform(0.3, 0.5), 1, r, up=0.3, wild=0.22)
            t.wood(tw, [br * 0.36, 0.004], 3, (m / 3, 1.0), beat)
    return model("VG_Tree_Dead", t.mb, col_cyl((0, 0, 0), 0.26, 3.2, 6), "convcolonly")


def bench():
    """The town's bench: two cast frames (feet, seat rail, a back post that leans back, an arm), four seat boards, three back boards that lie on the posts. Faces -Z."""
    mb = MB()
    BLACK = mt("PaintBlack")
    wood = m01("Furn_WoodLight")

    def bar(x, a, b, w=0.05, th=0.045):
        """A flat bar from a to b (z, y)."""
        a, b = np.array(a, float), np.array(b, float)
        d = (b - a) / np.linalg.norm(b - a)
        n = np.array([-d[1], d[0]]) * w / 2
        q = [a + n, a - n, b - n, b + n]
        P = [np.array([x + s * th / 2, p[1], p[0]]) for s in (-1, 1) for p in q]
        c = sum(P) / 8
        for f in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            v = [P[i] for i in f]
            nn = np.cross(v[1] - v[0], v[2] - v[0])
            if np.dot(nn, sum(v) / 4 - c) < 0:
                v = v[::-1]
                nn = -nn
            mb.quad(BLACK, *v, n=tuple(nn / np.linalg.norm(nn)))

    def board(a, d, w, th):
        """A board across the bench: a = (z, y) of its middle, d = the way its width runs (z, y)."""
        d = np.array(d, float) / np.linalg.norm(d)
        n = np.array([-d[1], d[0]])
        q = [np.array(a) + d * w / 2 * s + n * th / 2 * t for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        L = [np.array([-0.93, p[1], p[0]]) for p in q]
        R = [np.array([0.93, p[1], p[0]]) for p in q]
        c = (sum(L) + sum(R)) / 8
        faces = [(L[i], R[i], R[(i + 1) % 4], L[(i + 1) % 4]) for i in range(4)] + [tuple(L), tuple(R)]
        for v in faces:
            v = list(v)
            nn = np.cross(v[1] - v[0], v[2] - v[0])
            if np.dot(nn, sum(v) / 4 - c) < 0:
                v = v[::-1]
                nn = -nn
            mb.quad(wood, *v, n=tuple(nn / np.linalg.norm(nn)))
    for x in (-0.76, 0.76):
        bar(x, (-0.23, 0.0), (-0.2, 0.42))                               # the front leg, the back leg and post in one line each
        bar(x, (0.26, 0.0), (0.17, 0.44))
        bar(x, (0.165, 0.40), (0.31, 0.90))
        bar(x, (-0.26, 0.415), (0.2, 0.395), 0.045)                      # what the seat lies on
        bar(x, (-0.22, 0.16), (0.24, 0.16), 0.03)                        # the tie between the legs
        bar(x, (-0.21, 0.42), (-0.21, 0.64), 0.04)                       # the arm
        bar(x, (-0.25, 0.645), (0.25, 0.655), 0.04, 0.06)
        for z in (-0.23, 0.26):
            mb.box(BLACK, (x - 0.05, 0.0, z - 0.05), (x + 0.05, 0.02, z + 0.05), skip=())
    for k in range(4):
        z = -0.21 + k * 0.115
        board((z, 0.452 - 0.0435 * (z + 0.26)), (1.0, -0.0435), 0.1, 0.034)
    back = np.array([0.145, 0.5]) / math.hypot(0.145, 0.5)
    front = np.array([-back[1], back[0]])
    for k in range(3):
        m = np.array([0.165, 0.40]) + back * (0.155 + k * 0.145) + front * (0.025 + 0.015)
        board(tuple(m), tuple(back), 0.115, 0.03)
    return model("SP_Bench_Wood", mb, col_box((-0.95, 0, -0.28), (0.95, 0.9, 0.34)), "convcolonly")


# ------------------------------------------------------------------ writing
class Writer(GLBWriter):
    def add_mesh(self, name, mb):
        i = super().add_mesh(name, mb)
        if i is not None:
            for prim, g in zip(self.j["meshes"][i]["primitives"], [g for g in mb.parts.values() if g["i"]]):
                if g.get("c"):
                    prim["attributes"]["COLOR_0"] = self._acc(np.asarray(g["c"], np.float32), 5126, "VEC4", 34962)
        return i


def write(cat, spec):
    path = os.path.join(TOWN, cat, spec["name"] + ".glb")
    used = Writer(path).write({k: v for k, v in spec.items() if k != "meta"})
    # the import settings stay; only which materials it uses
    imp = path + ".import"
    s = open(imp).read()
    a, b = s.index("_subresources="), s.index("gltf/naming_version")
    subs = ",\n".join('"%s": {\n"use_external/enabled": true,\n"use_external/path": "res://THE_VEIL_ASSETS_V2/%s"\n}' % (m, MATS[m]["tres"]) for m in used)
    s = s[:a] + '_subresources={\n"materials": {\n' + subs + "\n}\n}\n" + s[b:]
    open(imp, "w", newline="\n").write(s)
    mb = spec["children"][0]["mb"]
    lo, hi = mb.bounds()
    print("%-26s %4d tris  %s .. %s  %s" % (spec["name"], mb.tri_count(), np.round(lo, 2), np.round(hi, 2), used))


def look(spec, step=0.25):
    """The silhouette from the front as text (what is opaque), and how dense the crown is."""
    tex = {"M_Town_LeafCards": leaf_cards(), "M_Town_PineCards": pine_cards()}
    mb = spec["children"][0]["mb"]
    lo, hi = mb.bounds()
    nx, ny = int((hi[0] - lo[0]) / step * 2) + 1, int(hi[1] / step) + 1
    grid = [[" "] * nx for _ in range(ny)]
    sub = 6
    hit = np.zeros((ny * sub, nx * sub // 2 + 1), bool)
    st = step / sub
    for mat, g in mb.parts.items():
        im = np.asarray(tex[mat]) if mat in tex else None
        for t in range(0, len(g["i"]), 3):
            ia = g["i"][t:t + 3]
            P = [g["p"][i] for i in ia]
            U = [g["uv"][i] for i in ia]
            x = [(p[0] - lo[0]) / st for p in P]
            y = [p[1] / st for p in P]
            den = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
            if abs(den) < 1e-6:
                continue
            for yy in range(max(0, int(min(y))), min(hit.shape[0], int(max(y)) + 2)):
                for xx in range(max(0, int(min(x))), min(hit.shape[1], int(max(x)) + 2)):
                    a = ((y[1] - y[2]) * (xx - x[2]) + (x[2] - x[1]) * (yy - y[2])) / den
                    b = ((y[2] - y[0]) * (xx - x[2]) + (x[0] - x[2]) * (yy - y[2])) / den
                    c = 1 - a - b
                    if min(a, b, c) < 0 or hit[yy, xx]:
                        continue
                    if im is not None:
                        u, v = a * U[0][0] + b * U[1][0] + c * U[2][0], a * U[0][1] + b * U[1][1] + c * U[2][1]
                        if im[int(np.clip(v, 0, 0.999) * im.shape[0]), int(np.clip(u, 0, 0.999) * im.shape[1])][3] < 128:
                            continue
                    hit[yy, xx] = True
    for r in range(ny):
        for c in range(nx):
            f = hit[r * sub:(r + 1) * sub, c * sub // 2:c * sub // 2 + sub // 2].mean() if hit[r * sub:(r + 1) * sub, c * sub // 2:c * sub // 2 + sub // 2].size else 0
            grid[r][c] = " .:oO#"[min(5, int(f * 5.99))]
    print("\n".join("".join(r) for r in reversed(grid)))


if __name__ == "__main__":
    specs = [("Vegetation", f()) for f in (tree_small, tree_large, tree_pine, tree_overgrown, tree_dead)] + [("Street_Props", bench())]
    if "--look" in sys.argv:
        for _, s in specs[:-1]:
            print(s["name"])
            look(s)
        sys.exit()
    for n, f in (("LeafCards", leaf_cards), ("PineCards", pine_cards)):
        f().save(os.path.join(TOWN, "Textures", "T_Town_%s.png" % n))
        with open(os.path.join(TOWN, "Materials", "M_Town_%s.tres" % n), "w", newline="\n") as fh:
            fh.write(town_tres(MATS[mt(n)]))
    for cat, s in specs:
        write(cat, s)
