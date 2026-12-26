#!/usr/bin/env python3
"""THE VEIL - can you see through a wall of a shop?   python3 game/tools/check_shop_gaps.py [--fix] [-v] [name ...]
The game draws only the front of a face. Every shop building is cut into slices (level ones at several heights, upright ones through every part) and from points all over the inside a fan of sight lines looks
for the first face of all: when that is the BACK of a wall, nothing is drawn there and one looks through it (posters, signs and doors are left out). --fix adds the missing side of just those faces to the GLB (then --import)."""
import glob, json, os, struct, sys
import numpy as np
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb_tris import tris
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "THE_VEIL_ASSETS_V2", "04_Commercial")
ANG = np.radians(np.arange(0, 360, 0.15) + 0.037)


def cut(T, idx, ax, at):
    t = T[idx]; a = t[:, :, ax] - at; k = (a.min(1) < -1e-6) & (a.max(1) > 1e-6); t, a, idx = t[k], a[k], idx[k]
    P = np.full((len(t), 2, 3), np.nan); c = np.zeros(len(t), int)
    for i, j in ((0, 1), (1, 2), (2, 0)):
        s = (a[:, i] * a[:, j]) < 0; q = np.where(s)[0]; f = a[q, i] / (a[q, i] - a[q, j]); P[q, np.minimum(c[q], 1)] = t[q, i] + f[:, None] * (t[q, j] - t[q, i]); c[q] += 1
    ok = c == 2; o = [i for i in range(3) if i != ax]; n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    return P[ok][:, :, o], n[ok][:, o], idx[ok]


def scan(S, N, o, ANG):
    """per angle: the first segment met and whether it is met from behind; coincident faces (a wall drawn on both sides) count as closed"""
    d = np.stack([np.cos(ANG), np.sin(ANG)], 1).astype(np.float32); o = o.astype(np.float32); a = S[:, 0] - o; e = S[:, 1] - S[:, 0]
    den = d[:, None, 0] * e[None, :, 1] - d[:, None, 1] * e[None, :, 0]
    with np.errstate(divide="ignore", invalid="ignore"):
        t = (a[None, :, 0] * e[None, :, 1] - a[None, :, 1] * e[None, :, 0]) / den; u = (a[None, :, 0] * d[:, None, 1] - a[None, :, 1] * d[:, None, 0]) / den
    t[~((t > .02) & (u >= -1e-5) & (u <= 1.00001))] = np.inf
    front = np.where(d @ N.T < 0, t, np.inf).min(1); i = t.argmin(1); m = t.min(1)
    return np.where((front > m + .004) & np.isfinite(m), i, -1), m, d


def look(path):
    T, M, W = tris(path); solid = np.array([not (m.endswith("|2") or "Glass" in m) and not any(q in m for q in ("Atlas", "Glow")) and "INT_" not in w and "_Col" not in w for m, w in zip(M, W)]); idx = np.where(solid)[0]
    I = T[["Interior" in w for w in W]].reshape(-1, 3); lo, hi = I.min(0), I.max(0); bad = {}
    def at(ax, v, pts, skip):
        S, N, ids = cut(T, idx, ax, v)
        if not len(S): return
        S, N = S.astype(np.float32), N.astype(np.float32)
        for p in pts:
            r, m, d = scan(S, N, np.array(p), ANG[::skip])
            if (r >= 0).mean() > .12: continue                     # (this point is inside something solid, or out behind the walls)
            for k in np.where(r >= 0)[0]:
                h = np.insert(np.array(p) + d[k] * m[k], ax, v)
                if (h > lo - .3).all() and (h < hi + .3).all(): bad.setdefault(ids[r[k]], []).append(h)
    gx, gz = np.arange(lo[0] + .7, hi[0], 2.3), np.arange(lo[2] + .6, hi[2], 1.9)
    for y in (.5, 1.62, 2.6, 3.2, hi[1] - .25): at(1, y, [(x, z) for x in gx for z in gz], 1)
    for x in np.arange(lo[0] + .33, hi[0], .9): at(0, x, [(1.62, z) for z in gz[::2]], 3)
    for z in np.arange(lo[2] + .27, hi[2], .9): at(2, z, [(x, 1.62) for x in gx[::2]], 3)
    return T, M, W, bad


