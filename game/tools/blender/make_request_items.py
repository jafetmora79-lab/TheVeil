"""THE VEIL - what the others ask the player to bring (trips.gd WANTS / KIT): pocketknife, wristwatch, cassette, notebook, newspaper, first aid kit. Made to be held up and turned over (inspect_case.gd).
   python3 game/tools/blender/make_request_items.py   ->  game/prototypes/request_items/<name>.glb  (then --import).   Python bpy, no Meshy.
Game axes, metres, origin at the bottom centre: they LIE, the face to look at is +Y, its lower edge towards +Z. One material, one picture each (inside the GLB)."""
import math, os, random, sys
import bpy
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import mesh_kit as mk
from mesh_kit import V
from art_kit import C, mix
from PIL import Image
OUT = os.path.join(HERE, "..", "..", "prototypes", "request_items")
PRE = sys.argv[sys.argv.index("--sheets") + 1] if "--sheets" in sys.argv else ""
r = random.Random(11)


def sheet(name, pics, sw, W=1024, H=1024):
    """pics {panel: PIL image}, sw {name: colour}: one picture and where everything is on it"""
    im = Image.new("RGB", (W, H), (90, 90, 90)); p = {}; x = y = row = 0
    for k, i in pics.items():
        if x + i.width > W:
            x, y, row = 0, y + row, 0
        im.paste(i, (x, y)); p[k] = (x + 1, y + 1, i.width - 2, i.height - 2); x += i.width; row = max(row, i.height)
    y += row; assert y + 32 <= H, (name, y)
    for n, (k, c) in enumerate(sw.items()):
        im.paste(Image.new("RGB", (32, 32), c), (n * 32, y)); p["sw_" + k] = (n * 32 + 4, y + 4, 24, 24)
    if PRE:
        im.save(f"{PRE}/{name}.png")
    f = os.path.join(bpy.app.tempdir, name + ".png"); im.save(f)
    return mk.Mesh((W, H), p), f


def save(m, name, tex):
    ob = m.build(name)
    mat = ob.data.materials[0]; nt = mat.node_tree; b = nt.nodes["Principled BSDF"]
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(tex); nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = .6
    mk.export(os.path.join(OUT, name + ".glb"))
    c = [v.co for v in ob.data.vertices]; print(f"{name:14s} {mk.tris(ob):5d} triangles", [round(max(q[i] for q in c) - min(q[i] for q in c), 3) for i in (0, 2, 1)], "foot", round(min(q[2] for q in c), 4))
    mk.clear()
    for q in list(bpy.data.materials):
        bpy.data.materials.remove(q)
    mk._mats.clear()


def slab(m, pts, y0, y1, bev, top, side, bottom=None, box=None):
    """a flat thing with the outline pts [(x, z)] (going round), its upper and lower edge taken off by bev; the picture of the top lies over box (x0, z0, x1, z1)"""
    cx = sum(p[0] for p in pts) / len(pts); cz = sum(p[1] for p in pts) / len(pts)
    x0, z0, x1, z1 = box or (min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts), max(p[1] for p in pts))
    def ins(k):
        o = []
        n = len(pts)
        for i in range(n):
            a, b, c = V((*pts[i - 1], 0)), V((*pts[i], 0)), V((*pts[(i + 1) % n], 0))
            d = ((b - a).normalized() + (c - b).normalized()).normalized(); q = V((d.y, -d.x, 0))
            if q.dot(V((cx, cz, 0)) - b) < 0:
                q = -q
            o.append((b.x + q.x * k, b.y + q.y * k))
        return o
    uv = lambda q: [((x - x0) / (x1 - x0), (z - z0) / (z1 - z0)) for x, z in q]
    rings = [(ins(bev), y0), (pts, y0 + bev), (pts, y1 - bev), (ins(bev), y1)] if bev > 0 else [(pts, y0), (pts, y1)]
    for (a, ya), (b, yb) in zip(rings, rings[1:]):
        for i in range(len(pts)):
            j = (i + 1) % len(pts); mid = ((a[i][0] + a[j][0]) / 2 - cx, (a[i][1] + a[j][1]) / 2 - cz)
            up = yb == y1 and bev > 0
            q = [a[i], a[j], b[j], b[i]]
            m.face([V((a[i][0], ya, a[i][1])), V((a[j][0], ya, a[j][1])), V((b[j][0], yb, b[j][1])), V((b[i][0], yb, b[i][1]))], top if up else side, uv(q) if up else None, (mid[0], .3 * (yb - ya) * (1 if up else 0), mid[1]))
    for ring, y, pan, n in ((rings[-1][0], y1, top, 1), (rings[0][0], y0, bottom or side, -1)):
        m.face([V((x, y, z)) for x, z in ring], pan, uv(ring), (0, n, 0))


