"""THE VEIL - the shops' fixtures as low-poly models on one texture sheet (make_fixture_art.py first): the four checkouts, the produce display and islands, and the video shop's
console wall, glass case, demo station, posters, counter and the game system itself.   python game/tools/blender/make_shop_fixtures.py
Output: game/prototypes/shop_products/shop_fixtures.glb, one node per fixture (front = +Z, origin on the floor in the middle of the footprint). Placed by game/world/market_fixes.gd."""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mesh_kit as K
from mathutils import Vector as V

OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "prototypes", "shop_products"))
DATA = json.load(open(os.path.join(OUT, "fixtures.json")))
R = random.Random(7)
T = math.tau


# ====================================================================== produce
def leaf(m, a, r0, r1, y0, y1, w, pan):
    """a broad leaf rising outward at angle a"""
    s, c = math.sin(a), math.cos(a)
    p = lambda r, y, k: (s * r + c * k, y, c * r - s * k)
    out = (s, .6, c)
    m.face([p(r0, y0, -w * .4), p(r0, y0, w * .4), p((r0 + r1) / 2, (y0 + y1) / 2 + .01, w * .55), p((r0 + r1) / 2, (y0 + y1) / 2 + .01, -w * .55)], pan, None, out)
    m.face([p((r0 + r1) / 2, (y0 + y1) / 2 + .01, -w * .55), p((r0 + r1) / 2, (y0 + y1) / 2 + .01, w * .55), p(r1, y1, w * .2), p(r1, y1, -w * .2)], pan, None, out)


def stem(m, y, h, r, pan="brown"):
    m.lathe([(y, r, pan), (y + h, r * .8, pan)], 4, cap1=pan)


def fruit(m, k):
    """one piece of `k`, standing at the current placement"""
    if k == "apple":
        c = R.choice(("red", "red", "red", "dred")); m.lathe([(0, .016, c), (.02, .038, c), (.045, .043, c), (.068, .032, c), (.072, .014, c), (.062, .003, "brown")], 6); stem(m, .062, .024, .003)
    elif k == "orange":
        m.lathe([(0, .014, "orange"), (.018, .038, "orange"), (.044, .046, "orange"), (.07, .036, "orange"), (.086, .009, "dgreen"), (.084, .001, "dgreen")], 6)
    elif k == "tomato":
        m.lathe([(0, .018, "red"), (.014, .04, "red"), (.036, .047, "red"), (.058, .036, "red"), (.066, .012, "red"), (.06, .002, "red")], 6)
        for i in range(5): a = i * T / 5; m.face([(0, .064, 0), (math.sin(a - .3) * .012, .067, math.cos(a - .3) * .012), (math.sin(a) * .03, .064, math.cos(a) * .03), (math.sin(a + .3) * .012, .067, math.cos(a + .3) * .012)], "green", None, (0, 1, 0))
    elif k == "potato":
        m.ball((0, .032, 0), .036, R.choice(("tan", "tan", "onion")), 6, 4, (1.35, .88, .95))
    elif k == "onion":
        m.lathe([(0, .008, "tan"), (.01, .03, "onion"), (.035, .043, "onion"), (.06, .03, "onion"), (.076, .008, "tan"), (.092, .005, "tan")], 6, cap1="tan")
    elif k == "pepper":
        c = R.choice(("red", "yellow", "green", "green", "orange")); m.lathe([(0, .018, c), (.01, .032, c), (.055, .042, c), (.082, .036, c), (.088, .018, c), (.078, .006, "green")], 8, power=3.2); m.tube([(0, .076, 0), (.002, .094, 0), (.012, .108, 0)], .005, "green", 4)
    elif k == "melon":
        m.lathe([(0, .03, "melon"), (.03, .088, "melon"), (.09, .118, "melon"), (.15, .1, "melon"), (.185, .05, "melon"), (.196, .008, "tan")], 10, cap1="tan")
    elif k in ("lettuce", "cabbage"):
        c, l = ("lgreen", "pale") if k == "cabbage" else ("green", "lgreen")
        m.ball((0, .066, 0), .066 if k == "cabbage" else .052, "pale" if k == "cabbage" else "lgreen", 7, 4)
        for i in range(6): leaf(m, i * T / 6 + .2, .03, .092, .008, .098 + .012 * (i % 2), .085, c)
        if k == "lettuce":
            for i in range(5): leaf(m, i * T / 5, .02, .058, .05, .13, .06, l)
    elif k == "broccoli":
        m.lathe([(0, .02, "lgreen"), (.05, .024, "lgreen")], 5, cap0="pale")
        for x, y, z, r in ((0, .092, 0, .04), (.038, .074, .01, .032), (-.036, .076, .012, .033), (.004, .074, .038, .032), (.0, .074, -.038, .032)): m.ball((x, y, z), r, R.choice(("dgreen", "dgreen", "green")), 5, 3)
    elif k == "grape":
        for i, (x, y, z) in enumerate(((0, .06, 0), (.03, .052, .01), (-.028, .052, .012), (.012, .05, -.03), (-.016, .05, -.028), (.05, .03, 0), (-.05, .03, .01), (.02, .03, .038), (-.02, .03, .04), (.03, .03, -.04), (-.036, .03, -.034), (0, .026, .066), (0, .026, -.062))):
            m.ball((x, y, z), .021, R.choice(("purple", "purple", "dred")), 5, 3)
        m.tube([(0, .07, 0), (.01, .1, -.01)], .003, "brown", 3)
    elif k == "cucumber":
        m.tube([(-.1, .018, 0), (-.085, .022, 0), (0, .024, .008), (.085, .022, 0), (.1, .018, 0)], .021, "dgreen", 6)


