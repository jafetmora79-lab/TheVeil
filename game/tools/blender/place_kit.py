"""THE VEIL - building kit for the places of Chapters 13 - 16 (used by make_places.py). Works in the game's own axes, metres, in the frame of the place (see game/world/place_kit.gd).
A face is given either a MATERIAL (its look comes from place_kit.gd by name: the game's own textures, world mapped, so nothing needs a UV) or a PANEL of the picture sheet (make_place_art.py).
Rooms are closed shells: floor, ceiling and four walls cut by openings whose reveals reach the next room's wall, so there is nothing to see through."""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import mesh_kit as K
from mesh_kit import V
from mathutils import Matrix

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "prototypes", "places")
SHEET = json.load(open(os.path.join(OUT, "sheet.json")))
MATS = """cream green trim conc conc_dark damp lino ceil steel steel_dark galv rust stone stone_dark flag joint brick wood wood_dark black yellow red white paper cardboard glass cloth tin tile_roof
 lamp_pw lamp_lo lamp_em lamp_on lamp_cold void line_a line_b line_c brass bone shell blood log canvas""".split()
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
QUART = math.pi / 2


class M(K.Mesh):
    def __init__(self, seed=1):
        p = dict(SHEET["panels"])
        p.update({m: (0, 0, 1, 1) for m in MATS})
        super().__init__(SHEET["size"], p)
        self.names = ["sheet"]
        self.col = self.bm.loops.layers.float_color.new("Color")
        self.t = 1.0                                   # the tint of what is drawn next
        self.sh = None                                 # shade(point) -> 0..1 (dirt and dark along floors and ceilings)
        self.r = random.Random(seed)

    def face(self, pts, panel, uvs=None, out=None, mat=0):
        if panel.startswith("sw_"):
            panel = panel[3:]
        n0 = len(self.bm.faces)
        super().face(pts, panel, uvs, out, self.slot(panel) if panel in MATS else 0)
        if len(self.bm.faces) > n0:
            self.bm.faces.ensure_lookup_table()
            f = self.bm.faces[-1]
            for l in f.loops:
                k = self.t * (self.sh(l.vert.co) if self.sh else 1.0)
                l[self.col] = (k, k, k, 1.0)

    # ---- walls and floors
    def cells(self, o, u, v, us, vs, n, pan, holes=()):
        """a flat sheet cut into cells: o + u*a + v*b; pan(b_mid) or a name; holes [(a0, a1, b0, b1)]"""
        o, u, v = V(o), V(u), V(v)
        us, vs = sorted(set(round(a, 4) for a in us)), sorted(set(round(b, 4) for b in vs))
        t0 = self.t
        for i in range(len(us) - 1):
            tint = t0 * self.r.uniform(.93, 1.05)
            for j in range(len(vs) - 1):
                a, b = (us[i] + us[i + 1]) / 2, (vs[j] + vs[j + 1]) / 2
                if any(h[0] < a < h[1] and h[2] < b < h[3] for h in holes):
                    continue
                self.t = tint
                self.face([o + u * us[i] + v * vs[j], o + u * us[i + 1] + v * vs[j], o + u * us[i + 1] + v * vs[j + 1], o + u * us[i] + v * vs[j + 1]], pan(b) if callable(pan) else pan, None, n)
        self.t = t0

    def wall(self, o, u, w, h, n, bands, holes=(), step=1.8):
        """bands [(up to this height, material)]; panels about `step` wide, each a hair lighter or darker"""
        k = max(1, round(w / step))
        us = [w * i / k for i in range(k + 1)] + [a for q in holes for a in q[:2]]
        vs = [0.0, h, min(.5, h / 2), max(h - .6, h / 2)] + [b for b, _ in bands if b < h] + [b for q in holes for b in q[2:] if b < h]
        self.cells(o, u, Y, us, vs, n, lambda b: next(m for t, m in bands if b < t), holes)

    def stones(self, o, u, w, h, n, course=.45, length=(.7, 1.4), holes=(), pan="stone", out=.05, v=Y):
        """a wall of dressed blocks: every block stands out a little differently, bevelled, on a dark bed that closes the joints"""
        o, u, n, v = V(o), V(u), V(n), V(v)
        self.cells(o, u, v, [0, w] + [a for q in holes for a in q[:2]], [0, h] + [b for q in holes for b in q[2:] if b < h], n, "joint", holes)
        rows = [0.0]
        k = max(1, round(h / course))
        rows = [h * i / k for i in range(k + 1)]
        for q in holes:                                  # (a course ends at the head of every opening)
            if q[3] < h - .05:
                near = min(range(1, len(rows) - 1), key=lambda i: abs(rows[i] - q[3])) if len(rows) > 2 else 0
                if near:
                    rows[near] = q[3]
        rows = sorted(set(rows))
        t0 = self.t
        for j in range(len(rows) - 1):
            y0, y1 = rows[j], rows[j + 1]
            if y1 - y0 < .06:
                continue
            cuts = [(0.0, w)]
            for q in holes:
                if q[2] < (y0 + y1) / 2 < q[3]:
                    cuts = [s for a, b in cuts for s in ((a, min(b, q[0])), (max(a, q[1]), b)) if s[1] - s[0] > .05]
            for a, b in cuts:
                x = a
                while x < b - .02:
                    l = self.r.uniform(*length)
                    e = b if b - x < l * 1.5 else x + l
                    d = self.r.uniform(.012, out)
                    g, c = .008, .02
                    self.t = t0 * self.r.uniform(.72, 1.08)
                    p = lambda s, t, q_: o + u * s + v * t + n * q_
                    f = [p(x + g + c, y0 + g + c, d), p(e - g - c, y0 + g + c, d), p(e - g - c, y1 - g - c, d), p(x + g + c, y1 - g - c, d)]
                    r_ = [p(x + g, y0 + g, 0), p(e - g, y0 + g, 0), p(e - g, y1 - g, 0), p(x + g, y1 - g, 0)]
                    self.face(f, pan, None, n)
                    m_ = (f[0] + f[2]) / 2
                    for i in range(4):
                        q_ = [r_[i], r_[(i + 1) % 4], f[(i + 1) % 4], f[i]]
                        self.face(q_, pan, None, sum(q_, V((0, 0, 0))) / 4 - m_ + n * .02)
                    x = e
        self.t = t0

    def reveal(self, side, x0, x1, z0, z1, y0, c, w, h, d, pan, sill=True, b0=0.0):
        """the inside of an opening in one wall of a room, `d` deep, to the next room's wall"""
        o, u, n = self._side(side, x0, x1, z0, z1, y0)
        a0, a1 = c - w / 2, c + w / 2
        base = o - u * o.dot(u)                                # c is a coordinate of the place, not a distance along the wall
        p = lambda a, b, e: V((0, 0, 0)) + base + u * a + Y * b - n * e
        self.face([p(a0, b0, 0), p(a0, b0, d), p(a0, h, d), p(a0, h, 0)], pan, None, u)
        self.face([p(a1, b0, 0), p(a1, b0, d), p(a1, h, d), p(a1, h, 0)], pan, None, -u)
        self.face([p(a0, h, 0), p(a1, h, 0), p(a1, h, d), p(a0, h, d)], pan, None, -Y)
        if sill:
            self.face([p(a0, b0, 0), p(a1, b0, 0), p(a1, b0, d), p(a0, b0, d)], pan, None, Y)

    @staticmethod
    def _side(side, x0, x1, z0, z1, y0):
        return {"n": (V((x0, y0, z0)), X, Z), "s": (V((x0, y0, z1)), X, -Z), "w": (V((x0, y0, z0)), Z, X), "e": (V((x1, y0, z0)), Z, -X)}[side]

    def room(self, x0, x1, z0, z1, y0, h, style, doors=(), floor="lino", ceil="ceil", skip="", step=1.8, reveal="trim", course=.45, length=(.7, 1.4), out=.05):
        """doors: (side, centre along the wall, width, height, depth of the reveal to build here (0 = the other room builds it)[, sill height])"""
        self.home()
        self.sh = lambda p: min(1.0, .62 + .76 * max(0.0, (p.y - y0))) * min(1.0, .72 + .6 * max(0.0, y0 + h - p.y))
        for side in "nswe":
            if side in skip:
                continue
            o, u, n = self._side(side, x0, x1, z0, z1, y0)
            w = (x1 - x0) if side in "ns" else (z1 - z0)
            s0 = x0 if side in "ns" else z0
            holes = [(d[1] - d[2] / 2 - s0, d[1] + d[2] / 2 - s0, d[5] if len(d) > 5 else -.01, d[3]) for d in doors if d[0] == side]
            if style == "stone":
                self.stones(o, u, w, h, n, course, length, holes, out=out)
            else:
                self.wall(o, u, w, h, n, STYLES[style], holes, step)
        for d in doors:
            if d[4] > 0:
                self.reveal(d[0], x0, x1, z0, z1, y0, d[1], d[2], d[3], d[4], "stone_dark" if style == "stone" else reveal, True, d[5] if len(d) > 5 else 0.0)
        k = lambda a, b, s: [a + (b - a) * i / max(1, round((b - a) / s)) for i in range(max(1, round((b - a) / s)) + 1)]
        self.sh = None
        fs = 1.1 if floor == "flag" else 2.0
        t0 = self.t
        if floor:
            zs = k(0, z1 - z0, fs)
            for i in range(len(zs) - 1):
                self.t = t0 * self.r.uniform(.86, 1.02)
                self.cells((x0, y0, z0), X, Z, k(0, x1 - x0, fs), zs[i:i + 2], Y, floor)
        self.t = t0 * .8
        if ceil:
            self.cells((x0, y0 + h, z0), X, Z, k(0, x1 - x0, 2.4), k(0, z1 - z0, 2.4), -Y, ceil)
        self.t = t0

    # ---- fittings (drawn facing +z, at the current placement)
    def on(self, x, y, z, facing=0.0):
        """place what follows at a spot of a wall, turned to look along `facing` (0 +z, 1 +x, 2 -z, 3 -x)"""
        return self.at(x, y, z, facing * QUART)

    def frame(self, w, h, t=.09, d=.05, pan="steel_dark"):
        for s in (-1, 1):
            self.box((s * (w / 2 + t / 2), h / 2, 0), (t, h, d), pan)
        self.box((0, h + t / 2, 0), (w + 2 * t, t, d), pan)

    def sign(self, pan, w, y=0.0, x=0.0, z=0.0, backing="steel_dark"):
        pw, ph = SHEET["panels"][pan][2:]
        h = w * ph / pw
        self.box((x, y, z + .01), (w + .03, h + .03, .02), backing)
        self.plate((x, y, z + .0225), w, h, pan)
        for sx in (-1, 1):
            self.ball((x + sx * (w / 2 - .02), y, z + .022), .008, "galv", 5, 3)

    def leaf(self, w, h, pan="steel", d=.05, bar=False, side=1):
        """a steel door leaf from x 0 (hinges) to x w"""
        self.box((w / 2, h / 2, 0), (w - .01, h - .01, d), pan)
        for f in (-1, 1):
            z = f * (d / 2 + .006)
            self.box((w / 2, .14, z), (w - .08, .24, .012), "galv")
            for y in (.62, h - .62):
                self.box((w / 2, y, z), (w - .24, .5 if y < 1 else .62, .01), pan, bevel=.004)
            for y in (.3, h / 2, h - .3):
                self.box((.13, y, z), (.24, .05, .014), "steel_dark")
            if bar and f > 0:
                self.tube([(.12, 1.02, z), (.12, 1.02, z + .07), (w - .12, 1.02, z + .07), (w - .12, 1.02, z)], .018, "red", 6)
            else:
                self.box((w - .09, 1.03, z), (.06, .2, .014), "galv")
                self.tube([(w - .09, 1.05, z), (w - .09, 1.05, z + f * .05), (w - .21, 1.05, z + f * .05)], .012, "galv", 6)
        for y in (.3, h / 2, h - .3):
            self.tube([(0, y - .07, 0), (0, y + .07, 0)], .022, "black", 7)

    def tubelight(self, length=1.2, pan="lamp_pw", drop=0.0):
        """a fluorescent fitting under a ceiling (origin on the ceiling, along x)"""
        if drop:
            for s in (-1, 1):
                self.tube([(s * length * .38, 0, 0), (s * length * .38, -drop, 0)], .006, "steel_dark", 4)
        self.box((0, -drop - .03, 0), (length, .06, .2), "white")
        for s in (-1, 1):
            self.tube([(-length / 2 + .05, -drop - .085, s * .05), (length / 2 - .05, -drop - .085, s * .05)], .018, pan, 6)
            self.box((s * (length / 2 - .03), -drop - .075, 0), (.03, .05, .18), "steel_dark")

    def bulkhead(self, pan="lamp_on", r=.11):
        """a caged lamp on a wall (looks along +z)"""
        self.box((0, 0, .015), (.2, .28, .03), "steel_dark")
        self.ball((0, 0, .06), r, pan, 8, 6, (.75, 1.05, .7))
        for i in (-1, 0, 1):
            self.tube([(i * .055, -.13, .03), (i * .06, -.09, .13), (i * .06, .09, .13), (i * .055, .13, .03)], .006, "black", 4)
        for y in (-.06, .06):
            self.tube([(-.1, y, .03), (-.08, y, .125), (.08, y, .125), (.1, y, .03)], .006, "black", 4)

    def pipe(self, path, r=.05, pan="galv", every=2.2, wall=None):
        """a pipe with couplings and, towards `wall` (a direction), brackets"""
        self.tube(path, r, pan, 8)
        for a, b in zip(path, path[1:]):
            a, b = V(a), V(b)
            l = (b - a).length
            if l < 1.0:
                continue
            d = (b - a) / l
            k = max(1, int(l / every))
            for i in range(k):
                c = a + d * (l * (i + .5) / k)
                self.tube([c - d * .04, c + d * .04], r * 1.35, "steel_dark", 8)
                if wall is not None:
                    w = V(wall)
                    self.tube([c, c + w], .012, "steel_dark", 4)
                    self.tube([c + d * .02 + w * .98, c - d * .02 + w * .98], .04, "steel_dark", 6)

    def valve(self, r=.14, pan="red"):
        """a hand wheel (looks along +z)"""
        self.tube([(0, 0, 0), (0, 0, .12)], .02, "galv", 6)
        self.ring((0, 0, .12), r, .014, pan)
        for i in range(4):
            a = i * QUART
            self.tube([(0, 0, .12), (math.cos(a) * r, math.sin(a) * r, .12)], .009, pan, 4)

    def ring(self, c, r, t, pan, n=16, plane="xy", seg=5):
        c = V(c)
        f = {"xy": lambda a: V((math.cos(a), math.sin(a), 0)), "xz": lambda a: V((math.cos(a), 0, math.sin(a))), "yz": lambda a: V((0, math.cos(a), math.sin(a)))}[plane]
        ax = {"xy": Z, "xz": Y, "yz": X}[plane]
        P = lambda i, j: c + f(math.tau * i / n) * (r + t * math.cos(math.tau * j / seg)) + ax * t * math.sin(math.tau * j / seg)
        for i in range(n):
            m = c + f(math.tau * (i + .5) / n) * r
            for j in range(seg):
                q = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)]
                self.face(q, pan, None, sum(q, V((0, 0, 0))) / 4 - m)

    def chain(self, path, r=.035, pan="rust"):
        """links along a path, every other one turned"""
        pts = [V(p) for p in path]
        k = 0
        for a, b in zip(pts, pts[1:]):
            l = (b - a).length
            n = max(1, int(l / (r * 3.4)))
            d = (b - a) / l
            s1 = d.cross(Y if abs(d.y) < .9 else X).normalized()
            s2 = d.cross(s1)
            for i in range(n):
                c = a + d * (l * (i + .5) / n)
                s = s1 if k % 2 else s2
                k += 1
                h = l / n * .72
                self.tube([c - d * h, c - d * h * .5 + s * r, c + d * h * .5 + s * r, c + d * h, c + d * h * .5 - s * r, c - d * h * .5 - s * r, c - d * h], r * .3, pan, 4)

    def chunk(self, c, s, pan="conc", tilt=.6, jag=.22):
        """a broken lump: a box with every corner knocked about, turned at random"""
        r = self.r
        R = Matrix.Rotation(r.uniform(0, 6.28), 3, "Y") @ Matrix.Rotation(r.uniform(-tilt, tilt), 3, "X") @ Matrix.Rotation(r.uniform(-tilt, tilt), 3, "Z")
        q = {}
        for i in (-1, 1):
            for j in (-1, 1):
                for k in (-1, 1):
                    q[i, j, k] = V(c) + R @ V((i * s[0] / 2 * (1 - r.random() * jag * 2), j * s[1] / 2 * (1 - r.random() * jag * 2), k * s[2] / 2 * (1 - r.random() * jag * 2)))
        t0 = self.t
        self.t = t0 * r.uniform(.68, 1.05)
        for f in ([(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)], [(1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)], [(1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)],
                  [(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)], [(-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)], [(-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)]):
            p = [q[k] for k in f]
            m = sum(p, V((0, 0, 0))) / 4
            for tri in ((p[0], p[1], p[2]), (p[0], p[2], p[3])):
                self.face(list(tri), pan, None, m - V(c))
        self.t = t0

    def heap(self, c, size, n, pan="conc", other="brick", big=.6, rebar=0):
        """a pile of rubble standing on the floor: large lumps low in the middle, small ones round the foot"""
        r = self.r
        cx, y, cz = c
        w, h, d = size
        for i in range(n):
            a, q = r.uniform(0, math.tau), r.random() ** .6
            x, z = math.cos(a) * q * w / 2, math.sin(a) * q * d / 2
            top = h * (1 - q ** 1.6)
            s = big * (1 - .6 * q) * r.uniform(.6, 1.15)
            yy = r.uniform(0, 1) * max(0, top - s * .35)
            self.chunk((cx + x, y + yy + s * .22, cz + z), (s * 1.25, s * .75, s), other if r.random() < .25 else pan)
        for i in range(rebar):
            a = r.uniform(0, math.tau)
            p = V((cx + math.cos(a) * w * .22, y + h * .35, cz + math.sin(a) * d * .22))
            e = V((math.cos(a) * .5, r.uniform(.3, .8), math.sin(a) * .5))
            self.tube([p, p + e * .6, p + e + V((r.uniform(-.15, .15), -.1, r.uniform(-.15, .15)))], .012, "rust", 5)

    def lumber(self, a, b, w=.16, d=.16, pan="wood_dark"):
        """a baulk of timber from a to b"""
        a, b = V(a), V(b)
        q = (b - a).to_track_quat("Y", "Z").to_matrix().to_4x4()
        m0 = self.m
        self.m = m0 @ Matrix.Translation((a + b) / 2) @ q
        self.box((0, 0, 0), (w, (b - a).length, d), pan)
        self.m = m0


