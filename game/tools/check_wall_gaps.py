#!/usr/bin/env python3
"""THE VEIL - can you see out through a crack where two walls meet?   python3 game/tools/check_wall_gaps.py [-v]
Every house is sliced at a height with no openings (just under the ceiling) and at eye height; from several points in every room a fan of sight lines (every 0.1 degrees) looks for the first
wall face that is turned to the viewer (faces turned away are not drawn). A line that leaves the room without meeting one is a crack."""
import math, os, sys
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.dont_write_bytecode = True
sys.path[:0] = [os.path.join(ROOT, "THE_VEIL_ASSETS_V2", p) for p in ("02_Town/Source_Scripts", "Source_Scripts", "03_Residential/Source_Scripts")]
import house, plans  # noqa: E402


def tris(h):
    """the wall triangles of a house as the generator makes them (so a change to house.py is checked without building the models)"""
    out = []
    for mb in (h.ext, h.inner):
        for q in mb.parts.values():
            if q["i"]:
                out.append(np.array(q["p"])[np.array(q["i"]).reshape(-1, 3)])
    return np.concatenate(out)


def cut(T, y):
    """segments of the triangles crossing height y, with the horizontal facing of each"""
    out = []
    T = T[(T[:, :, 1].min(1) < y) & (T[:, :, 1].max(1) > y)]
    for t in T:
        pts = []
        for a, b in ((0, 1), (1, 2), (2, 0)):
            if (t[a, 1] - y) * (t[b, 1] - y) < 0:
                k = (y - t[a, 1]) / (t[b, 1] - t[a, 1]); pts.append(t[a] + k * (t[b] - t[a]))
        if len(pts) == 2:
            n = np.cross(t[1] - t[0], t[2] - t[0]); out.append((*pts[0][[0, 2]], *pts[1][[0, 2]], n[0], n[2]))
    return np.array(out).reshape(-1, 6)


def scan(S, o, ang):
    """distance to the first segment facing the viewer, per angle"""
    d = np.stack([np.cos(ang), np.sin(ang)], 1); a, e = S[:, :2] - o, S[:, 2:4] - S[:, :2]
    den = d[:, None, 0] * e[None, :, 1] - d[:, None, 1] * e[None, :, 0]
    with np.errstate(divide="ignore", invalid="ignore"):
        t = (a[None, :, 0] * e[None, :, 1] - a[None, :, 1] * e[None, :, 0]) / den
        u = (a[None, :, 0] * d[:, None, 1] - a[None, :, 1] * d[:, None, 0]) / den
    face = d @ S[:, 4:6].T < 0
    t[~((t > 0.01) & (u >= -1e-4) & (u <= 1.0001) & face)] = np.inf
    return t.min(1)


