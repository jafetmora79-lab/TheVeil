"""THE VEIL - every product of the supermarket and the video shop as a low-poly model, all in one file (one mesh per product; the game puts tex/<product>.png on each).
   python game/tools/blender/make_shop_art.py            (first: the texture sheets)
   python game/tools/blender/make_shop_products.py       (needs `pip install bpy`, or: blender -b --python ...)
Output: game/prototypes/shop_products/shop_products.glb.  Front = +Z, origin at the middle of the base; bars and slabs lie on their back, label up."""
import sys, os, math, json, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mesh_kit as K
from mathutils import Vector as V

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "game", "prototypes", "shop_products")


def can(m, w, h, d, v):
    r, big = w / 2, w > .1
    a, b = .07 * h, .93 * h
    if big:                                                         # a coffee tin: a plastic lid instead of a rim
        m.lathe([(0, r * .95, "metal"), (.006, r, "metal"), (a, r, "metal"), (a, r * .985, "wrap"), (b - .006, r * .985, "metal"), (b - .006, r * 1.0, "dark"), (h - .003, r * 1.0, "dark"), (h, r * .95, "dark"), (h, r * .8, "dark"), (h - .003, r * .78, "dark")], 12, cap1="dark")
        return
    m.lathe([(0, r * .985, "metal"), (.006, r, "metal"), (.0085, r * .955, "metal"), (a, r * .975, "wrap"), (b, r * .975, "metal"), (h - .0055, r * .955, "metal"), (h - .003, r, "metal"), (h, r * .93, "metal"), (h - .0035, r * .87, "dark")], 10, cap1="metal")
    y = h - .002                                                       # the pull tab
    m.box((0, y, r * .1), (r * .42, .0018, r * .78), "cap" if v in ("can_corn",) else "metal", skip="-y")


def bottle(m, w, h, d, v):
    r = w / 2
    y0, y1 = .2 * h, .6 * h
    m.lathe([(0, r * .72, "body"), (.012 * h, r * .92, "body"), (.045 * h, r, "body"), (.13 * h, r * .95, "body"), (y0, r * .97, "wrap"), (y1, r * .97, "body"), (.63 * h, r, "body"), (.7 * h, r * .88, "body"), (.79 * h, r * .5, "body"), (.86 * h, r * .36, "body"),
             (.905 * h, r * .35, "cap"), (.905 * h, r * .46, "cap"), (.985 * h, r * .45, "cap"), (h, r * .38, "cap")], 9, cap1="cap")


def soda(m, w, h, d, v):
    r = w / 2
    m.lathe([(0, r * .55, "body"), (.02 * h, r * .86, "body"), (.08 * h, r, "body"), (.32 * h, r * .97, "wrap"), (.68 * h, r * .97, "body"), (.7 * h, r, "body"), (.78 * h, r * .86, "body"), (.87 * h, r * .42, "body"), (.925 * h, r * .23, "body"),
             (.925 * h, r * .31, "cap"), (.99 * h, r * .3, "cap"), (h, r * .26, "cap")], 10, cap1="cap")


def jar(m, w, h, d, v):
    r = w / 2
    pickle = v in ("jar_pickle", "jar_sauce_a", "jar_sauce_b")
    c = .84 if pickle else .8
    m.lathe([(0, r * .86, "body"), (.025 * h, r * .98, "body"), (.12 * h, r, "body"), (.14 * h, r * .985, "wrap"), (.7 * h, r * .985, "body"), (.72 * h, r, "body"), ((c - .04) * h, r * .82, "body"), (c * h, r * .8, "cap"), (c * h, r * .88, "cap"), (.985 * h, r * .88, "cap"), (h, r * .82, "cap")], 9, cap1="cap")


def squeeze(m, w, h, d, v):
    x, z = 1.0, d / w
    r = w / 2
    oil, syrup = v == "btl_oil", v == "btl_syrup"
    prof = [(0, r * .9, "body"), (.015 * h, r, "body"), (.13 * h, r, "body"), (.65 * h, r * (.99 if not syrup else .92), "body"), (.74 * h, r * .82, "body"), (.8 * h, r * .5, "body"), (.8 * h, r * .54, "cap"), (.88 * h, r * .5, "cap")]
    prof += [(.89 * h, r * .24, "cap"), (.985 * h, r * .1, "cap"), (h, r * .05, "cap")] if not (oil or syrup) else [(.99 * h, r * .44, "cap"), (h, r * .38, "cap")]
    m.lathe(prof, 10, x, z, cap1="cap", power=2.6)
    front_label(m, r * 1.012, z, .14 * h, .64 * h, 2.6, 1.0, "front")