def lying(m, k, n=1):
    """a long thing (length along z): bananas, carrots, corn, lemons"""
    if k == "banana":
        for i in range(5):
            x = (i - 2) * .031; q = [(x * (1 - .55 * t * t), .02 + .05 * math.sin(t * 2.2), -.09 + .19 * (1 - t)) for t in (0, .3, .62, .9)]
            m.tube(q, .0175, "yellow", 5); m.tube([q[0], (q[0][0], q[0][1] - .004, q[0][2] + .012)], .007, "brown", 4)
        m.tube([(0, .062, -.066), (0, .078, -.094)], .013, "yellow", 5)
    elif k == "carrot":
        for i in range(4):
            x = (i - 1.5) * .03; y = .017 + .012 * (i % 2);
            pts = [(x, y, -.072, .012), (x, y, -.058, .0165), (x * 1.05, y - .002, .015, .0125), (x * 1.1, y - .008, .095, .002)]
            for (a, b) in zip(pts, pts[1:]):
                for j in range(5):
                    c0, s0, c1, s1 = math.cos(j * T / 5), math.sin(j * T / 5), math.cos((j + 1) * T / 5), math.sin((j + 1) * T / 5)
                    m.face([(a[0] + c0 * a[3], a[1] + s0 * a[3], a[2]), (a[0] + c1 * a[3], a[1] + s1 * a[3], a[2]), (b[0] + c1 * b[3], b[1] + s1 * b[3], b[2]), (b[0] + c0 * b[3], b[1] + s0 * b[3], b[2])], "orange", None, (c0 + c1, s0 + s1, 0))
        for i in range(5): x = (i - 2) * .022; m.face([(x - .005, .02, -.07), (x + .005, .02, -.07), (x * 1.9 + .012, .05, -.125), (x * 1.9, .058, -.15), (x * 1.9 - .012, .05, -.125)], "green", None, (0, 1, .3))
    elif k == "corn":
        m.tube([(0, .03, .1), (0, .031, .085), (0, .031, -.02), (0, .029, -.08)], .026, "yellow", 6)
        for i in range(4): a = i * T / 4 + .4; c, s = math.cos(a), math.sin(a); m.face([(c * .012, .03 + s * .012, -.11), (c * .031 - s * .02, .03 + s * .031 + c * .02, -.05), (c * .036 - s * .014, .032 + s * .034 + c * .014, .02), (c * .05, .034 + s * .046, .06), (c * .036 + s * .014, .032 + s * .034 - c * .014, .02), (c * .031 + s * .02, .03 + s * .031 - c * .02, -.05)], "lgreen" if i % 2 else "green", None, (c, s, 0))
    elif k == "lemon":
        m.ball((0, .032, 0), .033, "yellow", 6, 4, (.95, .95, 1.25)); m.ball((0, .032, .041), .008, "yellow", 4, 2)


BIN = {"apple": (0, .088, 0), "orange": (1, .096, 0), "banana": (2, .175, 1), "lemon": (3, .082, 1), "tomato": (4, .097, 0), "potato": (5, .1, 0), "pepper": (6, .09, 0), "carrot": (7, .135, 1), "lettuce": (8, .195, 0), "corn": (9, .078, 1), "broccoli": (10, .13, 0), "grape": (11, .15, 0),
       "onion": (12, .09, 0), "melon": (13, .25, 0), "cabbage": (14, .175, 0), "cucumber": (15, .06, 2)}


def heap(m, k, x0, x1, z0, z1, y, slope=0.0, second=.45):
    """fill x0..x1, z0..z1 with `k`; the floor rises by `slope` towards -z; part of a second layer on top"""
    _, st, kind = BIN[k]
    dz = {1: .2 if k in ("corn", "carrot") else .235 if k == "banana" else st * 1.1, 2: .06}.get(kind, st)
    dx = .215 if kind == 2 else st
    nx, nz = max(1, int((x1 - x0) / dx + .15)), max(1, int((z1 - z0) / dz + .2))
    tilt = -math.atan(slope)
    for layer in (0, 1):
        ox = .5 * layer
        for i in range(nx - layer):
            for j in range(max(1, nz - layer) if kind != 1 or nz > 1 else (1 if not layer else 0)):
                if layer and R.random() > second:
                    continue
                x = x0 + (i + .5 + ox) * (x1 - x0) / nx + R.uniform(-.006, .006)
                z = z1 - (j + .5 + ox) * (z1 - z0) / nz + R.uniform(-.006, .006)
                m.at(x, y + (z1 - z) * slope + layer * min(st, .1) * (.62 if kind != 1 else .45), z, R.uniform(-.25, .25) if kind else R.random() * T, 0)
                if kind:
                    m.m = m.m @ K.Matrix.Rotation(-tilt, 4, "X") if k != "cucumber" else m.m
                lying(m, k) if kind == 1 else fruit(m, k)
    m.home()


