"""THE VEIL - the underground map the group recovers in Chapter 13 (spread on the mill house floor): a hand-inked survey sheet of the tunnels, laid over the town's REAL street plan
(greyhaven_layout.json), every line ending under the old district. Words from TEXT, one column per language.  python3 game/tools/blender/make_tunnel_map.py  ->  game/prototypes/ch16/tex/tunnels_<lang>.png"""
import json, math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import C, font, noise
import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "..")
W, H = 1152, 896
X0, Z0, K = -176.0, -118.0, 1152 / 326.0                       # world metres -> pixels
TEXT = {"title": ("GREYHAVEN  -  LOWER WORKS", "GREYHAVEN  -  OBRAS INFERIORES"), "sub": ("SURVEY OF THE OLD TUNNELS", "PLANO DE LOS TUNELES ANTIGUOS"),
        "station": ("3  MAINTENANCE STATION", "3  ESTACION DE MANTENIMIENTO"), "archive": ("7  ARCHIVE CELLAR", "7  SOTANO DEL ARCHIVO"), "quarry": ("9  QUARRY SHAFT", "9  POZO DE LA CANTERA"),
        "market": ("5  STORM DRAIN", "5  DESAGUE"), "pump": ("1  OLD PUMP HOUSE", "1  CASA DE BOMBAS"), "farm": ("2  FARM WELL", "2  POZO DE LA GRANJA"), "district": ("OLD DISTRICT", "BARRIO VIEJO"),
        "closed": ("SEALED 1931", "SELLADO 1931"), "main": ("MAIN ST", "CALLE MAIN"), "oak": ("OAK ST", "CALLE OAK"), "n1": ("they all go here", "todos van aqui"),
        "n2": ("not on any new map", "no sale en ningun mapa nuevo"), "n3": ("older than the town", "mas viejo que el pueblo"), "blocked": ("CAVED IN", "DERRUMBADO"),
        "k1": ("TUNNEL", "TUNEL"), "k2": ("WAY DOWN", "BAJADA"), "k3": ("STREET ABOVE", "CALLE"), "key": ("KEY", "CLAVE")}
INK, FAINT, RED, PEN = (44, 40, 44), (140, 124, 94), (150, 26, 20), (30, 44, 92)
F = "special-elite"


def P(x, z):
    return ((x - X0) * K, (z - Z0) * K)


def wob(a, b, r, amp=2.2, step=16):
    n = max(2, int(math.dist(a, b) / step))
    nx, ny = -(b[1] - a[1]) / max(math.dist(a, b), 1), (b[0] - a[0]) / max(math.dist(a, b), 1)
    out = []
    for i in range(n + 1):
        o = 0 if i in (0, n) else r.uniform(-amp, amp)
        out.append((a[0] + (b[0] - a[0]) * i / n + nx * o, a[1] + (b[1] - a[1]) * i / n + ny * o))
    return out


def tunnel(c, pts, r):
    """two inked walls, the way between them washed, a rib every few metres"""
    line = []
    for a, b in zip(pts, pts[1:]):
        line += wob(P(*a), P(*b), r)[(1 if line else 0):]
    c.line(line, (112, 98, 76), 11)
    c.line(line, (196, 180, 142), 7)
    for (a, b) in zip(line, line[1:]):
        d = max(math.dist(a, b), .1); nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        for s in (-5.6, 5.6):
            c.line([(a[0] + nx * s, a[1] + ny * s), (b[0] + nx * s, b[1] + ny * s)], INK, 1.7)
        c.line([(a[0] + nx * 4, a[1] + ny * 4), (a[0] - nx * 4, a[1] - ny * 4)], INK, .9)


def sym(c, x, y, r, col, w):
    c.arc(x, y, r * .72, r * .72, 0, 360, col, w); c.line([(x, y - r * .9), (x, y + r * .9)], col, w)
    for s in (-1, 1):
        c.line([(x, y - r * .24), (x + s * r * .52, y - r * .72)], col, w)


def shaft(c, x, z, r=11):
    px, py = P(x, z)
    c.rect(px - r, py - r, px + r, py + r, (204, 190, 152), 0, INK, 2.4)
    c.line([(px - r, py - r), (px + r, py + r)], INK, 1.5); c.line([(px - r, py + r), (px + r, py - r)], INK, 1.5)


def scrawl(c, s, x, y, w, h, col, rot):
    c.text(s, x, y, w, h, F, col, rot=rot)