def seams(h, T, r):
    """the same along the edges where walls meet the ceiling and the floor: sight lines from two points in the room at the seam and 1.5 cm either side of it"""
    x0, z0, x1, z1 = r["rect"]; fy, cy = h.floor_y(r), h.ceil_y(r); out = {}
    T = T[(T[:, :, 0].max(1) > x0 - 1) & (T[:, :, 0].min(1) < x1 + 1) & (T[:, :, 2].max(1) > z0 - 1) & (T[:, :, 2].min(1) < z1 + 1)]
    a, e1, e2 = T[:, 0], T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; n = np.cross(e1, e2)
    M = (0.045, 0.075, 0.104, 0.125)                                   # wall faces stand 4 cm (partitions) to 10 cm (outside walls) inside the plan's lines: look just before and behind both
    P = []
    for y, dy in ((cy, -1), (fy, 1)):
        for u in np.arange(x0 + 0.12, x1 - 0.1, 0.1):
            P += [(u, y + dy * q, z) for m in M for z in (z0 + m, z1 - m) for q in (0.0, 0.02)]
        for u in np.arange(z0 + 0.12, z1 - 0.1, 0.1):
            P += [(x, y + dy * q, u) for m in M for x in (x0 + m, x1 - m) for q in (0.0, 0.02)]
    P = np.array(P)
    for fx, fz in ((0.35, 0.4), (0.65, 0.6)):
        o = np.array([x0 + fx * (x1 - x0), (fy + cy) / 2, z0 + fz * (z1 - z0)]); D = P - o; L = np.linalg.norm(D, axis=1); D = D / L[:, None]
        for c in range(0, len(P), 400):
            d = D[c:c + 400]; den = -(d @ n.T); s = o - a                 # Moeller-Trumbore, front faces only
            with np.errstate(divide="ignore", invalid="ignore"):
                t = (s * n).sum(1)[None] / den
                q = np.cross(s[None], d[:, None])
                u = (e2[None] * q).sum(2) / den; v = -(e1[None] * q).sum(2) / den
            t[~((den > 1e-9) & (t > 0) & (u >= -1e-4) & (v >= -1e-4) & (u + v <= 1.0002))] = np.inf
            with np.errstate(invalid="ignore"):
                H = o + d * np.minimum(t.min(1), 1e6)[:, None]            # what is seen there must be part of this room, not something beyond its walls, ceiling or floor
            for i in np.nonzero(((H < [x0 - 0.05, fy - 0.05, z0 - 0.05]) | (H > [x1 + 0.05, cy + 0.05, z1 + 0.05])).any(1))[0]:
                p = P[c + i]
                if any(math.hypot(p[0] - g["center"][0], p[2] - g["center"][2]) < g["w"] / 2 + 0.2 for g in h.meta["doors"]) or any(g["rect"][0] - 0.2 < p[0] < g["rect"][2] + 0.2 and g["rect"][1] - 0.2 < p[2] < g["rect"][3] + 0.2 for g in h.p.get("stairs", [])):
                    continue
                k = (r["id"], "ceiling" if p[1] > (fy + cy) / 2 else "floor", round(p[0] * 2) / 2, round(p[2] * 2) / 2); out[k] = out.get(k, 0) + 1
    return out


def main():
    bad = 0
    for k, P in plans.PLANS.items():
        if [a for a in sys.argv[1:] if a in plans.PLANS] and k not in sys.argv:
            continue
        h = house.House(P).build(); T = tris(h)
        found = {}
        for r in P["rooms"]:
            if r["type"] == "attic":
                continue
            for q, v in seams(h, T, r).items():
                found[q] = [0] * v
            x0, z0, x1, z1 = r["rect"]; S = cut(T, h.ceil_y(r) - 0.06); ang = np.radians(np.arange(0, 360, 0.1) + 0.037); rooms = [q["rect"] for q in P["rooms"] if q["lvl"] == r["lvl"]]
            for fx in (0.15, 0.5, 0.85):
                for fz in (0.15, 0.5, 0.85):
                    o = np.array([x0 + fx * (x1 - x0), z0 + fz * (z1 - z0)]); d = np.stack([np.cos(ang), np.sin(ang)], 1); t = scan(S, o, ang)
                    with np.errstate(divide="ignore"):
                        edge = np.minimum(np.where(d[:, 0] > 0, (x1 - o[0]) / d[:, 0], (x0 - o[0]) / d[:, 0]), np.where(d[:, 1] > 0, (z1 - o[1]) / d[:, 1], (z0 - o[1]) / d[:, 1]))
                    for i in np.nonzero(t > edge + 0.12)[0]:
                        p = o + d[i] * edge[i]
                        if any(math.hypot(p[0] - q["center"][0], p[1] - q["center"][2]) < q["w"] / 2 + 0.1 and q["center"][1] + q.get("h", 2.1) > h.ceil_y(r) - 0.06 for q in h.meta["doors"]):
                            continue                                   # a doorway from a higher floor that reaches this ceiling
                        found.setdefault((r["id"], round(p[0] * 5) / 5, round(p[1] * 5) / 5), []).append(i)
        print("%-11s %s" % (k, "ok" if not found else "%d CRACKS" % len(found))); bad += len(found)
        if found and "-v" in sys.argv:
            for q, v in sorted(found.items(), key=str): print("     ", q, len(v), "sight lines")
    sys.exit(1 if bad else 0)


main()