def front_label(m, r, sz, y0, y1, power, half, pan, back=True):
    """a label curving over the front (and the back): `half` = half its angle in radians"""
    def pt(a, y, s):
        c, q = math.sin(a), math.cos(a)
        k = (abs(c) ** power + abs(q) ** power) ** (-1 / power)
        return V((c * k * r * s, y, q * k * r * sz * s))
    for s in ((1, -1) if back else (1,)):
        m.grid(lambda u, t: pt((u - .5) * 2 * half, y0 + t * (y1 - y0), s), 4, 1, pan, out=(0, 0, s))


def jug(m, w, h, d, v):
    det = v == "jug_detergent"
    bw, bh = w * (.98 if det else 1), h * .8
    r, sz = bw / 2, d / bw
    m.lathe([(0, r * .93, "body"), (.02 * h, r, "body"), (.6 * h, r, "body"), (.72 * h, r * .86, "body"), (.8 * h, r * .45, "body"), (.86 * h, r * .3, "body")], 12, 1, sz, power=4.0, cap1="body")
    cx = 0
    m.lathe([(.86 * h, d * .3, "cap"), (.985 * h, d * .29, "cap"), (h, d * .25, "cap")], 10, cap1="cap", cap0="cap")
    front_label(m, r * 1.012, sz, .07 * h, .6 * h, 4.0, .86, "front")
    s = 1                                                             # the handle, arching from the shoulder to the neck
    m.tube([(s * r * .9, .64 * h, 0), (s * r * .98, .76 * h, 0), (s * r * .8, .86 * h, 0), (s * r * .4, .875 * h, 0), (s * r * .22, .84 * h, 0)], d * .12, "body", 6)


def spray(m, w, h, d, v):
    r, sz = w * .5, d / w
    m.lathe([(0, r * .9, "body"), (.015 * h, r, "body"), (.52 * h, r, "body"), (.6 * h, r * .8, "body"), (.68 * h, r * .34, "body"), (.74 * h, r * .32, "body")], 10, 1, sz, power=2.8, cap1="body")
    front_label(m, r * 1.012, sz, .04 * h, .52 * h, 2.8, .95, "front")
    m.lathe([(.73 * h, r * .4, "cap"), (.8 * h, r * .38, "cap")], 8, cap1="cap")
    m.box((-r * .12, .885 * h, 0), (r * 1.5, .1 * h, d * .42), "cap", bevel=.004)
    m.box((-r * 1.0, .9 * h, 0), (r * .3, .06 * h, d * .3), "body")
    m.tube([(-r * .4, .83 * h, 0), (-r * .62, .77 * h, 0), (-r * .66, .69 * h, 0)], d * .07, "body", 5)


def roll(m, w, h, d, v):
    r = w / 2
    m.lathe([(0, r * .97, "body"), (.004, r, "body"), (h - .004, r, "body"), (h, r * .97, "body"), (h, r * .36, "cap"), (h - .03, r * .34, "cap")], 12, cap1="cap")
    half = 1.35
    m.grid(lambda u, t: V((math.sin((u - .5) * 2 * half) * r * 1.008, .07 * h + t * .86 * h, math.cos((u - .5) * 2 * half) * r * 1.008)), 6, 1, "front")
    m.grid(lambda u, t: V((-math.sin((u - .5) * 2 * half) * r * 1.008, .07 * h + t * .86 * h, -math.cos((u - .5) * 2 * half) * r * 1.008)), 6, 1, "front", out=(0, 0, -1))


def rolls4(m, w, h, d, v):
    r = d / 2
    for sx in (-1, 1):
        for k in (0, 1):
            y = k * h / 2
            m.at(sx * (w / 2 - r), 0, 0)
            m.lathe([(y + .001, r * .93, "body"), (y + .008, r * .995, "body"), (y + h / 2 - .008, r * .995, "body"), (y + h / 2 - .001, r * .93, "body")] + ([(h - .001, r * .4, "cap"), (h - .02, r * .38, "cap")] if k else []), 9, cap1="cap" if k else None)
    m.home()
    bow = lambda s: (lambda u, t: V(((u - .5) * w * .9 * s, .07 * h + t * .86 * h, s * (r * 1.02 + .002 * math.sin(math.pi * u)))))
    m.grid(bow(1), 3, 1, "front")
    m.grid(bow(-1), 3, 1, "front", out=(0, 0, -1))


