#!/usr/bin/env python3
"""THE VEIL - uncoils the Meshy tentacle (2026-12-24).

MON_tentacle_medium.glb is one arch-shaped tube that was cut into bones by HEIGHT (every bone 0.52 m above the last), so a bone holds pieces of two different parts of the limb
and stretching it out straight crumples it. This finds the tube's own middle line (centres of the rings at equal distance along the surface from the root), lays every vertex out along
it (same distance from the middle, same side of it) and writes a straight limb, root at 0, tip up +Y, with BONES evenly spaced joints and smooth weights. Same mesh, same UVs: it wears
MON_tentacle_medium_Image_0.png. Driven by game/enemies/tentacle_limb.gd.

    python3 game/tools/blender/unroll_tentacle.py          (numpy, scipy)
"""
import json, os, struct
import numpy as np
from scipy.interpolate import splprep, splev
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components, dijkstra

HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(HERE, "../../prototypes/monsters_meshy")
BONES = 28

raw = open(os.path.join(DIR, "MON_tentacle_medium.glb"), "rb").read()
n = struct.unpack("<I", raw[12:16])[0]
j, b = json.loads(raw[20:20 + n]), raw[28 + n:]


def acc(i):
    a = j["accessors"][i]
    bv = j["bufferViews"][a["bufferView"]]
    o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    t = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
    c = {"VEC3": 3, "VEC2": 2, "SCALAR": 1}[a["type"]]
    return np.frombuffer(b[o:o + a["count"] * c * np.dtype(t).itemsize], t).reshape(-1, c)


