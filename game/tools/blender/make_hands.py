"""THE VEIL - the protagonist's first-person hands: one modelled hand for each thing that is held, its fingers curled until they touch THAT model (the handgun, the flashlight, what is eaten, drunk or taken).
   python3 game/tools/blender/make_hands.py        (Python with `bpy`, numpy, scikit-image; no Meshy)
Output: game/prototypes/hands/hands.glb: nodes gun_right, gun_support, torch, bottle, bar, pack, can, shove, each in the space of what it holds (Godot axes: +y up, -z ahead), and one picture for all of them.
How: bones (wrist, knuckles, three joints a finger, thumb) > every joint is bent until its bone touches the object > flesh round the bones as a smooth distance field > a mesh > a painted texture (knuckles, nails, creases, dirt).
Used by game/world/view_hands.gd (gun, flashlight) and game/player/held_item.gd (the rest; SIZE there and here must be the same)."""
import math, os, sys
import bpy, numpy as np
from mathutils import Vector as V, Matrix, noise
from mathutils.bvhtree import BVHTree
from skimage.measure import marching_cubes

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
INV = os.path.join(ROOT, "THE_VEIL_ASSETS_V2/08_Inventory/")
OUT = os.path.join(ROOT, "game/prototypes/hands")
CELL = 0.0021
SHEET = (4, 2, 384)                       # cells across, down, pixels each
SIZE = {"bottle": 0.20, "bar": 0.13, "pack": 0.11, "can": 0.115}      # the longest side of the thing in the hand (held_item.gd)

# finger: offset across the palm (index first), length of the palm to its knuckle, the three bones, radius
FINGERS = [(-.0262, .080, (.040, .024, .019), .0082), (-.0082, .083, (.045, .028, .020), .0086), (.0098, .080, (.041, .026, .0195), .0081), (.0262, .073, (.032, .019, .017), .0070)]


