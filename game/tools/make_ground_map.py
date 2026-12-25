#!/usr/bin/env python3
"""What the ground of Greyhaven is made of, as a picture (read by game/world/ground_blend.gdshader and grass_field.gd).

    godot --headless --path . --script res://game/tools/build_ground_mask.gd     (only when houses, roads or lots moved)
    python3 game/tools/make_ground_map.py

control.png, 1 m a pixel, from (-160, -160): R = leaf litter (the woods, and under every tree), G = dry / worn grass (along paving, behind the shops),
B = bare earth and gravel (paths, round the trunks). What is left is lawn. Everything is blurred: the shader breaks the edges up with noise.
grass.png: R = how thick the grass stands (0 where a floor, a road or a car is), G = how tall it is (0 mown lawn .. 1 rough grass in the woods).
noise.png: 128 px that repeat: R coarse, G fine.
"""
import json
import os
import re
import struct

import numpy as np
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "game", "world", "ground")
X0, Z0, W, H = -160.0, -160.0, 560, 760
# where the story builds its own floors out of nothing (scatter.gd STORY_CLEAR): the ground is painted, but no grass stands there
STORY = [(-147, 26, 44, 84), (-92, -40, 24, 24), (-100, -26, 26, 38), (-130, -6, 32, 40), (-110, 24, 22, 40), (-150, -118, 72, 78)]


def blur(a, r):
    for ax in (0, 1):
        k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / r) ** 2) if r >= 1 else np.array([0.25, 0.5, 0.25])
        k /= k.sum()
        p = len(k) // 2
        b = np.pad(a, [(p, p) if i == ax else (0, 0) for i in (0, 1)], mode="edge")
        a = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), ax, b)
    return a


