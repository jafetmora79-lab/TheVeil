#!/usr/bin/env python3
"""The way through the woods (game/data/forest_trail.json): from the dead end south of Main Street to behind the player's house. Read by regrow_forest.py, make_ground_map.py and game/world/forest_trail.gd.

    python3 game/tools/make_trail.py  >  regrow_forest.py  >  make_ground_map.py  >  --import  >  game/tests/render_aerial.gd  >  --import"""
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_ground_map as M

OUT = os.path.join(M.ROOT, "game/data/forest_trail.json")
KNOTS = [(0, 37), (1, 50), (-13, 72), (-24, 98), (-12, 124), (12, 142), (25, 168), (13, 196), (-13, 214), (-25, 242), (-12, 270), (14, 286), (24, 314), (8, 342), (-8, 366), (4, 394), (26, 414), (30, 442), (20, 468),
         (27, 494), (40, 512), (47, 517), (61, 517)]
# name, how far along the way (0 .. 1 of its length), metres to the side (+ = to the right of who walks south), how much ground it needs
PLACES = [("camp", .20, -11.0, 9.0), ("cabin", .47, 14.0, 12.5), ("tower", .70, -12.5, 10.5)]


def line():
    P = [np.array(p, float) for p in KNOTS]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    q = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for t in np.arange(0, 1, .02):
            q.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    q.append(P[-2])
    q = np.array(q)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q, axis=0).T))])
    n = int(s[-1] / 3)
    u = np.linspace(0, s[-1], n + 1)
    return np.stack([np.interp(u, s, q[:, 0]), np.interp(u, s, q[:, 1])], 1), s[-1]


def main():
    p, L = line()
    p[:, 1] += np.where(p[:, 1] > 490, 1.65 * np.exp(-((p[:, 0] - 42.4) / 3) ** 2), 0)      # (through the gap in the back garden's fence: x 42.4, z 515.25 - 517.25)
    places = {}
    for name, k, side, r in PLACES:
        i = int(k * (len(p) - 1))
        d = p[i + 1] - p[i - 1]
        d /= np.hypot(*d)
        right = np.array([-d[1], d[0]])                                     # (walking south, -x is to the right)
        c = p[i] + right * side
        f = p[i] - c
        places[name] = {"at": [round(float(c[0]), 2), round(float(c[1]), 2)], "yaw": round(math.atan2(f[0], f[1]), 4), "r": r, "along": i}      # (its front, +z, looks at the way)
    json.dump({"points": [[round(float(x), 2), round(float(z), 2)] for x, z in p], "places": places}, open(OUT, "w"), separators=(",", ":"))
    g = M.ground_cells()
    from scipy.ndimage import distance_transform_edt
    far = distance_transform_edt(g >= 0) * .5
    at = lambda x, z: far[int((z - M.Z0) * 2), int((x - M.X0) * 2)]
    print("%d m, %d points" % (L, len(p)), places)
    print("clear of anything built (m), every 30 m:", [int(at(x, z)) for x, z in p[::10]])


def near(x, z, r, pts=None):
    """metres from the way (arrays welcome)"""
    d = json.load(open(OUT))
    out = np.full(np.shape(x), np.inf)
    for a, b in d["points"]:
        out = np.minimum(out, np.hypot(x - a, z - b))
    return out


if __name__ == "__main__":
    main()