def geometry(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    vs, fs = [], []
    for o in bpy.data.objects:
        if o.type == "MESH" and "_col" not in o.name.lower() and "col" not in o.data.name.lower().split("_"):
            k = len(vs)
            for v in o.data.vertices:
                w = o.matrix_world @ v.co
                vs.append(V((w.x, w.z, -w.y)))
            fs += [[k + i for i in p.vertices] for p in o.data.polygons]
    return vs, fs


def centred(path, size):
    vs, fs = geometry(path)
    lo = V([min(v[i] for v in vs) for i in range(3)]); hi = V([max(v[i] for v in vs) for i in range(3)])
    s = size / max(hi - lo)
    print("   %s: %s" % (os.path.basename(path), [round(x, 4) for x in (hi - lo) * s]))
    return [(v - (lo + hi) / 2) * s for v in vs], fs


class Thing:
    """what is held (several meshes together); distance to its surface"""
    def __init__(self, *geos):
        self.t = [BVHTree.FromPolygons(*g) for g in geos]

    def near(self, p):
        best = (1.0, p)
        for t in self.t:
            q, n, i, d = t.find_nearest(p, 1.0)
            if q is not None and self.inside(t, p):
                return (-d, q)
            if q is not None and d < best[0]:
                best = (d, q)
        return best

    def inside(self, t, p):
        """more surfaces turned away than towards us along a ray (the parts of a model overlap, so counting them is not enough)"""
        votes = 0
        for dr in (V((.31, .87, .38)), V((-.62, .21, -.75)), V((.11, -.93, .34))):
            dr = dr.normalized(); o, w = p.copy(), 0
            for _ in range(24):
                q, n, i, d = t.ray_cast(o, dr)
                if q is None:
                    break
                w += 1 if n.dot(dr) > 0 else -1
                o = q + dr * 1e-5
            votes += w > 0
        return votes >= 2

    def seg(self, a, b, n=7):
        return min(self.near(a.lerp(b, i / n))[0] for i in range(n + 1))


class Hand:
    def __init__(self, name, thing, knuckle, f, n, arm, thumb, index=None, seat=.0105, squeeze=.0008, spread=.05, arm_len=.34):
        """knuckle: where the middle finger's knuckle goes; f: from the wrist to the knuckles; n: out of the palm; arm: from the wrist back along the forearm; thumb: its joints as points (from its base out)"""
        self.name, self.thing = name, thing
        f = V(f).normalized(); n = V(n); n = (n - f * n.dot(f)).normalized()
        self.f, self.n = f, n
        self.s = s = n.cross(f).normalized() if name != "gun_support" else f.cross(n).normalized()      # index -> little finger
        self.arm = V(arm).normalized()
        w0 = V(knuckle) - f * FINGERS[1][1] - s * FINGERS[1][0]

        def palm(w):
            """how badly the palm sits: bones too close to the thing cost a lot, air under them a little"""
            c, m = 0.0, 1.0
            for o, L, _, _ in FINGERS:
                for t in (.25, .5, .75, 1.0):
                    d = thing.near((w + s * o * .6).lerp(w + f * L + s * o, t))[0]
                    m = min(m, d)
                    c += (max(seat - d, 0) * 6) ** 2 + max(d - seat, 0) ** 2 * (.5 if t < .9 else .2)
            return c, m
        best, at = palm(w0), w0
        for step in (.004, .002, .001):
            for _ in range(14):
                near = [(palm(at + V(d) * step), at + V(d) * step) for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]
                near = [q for q in near if (q[1] - w0).length < .020]
                q = min(near, key=lambda q: q[0][0] + (q[1] - w0).length_squared * .05)
                if q[0][0] + (q[1] - w0).length_squared * .05 >= best[0] + (at - w0).length_squared * .05 - 1e-12:
                    break
                best, at = q
        w = at
        kn = [w + f * L + s * o for o, L, _, _ in FINGERS]
        self.w, self.kn, self.seated, self.bend = w, kn, best[1], []
        self.chains = []
        for i, (o, L, bones, r) in enumerate(FINGERS):
            rs = [r * 1.08, r * 1.0, r * .93, r * .80]
            if i == 0 and index:
                pts = self.clear([kn[0]] + [V(p) for p in index], rs)
            else:
                pts = self.curl(kn[i], s * (o * spread / .026), bones, r - squeeze)
            self.chains.append((pts, rs))
        tr = [.0125, .0108, .0098, .0082]
        off = w - w0
        self.thumb = (self.clear([V(p) + off * .5 for p in thumb], tr, .7), tr)
        self.len = arm_len

    def curl(self, k, side, bones, r):
        """the three bends of a finger that lay the most of it on the thing without going into it"""
        f, n = self.f, self.n
        seen = {}

        def bone(p, th, l, key):
            if key not in seen:
                t = math.radians(th)
                q = p + (f * math.cos(t) + n * math.sin(t) + side * max(0, math.cos(t))).normalized() * l
                ds = [self.thing.near(p.lerp(q, u))[0] for u in (.35, .7, 1.0)]
                seen[key] = (q, sum((max(r - d, 0) * 5) ** 2 + min(max(d - r, 0), .03) ** 2 for d in ds))
            return seen[key]

        def cost(a):
            q1, c1 = bone(k, a[0], bones[0], (a[0],))
            q2, c2 = bone(q1, a[0] + a[1], bones[1], (a[0], a[1]))
            q3, c3 = bone(q2, sum(a), bones[2], a)
            return c1 + c2 * 1.2 + c3 * 1.4 + (a[2] - .62 * a[1]) ** 2 * 1.0e-8 + max(sum(a) - 175, 0) ** 2 * 8.0e-8, (k.copy(), q1, q2, q3)
        grid = [(a, b, c) for a in range(-16, 90, 7) for b in range(2, 106, 8) for c in range(2, 70, 11)]
        a = min(grid, key=lambda a: cost(a)[0])
        for st in (4, 2, 1):
            for _ in range(12):
                b = min(((a[0] + i * st, a[1] + j * st, a[2] + m * st) for i in (-1, 0, 1) for j in (-1, 0, 1) for m in (-1, 0, 1) if a[1] + j * st >= 0 and a[2] + m * st >= 0 and a[1] + j * st < 112 and a[2] + m * st < 72 and a[0] + i * st < 92), key=lambda a: cost(a)[0])
                if b == a:
                    break
                a = b
        self.bend.append(a)
        return list(cost(a)[1])

    def clear(self, pts, rs, first=0.0):
        """a finger given by its joints: pushed out wherever it is in the thing, its bones kept as long as they were"""
        ln = [(b - a).length for a, b in zip(pts, pts[1:])]
        for _ in range(80):
            worst = 0.0
            for j in range(3):
                for u in (.0, .25, .5, .75, 1.0):
                    if j == 0 and u < .2 and not first:
                        continue
                    p = pts[j].lerp(pts[j + 1], u); r = rs[j] + (rs[j + 1] - rs[j]) * u - .0006
                    d, q = self.thing.near(p)
                    if d < r:
                        worst = max(worst, r - d)
                        out = ((p - q) * (1 if d > 0 else -1))
                        out = (out.normalized() if out.length > 1e-6 else V((0, 1, 0))) * (r - d) * .6
                        if j > 0 or first:
                            pts[j] = pts[j] + out * (1 - u) * (1 if j else first)
                        pts[j + 1] = pts[j + 1] + out * u
            for j in range(3):
                pts[j + 1] = pts[j] + (pts[j + 1] - pts[j]).normalized() * ln[j]
            if worst < .0002:
                break
        return pts

    # ---- flesh
    def field(self, P):
        P = np.asarray(P, dtype=np.float32)

        def cone(a, b, ra, rb):
            a, b = np.array(a, np.float32), np.array(b, np.float32)
            ab = b - a
            t = np.clip(((P - a) @ ab) / max(float(ab @ ab), 1e-9), 0, 1)
            return np.linalg.norm(P - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)

        def smin(a, b, k):
            h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
            return b + (a - b) * h - k * h * (1 - h)

        w, f, n, s = self.w, self.f, self.n, self.s
        palm = None
        for (o, L, _, r), k in zip(FINGERS, self.kn):                        # the four bones of the palm, a pad of muscle under them
            d = cone(w + s * (o * .55) + f * .006, k - n * .0008, .0118, r * 1.16)
            palm = d if palm is None else smin(palm, d, .009)
            palm = smin(palm, cone(w + s * (o * .6) + f * .022 + n * .003, k + n * .0022 - f * .006, .0105, r * 1.02), .008)
        palm = smin(palm, cone(w + s * .019 + f * .012 + n * .004, w + s * .022 + f * .050 + n * .003, .0118, .0100), .010)     # the heel, little finger's side
        a = self.arm
        for o in (-.0105, .0105):                                              # the wrist, wider than thick
            side = (s - a * s.dot(a)).normalized()
            palm = smin(palm, cone(w + s * o * .9 + f * .004, w + a * .085 + side * o * 1.15, .0148, .0175), .012)
        fing = None
        for pts, rs in self.chains:
            c = None
            for j in range(3):
                d = cone(pts[j], pts[j + 1], rs[j] * (.97 if j else 1.0), rs[j + 1])
                c = d if c is None else smin(c, d, .0022)
            for j in (1, 2):                                                    # the joints are a little thicker than the bones between
                c = smin(c, np.linalg.norm(P - np.array(pts[j], np.float32), axis=1) - rs[j] * 1.045, .002)
            fing = c if fing is None else smin(fing, c, .0011)                   # (fingers side by side keep the line between them)
        for (pts, rs) in self.chains:                                            # the knuckles
            palm = smin(palm, np.linalg.norm(P - np.array(pts[0] - n * .0022, np.float32), axis=1) - rs[0] * 1.07, .004)
        d = smin(palm, fing, .0065)
        tp, tr = self.thumb
        t = None
        for j in range(3):
            c = cone(tp[j], tp[j + 1], tr[j], tr[j + 1])
            t = c if t is None else smin(t, c, .003)
        ball = cone(w + f * .016 - s * .012 + n * .004, tp[0], .0135, tr[0] * 1.05)
        web = cone(tp[0].lerp(tp[1], .45), self.kn[0] - f * .016, .0088, .0085)
        return smin(smin(d, smin(ball, web, .012), .011), t, .0055)

    def mesh(self, faces):
        pts = [p for c in self.chains for p in c[0]] + self.thumb[0] + [self.w, self.w + self.arm * .05]
        lo = np.array([min(p[i] for p in pts) - .024 for i in range(3)]); hi = np.array([max(p[i] for p in pts) + .024 for i in range(3)])
        ax = [np.arange(lo[i], hi[i], CELL) for i in range(3)]
        G = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3)
        F = np.concatenate([self.field(c) for c in np.array_split(G, 12)])
        cut = (G - np.array(self.w)) @ np.array(self.arm) - .046                    # the hand ends inside the cuff
        F = np.maximum(F, cut).reshape([len(a) for a in ax])
        vv, ff, _, _ = marching_cubes(F, 0.0, spacing=(CELL,) * 3)
        vv += lo
        me = bpy.data.meshes.new(self.name); me.from_pydata([V((v[0], -v[2], v[1])) for v in vv.tolist()], [], ff[:, ::-1].tolist()); me.update()
        o = bpy.data.objects.new(self.name, me); bpy.context.collection.objects.link(o)
        bpy.context.view_layer.objects.active = o
        md = o.modifiers.new("d", "DECIMATE"); md.ratio = faces / len(me.polygons)
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
        bpy.ops.object.modifier_apply(modifier="d")
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
        return o

    def sleeve(self):
        """the jacket's sleeve: a ribbed cuff, then cloth in folds, on past the edge of the picture"""
        a = self.arm
        side = (self.s - a * self.s.dot(a)).normalized(); up = a.cross(side)
        n = 20
        rows = [(.030, .0165, 0), (.0285, .0215, 0), (.031, .0238, 0), (.040, .0246, 0), (.052, .0244, 0), (.058, .0236, 0), (.064, .0272, 1)]
        k = 11
        rows += [(.064 + (self.len - .064) * (i + 1) / k, .0285 + .016 * ((i + 1) / k) ** .8, 1) for i in range(k)]
        vs, fs = [], []
        for ri, (l, r, soft) in enumerate(rows):
            for i in range(n):
                t = math.tau * i / n
                q = r
                if soft:                                                       # folds: rings pushed together near the cuff, slack underneath
                    q += .0030 * math.sin(ri * 2.35 + 1.3 * math.sin(t + ri * .7)) * (1.2 - .5 * l / self.len) + .0035 * noise.noise(V((math.cos(t) * 1.6, math.sin(t) * 1.6, l * 26)))
                c = self.w + a * (l + (.0035 * math.sin(t * 2 + ri) if soft else 0))
                vs.append(c + side * math.cos(t) * q * 1.16 + up * math.sin(t) * q)
        for ri in range(len(rows) - 1):
            for i in range(n):
                fs.append([ri * n + i, ri * n + (i + 1) % n, (ri + 1) * n + (i + 1) % n, (ri + 1) * n + i])
        me = bpy.data.meshes.new(self.name + "_sleeve"); me.from_pydata([V((v.x, -v.z, v.y)) for v in vs], [], fs); me.update()
        o = bpy.data.objects.new(self.name + "_sleeve", me); bpy.context.collection.objects.link(o)
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
        c = V((0, 0, 0))                                                       # (an open tube: make sure it faces out)
        f0 = me.polygons[len(me.polygons) // 2]; ctr = self.w + a * ((V((f0.center.x, f0.center.z, -f0.center.y)) - self.w).dot(a)); out = V((f0.center.x, f0.center.z, -f0.center.y)) - ctr
        if out.dot(V((f0.normal.x, f0.normal.z, -f0.normal.y))) < 0:
            me.flip_normals()
        return o

    # ---- paint
    def paint(self, P, N, cloth):
        """colours (0..1, sRGB) for points P with normals N; cloth: which of them are sleeve"""
        n_ = len(P)
        grain = np.array([noise.noise(V(p) * 900) for p in P.tolist()]); blot = np.array([noise.noise(V(p) * 85) for p in P.tolist()]); fine = np.array([noise.noise(V(p) * 320) for p in P.tolist()])
        occ = np.zeros(n_)
        for h in (.003, .007, .013):
            occ += np.clip(1 - self.field(P + N * h) / h, 0, 1.4) / 3
        C = np.tile(np.array([.790, .585, .470]), (n_, 1))
        dors = -(N @ np.array(self.n))
        red, dark, nail, rim = np.zeros(n_), np.zeros(n_), np.zeros(n_), np.zeros(n_)
        sets = [(pts, rs, False) for pts, rs in self.chains] + [(self.thumb[0], self.thumb[1], True)]
        for pts, rs, is_thumb in sets:
            A = [np.array(p) for p in pts]
            for j in range(4):
                d = np.linalg.norm(P - A[j], axis=1)
                red += np.exp(-(d / (rs[j] * 1.5)) ** 2) * (.75 if j in (0, 1) else .5)
            for j in (1, 2):                                                  # creases across the joints
                ax = (A[j + 1] - A[j - 1]); ax /= np.linalg.norm(ax)
                t = (P - A[j]) @ ax; d = np.linalg.norm(P - A[j], axis=1)
                near = d < rs[j] * 1.5
                for off in (-.0024, 0, .0024):
                    dark += near * np.exp(-((t - off) / .00055) ** 2) * (.55 if off else .8)
            # the nail
            ax = A[3] - A[2]; L = np.linalg.norm(ax); ax /= L
            bend = A[2] - A[1]; bend /= np.linalg.norm(bend)
            back = bend - ax * (bend @ ax)
            if np.linalg.norm(back) < .12:
                back = -np.array(self.n) if not is_thumb else (A[3] - np.array(self.thing.near(V(A[3]))[1]))
                back = back - ax * (back @ ax)
            back /= np.linalg.norm(back)
            lat = np.cross(ax, back)
            q = P - A[2]
            u, v, up = (q @ ax) / (L + rs[3]), (q @ lat) / rs[3], q @ back
            on = (up > rs[3] * .28) & (np.linalg.norm(q - np.outer(q @ ax, ax), axis=1) < rs[3] * 1.5)
            e = np.maximum(np.abs(v) / .74, np.abs(u - .70) / .27)
            nail = np.maximum(nail, on * (e < .9)); rim = np.maximum(rim, on * ((e >= .9) & (e < 1.12)))
            tip = on * (e < .9) * (u > .885)
            C[tip > 0] = [.80, .74, .64]
        free = C[:, 2] > .6
        C += np.outer(np.clip(red, 0, 1.2), [.035, -.055, -.050])
        w, f, s = (np.array(x) for x in (self.w, self.f, self.s))
        for (o, L, _, _), k in zip(FINGERS, self.kn):                             # sinews on the back of the hand
            ab = np.array(k) - (w + s * o * .4); t = np.clip(((P - w - s * o * .4) @ ab) / (ab @ ab), 0, 1); d = np.linalg.norm(P - (w + s * o * .4) - t[:, None] * ab - np.array(self.n) * -.012, axis=1)
            C += np.outer(np.exp(-(d / .0035) ** 2) * np.clip(dors, 0, 1) * (t > .25) * .5, [.05, .045, .04])
        d = (P - w) @ s + .006 * np.sin((P - w) @ f * 90)                              # one vein
        C += np.outer(np.exp(-((d - .004) / .0014) ** 2) * (dors > .4) * .5, [-.05, -.02, .0])
        nl = nail.astype(bool) & ~free
        C[nl] = np.array([.835, .625, .545]) + np.outer(fine[nl], [.02, .02, .02])
        C *= (1 - .33 * np.clip(rim, 0, 1))[:, None]
        C *= (1 - .30 * np.clip(dark, 0, 1))[:, None]
        C *= (1 + .055 * grain + .06 * blot)[:, None]
        dirt = np.clip(blot * 1.6 + fine * .7 - .22, 0, 1)
        C = C * (1 - .20 * dirt[:, None]) + np.outer(dirt, [.026, .018, .012])
        C *= (1 - .55 * np.clip(occ, 0, 1))[:, None]
        # the sleeve
        a = np.array(self.arm); q = P - w; l = q @ a; rad = q - np.outer(l, a)
        side = s - a * (s @ a); side /= np.linalg.norm(side); up = np.cross(a, side)
        t = np.arctan2(rad @ up, rad @ side)
        S = np.tile(np.array([.375, .355, .368]), (n_, 1)) * (1 + .10 * fine + .16 * grain + .10 * blot)[:, None]
        S *= (.90 + .10 * np.sign(np.sin(l * 2600) * np.sin(t * 74)))[:, None]             # the weave
        S *= (1 - .45 * (np.abs(np.sin(t * .5 - .55)) < .022))[:, None]                    # the seam and its stitches
        S *= (.80 + .30 * np.clip(.5 + .5 * np.sin(l * 190 + 1.4 * np.sin(t + l * 30)) + .35 * blot, 0, 1))[:, None]    # folds
        S *= (.62 + .38 * np.clip(.65 + .5 * (N @ np.array([0, 1, 0])), 0, 1))[:, None]
        cuff = l < .0585
        R = np.tile(np.array([.285, .270, .285]), (n_, 1)) * (1 + .10 * grain)[:, None]
        R *= (.72 + .34 * (np.sin(t * 34) > -.15))[:, None]                                 # ribs
        R[l < .0305] *= .32                                                                # inside the cuff
        R[(l > .0555)] *= .6
        S = np.where(cuff[:, None], R, S)
        S = S * (1 - .3 * dirt[:, None])
        return np.clip(np.where(cloth[:, None], S, C), 0, 1)


def build():
    gun = geometry(INV + "Weapons/INV_Handgun.glb")
    H = []
    g = Thing(gun)
    tilt = V((0, -.27, -.96)).normalized()
    c, s = math.cos(.34), math.sin(.34)
    right = Hand("gun_right", g, (.029, .040, .026), tilt * c + V((1, 0, 0)) * s, V((-1, 0, 0)) * c + tilt * s, (.17, -.36, 1.0),
                 [(.004, .058, .088), (-.0195, .0655, .064), (-.0225, .0765, .034), (-.0215, .0815, .009)], index=[(.0225, .0715, -.012), (.0215, .0765, -.034), (.0205, .0785, -.052)], spread=.0)
    H.append(right)
    rm = right.mesh(4200); solid = ([V((v.co.x, v.co.z, -v.co.y)) for v in rm.data.vertices], [list(p.vertices) for p in rm.data.polygons])
    both = Thing(gun, solid)
    c, s = math.cos(.10), math.sin(.10)
    left = Hand("gun_support", both, (-.040, .026, .016), tilt * c + V((-1, 0, 0)) * s, V((1, 0, 0)) * c + tilt * s, (-.34, -.36, 1.0),
                [(-.040, .046, .058), (-.0375, .0585, .036), (-.0335, .0655, .010), (-.0300, .0680, -.012)], spread=.0, seat=.0098)
    H.append(left)
    torch = geometry(INV + "Story_Items/INV_Flashlight.glb")
    H.append(Hand("torch", Thing(torch), (.034, .018, .016), (.12, -.62, -.77), (-1, -.05, 0), (.30, -.12, 1.0),
                  [(.026, .064, .046), (.0140, .0700, .022), (.0060, .0700, -.006), (.002, .0690, -.026)], spread=.03))
    fwd = [(.024, .030, .040), (-.002, .036, .044), (-.028, .034, .030), (-.038, .032, .006)]
    H.append(Hand("bottle", Thing(centred(INV + "Food_And_Supplies/INV_WaterBottle.glb", SIZE["bottle"])), (.040, -.010, -.012), (.30, .02, -.95), (-1, 0, -.3), (.36, -.52, 1.0), fwd, arm_len=.42, spread=.02))
    vs, fs = centred(INV + "Food_And_Supplies/INV_EnergySnack.glb", SIZE["bar"])
    H.append(Hand("bar", Thing(([V((v.x, -v.z, v.y)) for v in vs], fs)), (.034, -.034, -.010), (.30, .02, -.95), (-1, 0, -.3), (.36, -.52, 1.0),     # (held upright)
                  [(.026, .000, .036), (.008, .010, .030), (-.008, .022, .022), (-.012, .034, .019)], arm_len=.42, spread=.02))
    H.append(Hand("pack", Thing(centred(INV + "Medical/INV_PainkillerPack.glb", SIZE["pack"])), (.052, -.014, -.028), (-.55, .10, -.83), (-.83, 0, .55), (.50, -.50, 1.0),
                  [(.074, .004, .034), (.056, .012, .036), (.034, .014, .028), (.016, .014, .023)], arm_len=.42, spread=.03))
    H.append(Hand("can", Thing(centred(INV + "Food_And_Supplies/INV_CannedFood.glb", SIZE["can"])), (.048, -.004, -.014), (.30, .02, -.95), (-1, 0, -.3), (.36, -.52, 1.0),
                  [(.034, .030, .046), (.006, .036, .054), (-.022, .034, .046), (-.040, .032, .026)], arm_len=.42, spread=.02))
    # flat against something big and round that is pushed off (the Hound's throat, game/enemies/mimic_hound.gd): its middle at the origin, the player towards +z. The left one is this one mirrored.
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=20, radius=1.0)
    ball = bpy.context.object.data; vs = [V((v.co.x * .10, v.co.z * .15, -v.co.y * .10)) for v in ball.vertices]
    H.append(Hand("shove", Thing((vs, [list(q.vertices) for q in ball.polygons])), (.062, .045, .088), (-.10, .93, -.34), (-.52, -.10, -.85), (.30, -.72, .80),
                  [(.052, -.026, .112), (.022, -.008, .116), (-.004, .014, .110), (-.018, .034, .106)], arm_len=.50, spread=.10))
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cols, rows, px = SHEET
    img = np.zeros((rows * px, cols * px, 3))
    objs = []
    for i, h in enumerate(H):
        o = h.mesh(3000); sl = h.sleeve()
        nskin = len(o.data.polygons)
        for q, x0, wide in ((o, 0.0, .70), (sl, .705, .295)):                          # the skin gets most of the sheet: it is what is looked at
            bpy.ops.object.select_all(action="DESELECT"); q.select_set(True); bpy.context.view_layer.objects.active = q
            bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.008); bpy.ops.object.mode_set(mode="OBJECT")
            q.data.uv_layers.active.name = "UVMap"
            for l in q.data.uv_layers.active.data:
                l.uv = (x0 + l.uv[0] * wide, l.uv[1])
        nskin = len(o.data.polygons)
        bpy.ops.object.select_all(action="DESELECT"); sl.select_set(True); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.object.join()
        me = o.data
        for p in me.polygons:
            p.use_smooth = True
        uv = me.uv_layers.active.data
        tile, cov = np.zeros((px, px, 3)), np.zeros((px, px), bool)
        TP, TN, TC, TI = [], [], [], []
        w, arm = h.w, h.arm
        sleeve_v = set()
        me.update()
        for p in me.polygons:
            U = np.array([uv[l].uv[:] for l in p.loop_indices]) * px
            vs = [me.vertices[k] for k in p.vertices]
            Q = np.array([(v.co.x, v.co.z, -v.co.y) for v in vs]); NN = np.array([(v.normal.x, v.normal.z, -v.normal.y) for v in vs])
            x0, y0 = np.floor(U.min(0) - 1).astype(int); x1, y1 = np.ceil(U.max(0) + 1).astype(int)
            gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, px)), np.arange(max(y0, 0), min(y1, px)))
            if gx.size == 0:
                continue
            pt = np.stack([gx.ravel() + .5, gy.ravel() + .5], 1)
            T = np.array([[U[0][0] - U[2][0], U[1][0] - U[2][0]], [U[0][1] - U[2][1], U[1][1] - U[2][1]]])
            det = np.linalg.det(T)
            if abs(det) < 1e-9:
                continue
            lam = (np.linalg.inv(T) @ (pt - U[2]).T).T
            L = np.column_stack([lam, 1 - lam.sum(1)])
            e = .9 / math.sqrt(abs(det))
            ok = (L > -e).all(1)
            L = np.clip(L[ok], 0, 1); L /= L.sum(1, keepdims=True)
            TP.append(L @ Q); TN.append(L @ NN); TI.append(pt[ok].astype(int)); TC.append(np.full(ok.sum(), p.index >= nskin))
        P, N, I, K = np.concatenate(TP), np.concatenate(TN), np.concatenate(TI), np.concatenate(TC)
        N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        col = h.paint(P, N, K)
        tile[I[:, 1], I[:, 0]] = col; cov[I[:, 1], I[:, 0]] = True
        for _ in range(4):                                                          # colour past the edges of the islands
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                sh = np.roll(tile, (dy, dx), (0, 1)); sc = np.roll(cov, (dy, dx), (0, 1)); m_ = sc & ~cov
                tile[m_] = sh[m_]; cov |= m_
        cx, cy = i % cols, i // cols
        img[cy * px:(cy + 1) * px, cx * px:(cx + 1) * px] = tile
        for l in uv:
            l.uv = ((l.uv[0] + cx) / cols, (l.uv[1] + cy) / rows)
        o.name = h.name; me.name = h.name
        objs.append(o)
        # what it is worth: how the fingers lie on the thing
        gaps = []
        for pts, rs in h.chains:
            gaps.append("%.1f" % (1000 * (h.thing.seg(pts[2], pts[3]) - rs[3])))
        print("%-12s %5d tris  palm %.1f mm off the bones  fingertips off the thing (mm): %s  thumb %.1f" % (h.name, len(me.polygons), h.seated * 1000, " ".join(gaps), 1000 * (h.thing.seg(h.thumb[0][2], h.thumb[0][3]) - h.thumb[1][3])))
        deep = [h.thing.near(V((v.co.x, v.co.z, -v.co.y)))[0] for v in me.vertices]
        k = min(range(len(deep)), key=lambda i: deep[i]); v = me.vertices[k].co
        print("             bends %s; skin inside the thing: %d of %d points, the deepest %.1f mm at (%.3f %.3f %.3f)" % (h.bend, sum(d < -.0015 for d in deep), len(deep), -1000 * deep[k], v.x, v.z, -v.y))
        if "-v" in sys.argv:
            for pts, _ in h.chains + [h.thumb]:
                print("               ", " ".join("(%.3f %.3f %.3f)" % tuple(q) for q in pts))
    from PIL import Image
    Image.fromarray((np.round(img[::-1] * 48) / 48 * 255).astype(np.uint8)).save(os.path.join(OUT, "hands_tex.png"), optimize=True)
    mat = bpy.data.materials.new("hands"); mat.use_nodes = True
    for o in objs:
        o.data.materials.clear(); o.data.materials.append(mat)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "hands.glb"), export_format="GLB", export_animations=False, export_vertex_color="NONE")
    print(os.path.getsize(os.path.join(OUT, "hands.glb")) // 1024, "KB")


if __name__ == "__main__":
    build()
