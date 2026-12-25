#!/usr/bin/env python3
"""Grows the woods of Greyhaven like woods: stands of pine, groves of broadleaf, thickets, dead patches and clearings, with an edge that wanders, and right up to the back gardens
(before: one tree every 6.5 m everywhere, and an empty square of lawn round the player's neighbourhood).

    python3 game/tools/regrow_forest.py          (always from the trees that stand along the roads and in the west: those stay; everything else is grown anew, the same every time)
    (the way through the woods: make_trail.py, first)
    python3 game/tools/make_ground_map.py  >  --import  >  game/tests/render_aerial.gd (the maps' picture)

scatter.json items: [model, x, z, yaw] = with collision (where the player can get to), a 5th field = without."""
import json
import os
import sys

import numpy as np
from scipy.ndimage import binary_opening, distance_transform_edt, gaussian_filter
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_ground_map as M
import make_trail as T

SC = os.path.join(M.ROOT, "game/world/scatter.json")
X0, Z0, W, H = M.X0, M.Z0, M.W, M.H
KEEP = 15.0                    # metres from a road or lot: the trees there stay as they are (the drive, the chases and the story were made round them)
REACH = 52.0                   # so far from anything built a tree is solid
rng = np.random.default_rng(1207)


def noise(scale):
    a = gaussian_filter(rng.standard_normal((H, W)), scale, mode="reflect")
    a = np.argsort(np.argsort(a.ravel())).reshape(a.shape) / a.size       # its rank: 0 .. 1, evenly spread
    return a


def main():
    g = M.ground_cells()
    opened = np.asarray(Image.open(os.path.join(M.ROOT, "game/tools/ground_open.png")).convert("L")) > 127
    built = (g < 0) | binary_opening(~opened, iterations=2)
    far = distance_transform_edt(~built)[::2, ::2] * 0.5
    kind = g[::2, ::2]
    zz, xx = np.mgrid[0:H, 0:W] + 0.5
    xx, zz = xx + X0, zz + Z0
    grove, glade, wander, sort, dead = noise(9), noise(17), noise(12), noise(20), noise(14)
    woods = (kind >= 1) & (kind <= 3)
    lawn = (kind == 0) & (((xx > 44) & (zz > 340)) | (xx > 98) | ((zz > 20) & (xx > -35) & (zz < 60)))
    edge = np.where(lawn, 10.0 + 12.0 * wander, 3.6 + 3.0 * wander)       # how near the trees come
    ok = (woods | lawn) & (far > edge)
    west = (xx < -62) & (zz < 125)
    for (x, z, w, d) in M.STORY:
        ok &= ~((xx > x - 2) & (xx < x + w + 2) & (zz > z - 2) & (zz < z + d + 2))
    ok &= ~west
    rough = noise(3)
    thin = np.clip((glade + 0.07 * (rough - 0.5) - 0.045) / 0.09, 0, 1)      # the clearings: the trees thin out towards them
    ok &= thin > 0.02
    rim = distance_transform_edt(ok)
    gap = 3.6 + 3.9 * (1.0 - grove) ** 1.1 + 6.0 * (1.0 - thin)            # metres to the next tree
    d = json.load(open(SC))
    keep, grid = [], {}

    def put(t):
        grid.setdefault((int(t[1] // 10), int(t[2] // 10)), []).append(t)

    def close(x, z, r):
        for a in range(int(x // 10) - 1, int(x // 10) + 2):
            for b in range(int(z // 10) - 1, int(z // 10) + 2):
                for t in grid.get((a, b), ()):
                    if (t[1] - x) ** 2 + (t[2] - z) ** 2 < r * r:
                        return True
        return False

    for t in d["items"]:
        if len(t) > 5:                                                     # (grown by this script)
            continue
        j, i = int(np.clip(t[2] - Z0, 0, H - 1)), int(np.clip(t[1] - X0, 0, W - 1))
        if not t[0].startswith("VG_Tree_") or west[j, i] or (len(t) == 4 and far[j, i] < KEEP):
            keep.append(t)
            if t[0].startswith("VG_Tree_"):
                put(t)
    new = []
    js, is_ = np.nonzero(ok)
    for n in rng.permutation(len(js)):
        j, i = js[n], is_[n]
        x, z = i + X0 + rng.random(), j + Z0 + rng.random()
        if close(x, z, gap[j, i]):
            continue
        r = rng.random()
        if dead[j, i] > 0.93 and r < 0.6:
            m = "Dead"
        elif rim[j, i] < 6 and r < 0.5:
            m = "DeciduousSmall" if r < 0.36 else "Overgrown"
        elif sort[j, i] < 0.52:
            m = "Pine" if r < 0.86 else "Dead" if r < 0.93 else "DeciduousSmall"
        else:
            m = "DeciduousLarge" if r < 0.42 else "DeciduousSmall" if r < 0.76 else "Overgrown" if r < 0.88 else "Pine" if r < 0.96 else "Dead"
        t = ["VG_Tree_" + m, round(float(x), 3), round(float(z), 3), round(float(rng.random() * 6.2832), 4), 0 if far[j, i] < REACH else 1, 1]
        new.append(t)
        put(t)
    # what lies and grows between them, where somebody can walk past
    low = ["TallGrassClump", "Weeds", "TallGrassClump", "DeadVegetation", "FallenBranch", "TreeStump", "Weeds", "RocksSmall", "FallenLeaves"]
    near = np.nonzero(((ok | (lawn & (far > 8))) & (far < 34)) & (rng.random((H, W)) < 0.012))
    under = []
    for j, i in zip(*near):
        x, z = i + X0 + 0.5, j + Z0 + 0.5
        if not close(x, z, 1.3):
            under.append(["VG_" + low[int(rng.integers(len(low)))], round(float(x), 2), round(float(z), 2), round(float(rng.random() * 6.2832), 4), 1, 1])
    # the way through the woods (make_trail.py): nothing stands on it or where its places are, and whatever stands along it is solid
    tr = json.load(open(T.OUT))
    P = np.array(tr["points"])

    def free(t):
        r = np.hypot(P[:, 0] - t[1], P[:, 1] - t[2]).min()
        tree = t[0].startswith("VG_Tree_")
        for q in tr["places"].values():
            if np.hypot(q["at"][0] - t[1], q["at"][1] - t[2]) < q["r"] - (0 if tree else 2.0):
                return False
        if tree and len(t) > 5 and r < 28:
            t[4] = 0
        return r > ((3.4 if "Large" in t[0] or "Over" in t[0] else 2.5) if tree else 1.5)

    keep, new, under = [[t for t in a if free(t)] for a in (keep, new, under)]
    d["items"] = keep + new + under
    json.dump(d, open(SC, "w"), separators=(",", ":"))
    n_t = [t for t in d["items"] if t[0].startswith("VG_Tree_")]
    print("trees %d (kept %d), solid %d, undergrowth added %d" % (len(n_t), len(n_t) - len(new), sum(len(t) == 4 or t[4] == 0 for t in n_t), len(under)))


if __name__ == "__main__":
    main()