def ground_cells():
    """material index per 0.5 m cell from the ground mesh (-1 = no ground there: roads, lots)."""
    raw = open(os.path.join(ROOT, "game/world/generated/TOWN_Ground_Game.glb"), "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    b = raw[28 + n:]
    kind = {"GrassShort": 0, "GrassOvergrown": 1, "LeavesFallen": 2, "DeadVegetation": 3, "GrassDry": 4, "Gravel": 5, "Soil": 6}
    g = np.full((H * 2, W * 2), -1, np.int8)
    for m in j["meshes"]:
        for pr in m["primitives"]:
            if "material" not in pr:
                continue
            k = [v for s, v in kind.items() if j["materials"][pr["material"]]["name"].endswith(s)][0]
            a = j["accessors"][pr["attributes"]["POSITION"]]
            v = j["bufferViews"][a["bufferView"]]
            P = np.frombuffer(b, np.float32, a["count"] * 3, v["byteOffset"]).reshape(-1, 3)[:, [0, 2]]
            a = j["accessors"][pr["indices"]]
            v = j["bufferViews"][a["bufferView"]]
            I = np.frombuffer(b, np.uint32 if a["componentType"] == 5125 else np.uint16, a["count"], v["byteOffset"]).reshape(-1, 3)
            for t in I:
                q = (P[t] - (X0, Z0)) * 2
                x0, z0 = np.floor(q.min(0) + 1e-3).astype(int)
                x1, z1 = np.ceil(q.max(0) - 1e-3).astype(int)
                zz, xx = np.mgrid[z0:z1, x0:x1] + 0.5
                s = [(q[(i + 1) % 3][0] - q[i][0]) * (zz - q[i][1]) - (q[(i + 1) % 3][1] - q[i][1]) * (xx - q[i][0]) for i in range(3)]
                inside = np.all([e >= -1e-3 for e in s], 0) | np.all([e <= 1e-3 for e in s], 0)
                g[z0:z1, x0:x1][inside] = k
    return g


def half(a):
    return a.astype(np.float32).reshape(H, 2, W, 2).mean((1, 3))


def splat(a, x, z, r, v):
    i0, i1, j0, j1 = int(x - X0 - r), int(x - X0 + r) + 1, int(z - Z0 - r), int(z - Z0 + r) + 1
    i0, j0, i1, j1 = max(i0, 0), max(j0, 0), min(i1, W), min(j1, H)
    if i1 <= i0 or j1 <= j0:
        return
    zz, xx = np.mgrid[j0:j1, i0:i1]
    d = np.hypot(xx + 0.5 + X0 - x, zz + 0.5 + Z0 - z) / r
    a[j0:j1, i0:i1] = np.maximum(a[j0:j1, i0:i1], v * np.clip(1.3 - 1.3 * d * d, 0, 1))


def trees():
    for it in json.load(open(os.path.join(ROOT, "game/world/scatter.json")))["items"]:
        if it[0].startswith("VG_Tree_"):
            yield it[0], it[1], it[2], True
    for f in ("Greyhaven_Core.tscn", "Greyhaven_Extension.tscn"):
        s = open(os.path.join(ROOT, "game/world", f)).read()
        for m in re.finditer(r'\[node name="(VG_Tree_\w+)"[^\]]*\]\ntransform = Transform3D\(([^)]*)\)', s):
            t = [float(x) for x in m[2].split(",")]
            yield m[1], t[9], t[11], False


def tile_noise(n, cells, seed):
    r = np.random.default_rng(seed)
    a = r.random((cells, cells))
    p = np.arange(n) * cells / n
    i, f = p.astype(int), p % 1
    f = f * f * (3 - 2 * f)
    A = a[np.ix_(i, i)] * (1 - f[None]) + a[np.ix_(i, (i + 1) % cells)] * f[None]
    B = a[np.ix_((i + 1) % cells, i)] * (1 - f[None]) + a[np.ix_((i + 1) % cells, (i + 1) % cells)] * f[None]
    return A * (1 - f[:, None]) + B * f[:, None]


def main():
    g = ground_cells()
    paved = blur(half(g < 0), 1)
    woods = half((g >= 1) & (g <= 3))
    # litter lies where trees stand (not in squares): how thick they are within some 9 m
    stand = np.zeros((H, W), np.float32)
    for name, x, z, forest in trees():
        i, j = int(x - X0), int(z - Z0)
        if forest and 0 <= i < W and 0 <= j < H:
            stand[j, i] += 1
    woods = np.clip(blur(stand, 7) * 60.0, 0, 1) * (half(g >= 0) > 0.5)
    R = woods * 0.5
    G = np.maximum(half(g == 4) * 0.9, np.clip(paved * 1.5, 0, 0.55) * (g.reshape(H, 2, W, 2)[:, 0, :, 0] >= 0))
    B = half(g >= 5) * 1.0
    n = 0
    for name, x, z, forest in trees():
        n += 1
        r = 4.6 if "Large" in name else 3.8 if "Over" in name else 2.6 if "Pine" in name else 2.3 if "Small" in name else 0.0
        if r:
            splat(R, x, z, r, 0.95 if forest else 0.62)
        splat(B, x, z, 1.1, 0.55)
    tr = json.load(open(os.path.join(ROOT, "game/data/forest_trail.json")))          # the way through the woods (make_trail.py): trodden earth, a hand's breadth of dry grass beside it
    zz, xx = np.mgrid[0:H, 0:W] + 0.5
    way = np.full((H, W), np.inf)
    for x, z in tr["points"]:
        way = np.minimum(way, np.hypot(xx + X0 - x, zz + Z0 - z))
    for k, q in tr["places"].items():
        way = np.minimum(way, np.maximum(np.hypot(xx + X0 - q["at"][0], zz + Z0 - q["at"][1]) - {"camp": 2.4, "cabin": 3.6, "tower": 2.6}[k], 0) * 0.8)
    on = np.clip(1.9 - way, 0, 1) * (half(g >= 0) > 0.5)
    B = np.maximum(B, on)
    G = np.maximum(G, np.clip(3.0 - way, 0, 1) * 0.6 * (half(g >= 0) > 0.5))
    R *= 1 - 0.85 * on
    R, G, B = blur(R, 1), blur(G, 1), blur(B, 0.5)
    Image.fromarray((np.clip(np.dstack([R, G, B]), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "control.png"))
    opened = np.asarray(Image.open(os.path.join(ROOT, "game", "tools", "ground_open.png")).convert("L")) > 127
    # half a metre from anything built it stops
    o = opened.copy()
    for ax in (0, 1):
        for s in (-1, 1):
            o &= np.roll(opened, s, ax)
    D = half(o)
    for (x, z, w, d) in STORY:
        D[int(z - Z0) - 1:int(z - Z0 + d) + 1, int(x - X0) - 1:int(x - X0 + w) + 1] = 0
    for k, q in tr["places"].items():
        D[np.hypot(xx + X0 - q["at"][0], zz + Z0 - q["at"][1]) < {"camp": 2.0, "cabin": 4.4, "tower": 2.4}[k]] = 0
    D = np.where(D < 0.99, 0, D) * np.clip(1.0 - 1.05 * R, 0.12, 1) * np.clip(1 - 1.6 * B, 0, 1) * np.clip(1 - 0.5 * G, 0, 1)
    T = blur(woods, 1)
    Image.fromarray((np.clip(np.dstack([D, T, T * 0]), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "grass.png"))
    a = sum(tile_noise(128, c, 5 + c) * k for c, k in ((4, 0.5), (8, 0.3), (16, 0.2)))
    b = sum(tile_noise(128, c, 50 + c) * k for c, k in ((16, 0.4), (32, 0.35), (64, 0.25)))
    st = lambda v: (v - v.min()) / (v.max() - v.min())
    Image.fromarray((np.dstack([st(a), st(b), st(a)]) * 255).astype(np.uint8)).save(os.path.join(OUT, "noise.png"))
    print("trees %d; litter %.2f dry %.2f bare %.2f; grass on %.0f %% of the map" % (n, R.mean(), G.mean(), B.mean(), 100 * (D > 0.1).mean()))


if __name__ == "__main__":
    main()