p = j["meshes"][0]["primitives"][0]
V, N, U = (acc(p["attributes"][k]).astype(float) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
T = acc(p["indices"]).reshape(-1, 3).astype(int)
W, inv = np.unique(np.round(V, 4), axis=0, return_inverse=True)
F = inv.ravel()[T]
e = np.vstack([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
e = e[e[:, 0] != e[:, 1]]
G = coo_matrix((np.linalg.norm(W[e[:, 0]] - W[e[:, 1]], axis=1), (e[:, 0], e[:, 1])), shape=(len(W),) * 2).tocsr()
G = G.maximum(G.T)
D = dijkstra(G, indices=np.where(W[:, 1] < 0.02)[0], min_only=True)
ok = np.isfinite(D)

# the middle line: the centres of the rings, smoothed; from the floor to the very tip
L = np.linspace(0, D[ok].max(), 34)
C = [[W[ok & (W[:, 1] < 0.05)].mean(0)[0], 0.0, W[ok & (W[:, 1] < 0.05)].mean(0)[2]]]
for a, z in zip(L[:-1], L[1:]):
    s = ok & (D >= a) & (D < z)
    if s.sum() > 5 and a > 0:
        C.append(W[s].mean(0))
C.append(W[ok][D[ok].argmax()])
tck, _ = splprep(np.array(C).T, s=0.12, k=3)
P = np.array(splev(np.linspace(0, 1, 1200), tck)).T
S = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
length = S[-1]
tan = np.gradient(P, S, axis=0)
tan /= np.linalg.norm(tan, axis=1)[:, None]
# frames carried along it without twist
X = np.zeros_like(P)
x = np.cross([0, 0, 1.0], tan[0]); x /= np.linalg.norm(x)
for i in range(len(P)):
    x = x - tan[i] * (x @ tan[i]); x /= np.linalg.norm(x)
    X[i] = x
Z = np.cross(X, tan)

guess = D / D[ok].max() * length                             # where along the limb the surface distance puts it
dist = np.linalg.norm(W[:, None] - P[None], axis=2)
pen = np.where(ok[:, None], np.maximum(np.abs(guess[:, None] - S[None]) - 0.9, 0) * 4.0, 0)
k = (dist + pen).argmin(1)[inv.ravel()]
d = V - P[k]
along = (d * tan[k]).sum(1)
out = np.c_[(d * X[k]).sum(1), S[k] + np.where((k == 0) | (k == len(P) - 1), along, 0), (d * Z[k]).sum(1)]
nrm = np.c_[(N * X[k]).sum(1), (N * tan[k]).sum(1), (N * Z[k]).sum(1)]
nrm /= np.maximum(np.linalg.norm(nrm, axis=1), 1e-6)[:, None]

ed0 = np.linalg.norm(V[T[:, 0]] - V[T[:, 1]], axis=1); ed1 = np.linalg.norm(out[T[:, 0]] - out[T[:, 1]], axis=1)
r = np.hypot(out[:, 0], out[:, 2])
print("length %.2f, edges stretched: median %.2f, 1%% %.2f, 99%% %.2f" % (length, np.median(ed1 / np.maximum(ed0, 1e-6)), *np.percentile(ed1 / np.maximum(ed0, 1e-6), [1, 99])))
prof = []
for a in np.linspace(0, length, 15)[:-1]:
    m = (out[:, 1] >= a) & (out[:, 1] < a + length / 14)
    prof.append(round(float(np.percentile(r[m], 95)), 2))
print("radius along it:", prof)

step = length / (BONES - 1)
f = np.clip(out[:, 1] / step, 0, BONES - 1.0001)
i0 = f.astype(int); t = f - i0
t = t * t * (3 - 2 * t)
J = np.c_[i0, i0 + 1, 0 * i0, 0 * i0].astype("u1")
WT = np.c_[1 - t, t, 0 * t, 0 * t].astype("<f4")

chunks, views, accs = b"", [], []


def put(a, typ, comp, target=None):
    global chunks
    a = np.ascontiguousarray(a)
    chunks += b"\0" * (-len(chunks) % 4)
    v = {"buffer": 0, "byteOffset": len(chunks), "byteLength": a.nbytes}
    if target: v["target"] = target
    views.append(v); chunks += a.tobytes()
    q = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": typ}
    if typ == "VEC3": q["min"], q["max"] = a.min(0).tolist(), a.max(0).tolist()
    accs.append(q); return len(accs) - 1


ibm = np.tile(np.eye(4, dtype="<f4"), (BONES, 1, 1))
ibm[:, 3, 1] = -np.arange(BONES) * step                      # (column-major)
at = {"POSITION": put(out.astype("<f4"), "VEC3", 5126, 34962), "NORMAL": put(nrm.astype("<f4"), "VEC3", 5126, 34962),
      "TEXCOORD_0": put(U.astype("<f4"), "VEC2", 5126, 34962), "JOINTS_0": put(J, "VEC4", 5121, 34962), "WEIGHTS_0": put(WT, "VEC4", 5126, 34962)}
idx = put(T.astype("<u2").reshape(-1), "SCALAR", 5123, 34963)
ib = put(ibm.reshape(BONES, 16), "MAT4", 5126)
nodes = [{"name": "Tentacle", "children": [1, 2]}, {"name": "Limb", "mesh": 0, "skin": 0}]
for i in range(BONES):
    q = {"name": "L_%02d" % i, "translation": [0, step if i else 0, 0]}
    if i < BONES - 1: q["children"] = [i + 3]
    nodes.append(q)
g = {"asset": {"version": "2.0", "generator": "unroll_tentacle.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": nodes,
     "meshes": [{"name": "Limb", "primitives": [{"attributes": at, "indices": idx, "material": 0}]}],
     "materials": [{"name": "Limb", "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.5}}],
     "skins": [{"joints": list(range(2, BONES + 2)), "inverseBindMatrices": ib, "skeleton": 2}],
     "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(chunks) + (-len(chunks) % 4)}]}
chunks += b"\0" * (-len(chunks) % 4)
js = json.dumps(g, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
dst = os.path.join(DIR, "MON_tentacle_long.glb")
open(dst, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(chunks)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(chunks), b"BIN\0") + chunks)
print("wrote", os.path.normpath(dst), os.path.getsize(dst))
