"""THE VEIL - the fixtures of the two clothes shops (Mabel's, Hobb & Son) and the shelving of the gas station's mart (make_street_art.py first).
  python3 game/tools/blender/make_street_shops.py
Output: game/prototypes/shop_products/street_shops.glb, one node per fixture (front = +Z, origin on the floor in the middle of the footprint; wall pieces: their back is at z = -depth / 2).
Placed by game/world/store_interiors.gd, which also lists their solid boxes."""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mesh_kit as K
from mathutils import Vector as V, Matrix

OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "prototypes", "shop_products"))
DATA = json.load(open(os.path.join(OUT, "street.json")))
R = random.Random(5)
T = math.tau
SHIRTS = ["sh_redplaid", "sh_blueplaid", "sh_greenplaid", "sh_white", "sh_pin", "sh_denim", "kn_grey", "kn_mustard"]
TOPS = ["kn_mustard", "kn_plum", "kn_stripe", "kn_grey", "sh_white", "sh_denim"]
DRESSES = ["dr_floral", "dr_teal", "dr_floral2", "dr_red", "dr_floral3", "dr_navy"]
COATS = ["co_camel", "co_grey", "co_red", "co_green"]
SUITS = ["su_navy", "su_brown", "su_grey"]
PANTS = ["tr_jean", "tr_tan", "tr_black", "tr_grey"]
PLAIN = {"sh_redplaid": "red", "sh_blueplaid": "navy", "sh_greenplaid": "green", "sh_white": "white", "sh_pin": "white", "sh_denim": "navy", "kn_grey": "grey", "kn_mustard": "mustard", "kn_plum": "plum", "kn_stripe": "cream"}


class At:
    """a placement inside a placement: with At(m, x, y, z, ry): ..."""
    def __init__(s, m, x=0, y=0, z=0, ry=0.0, rx=0.0, rz=0.0, k=1.0): s.m, s.a = m, (x, y, z, ry, rx, rz, k)
    def __enter__(s): s.old = s.m.m.copy(); s.m.at(*s.a); s.m.m = s.old @ s.m.m
    def __exit__(s, *_): s.m.m = s.old


# ====================================================================== clothes
def loft(m, rings, pan, v0=1.0, seg=8, cx=0.0):
    """a body of cloth: rings [(y, half width, half depth)] from the hem up; the picture lies on its front and again on its back"""
    y0, y1 = rings[0][0], rings[-1][0]
    P = lambda i, j: (cx + math.sin(j / seg * T) * rings[i][1], rings[i][0], math.cos(j / seg * T) * rings[i][2])
    def U(i, j):
        a = (j / seg * T + math.pi / 2) % T
        s = math.sin(j / seg * T)
        return (.5 + .48 * s, .02 + .96 * (y1 - rings[i][0]) / (y1 - y0) * v0)
    for i in range(len(rings) - 1):
        for j in range(seg):
            q = [P(i, j), P(i, j + 1), P(i + 1, j + 1), P(i + 1, j)]
            am = (j + .5) / seg * T
            m.face(q, pan, [U(i, j), U(i, j + 1), U(i + 1, j + 1), U(i + 1, j)], (math.sin(am) / max(rings[i][1], .01), 0, math.cos(am) / max(rings[i][2], .01)))
    for i, n in ((0, -1), (-1, 1)):
        i = i % len(rings)
        m.face([P(i, j) for j in range(seg)], pan, [(.5, .96 if n < 0 else .03)] * seg, (0, n, 0))


def sleeve(m, side, pan, sh, y, L, r, out=.05, seg=6):
    """a sleeve that hangs from the shoulder"""
    a, b = V((side * sh * .86, y, 0)), V((side * (sh + out), y - L, 0))
    ring = lambda c, q: [c + V((math.sin(j / seg * T) * q, 0, math.cos(j / seg * T) * q * .72)) for j in range(seg)]
    lo, hi = ring(b, r * .78), ring(a, r * 1.05)
    for j in range(seg):
        k = (j + 1) % seg; f = [lo[j], lo[k], hi[k], hi[j]]; am = (j + .5) / seg * T
        u = lambda t: .12 + .2 * abs(math.sin(t * T))
        m.face(f, pan, [(u(j / seg), .9), (u((j + 1) / seg), .9), (u((j + 1) / seg), .1), (u(j / seg), .1)], (math.sin(am), 0, math.cos(am)))
    m.face(lo, "black", None, (0, -1, 0)); m.face(hi, pan, [(.1, .1)] * seg, (0, 1, 0))


