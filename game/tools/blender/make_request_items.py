"""THE VEIL - what the others ask the player to bring (trips.gd WANTS / KIT): antibiotics, two-way radios, hammer and nails, a box of rounds, water tablets, first aid kit. Made to be held up and turned over (inspect_case.gd).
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


def pills():
    w, bl, ink = (232, 232, 224), (36, 92, 140), (40, 44, 52)
    c = C(560, 300, w, 3); c.cloud((206, 200, 184), .4, 60); c.rect(0, 0, 560, 74, bl); c.rect(0, 74, 560, 82, (208, 70, 48)); c.text("AMOXICILLIN", 212, 38, 380, 44, "oswald", (244, 244, 238)); c.text("500 mg", 486, 38, 110, 34, "oswald", (244, 244, 238))
    c.text("ANTIBIOTIC", 118, 122, 190, 34, "oswald", bl); c.text("21 CAPSULES", 118, 160, 160, 22, "oswald", ink); c.text("One, three times a day.", 128, 200, 200, 15, "special-elite", ink); c.text("Take all of them.", 104, 222, 150, 15, "special-elite", ink)
    for i in range(3):
        x, y = 320 + i * 76, 160 + (i % 2) * 34; c.ell(x - 20, y, 19, None, (200, 60, 48)); c.ell(x + 20, y, 19, None, (238, 232, 216)); c.rect(x - 20, y - 19, x, y + 19, (200, 60, 48)); c.rect(x, y - 19, x + 20, y + 19, (238, 232, 216)); c.line([(x - 26, y - 9), (x + 24, y - 9)], (250, 214, 204), 2)
    c.rect(372, 236, 540, 284, (238, 226, 160), 0, (120, 110, 70), 1.2); c.text("GREYHAVEN PHARMACY", 456, 250, 150, 13, "oswald", ink); c.text("keep dry", 456, 270, 90, 13, "special-elite", (60, 60, 100)); c.shade(.25); c.grain(6)
    e = C(560, 90, w, 4); e.rect(0, 0, 560, 14, bl); e.text("AMOXICILLIN 500 mg", 280, 50, 330, 34, "oswald", bl); e.grain(6)
    t = C(300, 200, (178, 180, 182), 5)
    for i in range(3):
        for j in range(2):
            x, y = 60 + i * 90, 56 + j * 88; t.ell(x, y, 34, 22, (150, 152, 156)); t.ell(x, y, 29, 17, (196, 66, 52)); t.ell(x + 12, y, 17, 17, (232, 226, 212)); t.ell(x - 8, y - 6, 9, 4, (244, 236, 228))
    t.grain(9)
    m, f = sheet("antibiotics", {"face": c.out(), "edge": e.out(), "strip": t.out()}, {"white": w, "in": (120, 116, 108), "foil": (176, 178, 180)}, 900, 640)
    W, H, D = .112, .026, .060
    m.box((0, H / 2, 0), (W, H, D), "white", {"+y": "face", "-y": "face", "+z": "edge", "-z": "edge"}, "+x")
    for y0, y1, z0, z1 in ((0, H, -D / 2, D / 2),):                    # the open end: dark inside, a flap up, a strip half out of it
        m.face([V((W / 2 - .004, y0 + .001, z1)), V((W / 2 - .004, y0 + .001, z0)), V((W / 2 - .004, y1 - .001, z0)), V((W / 2 - .004, y1 - .001, z1))], "in", None, (1, 0, 0))
    for n in (1, -1):
        m.face([V((W / 2, H, D / 2)), V((W / 2, H, -D / 2)), V((W / 2 + .013, H + .011, -D / 2 + .004)), V((W / 2 + .013, H + .011, D / 2 - .004))], "white", None, (n * -.6, n, 0))
    m.at(W / 2 + .010, .011, .002, ry=.10, rz=-.10); m.box((0, 0, 0), (.046, .0012, .050), "foil", {"+y": "strip"}); 
    for i in range(2):
        for j in range(2):
            m.at(W / 2 + .010, .011, .002, ry=.10, rz=-.10); m.m = m.m @ mk.Matrix.Translation((.004 + i * .013 - .001, .0006, -.0135 + j * .022)); m.lathe([(0, .0062, "white"), (.0028, .0052, "white"), (.0040, .0025, "white")], 8, cap1="white", sz=1.35)
    m.home(); save(m, "antibiotics", f)


def radios():
    k = (44, 48, 46)
    c = C(300, 560, k, 6); c.cloud((64, 68, 64), .4, 30); c.rect(18, 20, 282, 540, (52, 57, 54), 22, (28, 30, 30), 3)
    c.rect(52, 52, 248, 150, (24, 26, 26), 10, (90, 94, 90), 2); c.rect(62, 62, 238, 140, (120, 142, 104), 5); c.text("CH 07", 128, 102, 100, 44, "orbitron", (30, 40, 26)); [c.rect(196 + i * 11, 124 - i * 12, 203 + i * 11, 130, (30, 40, 26)) for i in range(4)]
    for i, t in enumerate(("UP", "DOWN", "LIGHT")):
        c.rect(48 + i * 72, 176, 108 + i * 72, 212, (76, 82, 78), 9, (28, 30, 30), 2); c.text(t, 78 + i * 72, 194, 50, 14, "oswald", (214, 214, 200))
    for y in range(252, 430, 17):
        c.rect(58, y, 242, y + 8, (18, 19, 19), 4)
    c.text("VOLTMAR", 150, 470, 170, 30, "oswald", (222, 214, 190)); c.text("RANGER  2 MILES", 150, 504, 150, 16, "oswald", (206, 120, 50))
    for _ in range(40):
        x, y = r.uniform(0, 300), r.uniform(0, 560); c.line([(x, y), (x + r.uniform(-30, 30), y + r.uniform(-14, 14))], (92, 98, 94), r.uniform(.4, 1.2))
    c.grain(7)
    m, f = sheet("radios", {"front": c.out()}, {"case": k, "dark": (22, 23, 23), "orange": (196, 104, 40), "rib": (64, 69, 66), "metal": (150, 152, 150)}, 400, 640)
    for x, a in ((-.038, .05), (.040, -.09)):
        m.at(x, 0, .012 if x > 0 else 0, ry=a); base = m.m.copy()
        slab(m, rr(.060, .118, .009, 4), 0, .031, .004, "front", "case", "dark", (-.030, -.059, .030, .059))
        m.box((-.0312, .017, -.020), (.0035, .012, .030), "orange", bevel=.0012)                      # the key to talk
        m.box((0, .0015, .012), (.036, .006, .060), "rib")
        m.m = base @ mk.Matrix.Translation((.017, .016, -.056)) @ mk.Matrix.Rotation(math.radians(-90), 4, "X")
        m.lathe([(0, .0068, "dark"), (.010, .0062, "dark"), (.012, .0050, "rib"), (.068, .0040, "dark"), (.071, .0022, "dark")], 10, cap1="dark")
        m.m = base @ mk.Matrix.Translation((-.013, .016, -.057)) @ mk.Matrix.Rotation(math.radians(-90), 4, "X")
        m.lathe([(0, .0072, "rib"), (.009, .0068, "rib")], 12, cap1="metal")
    m.home(); save(m, "two_way_radios", f)


def nails():
    kr = (176, 138, 92)
    c = C(520, 340, kr, 8); c.cloud((146, 110, 70), .5, 40); c.rect(22, 22, 498, 318, None, 0, (120, 40, 28), 5); c.text("NAILS", 176, 104, 260, 110, "alfa-slab-one", (128, 40, 28)); c.text("3 INCH  -  BRIGHT STEEL", 176, 184, 270, 26, "oswald", (62, 42, 28)); c.text("2 LB", 176, 226, 90, 34, "oswald", (62, 42, 28)); c.text("HALE HARDWARE, GREYHAVEN", 176, 274, 270, 18, "special-elite", (62, 42, 28))
    for i in range(3):
        x = 380 + i * 34; c.poly([(x, 70), (x + 8, 70), (x + 6, 262), (x + 4, 274), (x + 2, 262)], (92, 88, 84)); c.rect(x - 7, 62, x + 15, 71, (92, 88, 84))
    c.grain(9)
    e = C(520, 140, mix(kr, (0, 0, 0), .1), 9); e.text("NAILS  3 IN", 260, 70, 300, 60, "alfa-slab-one", (128, 40, 28)); e.grain(9)
    w = C(512, 96, (170, 128, 78), 10)
    for i in range(50):
        y = r.uniform(0, 96); w.line([(x, y + math.sin(x / 60 + i) * 3) for x in range(0, 513, 16)], mix((122, 82, 46), (204, 164, 112), r.random()), r.uniform(.5, 1.7))
    w.cloud((70, 48, 32), .4, 26); w.grain(7)
    m, f = sheet("nails", {"lid": c.out(), "edge": e.out(), "wood": w.out()}, {"card": kr, "in": (92, 70, 46), "steel": (118, 120, 122), "bright": (168, 170, 172), "nail": (142, 142, 140), "red": (140, 40, 30)}, 1060, 520)
    W, H, D = .150, .046, .098
    m.box((0, H / 2, 0), (W, H, D), "card", {"+y": "lid", "+z": "edge", "-z": "edge"}, bevel=.0)
    # the hammer across it: the handle, the head with its face and its two claws
    B = mk.Matrix.Translation((-.006, H + .0125, .004)) @ mk.Matrix.Rotation(math.radians(20), 4, "Y"); n = 14
    prof = lambda t: (.0098 + .0035 * smooth(.35, 0, t) + .0018 * math.sin(math.pi * min(1, t / .5)), .0118 + .0030 * smooth(.35, 0, t))
    m.m = B; L, x0 = .235, -.125; seg = 10
    ring = lambda t: [V((x0 + L * t, math.sin(q * math.tau / seg) * prof(t)[0], math.cos(q * math.tau / seg) * prof(t)[1])) for q in range(seg)]
    for i in range(n):
        a, b = ring(i / n), ring((i + 1) / n)
        for q in range(seg):
            j = (q + 1) % seg; mid = (a[q] + a[j]) / 2; m.face([a[q], a[j], b[j], b[q]], "wood", [(i / n, q / seg), (i / n, (q + 1) / seg), ((i + 1) / n, (q + 1) / seg), ((i + 1) / n, q / seg)], (0, mid.y, mid.z))
    m.face(ring(0), "wood", [(.02, .5)] * seg, (-1, 0, 0)); m.face(ring(1), "wood", [(.98, .5)] * seg, (1, 0, 0))
    m.box((.098, 0, 0), (.026, .024, .030), "steel", bevel=.003)
    m.m = B @ mk.Matrix.Translation((.098, 0, .012)) @ mk.Matrix.Rotation(math.radians(90), 4, "X"); m.lathe([(0, .0105, "steel"), (.010, .0098, "steel"), (.018, .0135, "steel"), (.028, .0138, "steel"), (.030, .0128, "bright")], 14, cap1="bright")
    for sgn in (1, -1):                                              # the claws, bent down
        m.m = B; pts = []
        for i in range(7):
            t = i / 6; pts.append((.098 - .024 * t * t, sgn * (.0052 + .0035 * t), -.014 - .052 * t, .0050 * (1 - .75 * t), .0115 * (1 - .55 * t)))
        for (xa, ya, za, ha, wa), (xb, yb, zb, hb, wb) in zip(pts, pts[1:]):
            q0 = [V((xa - wa, ya - ha, za)), V((xa + wa, ya - ha, za)), V((xa + wa, ya + ha, za)), V((xa - wa, ya + ha, za))]; q1 = [V((xb - wb, yb - hb, zb)), V((xb + wb, yb - hb, zb)), V((xb + wb, yb + hb, zb)), V((xb - wb, yb + hb, zb))]
            for i in range(4):
                j = (i + 1) % 4; m.face([q0[i], q0[j], q1[j], q1[i]], "steel" if i % 2 else "bright", None, ((0, -1, 0), (1, 0, 0), (0, 1, 0), (-1, 0, 0))[i])
        m.face(q1, "bright", None, (0, 0, -1))
    m.home()
    for x, z, a in ((-.050, .034, .3), (-.036, .038, -.5), (-.060, .022, 1.2), (.050, -.036, .8)):      # a few loose ones on the lid
        m.at(x, H + .0016, z, ry=a); m.tube([(-.034, 0, 0), (.030, 0, 0)], .0014, "nail", 6); m.tube([(.030, 0, 0), (.0312, 0, 0)], .0034, "nail", 8); m.tube([(-.034, 0, 0), (-.040, 0, 0)], .0007, "nail", 5); m.home()
    save(m, "hammer_and_nails", f)


def smooth(a, b, x):
    t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t)


def rounds():
    ol = (74, 82, 58)
    c = C(460, 320, ol, 12); c.cloud((52, 58, 40), .6, 40); c.rect(18, 18, 442, 302, None, 0, (206, 196, 160), 3); c.text("9 mm", 150, 104, 220, 110, "black-ops-one", (222, 212, 176)); c.text("50 CARTRIDGES", 150, 186, 220, 30, "oswald", (222, 212, 176)); c.text("KEEP DRY.  KEEP AWAY FROM CHILDREN.", 230, 272, 380, 17, "oswald", (222, 212, 176)); c.rect(300, 60, 416, 212, (222, 212, 176), 4)
    for i in range(3):
        x = 322 + i * 28; c.rect(x, 120, x + 17, 194, (164, 124, 54)); c.ell(x + 8.5, 120, 8.5, 28, (150, 86, 54)); c.rect(x - 1, 190, x + 18, 196, (120, 90, 40))
    c.shade(.3); c.grain(8)
    e = C(460, 130, mix(ol, (0, 0, 0), .15), 13); e.text("9 mm   124 GRAIN", 230, 65, 340, 46, "black-ops-one", (222, 212, 176)); e.grain(8)
    m, f = sheet("rounds", {"lid": c.out(), "edge": e.out()}, {"card": ol, "tray": (206, 198, 176), "dark": (54, 50, 42), "brass": (178, 138, 66), "rim": (150, 114, 52), "copper": (160, 92, 58), "primer": (120, 104, 72)}, 940, 380)
    W, H, D = .112, .036, .078
    m.box((-.016, H / 2, 0), (W, H, D), "card", {"+y": "lid", "-y": "lid", "+z": "edge", "-z": "edge"})                       # the sleeve, the tray drawn out of it to the right
    m.box((.058, .003, 0), (.044, .004, D - .006), "tray"); m.box((.079, .015, 0), (.003, .028, D - .006), "tray")
    for s in (1, -1):
        m.box((.058, .015, s * (D / 2 - .0042)), (.044, .028, .0024), "tray")
    m.box((.058, .014, 0), (.040, .018, D - .012), "dark")
    for i in range(3):
        for j in range(6):
            if (i, j) in ((2, 1), (2, 4), (1, 5)):                  # (some are gone)
                continue
            m.at(.0475 + i * .0125, .0232, -.0290 + j * .0116); m.lathe([(0, .0049, "brass"), (.0050, .0049, "rim"), (.0056, .0042, "rim"), (.0066, .0050, "brass"), (.0080, .0050, "brass")], 10, cap1="brass")
            m.lathe([(.0080, .0022, "primer"), (.0082, .0022, "primer")], 8, cap1="primer"); m.home()
    m.at(.012, H + .0049, .018, ry=.5, rz=math.radians(90)); m.lathe([(0, .0049, "rim"), (.0010, .0049, "brass"), (.0020, .0042, "brass"), (.0028, .0048, "brass"), (.0190, .0047, "copper"), (.0235, .0042, "copper"), (.0275, .0028, "copper"), (.0292, .0012, "copper")], 12, cap0="primer", cap1="copper"); m.home()
    save(m, "box_of_rounds", f)


def tablets():
    b, w = (30, 84, 118), (236, 236, 226)
    c = C(560, 380, b, 16); c.cloud((20, 60, 90), .5, 60); c.rect(16, 16, 544, 364, None, 26, w, 4); c.text("WATER PURIFICATION", 318, 76, 400, 44, "oswald", w); c.text("TABLETS", 318, 142, 300, 66, "oswald", (246, 208, 80))
    c.poly([(82, 60), (40, 142), (124, 142)], w); c.ell(82, 148, 43, None, w); c.arc(82, 150, 27, 27, 20, 95, b, 7)
    c.line([(40, 212), (520, 212)], w, 2); c.text("1 TABLET TO 1 LITER.  SHAKE.  WAIT 30 MINUTES.", 280, 244, 460, 24, "oswald", w); c.text("Makes tap, rain and stream water safe to drink.", 280, 284, 440, 18, "special-elite", w); c.text("50 TABLETS", 280, 328, 180, 28, "oswald", (246, 208, 80))
    for _ in range(50):
        x, y = r.uniform(0, 560), r.uniform(0, 380); c.line([(x, y), (x + r.uniform(-40, 40), y + r.uniform(-16, 16))], mix(b, (170, 176, 176), r.random()), r.uniform(.4, 1.3))
    c.shade(.35); c.grain(7)
    m, f = sheet("tablets", {"lid": c.out()}, {"tin": (140, 144, 146), "blue": b, "seam": (70, 74, 78), "tab": (228, 228, 216)}, 600, 460)
    W, D = .108, .074
    slab(m, rr(W, D, .011, 5), 0, .013, .002, "blue", "tin", "tin"); slab(m, rr(W - .002, D - .002, .010, 5), .0125, .0140, 0, "seam", "seam"); slab(m, rr(W, D, .011, 5), .0138, .0235, .0025, "lid", "blue", "blue", (-W / 2, -D / 2, W / 2, D / 2))
    for x in (-.026, .026):
        m.box((x, .0135, -D / 2 - .0008), (.018, .008, .003), "tin", bevel=.001)
    m.box((0, .0150, D / 2 + .0008), (.020, .005, .003), "tin", bevel=.001)
    save(m, "water_tablets", f)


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
for fn in (pills, radios, nails, rounds, tablets, kit):
    fn()