def rr(w, h, rad, n=4, cx=0, cz=0):
    """a rectangle with round corners"""
    o = []
    for sx, sz, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n); o.append((cx + sx * (w / 2 - rad) + math.cos(a) * rad, cz + sz * (h / 2 - rad) + math.sin(a) * rad))
    return o


def knife():
    wood = C(512, 128, (104, 58, 32), 3); wood.cloud((62, 30, 16), .8, 26); 
    for i in range(46):
        y = r.uniform(0, 128); wood.line([(x, y + math.sin(x / 70 + i) * 4) for x in range(0, 513, 16)], mix((60, 28, 14), (146, 88, 50), r.random()), r.uniform(.5, 1.8))
    wood.shade(.5); wood.grain(7)
    st = C(512, 96, (150, 153, 156), 4)
    for i in range(160):
        x = r.uniform(0, 512); st.line([(x, 0), (x + r.uniform(-14, 14), 96)], mix((116, 118, 122), (188, 190, 192), r.random()), .6)
    st.line([(20, 20), (150, 20)], (74, 76, 80), 5); st.line([(20, 24), (150, 24)], (212, 214, 216), 1.5)                     # the nail nick
    st.d.rectangle((0, 78 * 3, 512 * 3, 96 * 3), fill=(206, 208, 210)); st.line([(0, 78), (512, 78)], (120, 122, 126), 1)      # the ground edge
    for _ in range(26):
        st.ell(r.uniform(0, 512), r.uniform(0, 70), r.uniform(1, 5), None, mix((120, 96, 74), (142, 128, 112), r.random()))
    st.grain(5)
    m, f = sheet("knife", {"wood": wood.out(), "steel": st.out()}, {"brass": (168, 132, 62), "pin": (196, 166, 96), "liner": (86, 84, 80), "steel": (150, 153, 156), "dark": (30, 28, 27)}, 512, 256)
    # the handle: 92 mm, a little belly, two wooden scales on brass liners, bolsters at both ends
    def half(x):                                                   # its half width along it
        t = (x + .046) / .092; return .0098 + .0016 * math.sin(math.pi * t) - .0008 * t
    def outline(a, b, r0=0.0, r1=0.0, n=10):
        up, lo = [], []
        for i in range(n + 1):
            x = a + (b - a) * i / n; h = half(x)
            for lim, rad in ((a, r0), (b, r1)):
                d = abs(x - lim)
                if rad and d < rad:
                    h *= math.sqrt(max(0.05, 1 - (1 - d / rad) ** 2))
            up.append((x, h)); lo.append((x, -h))
        return up + lo[::-1]
    full = outline(-.046, .046, .010, .008, 22)
    slab(m, full, .0042, .0052, 0, "brass", "brass"); slab(m, full, .0098, .0108, 0, "brass", "brass")
    slab(m, [(x * .985, z * (.9 if z > 0 else .55)) for x, z in full], .0052, .0098, 0, "liner", "liner")                       # the back spring; the slot is open in front
    for y0, y1, t in ((0, .0042, -1), (.0108, .015, 1)):
        for a, b, r0, r1, pan in ((-.046, -.034, .010, 0, "brass"), (-.034, .035, 0, 0, "wood"), (.035, .046, 0, .008, "brass")):
            slab(m, outline(a, b, r0, r1, 8 if pan == "wood" else 6), y0, y1, .0012, pan, pan if pan != "wood" else "wood", pan, (-.034, -.0115, .035, .0115) if pan == "wood" else None)
    for x, y in ((-.026, .0150), (0, .0150), (.027, .0150)):
        m.at(x, y - .0004, .0); m.lathe([(0, .0016, "pin"), (.0008, .0014, "pin")], 8, cap1="pin"); m.home()
    slab(m, [(.006, .003), (.018, .003), (.020, 0), (.018, -.003), (.006, -.003)], .0147, .0155, 0, "pin", "pin")               # the shield
    # the long blade, out: spine and edge, clip point
    def blade(L, h, tip, th):
        n = 14; q = []
        for i in range(n + 1):
            t = i / n; x = L * t
            sp = h * (1 if t < .55 else 1 - .72 * ((t - .55) / .45) ** 1.5); ed = -h * (1 if t < .6 else 1 - 1.15 * ((t - .6) / .4) ** 2.2)
            q.append((x, sp, ed))
        for i in range(n):
            (x0, s0, e0), (x1, s1, e1) = q[i], q[i + 1]
            for s in (1, -1):
                g0, g1 = e0 + (s0 - e0) * .2, e1 + (s1 - e1) * .2                                                               # where the grind begins
                for (za, zb, zc, zd, ya, yb, va, vb) in ((s0, s1, g1, g0, th, th * .9, 0, .8), (g0, g1, e1, e0, th * .9, .0001, .8, 1)):
                    m.face([V((x0, s * ya, -za)), V((x1, s * ya, -zb)), V((x1, s * yb, -zc)), V((x0, s * yb, -zd))], "steel", [(x0 / L, va), (x1 / L, va), (x1 / L, vb), (x0 / L, vb)], (0, s, 0))
            m.face([V((x0, th, -s0)), V((x1, th, -s1)), V((x1, -th, -s1)), V((x0, -th, -s0))], "sw_steel", None, (0, 0, -1))
    m.at(.038, .0075, 0); blade(.068, .0078, 0, .0011)
    m.at(-.036, .0064, .001, ry=math.radians(-128)); blade(.040, .0052, 0, .0008)                                                # the small one, half out
    m.home()
    for x in (.040, -.039):
        m.at(x, .0, 0); m.lathe([(-.0004, .0022, "pin"), (.0154, .0022, "pin")], 8, cap0="pin", cap1="pin"); m.home()
    m.tube([(-.046 + .003 * math.cos(a) - .004, .0075, .0045 * math.sin(a)) for a in [i * math.tau / 10 for i in range(11)]], .0008, "pin", 5)   # the ring at its end
    save(m, "pocketknife", f)