def card(m, k, x, y, z, tilt=.25):
    i = BIN[k][0]
    m.plate((x, y, z), .15, .0865, "card%d" % i, (0, math.sin(tilt), math.cos(tilt)))
    m.plate((x, y, z - .003), .15, .0865, "sw_white", (0, -math.sin(tilt), -math.cos(tilt)))


def produce_wall(m):
    """2.4 m of wall display: three stepped wooden tiers in four bins each, tilted to the shopper; its back is at z = 0 and its front at z = 0.9 (the pack's fixture stood so)"""
    W, H = 2.4, 2.3
    m.box((0, H / 2 - .15, .02), (W, H - .3, .04), "woodd")
    tiers = [(.9, .6, .42, ("tomato", "lettuce", "banana", "potato")), (.6, .32, .74, ("orange", "pepper", "corn", "apple")), (.32, .04, 1.06, ("carrot", "broccoli", "lemon", "grape"))]
    sl = math.tan(math.radians(17))
    for zf, zb, top, kinds in tiers:
        m.box((0, top / 2 - .03, (zf + zb) / 2), (W - .04, top - .06, zf - zb), "woodd", {"+z": "wood"}, skip="+y -y")
        yb = top - .06 + (zf - zb) * sl
        m.face([(-W / 2 + .02, top - .06, zf), (W / 2 - .02, top - .06, zf), (W / 2 - .02, yb, zb), (-W / 2 + .02, yb, zb)], "sw_dgreen", None, (0, 1, .3))
        m.box((0, top - .01, zf - .012), (W - .02, .1, .026), "wood")
        m.box((0, top + .0405, zf - .012), (W - .02, .003, .028), "chrome")
        bw = (W - .08) / 4
        for i, k in enumerate(kinds):
            x0 = -W / 2 + .04 + i * bw
            heap(m, k, x0 + .025, x0 + bw - .025, zb + .02, zf - .035, top - .055, sl)
            card(m, k, x0 + bw / 2, top - .008, zf + .0035, 0.0)
        for i in range(5):
            x = -W / 2 + .04 + i * bw
            m.box((x, top + .03, (zf + zb) / 2), (.016, .16, zf - zb), "woodd")
    m.box((0, 1.78, .3), (W, .05, .05), "chrome"); [m.box((sx * (W / 2 - .03), 1.79, .16), (.03, .03, .3), "chrome") for sx in (-1, 1)]
    for i in range(6): m.box((-1.0 + i * .4, 1.748, .3), (.02, .02, .02), "dark")
    m.box((0, 2.08, .1), (W, .36, .2), "dgreen", {"+z": "sw_dgreen"}, bevel=.01); m.plate((0, 2.08, .2035), 2.2, .31, "producesign")
    m.box((0, 1.885, .12), (W - .2, .03, .12), "lamp", mat=m.slot("Glow"))
    m.box((0, .03, .45), (W, .06, .88), "dark")


def produce_island(m):
    """2.2 x 1.3 m island: slatted crates round a raised middle of melons"""
    L, Wd = 2.2, 1.3
    m.box((0, .03, 0), (L - .1, .06, Wd - .1), "dark")
    m.box((0, .24, 0), (L - .02, .36, Wd - .02), "woodd", {k: "wood" for k in ("+z", "-z", "+x", "-x")}, skip="+y")
    m.box((0, .425, 0), (L - .02, .01, Wd - .02), "sw_dgreen")
    for s in (-1, 1):
        m.box((0, .5, s * (Wd / 2 - .013)), (L, .15, .026), "wood"); m.box((s * (L / 2 - .013), .5, 0), (.026, .15, Wd), "wood")
        for t in (-1, 1): m.box((s * (L / 2 - .03), .3, t * (Wd / 2 - .03)), (.065, .6, .065), "woodd")
    m.box((0, .56, 0), (L - .72, .26, Wd - .72), "woodd", {k: "wood" for k in ("+z", "-z", "+x", "-x")}); m.box((0, .7, 0), (L - .7, .02, Wd - .7), "wood")
    xi, zi = L / 2 - .37, Wd / 2 - .37
    for s in (-1, 1):
        for i, k in enumerate((("apple", "orange", "tomato"), ("onion", "potato", "pepper"))[s > 0]):
            x0 = -xi + i * (2 * xi / 3); a, b = sorted((s * (zi + .015), s * (Wd / 2 - .04)))
            heap(m, k, x0 + .02, x0 + 2 * xi / 3 - .02, a, b, .43, 0, .7)
            m.box((x0, .5, s * (Wd / 2 + zi) / 2), (.014, .12, .3), "woodd")
            i_ = BIN[k][0]; m.plate((x0 + xi / 3, .5, s * (Wd / 2 + .003)), .17, .098, "card%d" % i_, (0, 0, s))
        a, b = sorted((s * (xi + .015), s * (L / 2 - .04)))
        k = "cabbage" if s < 0 else "cucumber"
        heap(m, k, a, b, -Wd / 2 + .05, Wd / 2 - .05, .43, 0, .4); m.plate((s * (L / 2 + .003), .5, 0), .17, .098, "card%d" % BIN[k][0], (s, 0, 0))
    heap(m, "melon", -xi + .03, xi - .03, -zi + .02, zi - .02, .71, 0, .6)
    for s in (-1, 1): m.box((s * (xi - .02), .76, 0), (.02, .1, Wd - .72), "wood")
    for s in (-1, 1): m.box((0, .76, s * (zi - .0)), (L - .72, .1, .02), "wood"); m.plate((0, .76, s * (zi + .0125)), .16, .092, "card13", (0, 0, s))