STYLES = {
    "painted": [(.1, "trim"), (1.22, "green"), (1.28, "trim"), (99, "cream")],
    "gallery": [(.14, "conc_dark"), (1.05, "green"), (1.09, "trim"), (99, "conc")],
    "concrete": [(.3, "conc_dark"), (99, "conc")],
    "damp": [(.35, "conc_dark"), (99, "damp")],
    "drain": [(99, "conc_dark")],
    "cabin": [(99, "wood")],
    "outside": [(.5, "conc_dark"), (1.1, "brick"), (99, "conc")]}


class Place:
    """one .glb: named objects (a node each in the game; a part that moves has its own origin) and the boxes that are solid"""
    all_cols = {}

    def __init__(self, name):
        K.clear()
        self.name, self.n, self.cols, self.tris = name, 0, [], 0

    def add(self, name, m, at=(0, 0, 0), facing=0.0, turn=0.0):
        ob = m.build(name)
        ob.location = (at[0], -at[2], at[1])
        ob.rotation_euler = (0, 0, facing * QUART + turn)
        self.tris += K.tris(ob)
        ca = ob.data.color_attributes
        if len(ca):
            ca.active_color_index = 0
            ca.render_color_index = 0
        self.n += 1
        return ob

    def solid(self, c, s):
        self.cols.append([round(v, 3) for v in (*c, *s)])

    def save(self):
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, self.name + ".glb"), export_format="GLB", export_yup=True, use_selection=False, export_animations=False, export_materials="EXPORT",
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False)
        Place.all_cols[self.name] = self.cols
        print("%-14s %3d objects %6d tris %5d KB" % (self.name, self.n, self.tris, os.path.getsize(os.path.join(OUT, self.name + ".glb")) // 1024))


def finish():
    p = os.path.join(OUT, "solids.json")
    d = json.load(open(p)) if os.path.exists(p) else {}
    d.update(Place.all_cols)
    json.dump(d, open(p, "w"), indent=0, sort_keys=True)