def make(lang, li):
    t = lambda k: TEXT[k][li]
    r = random.Random(1931)
    c = C(W, H, (202, 186, 146), 7)
    c.cloud((150, 122, 76), .55, 190, .42); c.cloud((222, 208, 172), .5, 70, .5)
    lay = json.load(open(os.path.join(ROOT, "THE_VEIL_ASSETS_V2/02_Town/Town_Layout/greyhaven_layout.json")))
    for i in range(1, 8):                                       # the survey's grid
        c.line([(W * i / 8, 36), (W * i / 8, H - 36)], (178, 160, 120), .8)
    for i in range(1, 6):
        c.line([(36, H * i / 6), (W - 36, H * i / 6)], (178, 160, 120), .8)
    # the town above, faint: streets, then every real building
    roads = [(tuple(lay["nodes"][e[1]][:2]), tuple(lay["nodes"][e[2]][:2])) for e in lay["edges"]]
    west = [[(-62, 0), (-92, 5), (-104, 2), (-114, 18), (-121, 31), (-125, 104)], [(-92, 8), (-108, -16), (-113, -36), (-104, -70), (-96, -96)], [(-88, 0), (-82, -12), (-80, -24)], [(124, 0), (150, 0)]]
    segs = roads + [(a, b) for p in west for a, b in zip(p, p[1:])]
    for wd, col in ((9, FAINT), (6.4, (190, 172, 132))):
        for a, b in segs:
            c.line([P(*a), P(*b)], col, wd)
    for z in lay["zones"]:
        a, b, d, e = z["rect"]
        p, q = P(a, b), P(d, e)
        if p[0] < 40 or q[0] > W - 40 or p[1] < 110 or q[1] > H - 40 or (q[0] - p[0]) > 260:
            continue
        c.rect(p[0], p[1], q[0], q[1], (184, 165, 122), 0, FAINT, 1.3)
    c.text(t("main"), *P(30, 5.5), 90, 13, F, FAINT); c.text(t("oak"), *P(5, -44), 74, 12, F, FAINT, rot=90)
    # the old district: roofs and lanes that no street plan shows
    dx, dz = -125, 74
    for i in range(20):
        a = i * 2.4; q = 13 + i * 1.35
        px, py = P(dx + math.cos(a) * q * 1.05, dz + math.sin(a) * q * .78)
        s = r.uniform(5, 10)
        c.rect(px - s, py - s * .7, px + s, py + s * .7, (176, 154, 110), 0, INK, 1.1)
    # the tunnels
    ways = [[(-80, -28), (-84, 6), (-104, 40), (dx, dz)], [(-100, -76), (-130, -56), (-140, -8), (-132, 40), (dx, dz)], [(31, -24), (24, 40), (-18, 72), (-70, 78), (dx, dz)],
            [(-32, -18), (-36, 22), (-66, 48), (dx, dz)], [(126, -58), (96, 12), (70, 72), (4, 104), (-70, 98), (dx, dz)], [(-154, 24), (-146, 52), (dx, dz)]]
    for w in ways:
        tunnel(c, w, r)
    # one has fallen in
    bx, by = P(83, 42)
    for i in range(26):
        c.ell(bx + r.gauss(0, 13), by + r.gauss(0, 9), r.uniform(2, 5), None, (120, 104, 80), INK, 1)
    c.text(t("blocked"), bx + 66, by + 4, 90, 13, F, INK)
    for w, k, up in ((ways[0], "station", 0), (ways[1], "farm", 0), (ways[2], "market", 0), (ways[3], "archive", 0), (ways[4], "quarry", 1), (ways[5], "pump", 1)):
        shaft(c, *w[0]); px, py = P(*w[0])
        tw = font(F, 15).getlength(t(k)) * 1.06                  # beside the shaft; the two at the sheet's sides have it above, inside the border
        x = min(max(px, 40 + tw / 2), W - 40 - tw / 2) if up else px + 20 + tw / 2
        c.text(t(k), x, py - 26 if up else py, tw, 15, F, INK)
    # where they meet: the chamber, ringed in red twice by a hand that pressed hard, the mark in it
    cx, cy = P(dx, dz)
    c.ell(cx, cy, 40, 40, (168, 146, 104), INK, 3)
    c.ell(cx, cy, 30, 30, (120, 98, 68), INK, 1.6)
    sym(c, cx, cy, 25, (206, 190, 150), 3.4)
    for k, (rx, ry) in enumerate(((66, 58), (71, 54), (63, 62))):
        c.arc(cx + k * 2 - 2, cy + k - 1, rx, ry, 14 * k, 344 + 9 * k, RED, 3.2 - .5 * k)
    c.rect(cx - 98, cy - 101, cx + 104, cy - 73, (206, 191, 152), 3, INK, 1.2)
    c.text(t("district"), cx + 4, cy - 87, 180, 20, F, INK); c.text(t("closed"), cx + 4, cy + 80, 120, 13, F, INK)
    # what somebody wrote on it later
    c.line(wob((cx + 176, cy + 128), (cx + 60, cy + 54), r, 1.5, 20), RED, 2.6)
    c.line([(cx + 78, cy + 52), (cx + 60, cy + 54), (cx + 67, cy + 71)], RED, 2.6)
    scrawl(c, t("n1"), cx + 244, cy + 148, 176, 21, RED, 4); scrawl(c, t("n2"), W * .60, H - 74, 250, 18, PEN, -2)
    scrawl(c, t("n3"), cx - 20, H - 52, 200, 18, PEN, 2)
    sym(c, W - 372, H - 112, 17, PEN, 2.2)
    # title block, key, compass, border
    c.rect(34, 30, 520, 112, (208, 193, 154), 0, INK, 2.2); c.rect(39, 35, 515, 107, None, 0, INK, .9)
    c.text(t("title"), 277, 60, 450, 27, F, INK); c.text(t("sub"), 277, 90, 360, 15, F, INK)
    kx, ky = W - 262, H - 208
    c.rect(kx, ky, W - 34, H - 34, (208, 193, 154), 0, INK, 2); c.text(t("key"), kx + 114, ky + 20, 90, 16, F, INK)
    c.line([(kx + 18, ky + 48), (kx + 72, ky + 48)], INK, 11); c.line([(kx + 18, ky + 48), (kx + 72, ky + 48)], (196, 180, 142), 7.4)
    c.rect(kx + 34, ky + 74, kx + 54, ky + 94, (204, 190, 152), 0, INK, 2); c.line([(kx + 34, ky + 74), (kx + 54, ky + 94)], INK, 1.4); c.line([(kx + 34, ky + 94), (kx + 54, ky + 74)], INK, 1.4)
    c.line([(kx + 18, ky + 122), (kx + 72, ky + 122)], FAINT, 9); c.line([(kx + 18, ky + 122), (kx + 72, ky + 122)], (190, 172, 132), 6.4)
    for i, k in enumerate(("k1", "k2", "k3")):
        c.text(t(k), kx + 150, ky + 50 + 37 * i, 120, 15, F, INK)
    c.rect(20, 18, W - 20, H - 18, None, 0, INK, 2.6); c.rect(26, 24, W - 26, H - 24, None, 0, INK, 1)
    # sixty years in a drawer: water, folds, dirt at the edges, a cup
    im = np.asarray(c.out(), np.float32)
    rng = np.random.default_rng(4)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    k = np.ones((H, W), np.float32)
    k *= .84 + .3 * noise(W, H, 260, rng)
    for (px, py, rr) in ((930, 250, 150), (330, 700, 210), (640, 90, 120)):
        d = np.hypot(xx - px, yy - py) + 46 * (noise(W, H, 90, rng) - .5)
        k *= 1 - .16 * np.exp(-((d - rr) / 5) ** 2) - .07 * (d < rr)
    d = np.hypot(xx - 700, yy - 215); k *= 1 - .3 * np.exp(-((d - 44) / 3.0) ** 2) * (.4 + .6 * noise(W, H, 40, rng))
    for px in (W / 4, W / 2, W * 3 / 4):
        k *= 1 - .3 * np.exp(-((xx - px) / 1.6) ** 2) + .1 * np.exp(-((xx - px - 5) / 5) ** 2)
    for py in (H / 3, H * 2 / 3):
        k *= 1 - .3 * np.exp(-((yy - py) / 1.6) ** 2) + .1 * np.exp(-((yy - py - 5) / 5) ** 2)
    for px in (W / 4, W / 2, W * 3 / 4):                         # worn through where the folds cross
        for py in (H / 3, H * 2 / 3):
            k *= 1 - .45 * np.exp(-(np.hypot(xx - px, yy - py) / 5) ** 2)
    e = np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)) + 30 * (noise(W, H, 60, rng) - .5)
    k *= 1 - .4 * np.exp(-np.maximum(e, 0) / 20)
    im = im * k[..., None] * np.array([1, .985, .95]) + rng.normal(0, 3.5, (H, W, 1))
    # the edge itself: small tears and one missing corner
    a = np.full((H, W), 255, np.float32)
    n1 = noise(W, H, 26, rng); edge = np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy))
    a[edge < 9 * np.maximum(n1 - .38, 0) * 2.4] = 0
    a[(W - xx) + (yy) * 1.1 + 30 * (n1 - .5) < 34] = 0
    out = Image.fromarray(np.dstack([np.clip(im, 0, 255), a]).astype(np.uint8), "RGBA")
    out.save(os.path.join(ROOT, "game/prototypes/ch16/tex/tunnels_%s.png" % lang), optimize=True)


for i, l in enumerate(("en", "es")):
    make(l, i)
print("written")