def box(m, w, h, d, v):
    side = "side"
    m.box((0, h / 2, 0), (w, h, d), "front", {"+z": "front", "-z": "front", "+x": side, "-x": side, "+y": "top", "-y": "sw_dark"})
    # the top flaps: a tucked tab standing a hair proud, as a carton closes
    m.box((0, h + .0008, d * .22), (w * .985, .0016, d * .52), "top", {"+y": "top"}, skip="-y")
    if v == "box_tissue":                                              # the tissue standing out of the slot
        for k in range(6):
            a, b = k * math.tau / 6, (k + 1) * math.tau / 6
            r0, r1, dy = .018, .045 + .012 * (k % 2), .05 + .02 * (k % 3)
            m.face([(math.cos(a) * r0 * 1.8, h, math.sin(a) * r0), (math.cos(b) * r0 * 1.8, h, math.sin(b) * r0), (math.cos(b) * (.045 + .012 * ((k + 1) % 2)), h + .05 + .02 * ((k + 1) % 3), math.sin(b) * .03), (math.cos(a) * r1, h + dy, math.sin(a) * .03)], "sw_metal", None, (math.cos((a + b) / 2), .4, math.sin((a + b) / 2)))
            m.face([(math.cos(a) * r1, h + dy, math.sin(a) * .03), (math.cos(b) * (.045 + .012 * ((k + 1) % 2)), h + .05 + .02 * ((k + 1) % 3), math.sin(b) * .03), (0, h + .03, 0)], "sw_metal", None, (0, 1, 0))


def chips(m, w, h, d, v):
    """a pillow of air with crimped, zig-zag ends"""
    def z(u, t):
        x = u * 2 - 1
        if t < .055 or t > .945:
            return .0012
        s = math.sin(math.pi * (t - .055) / .89)
        return d / 2 * (max(0, 1 - abs(x) ** 2.6) ** .6) * (.22 + .78 * s ** .55) * (.93 + .07 * math.cos(9 * t + 4 * x))
    def pt(s):
        def f(u, t):
            pinch = 1 - .05 * math.sin(math.pi * t) ** 2
            return V(((u - .5) * w * pinch, t * h, s * z(u, t)))
        return f
    rows = [0, .055, .14, .28, .42, .58, .72, .86, .945, 1]
    for s, pan in ((1, "front"), (-1, "sw_body")):
        for i in range(6):
            for j in range(len(rows) - 1):
                c = [(i / 6, rows[j]), ((i + 1) / 6, rows[j]), ((i + 1) / 6, rows[j + 1]), (i / 6, rows[j + 1])]
                m.face([pt(s)(*k) for k in c], pan, [(k[0], 1 - k[1]) for k in c], (0, 0, s))


def sack(m, w, h, d, v):
    """a filled paper or poly bag: fuller at the bottom, square corners, a folded top"""
    top = .9
    def prof(t):
        return (.86 + .14 * math.sin(math.pi * min(1, t / .75))) if t < .75 else (.86 + (.14 * math.sin(math.pi)) - .0 - (t - .75) / .15 * .3)
    rows = [0, .05, .3, .65, .82, top]
    n = 12
    def ring(t):
        k = 1.0 if t > .03 else .9
        dz = d / 2 * prof(t) * k if t < top else d * .1
        wx = w / 2 * (.96 + .04 * math.sin(math.pi * t)) * k
        out = []
        for i in range(n):
            a = (i / n - .5) * math.tau
            c, s = math.sin(a), math.cos(a)
            q = (abs(c) ** 4 + abs(s) ** 4) ** -.25
            out.append(V((c * q * wx, t * h, s * q * dz)))
        return out
    for j in range(len(rows) - 1):
        a, b = ring(rows[j]), ring(rows[j + 1])
        for i in range(n):
            k = (i + 1) % n
            q = [a[i], a[k], b[k], b[i]]
            mid = sum(q, V((0, 0, 0))) / 4
            f = abs(mid.x) < w * .47 and abs(mid.z) > d * .06
            uv = [((p.x / w * (1 if mid.z > 0 else -1)) + .5, 1 - p.y / h) for p in q]
            m.face(q, "front" if f else "sw_body", [(min(1, max(0, u)), min(1, max(0, t))) for u, t in uv] if f else None, (mid.x, 0, mid.z))
    bottom = ring(0)
    m.face(bottom, "sw_body", None, (0, -1, 0))
    y = top * h                                                         # the rolled top, held by a clip
    m.box((0, y + (h - y) * .4, 0), (w * .94, (h - y) * .8, d * .24), "sw_body", {"+z": "sw_cap"}, bevel=.004)
    m.box((0, y + (h - y) * .35, 0), (w * .3, (h - y) * .35, d * .3), "sw_metal")