def watch():
    d = C(384, 384, (18, 20, 24), 5); d.ell(192, 192, 190, None, (226, 218, 196)); d.cloud((184, 168, 132), .35, 60)
    d.ell(192, 192, 176, None, (232, 225, 204), (120, 108, 84), 1.5)
    for i in range(60):
        a = i * math.tau / 60; q = 156 if i % 5 else 146; d.line([(192 + math.sin(a) * q, 192 - math.cos(a) * q), (192 + math.sin(a) * 168, 192 - math.cos(a) * 168)], (30, 28, 26), 2 if i % 5 else 5)
    for i in range(1, 13):
        a = i * math.tau / 12; d.text(str(i), 192 + math.sin(a) * 120, 192 - math.cos(a) * 120, 44, 34, "oswald", (30, 28, 26))
    d.text("MERIDIAN", 192, 128, 90, 16, "oswald", (70, 60, 48)); d.text("17 JEWELS", 192, 262, 60, 10, "oswald", (110, 96, 76))
    def hand(a, l, w, col, back=18):
        s, c = math.sin(a), math.cos(a); d.poly([(192 - s * back + c * w, 192 + c * back + s * w), (192 - s * back - c * w, 192 + c * back - s * w), (192 + s * l - c * w * .35, 192 - c * l - s * w * .35), (192 + s * l + c * w * .35, 192 - c * l + s * w * .35)], col)
    hand(math.tau * (4 + 52 / 60) / 12, 84, 7, (26, 30, 44)); hand(math.tau * 52 / 60, 138, 5, (26, 30, 44)); d.arc(192, 284, 26, 26, 0, 360, (120, 108, 84), 1.5); hand(math.tau * .38, 150, 1.6, (150, 34, 26), 34); d.ell(192, 192, 9, None, (60, 54, 46)); d.grain(4)
    le = C(160, 512, (78, 46, 28), 6); le.cloud((44, 24, 14), .8, 34); le.cloud((118, 78, 50), .35, 12)
    for x in (12, 148):
        for y in range(8, 512, 15):
            le.line([(x, y), (x, y + 8)], (196, 170, 128), 2.4)
    le.grain(10)
    m, f = sheet("watch", {"dial": d.out(), "leather": le.out()}, {"case": (176, 176, 172), "rim": (206, 206, 202), "back": (140, 141, 140), "hole": (20, 14, 10), "edge": (52, 30, 18)}, 1024, 600)
    m.lathe([(.0022, .0165, "back"), (.0032, .0188, "case"), (.0078, .0192, "case"), (.0092, .0180, "rim"), (.0100, .0168, "rim"), (.0092, .0160, "rim")], 28, cap0="back")
    m.face([V((math.sin(a) * .0162, .0093, math.cos(a) * .0162)) for a in [i * math.tau / 28 for i in range(28)]], "dial", [(.5 + math.sin(a) * .5, .5 + math.cos(a) * .5) for a in [i * math.tau / 28 for i in range(28)]], (0, 1, 0))
    m.at(.0192, .0056, 0, rz=math.radians(-90)); m.lathe([(0, .0016, "case"), (.0012, .0028, "rim"), (.0036, .0028, "rim"), (.0042, .0022, "case")], 10, cap1="case"); m.home()     # the crown
    for s in (1, -1):
        for x in (-.0098, .0098):
            m.box((x, .0050, s * .0205), (.0026, .0050, .0075), "case", bevel=.001)
        m.tube([(-.0098, .0046, s * .0225), (.0098, .0046, s * .0225)], .0009, "case", 6)
        # the strap: off the lug and down on to what it lies on, a slight wave in it
        L = .072 if s > 0 else .058; n = 14
        for i in range(n):
            q = []
            for t in (i / n, (i + 1) / n):
                z = s * (.0215 + L * t); y = .0020 + .0030 * max(0, 1 - t * 5) + .0016 * math.sin(t * 7) ** 2 * (1 - t); w = .0088 - .0022 * t - (.0035 * max(0, (t - .9) / .1) ** 2 if s > 0 else 0); q.append((z, y, w, t))
            (z0, y0, w0, t0), (z1, y1, w1, t1) = q
            m.face([V((-w0, y0 + .0018, z0)), V((w0, y0 + .0018, z0)), V((w1, y1 + .0018, z1)), V((-w1, y1 + .0018, z1))], "leather", [(0, t0), (1, t0), (1, t1), (0, t1)], (0, 1, 0))
            m.face([V((-w0, y0, z0)), V((w0, y0, z0)), V((w1, y1, z1)), V((-w1, y1, z1))], "leather", [(0, t0), (1, t0), (1, t1), (0, t1)], (0, -1, 0))
            for k in (1, -1):
                m.face([V((k * w0, y0 + .0018, z0)), V((k * w1, y1 + .0018, z1)), V((k * w1, y1, z1)), V((k * w0, y0, z0))], "edge", None, (k, 0, 0))
        e = q[1]; m.face([V((-e[2], e[1] + .0018, e[0])), V((e[2], e[1] + .0018, e[0])), V((e[2], e[1], e[0])), V((-e[2], e[1], e[0]))], "edge", None, (0, 0, s))
    for i in range(6):                                              # holes, and the buckle at the short end
        m.at(0, .0039, .060 + i * .0052); m.lathe([(-.0004, .0009, "hole"), (.0001, .0009, "hole")], 6, cap1="hole"); m.home()
    z = -.0800; m.tube([(-.0085, .0032, z), (-.0085, .0036, z - .0085), (.0085, .0036, z - .0085), (.0085, .0032, z), (-.0085, .0032, z)], .0010, "case", 6); m.tube([(0, .0040, z + .001), (0, .0048, z - .0088)], .0007, "case", 5)
    m.box((0, .0040, -.066), (.0168, .0022, .0045), "edge")
    save(m, "wristwatch", f)