def fix(path, T, faces):
    """the other side of these triangles, as index entries of the primitive they belong to"""
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + n]); B = bytearray(b[28 + n:]); F = sorted(faces); base = 0
    # the same order as glb_tris.walk
    order = []
    def walk(i):
        d = J["nodes"][i]; nm = d.get("name", "").lower()
        if "mesh" in d and not nm.endswith(("-colonly", "-col", "_col")): order.extend(J["meshes"][d["mesh"]]["primitives"])
        for c in d.get("children", []): walk(c)
    for r in J["scenes"][J.get("scene", 0)]["nodes"]: walk(r)
    def add(arr, target, typ, comp, extra=None):
        while len(B) % 4: B.append(0)
        J["bufferViews"].append({"buffer": 0, "byteOffset": len(B), "byteLength": arr.nbytes, "target": target}); B.extend(arr.tobytes())
        J["accessors"].append({"bufferView": len(J["bufferViews"]) - 1, "componentType": comp, "count": len(arr), "type": typ, **(extra or {})}); return len(J["accessors"]) - 1
    from glb_tris import _T, _N
    def acc(i):
        a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; t = np.dtype(_T[a["componentType"]]); k = _N[a["type"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.ndarray((a["count"], k), t, bytes(B), o, (v.get("byteStride") or t.itemsize * k, t.itemsize)).copy(), a
    for p in order:
        ix = acc(p["indices"])[0].ravel().astype(np.uint32); m = len(ix) // 3; mine = [f - base for f in F if base <= f < base + m]; base += m
        if not mine: continue
        tr = ix.reshape(-1, 3)[mine][:, ::-1].ravel(); nv = J["accessors"][p["attributes"]["POSITION"]]["count"]
        for k, i in list(p["attributes"].items()):
            v, a = acc(i); w = v[tr].copy()
            if k == "NORMAL": w = -w
            v = np.concatenate([v, w]); p["attributes"][k] = add(v, 34962, a["type"], a["componentType"], {**({"min": v.min(0).tolist(), "max": v.max(0).tolist()} if k == "POSITION" else {}), **({"normalized": True} if a.get("normalized") else {})})
        p["indices"] = add(np.concatenate([ix, np.arange(nv, nv + len(tr), dtype=np.uint32)]), 34963, "SCALAR", 5125)
    while len(B) % 4: B.append(0)
    J["buffers"][0]["byteLength"] = len(B); j = json.dumps(J, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(B)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(B), 0x004E4942) + bytes(B))


def one(f):
    T, M, W, bad = look(f); s = ["%-22s %s" % (os.path.basename(f)[4:-4], "ok" if not bad else "%d faces seen from behind" % len(bad))]
    if "-v" in sys.argv:
        for i, h in sorted(bad.items(), key=lambda q: -len(q[1])): s.append("   %5d lines  %-26s %s .. %s  %s" % (len(h), M[i], T[i].min(0).round(2), T[i].max(0).round(2), W[i][-24:]))
    if bad and "--fix" in sys.argv: fix(f, T, bad)
    return "\n".join(s), len(bad)


if __name__ == "__main__":
    from multiprocessing import Pool
    names = [a for a in sys.argv[1:] if a[0] != "-"]
    F = [f for f in sorted(glob.glob(ROOT + "/*/COM_*.glb")) if any(k in f for k in ("/Supermarket/", "/Video_Game", "/Gas_St", "/Pharm", "/Storefr", "/Municipal")) and "Furnishing" not in f and (not names or any(k in f for k in names))]
    n = 0
    for s, b in Pool(4).imap(one, F): print(s, flush=True); n += b
    sys.exit(1 if n else 0)