def bread(m, w, h, d, v):
    """a sliced loaf in its bag, lying along X, the bag gathered and twisted at the right end"""
    n = 12
    def sect(k, x):
        out = []
        for i in range(n):
            a = i / n * math.tau
            c, s = math.sin(a), math.cos(a)                              # i = 0: the crown
            q = (abs(c) ** 3.4 + abs(s) ** 3.4) ** (-1 / 3.4)
            z = c * q * d / 2 * (1.0 if s > .1 else .9)
            y = h / 2 + s * q * h / 2
            out.append(V((x, h * .42 + (y - h * .42) * k, z * k)))
        return out
    st = [(-.5, .8), (-.47, .97), (-.2, 1), (.12, 1), (.3, .97), (.345, .72), (.4, .16), (.5, .34)]
    rings = [sect(k, x * w) for x, k in st]
    for j in range(len(st) - 1):
        for i in range(n):
            k = (i + 1) % n
            q = [rings[j][i], rings[j + 1][i], rings[j + 1][k], rings[j][k]]
            mid = sum(q, V((0, 0, 0))) / 4
            printed = j < 5 and mid.y > h * .1
            sgn = 1 if mid.z >= 0 else -1
            uv = [(min(1, max(0, .5 + sgn * (p.x / w + .1) / .84)), min(1, max(0, .86 - (p.y / h) * .5 - (.5 - abs(p.z) / d) * .5))) for p in q]
            m.face(q, "front" if printed else "sw_body" if j < 5 else "sw_metal", uv if printed else None, (0, mid.y - h * .42, mid.z))
    m.face(rings[0], "sw_body", None, (-1, 0, 0))
    m.face(rings[-1], "sw_metal", None, (1, 0, 0))
    m.box((.4 * w, h * .42, 0), (.012, .034, .03), "sw_cap")


def bar(m, w, h, d, v):
    """a wrapped candy bar on its back: label up, a crowned body, zig-zag fins"""
    bw = w * .84
    n = 4
    def pt(u, t):
        z = (.5 - t) * d
        e = 1 - abs(u - .5) * 2
        k = min(1, e / .1 + .35)
        return V(((u - .5) * bw, h * (.45 + .55 * k * (1 - abs(t * 2 - 1) ** 3 * .55)), z * (.94 + .06 * k)))
    m.grid(pt, 6, n, "front", out=(0, 1, 0))
    for s in (-1, 1):
        m.grid(lambda u, t: V(((u - .5) * bw, (pt(u, 0).y if t > .5 else h * .06), s * (d / 2 * (.99 if t > .5 else .88)))), 6, 1, "sw_body", out=(0, 0, s))
        a = [pt(0 if s < 0 else 1, i / 4) for i in range(5)]
        tip = []
        for i in range(5):
            zz = (.5 - i / 4) * d
            tip.append(V((s * (w / 2 - (.004 if i % 2 else 0)), h * .42, zz)))
        for i in range(4):
            m.face([a[i], a[i + 1], tip[i + 1], tip[i]], "sw_metal", None, (0, 1, 0))
            m.face([V((a[i].x, h * .06, a[i].z)), V((a[i + 1].x, h * .06, a[i + 1].z)), tip[i + 1], tip[i]], "sw_metal", None, (0, -1, 0))


def slab(m, w, h, d, v):
    """a chocolate bar in a paper sleeve: the foil shows at both ends"""
    m.box((0, h / 2, 0), (w * .95, h, d), "sw_body", {"+y": "sw_body"}, skip="+y", bevel=0)
    m.face([(-w * .475, h, d / 2), (w * .475, h, d / 2), (w * .475, h, -d / 2), (-w * .475, h, -d / 2)], "front", [(.02, 1), (.98, 1), (.98, 0), (.02, 0)], (0, 1, 0))
    for s in (-1, 1):
        m.box((s * w * .4875, h * .46, 0), (w * .025, h * .7, d * .93), "sw_metal", bevel=.002)