def tape():
    def side(k):
        c = C(640, 410, (38, 38, 42), 7 + k); c.grad((46, 46, 50), (30, 30, 34)); 
        for _ in range(70):
            x, y = r.uniform(0, 640), r.uniform(0, 410); c.line([(x, y), (x + r.uniform(-40, 40), y + r.uniform(-8, 8))], (64, 64, 70), .5)
        c.rect(34, 28, 606, 292, (222, 212, 186), 12, (120, 110, 90), 1.5); c.rect(34, 28, 606, 78, (186, 74, 40), 12); c.rect(34, 62, 606, 78, (222, 212, 186)); c.rect(34, 62, 606, 70, (222, 156, 48))
        c.text("A" if k == 0 else "B", 66, 46, 30, 28, "oswald", (246, 236, 214)); c.text("VOLTMAR  C-60", 500, 46, 150, 18, "oswald", (246, 236, 214))
        for y in (100, 124):
            c.line([(60, y), (580, y)], (150, 140, 118), 1.2)
        c.cloud((160, 132, 92), .3, 50, y0=0, y1=290)
        c.rect(150, 140, 490, 246, (24, 24, 28), 50); c.rect(246, 150, 394, 236, (52, 36, 26), 6)                               # the window, tape on the reels
        c.ell(246, 193, 66, 43, (44, 30, 22)); c.ell(394, 193, 52, 43, (44, 30, 22)); c.rect(270, 160, 370, 226, (72, 66, 60), 3); c.ell(262, 193, 40, 33, (34, 22, 16)); c.ell(384, 193, 22, 33, (34, 22, 16))
        for x in (208, 432):
            c.ell(x, 193, 33, None, (226, 222, 210), (120, 116, 104), 2); c.ell(x, 193, 22, None, (12, 12, 14))
            for i in range(6):
                a = i * math.tau / 6; c.line([(x + math.cos(a) * 13, 193 + math.sin(a) * 13), (x + math.cos(a) * 24, 193 + math.sin(a) * 24)], (226, 222, 210), 6)
        for x, y in ((18, 16), (622, 16), (18, 394), (622, 394), (320, 330)):
            c.ell(x, y, 9, None, (92, 92, 96)); c.line([(x - 6, y - 3), (x + 6, y + 3)], (30, 30, 32), 2); c.line([(x + 3, y - 6), (x - 3, y + 6)], (30, 30, 32), 2)
        c.poly([(110, 410), (134, 312), (506, 312), (530, 410)], (48, 48, 53)); c.line([(110, 410), (134, 312), (506, 312), (530, 410)], (24, 24, 27), 2)
        for x in (180, 460):
            c.ell(x, 372, 15, None, (10, 10, 12))
        c.grain(6); return c.out()
    m, f = sheet("tape", {"a": side(0), "b": side(1).transpose(Image.ROTATE_180)}, {"shell": (36, 36, 40), "trim": (48, 48, 53), "tape": (50, 32, 22), "pad": (178, 150, 96), "hole": (10, 10, 12)}, 1300, 460)
    W, D = .1004, .0638
    slab(m, rr(W, D, .003, 3), .0012, .0100, .0006, "a", "shell", "b", (-W / 2, -D / 2, W / 2, D / 2))
    q = [(-.0330, D / 2 + .0002), (-.0292, .0168), (.0292, .0168), (.0330, D / 2 + .0002)]                                       # the thicker foot
    uv = lambda x, z: ((x + W / 2) / W, min(1, (z + D / 2) / D))
    for y, n, pan in ((.0112, 1, "a"), (0, -1, "b")):
        m.face([V((x, y, z)) for x, z in q], pan, [uv(*k) for k in q], (0, n, 0))
        for i in range(4):
            a, b = q[i], q[(i + 1) % 4]; y2 = .0100 if n > 0 else .0012; mid = V(((a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2 - .025)); m.face([V((a[0], y, a[1])), V((b[0], y, b[1])), V((b[0], y2, b[1])), V((a[0], y2, a[1]))], "trim", None, mid)
    m.box((0, .0056, D / 2), (.058, .0072, .0012), "hole"); m.box((0, .0056, D / 2 + .0002), (.050, .0040, .0012), "tape"); m.box((0, .0056, D / 2 + .0004), (.008, .0050, .0012), "pad")
    save(m, "cassette", f)


def notebook():
    c = C(420, 600, (44, 62, 84), 9); c.cloud((28, 40, 58), .8, 60); c.cloud((86, 104, 124), .25, 9)
    c.rect(86, 118, 358, 262, (222, 214, 190), 4, (120, 110, 90), 1.5); c.text("NOTES", 222, 160, 150, 44, "special-elite", (46, 42, 40)); [c.line([(110, y), (334, y)], (150, 142, 122), 1.2) for y in (204, 232)]
    c.soft(lambda t: t.d.arc((250 * 3, 380 * 3, 370 * 3, 500 * 3), 20, 330, fill=(255, 255, 255), width=13), 1.2, .5, "mix", (30, 22, 18))              # where a mug stood
    for x, y, a in ((420, 600, 1), (420, 0, 2)):
        c.poly([(x, y), (x - 46, y), (x, y + (-46 if a == 1 else 46))], (86, 98, 112))
    for _ in range(26):
        x, y = r.uniform(0, 420), r.uniform(0, 600); c.line([(x, y), (x + r.uniform(-60, 60), y + r.uniform(-20, 20))], (112, 126, 140), r.uniform(.4, 1.1))
    c.shade(.45); c.grain(8)
    b = C(210, 300, (38, 54, 74), 10); b.cloud((26, 38, 54), .8, 40); b.grain(8)
    e = C(300, 40, (222, 214, 194), 12)
    for y in range(0, 40, 2):
        e.line([(0, y), (300, y + r.uniform(-1, 1))], mix((168, 158, 134), (236, 230, 212), r.random()), .9)
    m, f = sheet("notebook", {"cover": c.out(), "back": b.out(), "pages": e.out()}, {"wire": (150, 152, 154), "hole": (18, 20, 24), "paper": (224, 216, 194), "pencil": (196, 146, 40), "wood": (206, 172, 124), "lead": (40, 40, 42), "tin": (170, 170, 164), "rub": (180, 96, 88)}, 660, 720)
    W, D = .146, .208
    slab(m, rr(W, D, .006, 3), .0000, .0016, .0004, "back", "back", "back")
    m.box((.002, .0064, 0), (W - .008, .0092, D - .007), "paper", {"+x": "pages", "+z": "pages", "-z": "pages", "-x": "pages"})
    slab(m, rr(W, D, .006, 3), .0112, .0128, .0004, "cover", "cover", "back")
    for i in range(24):                                             # the wire
        z = -D / 2 + .010 + i * (D - .020) / 23; m.tube([(-W / 2 + .0050 + math.cos(a) * .0085, .0064 + math.sin(a) * .0082, z + .0010 * a / 6.28) for a in [k * math.tau / 9 for k in range(9)]], .0007, "wire", 4)
        m.box((-W / 2 + .0095, .01285, z), (.0035, .0003, .0035), "hole")
    m.at(.030, .0163, .040, ry=math.radians(24))                    # the pencil that goes with it
    for a, y in ((0, 0),):
        m.tube([(-.055, 0, 0), (.050, 0, 0)], .0035, "pencil", 6); m.tube([(.050, 0, 0), (.0585, 0, 0)], .0036, "tin", 8); m.tube([(.0585, 0, 0), (.065, 0, 0)], .0032, "rub", 8)
    m.at(-.026 + .0063, .0163, .0628, ry=math.radians(24)); m.home()
    m.at(.030, .0163, .040, ry=math.radians(24), rz=0); m.m = m.m @ mk.Matrix.Translation((-.055, 0, 0)) @ mk.Matrix.Rotation(math.radians(90), 4, "Z"); m.lathe([(0, .0034, "wood"), (.0095, .0010, "lead"), (.0125, .0002, "lead")], 6, cap1="lead"); m.home()
    save(m, "notebook", f)


def paper():
    W_, H_ = 760, 560; ink = (44, 42, 40)
    def page(front):
        c = C(W_, H_, (214, 206, 184), 14 + front); c.cloud((186, 170, 134), .5, 90)
        def cols(x0, x1, y0, y1, n):
            w = (x1 - x0) / n
            for i in range(n):
                y = y0
                while y < y1:
                    l = w - 12 if r.random() > .12 else (w - 12) * r.uniform(.3, .8); x = x0 + i * w; q = x
                    while q < x + l:
                        k = r.uniform(5, 17); c.line([(q, y), (min(q + k, x + l), y)], mix(ink, (214, 206, 184), .28), 2.3); q += k + 3
                    y += 6.2
                if i:
                    c.line([(x0 + i * w - 6, y0), (x0 + i * w - 6, y1)], (150, 142, 122), .7)
        if front:
            c.text("The Greyhaven Courier", W_ / 2, 44, 620, 58, "special-elite", ink); c.line([(24, 80), (736, 80)], ink, 2.5); c.line([(24, 101), (736, 101)], ink, 1)
            c.text("TUESDAY", 70, 91, 80, 13, "oswald", ink); c.text("MORNING EDITION", 380, 91, 150, 13, "oswald", ink); c.text("35 CENTS", 694, 91, 70, 13, "oswald", ink)
            c.text("FAIR WEEK AHEAD, SAYS COAST STATION", 276, 134, 500, 42, "oswald", ink); c.text("Harbour fair to go on as planned; school buses back on Monday", 276, 170, 470, 18, "special-elite", ink)
            c.rect(28, 194, 330, 390, (96, 94, 90)); c.grad((186, 182, 172), (128, 126, 120), 196, 320, 30, 328); c.rect(30, 320, 328, 388, (84, 82, 78))                    # the harbour, in grey dots
            c.poly([(30, 322), (90, 292), (150, 300), (220, 280), (328, 306), (328, 322)], (70, 68, 66)); c.ell(262, 236, 19, None, (226, 222, 208))
            for x in (80, 140, 196):
                c.poly([(x, 344), (x + 34, 344), (x + 28, 354), (x + 6, 354)], (36, 34, 34)); c.line([(x + 16, 344), (x + 16, 312)], (36, 34, 34), 2); c.poly([(x + 18, 314), (x + 18, 340), (x + 32, 340)], (196, 190, 178))
            for y in range(196, 388, 4):
                for x in range(30, 328, 4):
                    if (x + y) % 8 == 0:
                        c.ell(x, y, .8, None, (58, 56, 54))
            c.text("The harbour on Monday evening.", 176, 402, 290, 13, "special-elite", ink); cols(28, 338, 416, 545, 2); cols(348, 526, 196, 545, 1)
            c.rect(544, 116, 734, 330, (222, 214, 192), 0, ink, 2); c.text("TODAY", 639, 138, 90, 24, "oswald", ink); c.ell(639, 200, 27, None, ink); c.ell(639, 200, 23, None, (222, 214, 192))
            for i in range(12):
                a = i * math.tau / 12; c.line([(639 + math.cos(a) * 34, 200 + math.sin(a) * 34), (639 + math.cos(a) * 46, 200 + math.sin(a) * 46)], ink, 4)
            c.text("SUNNY", 639, 270, 140, 34, "oswald", ink); c.text("Light wind. Clear by night.", 639, 304, 170, 14, "special-elite", ink); cols(546, 740, 346, 545, 1)
        else:
            c.text("CLASSIFIED", 380, 30, 260, 32, "oswald", ink); c.line([(24, 52), (736, 52)], ink, 2)
            for i, (a, b) in enumerate((("BOAT FOR SALE", "Dry, one owner"), ("PIANO LESSONS", "Mill Lane, evenings"), ("LOST CAT", "Grey. Answers to Button"), ("USED TIRES", "Behind the pump"), ("WANTED: CASHIER", "Ask at the store"), ("FIREWOOD", "By the cord"), ("ROOM TO LET", "Quiet house, no pets"), ("YARD SALE", "Saturday, all day"))):
                x, y = 28 + (i % 4) * 180, 66 + (i // 4) * 244; c.rect(x, y, x + 168, y + 232, (218, 210, 188), 0, ink, 1.2); c.text(a, x + 84, y + 26, 150, 24, "oswald", ink); c.text(b, x + 84, y + 54, 148, 13, "special-elite", ink); cols(x + 14, x + 162, y + 78, y + 216, 1)
        c.line([(0, H_ / 2), (W_, H_ / 2)], (176, 166, 142), 2); c.shade(.3); c.grain(8); return c.out()
    e = C(300, 30, (206, 198, 176), 15)
    for y in range(0, 30, 2):
        e.line([(0, y), (300, y)], mix((150, 140, 118), (222, 214, 194), r.random()), .8)
    m, f = sheet("newspaper", {"front": page(1), "back": page(0), "edge": e.out()}, {"paper": (206, 198, 176)}, 1100, 1160)
    W, D = .30, .221
    top = lambda u, v: V(((u - .5) * W + .002 * math.sin(v * 5), .0125 + .0035 * math.sin(u * math.pi * 1.3 + .4) + .0022 * math.sin(v * 6 + u * 3) - .0030 * (abs(u - .5) * 2) ** 3, (.5 - v) * D))
    bot = lambda u, v: V(((u - .5) * W, .0004 + .0012 * (1 + math.sin(u * 7 + v * 4)) * abs(u - .5), (.5 - v) * D))
    N, M = 12, 8
    m.grid(top, N, M, "front", None, (0, 1, 0)); m.grid(bot, N, M, "back", lambda u, v: (1 - u, 1 - v), (0, -1, 0))
    for i in range(N):
        a, b = i / N, (i + 1) / N
        for v, n in ((0, (0, 0, 1)), (1, (0, 0, -1))):
            if v == 1:                                              # the fold is round
                fo = lambda u, k: (top(u, 1) * (1 - k) + bot(u, 1) * k) + V((0, 0, -.0045 * math.sin(k * math.pi)))
                for k in range(4):
                    m.face([fo(a, k / 4), fo(b, k / 4), fo(b, (k + 1) / 4), fo(a, (k + 1) / 4)], "paper", None, n)
            else:
                m.face([top(a, v), top(b, v), bot(b, v), bot(a, v)], "edge", [(a, 0), (b, 0), (b, 1), (a, 1)], n)
    for i in range(M):
        a, b = i / M, (i + 1) / M
        for u, n in ((0, (-1, 0, 0)), (1, (1, 0, 0))):
            m.face([top(u, a), top(u, b), bot(u, b), bot(u, a)], "edge", [(a, 0), (b, 0), (b, 1), (a, 1)], n)
    save(m, "newspaper", f)


def kit():
    g, w = (28, 104, 66), (232, 230, 220)
    c = C(560, 400, (206, 202, 188), 20); c.cloud((170, 160, 136), .5, 60); c.rect(30, 26, 530, 374, g, 22); c.cloud((16, 74, 46), .3, 40)
    c.rect(38, 34, 522, 366, None, 18, w, 3); c.rect(116, 108, 156, 228, w, 3); c.rect(76, 148, 196, 188, w, 3)
    c.text("FIRST AID", 366, 146, 270, 74, "oswald", w); c.text("KIT FOR HOME AND CAR", 366, 204, 250, 22, "oswald", w); c.line([(76, 262), (486, 262)], w, 2); c.text("BANDAGES   DISINFECTANT   NEEDLE AND THREAD", 280, 292, 400, 18, "oswald", w); c.text("CHECK THE CONTENTS ONCE A YEAR", 280, 328, 300, 15, "oswald", (170, 206, 184))
    for _ in range(46):
        x, y = r.uniform(0, 560), r.uniform(0, 400); c.line([(x, y), (x + r.uniform(-50, 50), y + r.uniform(-16, 16))], mix((206, 202, 188), (90, 110, 96), r.random()), r.uniform(.4, 1.3))
    c.shade(.35); c.grain(7)
    s = C(420, 120, (204, 200, 186), 21); s.cloud((166, 156, 132), .55, 40); s.grain(7)
    l = C(200, 120, (222, 216, 198), 22); l.text("USE BY", 100, 26, 120, 22, "oswald", (70, 66, 58)); l.text("LAST CHECKED:  M. D.", 100, 62, 170, 18, "special-elite", (60, 60, 90)); l.line([(20, 88), (180, 88)], (150, 142, 124), 1.5); l.grain(5)
    m, f = sheet("kit", {"lid": c.out(), "side": s.out(), "label": l.out()}, {"shell": (204, 200, 186), "seam": (96, 92, 82), "latch": (150, 40, 32), "metal": (150, 150, 146), "dark": (40, 40, 38)}, 1024, 600)
    W, D = .262, .186
    slab(m, rr(W, D, .018, 5), 0, .044, .005, "side", "side", "side"); slab(m, rr(W - .004, D - .004, .017, 5), .042, .048, 0, "seam", "seam"); slab(m, rr(W, D, .018, 5), .046, .084, .006, "lid", "side", "side", (-W / 2, -D / 2, W / 2, D / 2))
    for x in (-.078, .078):                                         # the latches, the handle between them, the hinge behind
        m.box((x, .046, D / 2 + .0028), (.030, .032, .006), "latch", bevel=.002); m.box((x, .056, D / 2 + .0064), (.022, .006, .003), "latch")
        m.box((x, .046, -D / 2 - .001), (.036, .016, .005), "metal", bevel=.0015)
    for x in (-.042, .042):
        m.box((x, .046, D / 2 + .004), (.010, .014, .010), "dark", bevel=.002)
    m.tube([(-.042, .046, D / 2 + .007), (-.040, .046, D / 2 + .020), (-.032, .046, D / 2 + .025), (.032, .046, D / 2 + .025), (.040, .046, D / 2 + .020), (.042, .046, D / 2 + .007)], .0052, "latch", 8)
    m.plate((W / 2 + .0003, .022, 0), .052, .030, "label", (1, 0, 0))
    for x in (-.1, .1):
        for z in (-.06, .06):
            m.box((x, .0005, z), (.016, .003, .016), "dark")
    save(m, "first_aid_kit", f)


os.makedirs(OUT, exist_ok=True)
mk.clear()
for fn in (knife, watch, tape, notebook, paper, kit):
    fn()