# ====================================================================== checkout
def bag(m, x, y, z, h=.3):
    w, d = .22, .13
    m.box((x, y + h / 2, z), (w, h, d), "bag", {"+z": "baglogo", "-z": "baglogo"}, skip="+y")
    m.box((x, y + h * .8, z), (w * .94, .004, d * .9), "lgrey")
    for s in (-1, 1): m.tube([(x - .05, y + h, z + s * d / 2), (x - .035, y + h + .06, z + s * d * .4), (x + .035, y + h + .06, z + s * d * .4), (x + .05, y + h, z + s * d / 2)], .005, "bag", 3)


def checkout(n):
    def f(m):
        """a conveyor lane: the shopper on +z, the cashier on -z at the +x end (2.8 x 0.8 x 0.9; the shelf for bags 0.45 past the end)"""
        L, d, H = 2.8, .8, .9
        glow = m.slot("Glow")
        m.box((0, .05, 0), (L - .06, .1, d - .08), "black", skip="-y")
        m.box((0, .475, 0), (L, .75, d), "cream", {"+z": "lanefront", "-z": "lanefront"}, skip="+y -y", bevel=0)
        for s in (-1, 1): m.box((0, .872, s * (d / 2 - .018)), (L + .02, .056, .062), "chrome", bevel=.012)
        m.box((-L / 2 + .012, .872, 0), (.05, .056, d - .1), "chrome"); m.box((L / 2 - .012, .872, 0), (.05, .056, d - .1), "chrome")
        m.box((-.4, .882, 0), (1.92, .03, d - .1), "black")                                          # the belt and its rounded ends
        m.face([(-1.33, .898, .3), (.5, .898, .3), (.5, .898, -.3), (-1.33, .898, -.3)], "belt", [(0, 1), (1, 1), (1, 0), (0, 0)], (0, 1, 0))
        for x, a in ((-1.33, -1), (.5, 1)): m.face([(x, .898, .3), (x + a * .03, .888, .3), (x + a * .03, .888, -.3), (x, .898, -.3)], "sw_dark", None, (a, 1, 0))
        m.box((-.3, .92, 0), (.035, .035, .52), "red", {"+y": "sw_dred"}); m.plate((-.319, .92, 0), .5, .033, "divider", (-1, 0, 0)); m.plate((-.281, .92, 0), .5, .033, "divider", (1, 0, 0))
        m.box((.68, .888, .02), (.28, .024, .42), "steel", bevel=.006); m.plate((.68, .9015, .02), .2, .17, "scan", (0, 1, 0), up=(0, 0, -1))        # the scanner in its steel plate
        m.box((1.12, .886, .14), (.5, .02, .44), "steel")
        # the till: drawer, sloped keyboard, the cashier's screen, the price on a pole for the shopper
        x, z = 1.0, -.17
        m.box((x, .95, z), (.42, .1, .38), "grey", bevel=.01); m.box((x, .945, z - .193), (.36, .06, .008), "lgrey"); m.box((x, .945, z - .2), (.05, .02, .01), "dark")
        m.face([(x - .19, 1.0, z - .18), (x + .19, 1.0, z - .18), (x + .19, 1.075, z + .04), (x - .19, 1.075, z + .04)], "keys", [(1, 1), (0, 1), (0, 0), (1, 0)], (0, 1, -.3))
        for s in (-1, 1): m.face([(x + s * .19, 1.0, z - .18), (x + s * .19, 1.0, z + .04), (x + s * .19, 1.075, z + .04)], "sw_grey", None, (s, 0, 0))
        m.box((x, 1.04, z + .11), (.38, .08, .14), "grey", bevel=.008)
        m.box((x, 1.11, z + .1), (.07, .08, .06), "dark"); m.at(x, 1.25, z + .1, 0, .16); m.box((0, 0, 0), (.32, .24, .16), "dark", bevel=.014); m.plate((0, .005, -.0825), .27, .19, "regscreen", (0, 0, -1), glow); m.home()
        m.tube([(x + .16, 1.05, z + .13), (x + .16, 1.44, z + .13)], .012, "steel", 5); m.box((x + .16, 1.47, z + .13), (.2, .075, .05), "dark", bevel=.008); m.plate((x + .16, 1.47, z + .1565), .17, .052, "pole", (0, 0, 1), glow)
        m.box((x - .13, 1.095, z + .12), (.06, .035, .09), "lgrey"); m.box((x - .13, 1.13, z + .125), (.045, .04, .003), "white")                 # the receipt
        m.tube([(.82, .9, .3), (.82, 1.03, .3)], .012, "dark", 5); m.at(.82, 1.07, .31, 0, -.6); m.box((0, 0, 0), (.09, .15, .04), "dark", bevel=.006); m.plate((0, 0, .0215), .076, .13, "reader"); m.home()
        # the bagging end: a steel shelf, bags standing open on it, and the roll of bags on its frame
        m.box((L / 2 + .22, .61, 0), (.47, .02, .62), "steel"); m.box((L / 2 + .445, .64, 0), (.012, .06, .62), "chrome")
        for s in (-1, 1): m.tube([(L / 2 - .01, .35, s * .27), (L / 2 + .4, .6, s * .27)], .012, "chrome", 5); m.tube([(L / 2 + .02, .62, s * .29), (L / 2 + .02, 1.02, s * .29), (L / 2 + .3, 1.02, s * .29)], .008, "chrome", 4)
        bag(m, L / 2 + .15, .621, .14); bag(m, L / 2 + .33, .621, -.13, .27)
        m.box((L / 2 + .17, .9, -.285), (.2, .22, .02), "bag")
        # the sweets by the queue (the bars themselves are separate products: x -1.3..-0.8, z 0.42..0.65, shelves 0.42 / 0.74 / 1.06)
        c0, c1, z0, z1 = -1.3, -.8, .42, .65
        m.box(((c0 + c1) / 2, .66, (d / 2 + z0) / 2), (c1 - c0, 1.32, z0 - d / 2), "dred")
        for x_ in (c0 + .0075, c1 - .0075): m.box((x_, .65, (z0 + z1) / 2), (.015, 1.3, z1 - z0), "red")
        m.box(((c0 + c1) / 2, .205, (z0 + z1) / 2), (c1 - c0 - .03, .41, z1 - z0 - .01), "dred", skip="-y")
        for y in (.42, .74, 1.06): m.box(((c0 + c1) / 2, y - .009, (z0 + z1) / 2), (c1 - c0 - .03, .016, z1 - z0), "white"); m.plate(((c0 + c1) / 2, y + .006, z1 + .003), c1 - c0 - .03, .024, "rail")
        m.box(((c0 + c1) / 2, 1.31, (d / 2 + z1) / 2), (c1 - c0 + .01, .025, z1 - d / 2), "red"); m.box(((c0 + c1) / 2, 1.385, z1 - .03), (c1 - c0, .125, .02), "yellow"); m.plate(((c0 + c1) / 2, 1.385, z1 - .0185), c1 - c0 - .01, .117, "candyhead"); m.plate(((c0 + c1) / 2, 1.385, z1 - .0415), c1 - c0 - .01, .117, "candyhead", (0, 0, -1))
        for i in range(4): m.at(c0 + .3 + .24 * (i // 2) + .32, .30 + .27 * (i % 2), z0 + .0, 0, -.12); m.box((0, .13, .02), (.19, .25, .012), "white", {"+z": "mag%d" % (1 + (i + i // 2) % 2)}); m.home()
        m.box((-.45, .28, z0 + .035), (.5, .02, .07), "chrome"); m.box((-.45, .55, z0 + .035), (.5, .02, .07), "chrome")                       # the magazine rack beside them
        # the lane's light
        x, z = L / 2 - .03, -d / 2 + .03
        m.tube([(x, .85, z), (x, 2.16, z)], .018, "chrome", 6); m.box((x, 2.3, z), (.32, .28, .16), "dred", bevel=.015)
        for s in (-1, 1): m.plate((x, 2.3, z + s * .0825), .28, .233, "lane%d" % n, (0, 0, s), glow); m.plate((x + s * .1625, 2.3, z), .13, .2, "sw_lamp", (s, 0, 0), glow)
        if n == 1: m.box((x, 2.1, z), (.32, .09, .02), "green"); m.plate((x, 2.1, z + .0115), .31, .084, "express"); m.plate((x, 2.1, z - .0115), .31, .084, "express", (0, 0, -1))
    return f


# ====================================================================== the video shop
def pad(m, col="con", cable=None):
    """a controller lying at the current placement, face up, its cable leaving at the back (-z)"""
    m.box((0, .016, 0), (.1, .022, .052), col, {"+y": "padface"} if col == "con" else {}, bevel=.005)
    for s in (-1, 1):
        m.tube([(s * .046, .014, -.012), (s * .056, .014, .02), (s * .064, .011, .058)], .0165, col, 6, flat=.8)
        m.box((s * .042, .018, -.03), (.03, .012, .01), "dark")
        m.box((s * .016, .031, .014), (.012, .008, .012), "dark")
    if col != "con":
        m.box((-.036, .0275, -.002), (.026, .004, .008), "black"); m.box((-.036, .0275, -.002), (.008, .005, .026), "black"); [m.box((.036 + a, .0275, -.002 + b), (.007, .005, .007), q) for a, b, q in ((0, -.01, "green"), (.01, 0, "red"), (0, .01, "blue"), (-.01, 0, "yellow"))]


def console(m, body="con"):
    """the game system: 0.27 x 0.06 x 0.19, the lid of the disc drive on top, two ports in front"""
    top = {"+y": "contop", "+z": "confront"} if body == "con" else {}
    m.box((0, .026, 0), (.27, .046, .19), body, top, bevel=.007); m.box((0, .003, 0), (.25, .006, .17), "black")
    m.lathe([(.0485, .07, "cond" if body == "con" else "grey"), (.055, .068, body), (.056, .058, "cond" if body == "con" else "grey"), (.0545, .02, "red")], 14, cap1="red")
    for s in (-1, 1): m.box((s * .108, .0515, .062), (.026, .006, .018), "red" if s < 0 else "lgrey", bevel=.002)
    for s in (-1, 1): m.box((s * .062, .022, .0965), (.07, .02, .004), "black")


def cable(m, a, b, sag, pan="black"):
    a, b = V(a), V(b)
    m.tube([a, a.lerp(b, .3) - V((0, sag * .8, 0)), a.lerp(b, .65) - V((0, sag, 0)), b], .0035, pan, 3)


def console_unit(m):
    """a system with a pad plugged in, as on the shop's television stand"""
    console(m)
    m.m = K.Matrix.Translation((.05, 0, .2)) @ K.Matrix.Rotation(.35, 4, "Y"); pad(m); m.home()
    m.tube([(-.05, .02, .098), (-.07, .004, .13), (.0, .004, .16), (.03, .012, .172)], .0035, "black", 3)


def carton(m, x, y, z, s, pan, side, ry=0.0):
    m.m = K.Matrix.Translation((x, y, z)) @ K.Matrix.Rotation(ry, 4, "Y"); m.box((0, s[1] / 2, 0), s, side, {"+z": pan}, skip="-y"); m.home()


def console_shelf(m):
    """the console wall: 2.0 x 2.1 (+ header) x 0.45, the back at -z"""
    W, H, D = 2.0, 2.1, .45
    m.box((0, .06, 0), (W, .12, D), "navy"); m.box((0, H / 2, -D / 2 + .015), (W, H, .03), "cond", {"+z": "sw_navy"})
    for s in (-1, 1): m.box((s * (W / 2 - .015), H / 2, 0), (.03, H, D), "navy", bevel=.004)
    ys = [.12, .5, .88, 1.26, 1.64]
    for i, y in enumerate(ys):
        if i: m.box((0, y - .012, .005), (W - .06, .024, D - .03), "white")
        m.plate((0, y - .012, D / 2 + .001 if not i else D / 2 - .008), W - .1, .026, "rail" if i not in (2,) else "sw_red")
    m.box((0, H + .115, -D / 2 + .05), (W, .25, .08), "navy", bevel=.01); m.plate((0, H + .115, -D / 2 + .092), 1.76, .22, "consolehead", (0, 0, 1), m.slot("Glow"))
    for row, y in ((0, ys[0]), (1, ys[1])):                                      # systems, boxed
        x = -.94
        i = row
        while x + .38 < .97:
            p, s = (("cbox", "sw_white"), ("cbox2", "sw_black"))[(i // 2 + row) % 2]; carton(m, x + .19, y, .06 + R.uniform(-.01, .01), (.37, .265, .22), p, s, R.uniform(-.03, .03)); x += .385; i += 1
    for x, b in ((-.72, "con"), (-.3, "dark")):                                    # out of the box: two systems with their pads
        m.at(x, ys[2], -.03); console(m, b); m.at(x + .02, ys[2], .15, .2); pad(m, b if b == "con" else "teal"); m.home()
    m.box((-.5, ys[2] + .055, .2), (.3, .075, .006), "yellow"); m.plate((-.5, ys[2] + .055, .204), .29, .07, "used")
    for x, b in ((.12, "con"), (.44, "con"), (.76, "dark")): m.at(x, ys[2], -.02, .06); console(m, b); m.home()
    x = -.9                                                                         # pads in blister boxes
    for i in range(10): carton(m, x, ys[3], .08, (.165, .205, .1), "pbox" if (i // 3) % 2 == 0 else "pbox2", "sw_navy" if (i // 3) % 2 == 0 else "sw_teal", R.uniform(-.05, .05)); x += .2
    for i in range(12):                                                             # memory cards on hooks
        for j in range(2):
            xx, yy = -.86 + i * .156, ys[4] + .1 + j * .17
            m.box((xx, yy, -.06 + .02 * (i % 2)), (.1, .14, .02), "yellow", {"+z": "mem"}); m.tube([(xx, yy + .062, -.2), (xx, yy + .062, -.04)], .003, "chrome", 3)


def game_case(m):
    """the glass case in the middle of the shop (1.6 x 0.6 x 1.0): two sloped boards back to back; the games on them are the real products (market_fixes.gd puts them there)"""
    L, D, H = 1.6, .6, 1.0
    m.box((0, .03, 0), (L - .1, .06, D - .1), "black"); m.box((0, .22, 0), (L, .32, D), "navy", bevel=0)
    for s in (-1, 1): m.plate((0, .22, s * (D / 2 + .003)), 1.5, .234, "counterfront", (0, 0, s))
    m.box((0, .39, 0), (L + .02, .025, D + .02), "chrome", bevel=.006); m.box((0, .405, 0), (L - .05, .012, D - .05), "velvet")
    for a in (-1, 1):
        for b in (-1, 1): m.box((a * (L / 2 - .011), .7, b * (D / 2 - .011)), (.022, .59, .022), "chrome")
        m.box((a * (L / 2 - .011), H - .008, 0), (.022, .018, D), "chrome"); m.box((0, H - .008, a * (D / 2 - .011)), (L, .018, .022), "chrome")
    for s in (-1, 1):
        q = [(-L / 2 + .06, .43, s * .25), (L / 2 - .06, .43, s * .25), (L / 2 - .06, .57, s * .035), (-L / 2 + .06, .57, s * .035)]
        m.face(q, "sw_velvet", None, (0, 1, s)); m.box((0, .425, s * .262), (L - .1, .03, .012), "chrome")
    m.box((0, .57, 0), (L - .12, .016, .08), "velvet")
    for x, b in ((-.42, "con"), (.42, "dark")): m.at(x, .578, 0); console(m, b); m.home()
    m.at(0, .578, 0, 0); pad(m, "teal"); m.home()
    gl = m.slot("Glass")
    for s in (-1, 1): m.box((0, .7, s * (D / 2 - .004)), (L - .044, .58, .004), "white", mat=gl); m.box((s * (L / 2 - .004), .7, 0), (.004, .58, D - .044), "white", mat=gl)
    m.box((0, H - .003, 0), (L - .044, .004, D - .044), "white", mat=gl)


def demo_station(m):
    """try the game: 0.9 x 0.6 x 1.8; a television in a cabinet, the system under glass, a pad on a cable"""
    g, gl = m.slot("Glow"), m.slot("Glass")
    m.box((0, .04, 0), (.8, .08, .52), "black"); m.box((0, .5, -.02), (.9, .84, .54), "navy", bevel=.012); m.plate((0, .47, .2525), .7, .766, "demofront")
    m.face([(-.45, .92, .25), (.45, .92, .25), (.45, .92, .3), (-.45, .92, .3)], "sw_red", None, (0, -1, 0)); m.box((0, .945, .05), (.9, .05, .5), "red", bevel=.012)      # the shelf for the pad
    for s in (-1, 1): m.box((s * .43, 1.33, -.06), (.04, .74, .44), "navy", bevel=.008); m.box((s * .4475, 1.33, .165), (.012, .74, .012), "red")
    m.box((0, 1.33, -.28), (.86, .74, .03), "black")
    m.box((0, 1.3, -.06), (.74, .6, .36), "dark", bevel=.03); m.box((0, 1.33, .125), (.66, .5, .02), "black")                                                             # the television, its glass bulging
    m.grid(lambda u, v: ((u - .5) * .56, 1.11 + v * .42, .136 + .022 * math.sin(math.pi * u) * math.sin(math.pi * v)), 6, 5, "screen", mat=g)
    m.box((.28, 1.055, .13), (.03, .03, .012), "red"); [m.box((-.28 + i * .05, 1.055, .13), (.025, .02, .01), "lgrey") for i in range(4)]
    m.at(-.22, .972, .1); console(m); m.home(); m.box((-.22, 1.03, .1), (.31, .115, .24), "white", mat=gl)
    m.at(.2, .97, .2, -.15); pad(m); m.home(); m.tube([(-.16, .99, .2), (-.02, .978, .27), (.1, .978, .13), (.19, .985, .165)], .004, "black", 3)
    m.box((0, 1.74, -.04), (.92, .2, .5), "navy", bevel=.015); m.plate((0, 1.74, .213), .84, .172, "marquee", (0, 0, 1), g)
    for i in range(9): m.box((-.4 + i * .1, 1.645, .214), (.022, .022, .01), "yellow", mat=g)


def posters(names):
    def f(m):
        """three framed posters, 2.1 x 0.95, the wall at z = 0, their feet at y = 0"""
        for i, n in enumerate(names):
            x = -.7 + i * .7
            m.box((x, .475, .012), (.66, .92, .02), "black", bevel=0); m.plate((x, .475, .0235), .62, .85, "poster_" + n)
            for s in (-1, 1): m.box((x + s * .322, .475, .024), (.016, .92, .02), "chrome"); m.box((x, .475 + s * .452, .024), (.66, .016, .02), "chrome")
    return f


def shop_counter(m):
    """the counter: 2.4 x 0.7 x 1.0, glass-fronted; customers on +z, Eddie on -z. The top is kept free where games are stacked (x -1.0..-0.4) and in the middle"""
    L, D, H = 2.4, .7, 1.0
    gl, g = m.slot("Glass"), m.slot("Glow")
    m.box((0, .04, 0), (L - .08, .08, D - .08), "black"); m.box((0, .24, 0), (L, .32, D), "navy", bevel=0); m.plate((0, .24, D / 2 + .003), 2.2, .3, "counterfront")
    m.box((0, .407, 0), (L + .01, .02, D + .01), "chrome"); m.box((0, .7, -D / 2 + .02), (L, .57, .04), "navy")
    for s in (-1, 1): m.box((s * (L / 2 - .02), .7, 0), (.04, .57, D), "navy")
    m.box((0, .7, D / 2 - .02), (.03, .57, .03), "chrome"); m.box((0, .7, D / 2 - .012), (L - .08, .56, .005), "white", mat=gl)
    m.box((0, .98, 0), (L + .06, .04, D + .06), "woodd", {"+y": "woodd"}, bevel=.01)
    m.box((0, .69, .02), (L - .1, .012, D - .16), "white", mat=gl); m.box((0, .955, D / 2 - .08), (L - .1, .014, .03), "lamp", mat=g)
    for i, (x, b) in enumerate(((-.9, "con"), (-.5, "dark"), (.32, "con"))): m.at(x, .417, .08, .1); console(m, b); m.home()
    for i, (x, b) in enumerate(((-.14, "teal"), (.72, "con"), (.95, "red"))): m.at(x, .417, .14, .3 - i * .3); pad(m, b); m.home()
    for i in range(7): m.at(-1.0 + i * .33, .697, .12, .12 * (-1) ** i); (pad(m, ("red", "con", "blue", "con")[i % 4]) if i % 2 else m.box((0, .07, 0), (.1, .14, .02), "yellow", {"+z": "mem"})); m.home()
    x, z = .82, -.12                                                                 # the till faces Eddie
    m.box((x, 1.05, z), (.4, .1, .36), "grey", bevel=.01); m.face([(x - .18, 1.1, z - .17), (x + .18, 1.1, z - .17), (x + .18, 1.17, z + .03), (x - .18, 1.17, z + .03)], "keys", [(1, 1), (0, 1), (0, 0), (1, 0)], (0, 1, -.3))
    for s in (-1, 1): m.face([(x + s * .18, 1.1, z - .17), (x + s * .18, 1.1, z + .03), (x + s * .18, 1.17, z + .03)], "sw_grey", None, (s, 0, 0))
    m.box((x, 1.14, z + .1), (.36, .08, .14), "grey", bevel=.008); m.box((x, 1.235, z + .1), (.26, .11, .08), "dark", bevel=.01); m.plate((x, 1.235, z + .1425), .22, .07, "pole", (0, 0, 1), g); m.plate((x, 1.235, z + .0575), .1, .075, "regscreen", (0, 0, -1), g)
    m.box((.36, 1.003, .2), (.2, .006, .12), "dark"); m.at(.36, 1.0, .22, 0, -.28); m.box((0, .11, -.02), (.155, .2, .006), "yellow", {"+z": "flyer"}); m.home()       # the midnight launch


ALL = {**{"Checkout_%d" % n: checkout(n) for n in (1, 2, 3, 4)}, "ProduceWall": produce_wall, "ProduceIsland": produce_island, "ConsoleShelf": console_shelf, "GameCase": game_case, "DemoStation": demo_station,
       "Posters_A": posters(("game_hollowhill", "game_monstermaze", "game_starforge")), "Posters_B": posters(("movie_nighttide", "game_kartrally", "movie_hardbrake")), "ShopCounter": shop_counter, "Console": console_unit}
if __name__ == "__main__":
    K.clear()
    for n, f in ALL.items():
        m = K.Mesh(DATA["size"], DATA["panels"]); f(m); ob = m.build(n)
        bb = [V(c) for c in ob.bound_box]; lo, hi = [min(c[i] for c in bb) for i in range(3)], [max(c[i] for c in bb) for i in range(3)]
        print("%-14s %6d triangles   x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % (n, K.tris(ob), lo[0], hi[0], lo[2], hi[2], -hi[1], -lo[1]))
    K.export(os.path.join(OUT, "shop_fixtures.glb"))