def case(m, w, h, d, v):
    """a keep case: a plastic shell with the printed sleeve set into its front, back and spine; the spine is at -X, the opening at +X"""
    x, z, b, r = w / 2, d / 2, .0028, .003
    full = [(0, 1), (1, 1), (1, 0), (0, 0)]
    for s, pan in ((1, "front"), (-1, "back")):
        x0, x1 = -x + r, x - b
        P_ = lambda px, py: V((px, py, s * z))
        o = [P_(x0, 0), P_(x, 0), P_(x, h), P_(x0, h)]
        i = [P_(x0, b), P_(x1, b), P_(x1, h - b), P_(x0, h - b)]
        m.face(i, pan, full if s > 0 else [(1, 1), (0, 1), (0, 0), (1, 0)], (0, 0, s))
        m.face([o[0], o[1], i[1], i[0]], "sw_body", None, (0, 0, s))
        m.face([o[1], o[2], i[2], i[1]], "sw_cap", None, (0, 0, s))
        m.face([o[3], o[2], i[2], i[3]], "sw_body", None, (0, 0, s))
        m.face([V((x0, 0, s * z)), V((-x, 0, s * (z - r))), V((-x, h, s * (z - r))), V((x0, h, s * z))], "sw_body", None, (-1, 0, s))
    zz = z - r
    m.face([V((-x, b, -zz)), V((-x, b, zz)), V((-x, h - b, zz)), V((-x, h - b, -zz))], "spine", full, (-1, 0, 0))
    m.face([V((-x, 0, -zz)), V((-x, 0, zz)), V((-x, b, zz)), V((-x, b, -zz))], "sw_body", None, (-1, 0, 0))
    m.face([V((-x, h - b, -zz)), V((-x, h - b, zz)), V((-x, h, zz)), V((-x, h, -zz))], "sw_body", None, (-1, 0, 0))
    g = d * .14                                                         # the opening edge: two halves and the seam between them
    for a, c, q in ((-z, -g, "sw_body"), (-g, g, "sw_dark"), (g, z, "sw_body")):
        m.face([V((x, 0, a)), V((x, 0, c)), V((x, h, c)), V((x, h, a))], q, None, (1, 0, 0))
    for y, n in ((0, -1), (h, 1)):
        m.face([V((-x + r, y, -z)), V((x, y, -z)), V((x, y, z)), V((-x + r, y, z)), V((-x, y, zz)), V((-x, y, -zz))], "sw_cap" if n > 0 else "sw_body", None, (0, n, 0))


def gallon(m, w, h, d, v):
    """a one-gallon milk jug: square with rounded corners, a sloping shoulder, the handle moulded at one corner"""
    r = w / 2
    m.lathe([(0, r * .9, "body"), (.02 * h, r, "body"), (.6 * h, r, "body"), (.74 * h, r * .8, "body"), (.87 * h, r * .34, "body"), (.9 * h, r * .3, "body")], 12, 1, d / w, power=4.0, cap1="body")
    m.lathe([(.9 * h, r * .36, "cap"), (.985 * h, r * .35, "cap"), (h, r * .31, "cap")], 9, cap1="cap", cap0="cap")
    front_label(m, r * 1.012, d / w, .08 * h, .56 * h, 4.0, .72, "front")
    m.tube([(r * .84, .5 * h, r * .3), (r * .99, .66 * h, r * .1), (r * .84, .8 * h, 0), (r * .3, .86 * h, 0)], w * .07, "body", 6)


def carton(m, w, h, d, v):
    """a gable-top carton; the big ones have a screw cap on the slope"""
    y, x, z = .78 * h, w / 2, d / 2
    full = [(0, 1), (1, 1), (1, .22), (0, .22)]
    m.face([(-x, 0, z), (x, 0, z), (x, y, z), (-x, y, z)], "front", full, (0, 0, 1))
    m.face([(x, 0, -z), (-x, 0, -z), (-x, y, -z), (x, y, -z)], "front", full, (0, 0, -1))
    m.face([(x, 0, z), (x, 0, -z), (x, y, -z), (x, y, z)], "side", full, (1, 0, 0))
    m.face([(-x, 0, -z), (-x, 0, z), (-x, y, z), (-x, y, -z)], "side", full, (-1, 0, 0))
    m.face([(-x, 0, -z), (x, 0, -z), (x, 0, z), (-x, 0, z)], "sw_dark", None, (0, -1, 0))
    t, e = .94 * h, .003
    m.face([(-x, y, z), (x, y, z), (x, t, e), (-x, t, e)], "front", [(0, .22), (1, .22), (1, .05), (0, .05)], (0, 1, 1))
    m.face([(x, y, -z), (-x, y, -z), (-x, t, -e), (x, t, -e)], "front", [(0, .22), (1, .22), (1, .05), (0, .05)], (0, 1, -1))
    for s in (-1, 1):                                                  # the tucked-in ends
        q = (s * x * .72, .86 * h, 0)
        m.face([(s * x, y, z), (s * x, y, -z), q], "sw_body", None, (s, .4, 0))
        m.face([(s * x, y, z), q, (s * x, t, e)], "sw_body", None, (s * .3, 0, -1))
        m.face([(s * x, y, -z), q, (s * x, t, -e)], "sw_body", None, (s * .3, 0, 1))
    m.box((0, (t + h) / 2, 0), (w, h - t, .006), "sw_cap" if v == "milk_choc" else "sw_body")
    if v != "milk_choc":
        m.lathe([(y + .015, .017, "cap"), (.9 * h, .016, "cap"), (.9 * h + .003, .013, "cap")], 8, cap1="cap") if False else m.box((0, .87 * h, z * .62), (.03, .03, .03), "sw_cap", bevel=.006)


