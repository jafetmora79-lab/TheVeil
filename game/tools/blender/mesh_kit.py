"""THE VEIL - low-poly mesh building for the shops (Blender's bpy). Written in the game's own axes: X right, Y up, +Z = the front, origin on the floor.
Every model uses ONE material ("ShopSheet") whose picture is a texture sheet: a face takes a panel of the sheet, or a plain swatch of it."""
import math
import bpy, bmesh
from mathutils import Vector, Matrix

V = Vector
_mats = {}


def material(name):
    if name not in _mats or _mats[name].name not in bpy.data.materials:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.75
        _mats[name] = m
    return _mats[name]


class Mesh:
    def __init__(self, size, panels):
        self.W, self.H = size
        self.p = panels
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.verify()
        self.m = Matrix()                     # the current placement
        self.names = ["ShopSheet"]

    # ---- placement
    def at(self, x=0, y=0, z=0, ry=0.0, rx=0.0, rz=0.0, s=1.0):
        self.m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(s, 4)
        return self

    def home(self):
        self.m = Matrix()
        return self

    def tex(self, panel, u, v):
        """u right, v DOWN, 0..1 inside the panel"""
        x, y, w, h = self.p[panel if panel in self.p else "sw_" + panel]
        return ((x + u * w) / self.W, 1.0 - (y + v * h) / self.H)

    def face(self, pts, panel, uvs=None, out=None, mat=0):
        pts = [V(p) for p in pts]
        q = []
        uvs = uvs or [(0.5, 0.5)] * len(pts)
        for p, u in zip(pts, uvs):                                        # (drop doubled points: a cap's centre, a pinched end)
            if not q or (p - q[-1][0]).length > 1e-6:
                q.append((p, u))
        if len(q) > 2 and (q[0][0] - q[-1][0]).length <= 1e-6:
            q.pop()
        if len(q) < 3:
            return
        if out is not None:
            n = V((0, 0, 0))
            for i in range(len(q)):
                a, b = q[i][0], q[(i + 1) % len(q)][0]
                n += a.cross(b)
            if n.dot(V(out)) < 0:
                q.reverse()
        vs = [self.bm.verts.new(self.m @ p) for p, _ in q]
        f = self.bm.faces.new(vs)
        f.material_index = mat
        for l, (_, u) in zip(f.loops, q):
            l[self.uv].uv = self.tex(panel, *u)

    # ---- solids
    def box(self, c, s, pan="body", faces=None, skip="", mat=0, bevel=0.0):
        """c centre, s size; faces {"+z": panel} pictures; `bevel` chamfers the four upright edges and the top rim"""
        cx, cy, cz = c
        x, y, z = s[0] / 2, s[1] / 2, s[2] / 2
        fc = faces or {}
        P_ = lambda k: fc.get(k, pan if pan in self.p else "sw_" + pan)
        P_ = (lambda g: (lambda k: g(k) if g(k) in self.p else "sw_" + g(k)))(P_)
        full = [(0, 1), (1, 1), (1, 0), (0, 0)]
        b = min(bevel, x * .9, y * .9, z * .9)
        C = V((cx, cy, cz))
        def f(pts, k, n):
            if k not in skip.split():
                self.face([C + V(p) for p in pts], P_(k), full, n, mat)
        f([(-x + b, -y, z), (x - b, -y, z), (x - b, y - b, z), (-x + b, y - b, z)], "+z", (0, 0, 1))
        f([(x - b, -y, -z), (-x + b, -y, -z), (-x + b, y - b, -z), (x - b, y - b, -z)], "-z", (0, 0, -1))
        f([(x, -y, z - b), (x, -y, -z + b), (x, y - b, -z + b), (x, y - b, z - b)], "+x", (1, 0, 0))
        f([(-x, -y, -z + b), (-x, -y, z - b), (-x, y - b, z - b), (-x, y - b, -z + b)], "-x", (-1, 0, 0))
        f([(-x + b, y, z - b), (x - b, y, z - b), (x - b, y, -z + b), (-x + b, y, -z + b)], "+y", (0, 1, 0))
        f([(-x + b, -y, -z), (x - b, -y, -z), (x - b, -y, z), (-x + b, -y, z)], "-y", (0, -1, 0))
        if b > 0:
            pl = P_("bevel") if "bevel" in fc else P_("")
            for sx in (-1, 1):
                for sz in (-1, 1):
                    self.face([C + V((sx * (x - b), -y, sz * z)), C + V((sx * x, -y, sz * (z - b))), C + V((sx * x, y - b, sz * (z - b))), C + V((sx * (x - b), y - b, sz * z))], pl, None, (sx, 0, sz), mat)
                    self.face([C + V((sx * (x - b), y - b, sz * z)), C + V((sx * x, y - b, sz * (z - b))), C + V((sx * (x - b), y, sz * (z - b)))], pl, None, (sx, 1, sz), mat)
                self.face([C + V((sx * x, y - b, z - b)), C + V((sx * x, y - b, -z + b)), C + V((sx * (x - b), y, -z + b)), C + V((sx * (x - b), y, z - b))], pl, None, (sx, 1, 0), mat)
            for sz in (-1, 1):
                self.face([C + V((-x + b, y - b, sz * z)), C + V((x - b, y - b, sz * z)), C + V((x - b, y, sz * (z - b))), C + V((-x + b, y, sz * (z - b)))], pl, None, (0, 1, sz), mat)

    def lathe(self, prof, seg=12, sx=1.0, sz=1.0, mat=0, cap0=None, cap1=None, turn=0.0, power=2.0):
        """prof: [(y, r, panel of the band that starts here)]; a "wrap" panel goes round once, its middle at the front. power > 2 squares the section off."""
        def pt(a, r, y):
            c, s = math.sin(a), math.cos(a)
            if power != 2.0:
                k = (abs(c) ** power + abs(s) ** power) ** (-1.0 / power)
                c, s = c * k, s * k
            return V((c * r * sx, y, s * r * sz))
        for i in range(len(prof) - 1):
            y0, r0, pn = prof[i]
            y1, r1 = prof[i + 1][0], prof[i + 1][1]
            pn = pn if pn in self.p else "sw_" + pn
            pic = not pn.startswith("sw_")
            slope = V((0, (r0 - r1), 0))
            for j in range(seg):
                t0, t1 = j / seg, (j + 1) / seg
                a0, a1 = (t0 - .5) * math.tau + turn, (t1 - .5) * math.tau + turn
                am = (a0 + a1) / 2
                n = V((math.sin(am) * (y1 - y0 if y1 != y0 else 0), r0 - r1, math.cos(am) * (y1 - y0 if y1 != y0 else 0)))
                self.face([pt(a0, r0, y0), pt(a1, r0, y0), pt(a1, r1, y1), pt(a0, r1, y1)], pn, [(t0, 1), (t1, 1), (t1, 0), (t0, 0)] if pic else None, n if n.length > 1e-9 else None, mat)
        for cap, (y, r, _), n in ((cap0, prof[0], -1), (cap1, prof[-1], 1)):
            if cap:
                cn = cap if cap in self.p else "sw_" + cap
                pts = [pt((j / seg - .5) * math.tau + turn, r, y) for j in range(seg)]
                self.face(pts, cn, [(.5 + math.sin((j / seg - .5) * math.tau) * .5, .5 + math.cos((j / seg - .5) * math.tau) * .5) for j in range(seg)], (0, n, 0), mat)

    def tube(self, path, r, pan, seg=6, mat=0, flat=1.0):
        """a round bar along a path"""
        path = [V(p) for p in path]
        pn = pan if pan in self.p else "sw_" + pan
        rings = []
        up = V((0, 1, 0))
        for i, p in enumerate(path):
            d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            a = d.cross(up if abs(d.dot(up)) < .95 else V((1, 0, 0))).normalized()
            b = d.cross(a).normalized()
            rings.append([p + (a * math.cos(t * math.tau / seg) + b * math.sin(t * math.tau / seg) * flat) * r for t in range(seg)])
        for i in range(len(path) - 1):
            mid = (path[i] + path[i + 1]) / 2
            for j in range(seg):
                k = (j + 1) % seg
                q = [rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]]
                self.face(q, pn, None, sum(q, V((0, 0, 0))) / 4 - mid, mat)
        self.face(rings[0], pn, None, path[0] - path[1], mat)
        self.face(rings[-1], pn, None, path[-1] - path[-2], mat)

    def ball(self, c, r, pan, seg=7, rings=5, sc=(1, 1, 1), mat=0):
        pn = pan if pan in self.p else "sw_" + pan
        C = V(c)
        P_ = lambda i, j: C + V((math.sin(math.pi * i / rings) * math.sin(math.tau * j / seg) * sc[0], math.cos(math.pi * i / rings) * sc[1], math.sin(math.pi * i / rings) * math.cos(math.tau * j / seg) * sc[2])) * r
        for i in range(rings):
            for j in range(seg):
                q = [P_(i, j), P_(i, j + 1), P_(i + 1, j + 1), P_(i + 1, j)]
                self.face(q, pn, None, sum(q, V((0, 0, 0))) / 4 - C, mat)

    def grid(self, fn, nx, ny, pan, uv=None, out=(0, 0, 1), mat=0):
        """a sheet: fn(u, v) -> point, u 0..1 to the right, v 0..1 upward"""
        pn = pan if pan in self.p else "sw_" + pan
        for i in range(nx):
            for j in range(ny):
                c = [(i / nx, j / ny), ((i + 1) / nx, j / ny), ((i + 1) / nx, (j + 1) / ny), (i / nx, (j + 1) / ny)]
                self.face([fn(*k) for k in c], pn, [(uv(*k) if uv else (k[0], 1 - k[1])) for k in c], out, mat)

    def plate(self, c, w, h, pan, facing=(0, 0, 1), mat=0, up=(0, 1, 0)):
        """a printed picture, flat, centred on c, facing `facing`"""
        n = V(facing).normalized()
        u = V(up)
        r = u.cross(n).normalized()
        u = n.cross(r)
        C = V(c)
        self.face([C - r * w / 2 - u * h / 2, C + r * w / 2 - u * h / 2, C + r * w / 2 + u * h / 2, C - r * w / 2 + u * h / 2], pan if pan in self.p else "sw_" + pan, [(0, 1), (1, 1), (1, 0), (0, 0)], n, mat)

    def slot(self, name):
        """another material (e.g. "Glass"): returns its index"""
        if name not in self.names:
            self.names.append(name)
        return self.names.index(name)

    # ---- out
    def build(self, name, smooth=38.0):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.00002)
        for v in self.bm.verts:                            # the game's axes -> Blender's (Z up; the exporter turns it back)
            v.co = V((v.co.x, -v.co.z, v.co.y))
        self.bm.normal_update()
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        for n in self.names:
            me.materials.append(material(n))
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(smooth))
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        bpy.data.meshes.remove(m)


def export(path):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, use_selection=False, export_animations=False, export_materials="EXPORT")


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)
