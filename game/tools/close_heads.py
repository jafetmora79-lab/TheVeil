#!/usr/bin/env python3
"""THE VEIL - closes the holes in the character models (their hair, face and collars are open shells: through the gaps you saw the empty inside of the head).
Faces that look inwards are turned round (the game does not draw the back of a face, so they were holes); every small open edge of the mesh gets a fan of triangles to its middle, in the colour and on the bones of the edge it grows from. The GLB keeps everything else as it was.
  python3 game/tools/close_heads.py            what is open, and how much of the inside shows (rays from all round the head)
  python3 game/tools/close_heads.py --fix      close it, then import again
"""
import glob, json, os, struct, sys
import numpy as np
import bpy  # noqa: F401  (Blender's Python module: its ray casting)
from mathutils import Vector
from mathutils.bvhtree import BVHTree
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CT = {5120: ('i1', 1), 5121: ('u1', 1), 5122: ('<i2', 2), 5123: ('<u2', 2), 5125: ('<u4', 4), 5126: ('<f4', 4)}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
BIG = 0.16                 # of the person's height: a wider opening is a coat's hem, not a hole


def read(p):
    b = open(p, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    return json.loads(b[20:20 + n]), bytearray(b[28 + n:])


def acc(j, bn, i):
    a = j['accessors'][i]
    v = j['bufferViews'][a['bufferView']]
    t, s = CT[a['componentType']]
    c = NC[a['type']]
    o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    st = v.get('byteStride', 0) or s * c
    raw = np.frombuffer(bytes(bn[o:o + st * (a['count'] - 1) + s * c]), 'u1')
    ix = (np.arange(a['count'])[:, None] * st + np.arange(s * c)[None, :])
    return np.frombuffer(raw[ix].tobytes(), t).reshape(-1, c)


def prims(j, bn):
    for m in j['meshes']:
        for pr in m['primitives']:
            yield pr, acc(j, bn, pr['attributes']['POSITION']).astype(float), acc(j, bn, pr['indices']).reshape(-1, 3).astype(int)


def holes(ps):
    """components of open edges: [(edges as (prim, a, b, welded a, welded b)), points]"""
    V = np.vstack([p[1] for p in ps])
    H = np.ptp(V[:, 1])
    lo = V[:, 1].min()
    u, inv = np.unique(np.round(V / (H * 2e-4)).astype(np.int64), axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    P = np.zeros((len(u), 3))
    P[inv] = V
    seen = {}
    off = 0
    for k, (pr, v, f) in enumerate(ps):
        for t in f:
            w = inv[t + off]
            if w[0] == w[1] or w[1] == w[2] or w[0] == w[2]:
                continue
            for a, b in ((0, 1), (1, 2), (2, 0)):
                seen.setdefault((min(w[a], w[b]), max(w[a], w[b])), []).append((k, t[a], t[b], w[a], w[b]))
        off += len(v)
    op = [e[0] for e in seen.values() if len(e) == 1]
    par = {}
    def fd(x):
        par.setdefault(x, x)
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x
    for e in op:
        par[fd(e[3])] = fd(e[4])
    groups = {}
    for e in op:
        groups.setdefault(fd(e[3]), []).append(e)
    out = []
    for g in groups.values():
        pts = P[sorted({x for e in g for x in e[3:]})]
        if len(g) >= 3 and np.ptp(pts, axis=0).max() < BIG * H:
            out.append((g, pts.mean(axis=0), (pts[:, 1].mean() - lo) / H))
    return out, H, lo


def look(tri, H, lo, n=60):
    """rays from 48 sides at the whole person; per face: how often it is the first thing met from its front, and from its back. The head's rays: how many see an inside (a back, or 2.5 cm and more deeper
    than what stands on all four sides of it)."""
    bvh = BVHTree.FromPolygons([tuple(v) for v in tri.reshape(-1, 3)], [(3 * i, 3 * i + 1, 3 * i + 2) for i in range(len(tri))])
    N = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    front = np.zeros(len(tri), int)
    back = np.zeros(len(tri), int)
    top = tri[tri[:, :, 1].max(1) > lo + 0.88 * H].reshape(-1, 3).mean(0)
    ctr = (tri.reshape(-1, 3).min(0) + tri.reshape(-1, 3).max(0)) / 2
    span = np.ptp(tri.reshape(-1, 3), axis=0).max() * 0.52
    seen = [0, 0, 0]
    for el in (-0.25, 0.1, 0.5, 1.0):
        for a in np.arange(12) * np.pi / 6:
            d = -np.array([np.sin(a) * np.cos(el), np.sin(el), np.cos(a) * np.cos(el)])
            r = np.cross(d, [0, 1, 0]); r /= np.linalg.norm(r)
            up = np.cross(r, d)
            for c, half in ((ctr, span), (np.array([top[0], lo + 0.93 * H, top[2]]), 0.07 * H)):
                g = np.linspace(-half, half, n)
                z = np.full((n, n), np.inf)
                bk = np.zeros((n, n), bool)
                for x in range(n):
                    for y in range(n):
                        o = c - d * 2 * H + g[x] * r + g[y] * up
                        loc, _, i, t = bvh.ray_cast(Vector(o), Vector(d))
                        if i is None:
                            continue
                        z[x, y] = t
                        if N[i] @ d > 0:
                            back[i] += 1
                            bk[x, y] = True
                        else:
                            front[i] += 1
                if half < 0.1 * H:
                    w = 9
                    zz = np.where(np.isfinite(z), z, 9e9)
                    cut = 0.025 / 1.75 * H
                    pad = np.pad(zz, w, constant_values=9e9)
                    near = lambda dx, dy: np.min([pad[w + dx * k:w + dx * k + n, w + dy * k:w + dy * k + n] for k in range(1, w + 1)], axis=0)
                    pit = (near(1, 0) < zz - cut) & (near(-1, 0) < zz - cut) & (near(0, 1) < zz - cut) & (near(0, -1) < zz - cut)
                    seen[0] += int(np.isfinite(z).sum())
                    seen[1] += int((bk & np.isfinite(z)).sum())
                    seen[2] += int(pit.sum())
    return front, back, 100.0 * seen[1] / seen[0], 100.0 * seen[2] / seen[0]


def close(p, fix):
    j, bn = read(p)
    if len(j.get('skins', [])) == 0:
        return None
    ps = list(prims(j, bn))
    hs, H, lo = holes(ps)
    tri = np.vstack([v[f] for _, v, f in ps])
    front, back, b0, p0 = look(tri, H, lo)
    turn = back > front                     # seen from outside, but turned inwards
    # ... and whatever was never seen goes with the faces it touches (same way round along a shared edge)
    tri2 = tri.copy()
    tri2[turn] = tri2[turn][:, ::-1]
    new = [[] for _ in ps]                  # per primitive: (middle, the edge's two)
    start = np.cumsum([0] + [len(f) for _, _, f in ps])
    turned = [turn[start[k]:start[k + 1]] for k in range(len(ps))]
    more = []
    for g, mid, _ in hs:
        for k, a, b, _, _ in g:
            new[k].append((mid, a, b))
            v = ps[k][1]
            more.append([v[b], v[a], mid])
    allt = np.vstack([tri2, np.array(more).reshape(-1, 3, 3)])
    f1, k1, b1, p1 = look(allt, H, lo)
    line = '%-34s %3d faces turned inwards, %2d openings (%d faces); at the head: backs seen %.2f -> %.2f %%, pits %.2f -> %.2f %%' % (os.path.basename(p), turn.sum(), len(hs), len(more), b0, b1, p0, p1)
    if not fix:
        return line
    # ---- write: the changed primitives get new accessors; the binary is packed again, only what is used
    data = {}                               # accessor index -> array (for the new ones)
    for k, (pr, v, f) in enumerate(ps):
        if not new[k] and not turned[k].any():
            continue
        nv = len(v)
        for name, ai in list(pr['attributes'].items()):
            arr = acc(j, bn, ai)
            add = []
            flip = f[turned[k]].reshape(-1)          # a turned face gets corners of its own: its normals must turn too
            own = arr[flip].copy()
            if name == 'NORMAL' and len(own):
                v0 = v[flip].reshape(-1, 3, 3)
                gn = -np.cross(v0[:, 1] - v0[:, 0], v0[:, 2] - v0[:, 0])          # the way it looks once turned
                same = (own.reshape(-1, 3, 3) * gn[:, None]).sum(2) < 0
                own = np.where(same.reshape(-1, 1), -own, own).astype(arr.dtype)
            for mid, a, b in new[k]:
                if name == 'POSITION':
                    x = mid
                elif name in ('JOINTS_0', 'WEIGHTS_0'):
                    x = arr[a]              # moves with the edge it grows from
                else:
                    x = (arr[a].astype(float) + arr[b]) / 2
                    if name == 'NORMAL':
                        x = x / max(np.linalg.norm(x), 1e-6)
                    if name == 'TANGENT':
                        x[3] = arr[a][3]
                add += [arr[b], arr[a], np.asarray(x).astype(arr.dtype)]
            na = dict(j['accessors'][ai])
            full = np.vstack([arr, np.array(add, dtype=arr.dtype).reshape(-1, arr.shape[1]), own])
            na['count'] = len(full)
            if 'min' in na:
                na['min'] = [float(z) for z in full.min(0)]
                na['max'] = [float(z) for z in full.max(0)]
            j['accessors'].append(na)
            pr['attributes'][name] = len(j['accessors']) - 1
            data[len(j['accessors']) - 1] = full
        n1 = nv + 3 * len(new[k])
        ff = f.copy()
        nt = int(turned[k].sum())
        ff[turned[k]] = np.arange(n1, n1 + 3 * nt).reshape(-1, 3)[:, ::-1]
        idx = np.r_[ff.reshape(-1), np.arange(nv, n1)].astype('<u4')
        na = {'componentType': 5125, 'count': len(idx), 'type': 'SCALAR'}
        j['accessors'].append(na)
        pr['indices'] = len(j['accessors']) - 1
        data[len(j['accessors']) - 1] = idx
    used = set()
    for m in j['meshes']:
        for pr in m['primitives']:
            used |= set(pr['attributes'].values()) | {pr['indices']}
            for t in pr.get('targets', []):
                used |= set(t.values())
    for s in j.get('skins', []):
        if 'inverseBindMatrices' in s:
            used.add(s['inverseBindMatrices'])
    for a in j.get('animations', []):
        for s in a['samplers']:
            used |= {s['input'], s['output']}
    out = bytearray()
    views = []
    def put(raw, extra={}):
        while len(out) % 4:
            out.append(0)
        views.append(dict(buffer=0, byteOffset=len(out), byteLength=len(raw), **extra))
        out.extend(raw)
        return len(views) - 1
    remap = {}
    accs = []
    for i in sorted(used):
        a = {k: v for k, v in j['accessors'][i].items() if k != 'byteOffset'}
        arr = data[i] if i in data else acc(j, bn, i)
        a['bufferView'] = put(arr.tobytes())
        remap[i] = len(accs)
        accs.append(a)
    for im in j.get('images', []):
        if 'bufferView' in im:
            v = j['bufferViews'][im['bufferView']]
            o = v.get('byteOffset', 0)
            im['bufferView'] = put(bytes(bn[o:o + v['byteLength']]))
    for m in j['meshes']:
        for pr in m['primitives']:
            pr['attributes'] = {k: remap[v] for k, v in pr['attributes'].items()}
            pr['indices'] = remap[pr['indices']]
            for t in pr.get('targets', []):
                for k in t:
                    t[k] = remap[t[k]]
    for s in j.get('skins', []):
        if 'inverseBindMatrices' in s:
            s['inverseBindMatrices'] = remap[s['inverseBindMatrices']]
    for a in j.get('animations', []):
        for s in a['samplers']:
            s['input'], s['output'] = remap[s['input']], remap[s['output']]
    j['accessors'], j['bufferViews'] = accs, views
    while len(out) % 4:
        out.append(0)
    j['buffers'] = [{'byteLength': len(out)}]
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    with open(p, 'wb') as fh:
        fh.write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(out)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(out), 0x004E4942) + bytes(out))
    return line


if __name__ == '__main__':
    fix = '--fix' in sys.argv
    names = [a for a in sys.argv[1:] if not a.startswith('--')] or sorted(glob.glob(os.path.join(ROOT, 'game/prototypes/**/CHR_*.glb'), recursive=True))
    for p in names:
        r = close(p, fix)
        if r:
            print(r, flush=True)