def tub(m, w, h, d, v):
    """a plastic tub: wider at the top, a lid with a rim"""
    r = w / 2
    m.lathe([(0, r * .8, "body"), (.03 * h, r * .83, "wrap"), (.86 * h, r * .95, "cap"), (.86 * h, r, "cap"), (.97 * h, r, "cap"), (.97 * h, r * .9, "cap"), (.955 * h, r * .88, "cap")], 12, cap1="cap", cap0="body")


def eggs(m, w, h, d, v):
    """a dozen in a moulded carton: two rows of cups, a flat lid with the label, the closing lip in front"""
    x, z, y = w / 2, d / 2, h * .46
    for i in range(6):
        for s in (-1, 1):
            cx, cz = (i - 2.5) * w / 6.1, s * d * .245
            m.at(cx, 0, cz)
            m.lathe([(0, w * .05, "body"), (y, w * .079, "body")], 6)
    m.home()
    m.box((0, y + .002, 0), (w, .008, d), "sw_body")
    k = .93                                                             # the lid, sloping in
    b, t = y + .006, h
    lo = [(-x * .985, b, z * .97), (x * .985, b, z * .97), (x * .985, b, -z * .97), (-x * .985, b, -z * .97)]
    hi = [(-x * k, t, z * .84), (x * k, t, z * .84), (x * k, t, -z * .84), (-x * k, t, -z * .84)]
    for i, n in enumerate(((0, .2, 1), (1, .2, 0), (0, .2, -1), (-1, .2, 0))):
        j = (i + 1) % 4
        m.face([lo[i], lo[j], hi[j], hi[i]], "side" if i in (1, 3) else "sw_body", None, n)
    m.face(hi, "front", [(0, 1), (1, 1), (1, 0), (0, 0)], (0, 1, 0))
    m.box((0, y + .012, z * .985), (w * .3, .024, .004), "sw_cap")


KIND = dict(gallon=gallon, carton=carton, tub=tub, eggs=eggs, can=can, bottle=bottle, soda=soda, jar=jar, squeeze=squeeze, jug=jug, spray=spray, roll=roll, rolls4=rolls4, box=box, boxlow=box, chips=chips, sack=sack, bread=bread, bar=bar, slab=slab, case=case)


def main():
    data = json.load(open(os.path.join(OUT, "sheets.json")))
    K.clear()
    bad, total = [], {}
    for v, s in data.items():
        m = K.Mesh(s["size"], s["panels"])
        KIND[s["kind"]](m, *s["dims"], v)
        ob = m.build(v)
        ob["kind"] = s["kind"]
        total[v] = K.tris(ob)
        bb = [V(c) for c in ob.bound_box]
        lo, hi = [min(c[i] for c in bb) for i in range(3)], [max(c[i] for c in bb) for i in range(3)]
        w, h, d = s["dims"]
        size = (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1])
        tol = .012 if v != "box_tissue" else .09                    # it must fit its place on the shelf
        if any(a > b * 1.04 + (tol if i == 1 else .004) or a < b * .85 - .002 for i, (a, b) in enumerate(zip(size, (w, h, d)))) or lo[2] < -.001:
            bad.append((v, [round(q, 3) for q in size], s["dims"], round(lo[2], 4)))
    K.export(os.path.join(OUT, "shop_products.glb"))
    print(len(total), "products; triangles", min(total.values()), "-", max(total.values()))
    json.dump(total, open(os.path.join(OUT, "tris.json"), "w")) if "--tris" in sys.argv else None
    print("SIZE PROBLEMS", bad) if bad else print("all sizes fit")


main()