def hanger(m, y, w=.2):
    """the wire of it: `y` is the bar it hangs from"""
    m.tube([(0, y - .1, 0), (0, y - .035, 0), (.018, y - .012, 0), (.012, y + .008, 0), (-.012, y + .004, 0)], .0035, "dchrome", 3)


def garment(m, pan, y, full=False):
    """what hangs on a bar at height y, its front to +z"""
    k = pan[:2]; t = .035 if not full else .1; top = y - .1
    if k == "tr":                                                 # trousers over the hanger
        hanger(m, y); m.tube([(-.17, top, 0), (.17, top, 0)], .006, "woodd", 4)
        loft(m, [(top - .78, .16, .022), (top - .3, .168, .026), (top - .02, .172, .03), (top, .165, .012)], pan, seg=6); return
    L = {"sh": .7, "kn": .62, "su": .76, "co": 1.05, "dr": 1.08}[k]; w = {"sh": .235, "kn": .23, "su": .25, "co": .26, "dr": .2}[k]
    hanger(m, y)
    hem, waist = (.3, .165) if k == "dr" else (.29, .24) if k == "co" else (w * .98, w * .95)
    loft(m, [(top - L, hem, t * 1.25), (top - L * .42, waist, t), (top - .1, w * .96, t * 1.05), (top - .035, w * .8, t * .9), (top, w * .3, t * .7)], pan, seg=6)
    if k == "dr":
        for s in (-1, 1): sleeve(m, s, pan, w * 1.02, top - .05, .17, .062, .05, 5)
    else:
        for s in (-1, 1): sleeve(m, s, pan, w * 1.0, top - .055, L * (.8 if k != "co" else .56), .056 if k != "co" else .066, .03, 5)
    if k in ("sh", "su", "co"):                                    # a collar
        for s in (-1, 1): m.face([(s * .012, top - .045, t * .95), (s * .085, top - .012, t * .5), (s * .05, top + .03, 0), (s * .02, top + .02, t * .4)], pan, [(.3, .06), (.4, .02), (.45, .02), (.4, .06)], (0, .3, 1)); m.face([(s * .012, top - .045, t * .95), (s * .085, top - .012, t * .5), (s * .05, top + .03, 0), (s * .02, top + .02, t * .4)], pan, None, (0, -.3, -1))


def row(m, pans, x0, x1, y, z=0.0, step=.075, face=1):
    """clothes on a bar along x, side by side: each hangs across the bar"""
    n = int((x1 - x0) / step); i = 0; x = x0
    while x < x1 - .02:
        if R.random() > .1:
            with At(m, x, 0, z, face * math.pi / 2 + R.uniform(-.09, .09)): garment(m, pans[(i // 3) % len(pans)], y)
        i += 1; x += step * R.uniform(.9, 1.15)


def stack(m, pans, x, y, z, n=4, w=.27, d=.32):
    """folded shirts, one on the other"""
    for i in range(n):
        p = pans[(i // 2) % len(pans)]; h = .038
        with At(m, x + R.uniform(-.008, .008), y + i * (h + .002), z, R.uniform(-.05, .05)):
            m.box((0, h / 2, 0), (w, h, d), p, {"+z": PLAIN.get(p, "grey"), "-z": PLAIN.get(p, "grey"), "+x": PLAIN.get(p, "grey"), "-x": PLAIN.get(p, "grey")}, bevel=.012, skip="-y")


def shoe(m, col="leather", tall=False, L=.28):
    """one shoe, its toe to +z"""
    s = "sole"; m.box((0, .008, .02), (.082, .016, L * .72), s); m.box((0, .012, -L * .37), (.066, .024, L * .2), s)
    P = [(-L * .46, .034, .03, .095 if not tall else .2), (-L * .2, .036, .03, .1 if not tall else .21), (0, .036, .022, .082 if not tall else .11), (L * .2, .043, .018, .055), (L * .42, .036, .016, .045), (L * .5, .012, .016, .032)]
    for a, b in zip(P, P[1:]):
        (z0, w0, l0, h0), (z1, w1, l1, h1) = a, b
        for sx in (-1, 1): m.face([(sx * w0, l0, z0), (sx * w1, l1, z1), (sx * w1 * .55, h1, z1), (sx * w0 * .55, h0, z0)], col, None, (sx, .3, 0))
        m.face([(-w0 * .55, h0, z0), (w0 * .55, h0, z0), (w1 * .55, h1, z1), (-w1 * .55, h1, z1)], "black" if b[0] <= -.05 else col, None, (0, 1, .1))
    z, w, l, h = P[0]; m.face([(-w, l, z), (w, l, z), (w * .55, h, z), (-w * .55, h, z)], col, None, (0, 0, -1)); z, w, l, h = P[-1]; m.face([(-w, l, z), (w, l, z), (w * .55, h, z), (-w * .55, h, z)], col, None, (0, 0, 1))
    if not tall:
        for i in range(3): m.box((0, .088 - i * .009, .0 + i * .022), (.03, .004, .006), "cream")


def pair(m, x, y, z, col, tall=False, ry=0.0, rx=0.0):
    with At(m, x, y, z, ry, rx):
        for s in (-1, 1):
            with At(m, s * .055, 0, 0, s * .05): shoe(m, col, tall)


def hat(m, x, y, z, col, band="black"):
    with At(m, x, y, z, R.uniform(-.4, .4)): m.lathe([(0, .15, col), (.012, .152, col), (.014, .088, band), (.04, .086, col), (.1, .078, col), (.112, .05, col), (.1, .004, col)], 10, sx=.86, cap0=col)


def handbag(m, x, y, z, col):
    with At(m, x, y, z, R.uniform(-.2, .2)):
        m.box((0, .1, 0), (.28, .2, .1), col, bevel=.03); m.box((0, .15, .052), (.27, .1, .008), col); m.box((0, .105, .058), (.03, .02, .008), "mustard")
        m.tube([(-.09, .2, 0), (-.07, .3, 0), (0, .34, 0), (.07, .3, 0), (.09, .2, 0)], .008, col, 4)


def mannequin(m, top, bottom, hat_col=None, turn=0.0):
    """a shop dummy, egg-headed; its hands hang down"""
    with At(m, 0, 0, 0, turn):
        sk = "skin"
        m.lathe([(0, .17, "dchrome"), (.015, .17, "dchrome"), (.02, .012, "dchrome"), (.1, .012, "dchrome")], 12)
        lady = top[:2] == "dr"
        for s in (-1, 1):
            m.tube([(s * .085, .9, 0), (s * .085, .5, .01), (s * .08, .1, 0)], .062, sk, 7); m.box((s * .08, .06, .04), (.075, .07, .22), "leather", bevel=.02)
            if not lady: m.tube([(s * .085, .92, 0), (s * .088, .5, .01), (s * .085, .1, .005)], .088, {"tr_jean": "navy", "tr_tan": "tan", "tr_black": "dark", "tr_grey": "grey"}[bottom], 8)
        if not lady: loft(m, [(.8, .165, .105), (.92, .175, .115), (1.02, .165, .1)], bottom, .2)
        long = {"dr": .62, "co": .62, "su": .8, "sh": .86, "kn": .88}[top[:2]]
        loft(m, [(long, .27 if lady else .22, .19 if lady else .14), (1.04, .15 if lady else .18, .1 if lady else .11), (1.26, .175 if lady else .2, .12), (1.4, .17 if lady else .2, .1), (1.45, .09, .07)], top)
        m.lathe([(1.43, .052, sk), (1.54, .05, sk)], 8)
        with At(m, 0, 1.64, .015): m.ball((0, 0, 0), .125, sk, 9, 7, (.74, 1.0, .86))
        for s in (-1, 1):
            sleeve(m, s, top, .19 if lady else .215, 1.4, .2 if lady else .52, .062 if lady else .066, .05); q = .24 if lady else .275
            m.tube([(s * (q - .03), 1.24 if lady else .92, 0), (s * (q + .0), 1.1 if lady else .86, .01), (s * q, .84, .015)], .036, sk, 6); m.ball((s * q, .79, .02), .045, sk, 6, 4, (.6, 1.3, .9))
        if hat_col: hat(m, 0, 1.7, .01, hat_col)


# ====================================================================== fixtures
def wall_rail(pans, tops, long=True):
    def f(m):
        """1.9 wide, 0.5 deep: a bar on two brackets, a shelf over it"""
        L = 1.9; m.box((0, 1.86, 0), (L, .03, .46), "woodl"); m.box((0, 1.86, .235), (L, .05, .012), "wood")
        for s in (-1, 1):
            m.box((s * (L / 2 - .02), .98, -.225), (.03, 1.96, .03), "dchrome"); m.box((s * (L / 2 - .02), 1.835, 0), (.02, .02, .44), "dchrome"); m.box((s * (L / 2 - .02), 1.7, -.1), (.02, .02, .24), "dchrome")
            m.face([(s * (L / 2 - .02), 1.69, .02), (s * (L / 2 - .02), 1.84, .2), (s * (L / 2 - .02), 1.84, .16), (s * (L / 2 - .02), 1.69, -.02)], "dchrome", None, (s, 0, 0))
        m.tube([(-L / 2, 1.7, 0), (L / 2, 1.7, 0)], .014, "chrome", 6)
        row(m, pans, -L / 2 + .1, L / 2 - .08, 1.715)
        for i in range(4): stack(m, [tops[i % len(tops)], tops[(i + 1) % len(tops)]], -.68 + i * .45, 1.878, .0, 3 + i % 2)
    return f


def rack(pans):
    def f(m):
        """a rack on castors, 1.4 long, clothes across it: 0.52 deep, 1.5 high"""
        L = 1.4
        for s in (-1, 1):
            m.tube([(s * L / 2, .09, 0), (s * L / 2, 1.5, 0)], .016, "chrome", 6); m.box((s * L / 2, .085, 0), (.035, .03, .5), "chrome")
            for z in (-.23, .23): m.lathe([(0, .001, "black"), (.02, .028, "black"), (.05, .028, "black"), (.07, .012, "black")], 6) if False else m.ball((s * L / 2, .035, z), .035, "black", 6, 4, (.6, 1, 1))
        m.tube([(-L / 2, 1.5, 0), (L / 2, 1.5, 0)], .015, "chrome", 6); m.tube([(-L / 2, .16, 0), (L / 2, .16, 0)], .012, "chrome", 5)
        row(m, pans, -L / 2 + .09, L / 2 - .06, 1.515)
        m.at(0, 0, 0); m.box((L / 2 + .0, 1.62, 0), (.012, .22, .012), "chrome"); m.plate((L / 2, 1.76, .008), .24, .18, "s_sale"); m.plate((L / 2, 1.76, -.008), .24, .18, "s_sale", (0, 0, -1)); m.home()
    return f


def round_rack(pans):
    def f(m):
        """a round rack: 1.2 across"""
        m.tube([(0, .05, 0), (0, 1.5, 0)], .02, "chrome", 6)
        for i in range(4): a = i * T / 4 + .4; m.tube([(0, .1, 0), (math.sin(a) * .5, .02, math.cos(a) * .5)], .014, "chrome", 5); m.tube([(0, 1.42, 0), (math.sin(a) * .36, 1.42, math.cos(a) * .36)], .008, "chrome", 4)
        q = [(math.sin(i * T / 16) * .36, 1.42, math.cos(i * T / 16) * .36) for i in range(17)]; m.tube(q, .013, "chrome", 5)
        n = 26
        for i in range(n):
            a = i * T / n
            if R.random() > .08:
                with At(m, math.sin(a) * .36, 0, math.cos(a) * .36, a + math.pi / 2 + R.uniform(-.07, .07)): garment(m, pans[(i // 3) % len(pans)], 1.435)
        m.box((0, 1.56, 0), (.012, .16, .012), "chrome"); m.plate((0, 1.7, .008), .24, .18, "s_sale"); m.plate((0, 1.7, -.008), .24, .18, "s_sale", (0, 0, -1))
    return f


def fold_table(pans, extra=None):
    def f(m):
        """1.4 x 0.8 x 0.78, folded clothes on it and on the board under it"""
        m.box((0, .76, 0), (1.4, .04, .8), "woodp"); m.box((0, .24, 0), (1.28, .025, .68), "wood")
        for x in (-.65, .65):
            for z in (-.35, .35): m.box((x, .37, z), (.055, .74, .055), "woodd", skip="+y -y")
        for s in (-1, 1): m.box((0, .7, s * .35), (1.25, .08, .02), "woodd"); m.box((s * .65, .7, 0), (.02, .08, .65), "woodd")
        for i in range(4):
            for z in (-.19, .19):
                if not (extra and i == 3): stack(m, [pans[(i + (z > 0) * 2) % len(pans)]], -.5 + i * .33, .781, z, R.choice((3, 4, 5)))
        for i in range(3): stack(m, [pans[(i + 1) % len(pans)]], -.42 + i * .42, .254, 0, 4)
        if extra: extra(m)
    return f


def counter(sign, bag, side):
    def f(m):
        """the till: 2.0 x 0.7 x 1.0. Customers on +z"""
        L, D = 2.0, .7
        m.box((0, .05, 0), (L - .08, .1, D - .08), "black"); m.box((0, .52, 0), (L, .86, D), "wood", {"+z": "woodp", "+x": "woodp", "-x": "woodp"})
        for x in (-.98, -.33, .33, .98): m.box((x, .52, D / 2 + .008), (.05, .86, .02), "woodd")
        m.box((0, .97, 0), (L + .08, .045, D + .08), "woodd", bevel=.012)
        x, z = side * .5, -.06                                                                  # the till faces whoever stands behind
        m.box((x, 1.04, z), (.42, .1, .4), "grey", bevel=.012); m.face([(x - .19, 1.09, z - .19), (x + .19, 1.09, z - .19), (x + .19, 1.17, z + .04), (x - .19, 1.17, z + .04)], "till", [(1, 1), (0, 1), (0, 0), (1, 0)], (0, 1, -.3))
        for s in (-1, 1): m.face([(x + s * .19, 1.09, z - .19), (x + s * .19, 1.09, z + .04), (x + s * .19, 1.17, z + .04)], "grey", None, (s, 0, 0))
        m.box((x, 1.14, z + .11), (.38, .1, .14), "grey", bevel=.01); m.box((x, 1.24, z + .11), (.24, .1, .07), "dark", bevel=.01); m.plate((x, 1.24, z + .1465), .2, .06, "tilldisp"); m.plate((x, 1.24, z + .0735), .2, .06, "tilldisp", (0, 0, -1))
        for i in range(5): m.at(-side * .72, .993 + i * .009, .02, .05 * (-1) ** i); m.box((0, .004, 0), (.26, .006, .32), bag, skip="-y"); m.home()
        m.at(-side * .3, .993, .16, .1); m.box((0, .16, 0), (.26, .32, .1), bag, {"+x": "cream", "-x": "cream", "+y": "black", "-y": "cream"}); m.home()
        for s in (-1, 1): m.tube([(-side * .3 - .06, 1.31, .16 + s * .045), (-side * .3 - .04, 1.39, .16 + s * .045), (-side * .3 + .04, 1.39, .16 + s * .045), (-side * .3 + .06, 1.31, .16 + s * .045)], .005, "cream", 4)
        m.lathe([(.993, .035, "dchrome"), (1.0, .037, "mustard"), (1.02, .03, "mustard"), (1.034, .012, "mustard"), (1.042, .004, "chrome")], 8) if False else None
        with At(m, side * .1, .993, .2): m.lathe([(0, .04, "dark"), (.008, .036, "mustard"), (.028, .024, "mustard"), (.036, .006, "chrome"), (.046, .005, "chrome")], 8, cap1="chrome")
        m.plate((0, .62, D / 2 + .004), .56, .117, sign)
    return f


def back_shelf(kind):
    def f(m):
        """behind the till: 2.0 wide, 0.36 deep, 1.95 high"""
        L, D = 2.0, .36
        for s in (-1, 0, 1): m.box((s * (L / 2 - .015), .975, 0), (.03, 1.95, D), "wood")
        m.box((0, .975, -D / 2 + .008), (L - .04, 1.93, .016), "woodl")
        for y in (.09, .5, .92, 1.34, 1.93): m.box((0, y, 0), (L - .03, .03, D), "woodd")
        for i, (x, y) in enumerate([(x, y) for y in (.105, .515, .935, 1.355) for x in (-.78, -.5, -.2, .2, .5, .78)]):
            if kind == "hobb":
                if i % 6 in (0, 1, 4) or y < .2:
                    for j in range(2 + i % 2): m.box((x, y + .055 + j * .112, .0), (.26, .11, .32), "brown", {"+z": "shoebox" if i % 2 else "shoebox2", "+y": "brown"}, skip="-y")
                elif i % 6 == 2: hat(m, x, y, .0, ("brown", "dark", "tan", "grey")[i % 4])
                else: stack(m, [SHIRTS[i % 8]], x, y, .0, 5, .26, .3)
            else:
                if i % 6 in (1, 4): handbag(m, x, y, .02, ("leather", "red", "navy", "tan")[(i // 6 + i) % 4])
                elif i % 6 == 2 and y > .5: hat(m, x, y, .0, ("cream", "plum", "tan")[i % 3], "red")
                else: stack(m, [TOPS[i % 6]], x, y, .0, 5, .26, .3)
    return f


def fitting(m):
    """one fitting room: 1.15 wide, 1.2 deep (its back is the wall at z -0.6), a curtain drawn half way, a stool, a mirror"""
    W, D, H = 1.15, 1.2, 2.15
    for s in (-1, 1): m.box((s * (W / 2 - .02), H / 2 + .05, 0), (.04, H - .1, D), "woodp")
    m.box((0, H + .0, D / 2 - .03), (W, .16, .05), "woodd"); m.plate((0, H, D / 2 - .003), .6, .125, "s_fitting")
    m.tube([(-W / 2 + .04, 2.0, D / 2 - .05), (W / 2 - .04, 2.0, D / 2 - .05)], .012, "chrome", 5)
    n = 8                                                        # the curtain: folds, from the left to the middle
    P = lambda u, v: (-W / 2 + .05 + u * .56, .14 + v * 1.85, D / 2 - .055 + (.035 if int(round(u * n)) % 2 else -.03))
    m.grid(P, n, 1, "curtain"); m.grid(P, n, 1, "curtain", out=(0, 0, -1))
    m.box((-.0, 1.05, -D / 2 + .022), (.46, 1.5, .02), "woodd"); m.plate((0, 1.05, -D / 2 + .034), .4, 1.42, "mirror")
    for s in (-1, 1): m.box((s * .4, 1.72, -D / 2 + .03), (.05, .03, .05), "dchrome"); m.tube([(s * .4, 1.72, -D / 2 + .04), (s * .4, 1.7, -D / 2 + .1), (s * .4, 1.75, -D / 2 + .12)], .007, "dchrome", 4)
    m.lathe([(0, .13, "woodd"), (.03, .12, "wood"), (.4, .13, "wood"), (.42, .17, "red"), (.47, .17, "red"), (.485, .14, "red")], 10, cap1="red") if False else None
    with At(m, .3, 0, -.32):
        for a in range(4): x, z = math.sin(a * T / 4 + .8), math.cos(a * T / 4 + .8); m.tube([(x * .15, 0, z * .15), (x * .1, .42, z * .1)], .016, "woodd", 5)
        m.lathe([(.41, .16, "wood"), (.44, .165, "red"), (.475, .15, "red"), (.48, .001, "red")], 10, cap0="wood")
    with At(m, -.38, 0, -.3, math.pi / 2): garment(m, "dr_teal", 1.76)


def mirror(m):
    """a tall mirror on a foot"""
    with At(m, 0, 0, 0, 0, -.08):
        m.box((0, .95, 0), (.62, 1.72, .035), "woodd"); m.plate((0, .95, .019), .54, 1.63, "mirror")
    for s in (-1, 1): m.box((s * .33, .5, 0), (.04, 1.0, .05), "wood"); m.box((s * .33, .025, 0), (.05, .05, .46), "wood")
    m.box((0, .12, 0), (.64, .04, .04), "wood")


def shoe_wall(m):
    """1.9 wide, 0.4 deep, 2.05 high: four sloping shelves of single pairs, the boxes under them"""
    L, D = 1.9, .4; cols = ["leather", "black", "brown", "tan", "dark", "leather", "navy", "white"]
    m.box((0, 1.02, -D / 2 + .012), (L, 2.05, .024), "peg")
    for s in (-1, 1): m.box((s * (L / 2 - .015), 1.02, 0), (.03, 2.05, D), "wood")
    m.box((0, 2.06, 0), (L, .04, D), "woodd"); m.box((0, 1.955, D / 2 - .02), (L - .06, .16, .02), "woodd"); m.plate((0, 1.955, D / 2 - .009), .7, .146, "s_shoes")
    for r, y in enumerate((.66, .98, 1.3, 1.62)):
        with At(m, 0, y, 0, 0, .22):
            m.box((0, -.012, 0), (L - .06, .024, D - .04), "woodl"); m.box((0, .008, D / 2 - .03), (L - .06, .03, .012), "woodd")
            for i in range(6):
                if R.random() > .1: pair(m, -.75 + i * .3, 0, -.01, cols[(i + r * 3) % 8], r == 0 and i % 2 == 0, .12)
    m.box((0, .04, 0), (L - .06, .08, D - .02), "woodd")
    for i in range(6):
        for j in range(3 if i % 3 else 4): m.box((-.76 + i * .304, .135 + j * .112, .02), (.28, .11, .33), "brown", {"+z": ("shoebox", "shoebox2")[(i + j) % 2]}, skip="-y")


def bench(m):
    """where one tries shoes on: 1.3 x 0.42 x 0.46; the foot measure and an open box beside it on the floor"""
    m.box((0, .41, 0), (1.3, .09, .42), "leather", bevel=.025); m.box((0, .355, 0), (1.24, .03, .38), "woodd")
    for x in (-.55, .55):
        for z in (-.15, .15): m.box((x, .17, z), (.05, .34, .05), "woodd", skip="+y")
    m.at(.1, 0, .42, .5); m.box((0, .012, 0), (.14, .02, .36), "dchrome", {"+y": "measure"}); m.home()
    m.at(-.42, 0, .42, -.2); m.box((0, .055, 0), (.32, .11, .2), "brown", {"+z": "shoebox", "+y": "white"}); pair(m, 0, .11, 0, "leather", ry=1.4); m.home()


def window(dummies):
    def f(m):
        """the shop window's stage: 3.4 x 0.75 x 0.22; it looks out on -z, so its people do too"""
        m.box((0, .11, 0), (3.4, .22, .8), "woodd", {"+y": "rug"}); m.box((0, .225, 0), (3.4, .012, .8), "cream", {"+y": "cream"})
        for i, d in enumerate(dummies):
            with At(m, -1.1 + i * 1.1, .23, .05, math.pi + (.25, -.12, .3)[i]): mannequin(m, *d)
    return f


def table_ladies(m): handbag(m, .5, .781, .18, "red"); handbag(m, .5, .781, -.18, "leather")
def table_men(m): hat(m, .5, .781, .19, "brown"); hat(m, .5, .781, -.17, "dark")


# ====================================================================== the mart
def gondola(sign_a, sign_b):
    def f(m):
        """steel shelving, both sides: 2.4 long (x), 0.76 deep, 1.4 high. Shelf tops: 0.16, 0.52, 0.86, 1.18 - what stands on them is real stock (store_interiors.gd)"""
        L = 2.4; m.box((0, .07, 0), (L, .14, .76), "dark"); m.box((0, .78, 0), (L, 1.28, .03), "peg")
        for s in (-1, 1):
            m.box((s * (L / 2 + .012), .72, 0), (.025, 1.4, .1), "dchrome")
            for z, d in ((.38, 0),): pass
            for y, d in ((.15, .37), (.51, .31), (.85, .29), (1.17, .25)):
                m.box((0, y, s * (.015 + d / 2)), (L, .02, d), "white"); m.box((0, y - .004, s * (.015 + d)), (L, .034, .012), "red" if y > 1 else "cream")
        m.box((0, 1.5, 0), (L, .15, .03), "dchrome"); m.plate((0, 1.5, .017), 1.0, .14, sign_a); m.plate((0, 1.5, -.017), 1.0, .14, sign_b, (0, 0, -1))
    return f


def wall_shelf(sign):
    def f(m):
        """steel shelving against a wall: 2.4 long, 0.42 deep, 1.9 high; tops 0.16, 0.56, 0.94, 1.3, 1.64"""
        L, D = 2.4, .42; m.box((0, .07, 0), (L, .14, D), "dark"); m.box((0, 1.0, -D / 2 + .015), (L, 1.8, .03), "peg")
        for s in (-1, 1): m.box((s * (L / 2 + .012), .97, -.1), (.025, 1.9, .2), "dchrome")
        for y, d in ((.15, .4), (.55, .34), (.93, .32), (1.29, .3), (1.63, .26)): m.box((0, y, -D / 2 + .02 + d / 2), (L, .02, d), "white"); m.box((0, y - .004, -D / 2 + .02 + d), (L, .034, .012), "cream")
        m.box((0, 1.98, -.08), (L, .16, .04), "dchrome"); m.plate((0, 1.98, -.058), 1.05, .15, sign)
    return f


def board(pan, w, h):
    def f(m): m.box((0, 0, 0), (w, h, .06), "woodd", {"+z": pan})
    return f


def rug(m): m.box((0, .006, 0), (2.2, .012, 1.4), "woodd", {"+y": "rug"}, skip="-y")


ALL = {"RailDresses": wall_rail(DRESSES, TOPS), "RailCoats": wall_rail(COATS, ["kn_plum", "kn_mustard"]), "RailSuits": wall_rail(SUITS, SHIRTS), "RailMensCoats": wall_rail(["co_grey", "co_green", "co_camel"], ["kn_grey", "sh_denim"]),
       "RackTops": rack(["kn_plum", "sh_white", "kn_stripe", "kn_mustard"]), "RackDresses": rack(["dr_navy", "dr_floral2", "dr_red"]), "RackShirts": rack(SHIRTS[:6]), "RackPants": rack(PANTS), "RoundLadies": round_rack(["dr_floral", "dr_teal", "dr_floral3", "dr_red"]), "RoundMens": round_rack(["sh_redplaid", "sh_denim", "sh_greenplaid", "sh_blueplaid"]),
       "TableLadies": fold_table(TOPS, table_ladies), "TableMens": fold_table(SHIRTS[:6], table_men), "CounterMabel": counter("s_pay", "bag", 1), "CounterHobb": counter("s_pay", "bagh", 1), "BackMabel": back_shelf("mabel"), "BackHobb": back_shelf("hobb"),
       "Fitting": fitting, "Mirror": mirror, "ShoeWall": shoe_wall, "Bench": bench, "Rug": rug,
       "WindowMabel": window([("dr_floral2", None), ("co_red", "tr_black", "cream"), ("dr_navy", None)]), "WindowHobb": window([("su_navy", "tr_black", "dark"), ("co_camel", "tr_grey", "brown"), ("sh_redplaid", "tr_jean")]),
       "WindowHobb2": window([("kn_grey", "tr_tan"), ("su_grey", "tr_grey", "dark"), ("co_green", "tr_black", "brown")]), "MartGondola": gondola("s_snacks", "s_food"), "MartGondola2": gondola("s_travel", "s_snacks"), "MartWall": wall_shelf("s_travel"), "SignMabel": board("sign_mabel", 4.0, .6), "SignHobb": board("sign_hobb", 4.0, .6), "SignGame": board("sign_game", 6.2, .96), "SignMarket": board("sign_market", 7.2, 1.0), "SignLease": board("sign_lease", 3.0, .6)}
if __name__ == "__main__":
    K.clear()
    for n, f in ALL.items():
        R.seed(n); m = K.Mesh(DATA["size"], DATA["panels"]); f(m); ob = m.build(n)
        bb = [V(c) for c in ob.bound_box]; lo, hi = [min(c[i] for c in bb) for i in range(3)], [max(c[i] for c in bb) for i in range(3)]
        print("%-14s %6d triangles   x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % (n, K.tris(ob), lo[0], hi[0], lo[2], hi[2], -hi[1], -lo[1]))
    K.export(os.path.join(OUT, "street_shops.glb"))
