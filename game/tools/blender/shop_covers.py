"""THE VEIL - cover art for the video shop's games and films, each its own small scene, drawn at any size (the cases use a sleeve, the walls use posters). See make_shop_art.py."""
import math
import numpy as np
from art_kit import C, mix, lum, burst, barcode

W_, K_ = (255, 252, 244), (8, 8, 12)


def stars(c, n, y1=1.0, big=0.0):
    for _ in range(n):
        x, y, s = c.r.random() * c.w, c.r.random() * c.h * y1, c.r.random() ** 4
        c.ell(x, y, .3 + s * .8, None, mix((90, 100, 150), W_, .3 + .7 * s))
    for _ in range(int(big)):
        x, y = c.r.random() * c.w, c.r.random() * c.h * y1
        c.glow(x, y, c.w * .05, (200, 220, 255), 1.0, 3); c.line([(x - 4, y), (x + 4, y)], W_, .5); c.line([(x, y - 4), (x, y + 4)], W_, .5)


def ridge(c, y, amp, col, seed=0, step=6, x0=0.0, x1=1.0, rough=1.0):
    pts = [(x0 * c.w, c.h)]
    n = int((x1 - x0) * c.w / step) + 1
    for i in range(n + 1):
        t = i * step
        pts.append((x0 * c.w + t, y * c.h - amp * c.h * (.5 + .5 * math.sin(t * .021 * 200 / c.w + seed) * math.cos(t * .05 * 200 / c.w + seed * 2.3)) - c.r.random() * amp * c.h * .16 * rough))
    c.poly(pts + [(x1 * c.w, c.h)], col)


def tree(c, x, y, h, col, ang=-math.pi / 2, depth=5, w=None):
    """a bare, twisted tree"""
    w = h * .11 if w is None else w
    x2, y2 = x + math.cos(ang) * h * .32, y + math.sin(ang) * h * .32
    c.line([(x, y), ((x + x2) / 2 + c.r.uniform(-.03, .03) * h, (y + y2) / 2), (x2, y2)], col, w)
    if depth:
        for s in (-1, 1) if depth > 1 else (c.r.choice((-1, 1)),):
            tree(c, x2, y2, h * c.r.uniform(.68, .84), col, ang + s * c.r.uniform(.3, .62), depth - 1, w * .66)


def pine(c, x, y, h, col):
    for i in range(5):
        t = i / 5
        c.poly([(x, y - h * (1 - t * .12) + h * t * .72 - h * .02), (x - h * (.07 + .17 * t), y - h * .74 + h * t * .78), (x + h * (.07 + .17 * t), y - h * .74 + h * t * .78)], col)
    c.rect(x - h * .02, y - h * .1, x + h * .02, y, col)


def man(c, x, y, h, col, pose="stand", lean=0.0, coat=False):
    """a figure, feet at (x, y)"""
    H = h
    def P(u, v): return (x + u * H + lean * v * H, y - v * H)
    c.ell(*P(0, .92), H * .062, H * .076, col)
    c.line([P(0, .86), P(0, .8)], col, H * .055)
    if coat:
        c.poly([P(-.12, .8), P(.12, .8), P(.1, .55), P(.17, .2), P(-.17, .2), P(-.1, .55)], col)
    else:
        c.poly([P(-.125, .8), P(.125, .8), P(.085, .47), P(-.085, .47)], col)
    A = {"stand": [((-.11, .78), (-.16, .6), (-.15, .43)), ((.11, .78), (.16, .6), (.15, .43))], "run": [((-.1, .77), (-.24, .64), (-.13, .52)), ((.1, .77), (.22, .62), (.32, .73))],
         "leap": [((-.1, .77), (-.3, .85), (-.42, .98)), ((.1, .77), (.26, .66), (.4, .74))], "up": [((-.11, .78), (-.24, .93), (-.2, 1.1)), ((.11, .78), (.24, .93), (.2, 1.1))],
         "point": [((-.11, .78), (-.17, .6), (-.13, .44)), ((.11, .78), (.27, .77), (.44, .79))]}[pose]
    for a in A:
        c.line([P(*q) for q in a], col, H * .052)
    Lg = {"run": [((-.04, .5), (-.18, .32), (-.37, .3)), ((.04, .5), (.2, .33), (.15, .02))], "leap": [((-.04, .5), (-.28, .42), (-.48, .28)), ((.04, .5), (.26, .48), (.2, .24))]}.get(pose, [((-.05, .5), (-.075, .26), (-.085, 0)), ((.05, .5), (.075, .26), (.085, 0))])
    for a in Lg:
        c.line([P(*q) for q in a], col, H * .072)


def skyline(c, y, h, col, lit=None, seed=0, wmin=.05, wmax=.13):
    x = 0.0
    while x < 1:
        w = c.r.uniform(wmin, wmax); t = h * c.r.uniform(.35, 1)
        c.rect(x * c.w, (y - t) * c.h, (x + w) * c.w + 1, y * c.h, col)
        if c.r.random() < .4: c.line([((x + w / 2) * c.w, (y - t - .03) * c.h), ((x + w / 2) * c.w, (y - t) * c.h)], col, 1)
        if lit:
            for i in range(int(w * c.w / 4)):
                for j in range(int(t * c.h / 5)):
                    if c.r.random() < .34: c.rect(x * c.w + 2 + i * 4, (y - t) * c.h + 3 + j * 5, x * c.w + 3.6 + i * 4, (y - t) * c.h + 5.4 + j * 5, lit)
        x += w


def shipshape(c, x, y, s, a, body, glow):
    R = lambda u, v: (x + (u * math.cos(a) - v * math.sin(a)) * s, y + (u * math.sin(a) + v * math.cos(a)) * s)
    c.soft(lambda t: t.poly([R(-.5, -.12), R(-2.6, 0), R(-.5, .12)], W_), s * .08, .9, "add", glow)
    c.poly([R(1.1, 0), R(-.1, -.16), R(-.55, -.72), R(-.75, -.74), R(-.55, 0)], mix(body, W_, .25)); c.poly([R(1.1, 0), R(-.1, .16), R(-.55, .72), R(-.75, .74), R(-.55, 0)], mix(body, K_, .35))
    c.poly([R(1.1, 0), R(.1, -.13), R(-.55, -.1), R(-.55, .1), R(.1, .13)], body); c.poly([R(.6, 0), R(.2, -.07), R(-.05, 0), R(.2, .07)], (120, 230, 255))
    gx, gy = R(-.6, 0); c.glow(gx, gy, s * .45, glow, 1.2, 1.4)


# ====================================================================== games
def g_starforge(c):
    w, h = c.w, c.h
    c.grad((10, 8, 40), (60, 14, 60)); c.cloud((190, 60, 150), .75, w * .5, .42, 0, h * .8); c.cloud((40, 90, 210), .7, w * .6, .5, h * .1, h); stars(c, 130, 1, 4)
    c.glow(w * .72, h * .56, w * .62, (255, 120, 30), .9, 1.6); c.ell(w * .72, h * .56, w * .26, None, (60, 20, 24))
    t = C(w, h, seed=5)
    c.glow(w * .64, h * .5, w * .26, (255, 170, 60), .95, .9, mode="mix")
    for i in range(16):
        a = c.r.random() * 6.28; c.line([(w * .72 + math.cos(a + q * .16) * w * .25 * (q / 5), h * .56 + math.sin(a + q * .16) * w * .25 * (q / 5)) for q in range(1, 6)], (255, 214, 110) if i % 3 else (120, 30, 20), .9)
    c.arc(w * .72, h * .56, w * .46, w * .1, 0, 180, (255, 220, 150), 2.4); c.arc(w * .72, h * .56, w * .41, w * .08, 0, 180, (220, 120, 60), 3)
    shipshape(c, w * .32, h * .76, w * .2, -.62, (190, 196, 214), (90, 190, 255)); shipshape(c, w * .16, h * .55, w * .06, -.62, (170, 176, 194), (90, 190, 255)); shipshape(c, w * .56, h * .9, w * .07, -.62, (170, 176, 194), (90, 190, 255))


def g_duskrider(c):
    w, h = c.w, c.h
    c.grad((30, 10, 70), (255, 130, 70), 0, h * .62, stops=[(0, (24, 10, 66)), (.55, (190, 40, 120)), (1, (255, 170, 80))]); stars(c, 40, .3)
    for i in range(7):
        pass
    c.ell(w * .5, h * .52, w * .3, None, (255, 220, 90)); c.glow(w * .5, h * .52, w * .62, (255, 110, 120), .7, 1.6)
    for i in range(6): c.rect(w * .15, h * (.5 + i * .028), w * .85, h * (.5 + i * .028) + 1 + i * .5, mix((190, 40, 120), (255, 150, 80), i / 6))
    c.grad((40, 12, 60), (10, 6, 26), h * .62, h); ridge(c, .625, .07, (52, 16, 74), 2)
    c.rect(0, h * .62, w, h * .63, (255, 120, 170)); c.grad((40, 12, 60), (10, 6, 26), h * .63, h)
    for i in range(-9, 10): c.line([(w * (.5 + i * .035), h * .63), (w * (.5 + i * .32), h)], (190, 40, 150), .7)
    for i in range(8): y = h * (.63 + .37 * (i / 8) ** 2); c.line([(0, y), (w, y)], (190, 40, 150), .7)
    c.poly([(w * .44, h * .63), (w * .56, h * .63), (w * .95, h), (w * .05, h)], (18, 12, 30))
    for i in range(4): t = (i / 4) ** 1.6; y = h * (.66 + .34 * t); c.poly([(w * .5 - 1 - 3 * t, y), (w * .5 + 1 + 3 * t, y), (w * .5 + 2 + 5 * t, y + 5 + 16 * t), (w * .5 - 2 - 5 * t, y + 5 + 16 * t)], (255, 220, 120))
    x, y, s = w * .5, h * .92, w * .26                                   # the rider, seen from behind
    c.soft(lambda t: t.ell(x, y, s * .7, s * .1, W_), 3, .8, "mix", K_)
    c.rect(x - s * .15, y - s * .55, x + s * .15, y, K_, s * .13); c.poly([(x - s * .34, y - s * .5), (x - s * .42, y - s * .95), (x + s * .42, y - s * .95), (x + s * .34, y - s * .5)], (24, 18, 34)); c.rect(x - s * .2, y - s * .72, x + s * .2, y - s * .62, (255, 40, 60), 1); c.glow(x, y - s * .67, s * .7, (255, 30, 60), .9, 1.6)
    c.poly([(x - s * .3, y - s * .9), (x - s * .36, y - s * 1.5), (x + s * .36, y - s * 1.5), (x + s * .3, y - s * .9)], (46, 30, 58)); c.line([(x - s * .33, y - s * 1.42), (x - s * .66, y - s * 1.1), (x - s * .6, y - s * .96)], (46, 30, 58), s * .15); c.line([(x + s * .33, y - s * 1.42), (x + s * .66, y - s * 1.1), (x + s * .6, y - s * .96)], (46, 30, 58), s * .15)
    c.line([(x - s * .72, y - s * .98), (x + s * .72, y - s * .98)], (20, 14, 26), s * .07); c.ell(x, y - s * 1.68, s * .22, s * .25, (240, 60, 90)); c.rect(x - s * .04, y - s * 1.94, x + s * .04, y - s * 1.45, W_)
    c.poly([(x - s * .1, y - s * 1.46), (x - s * .5, y - s * 1.75), (x - s * .8, y - s * 1.6), (x - s * .45, y - s * 1.55), (x - s * .02, y - s * 1.38)], (255, 200, 60))


def g_kartrally(c):
    w, h = c.w, c.h
    c.grad((40, 150, 240), (190, 236, 255), 0, h * .7)
    for x, y, s in ((.2, .3, .12), (.8, .36, .15), (.5, .42, .08)):
        for d in (-1, 0, 1): c.ell(w * (x + d * s * .6), h * y, w * s * (.6 if d else .8), w * s * (.4 if d else .6), W_)
    for i, col in enumerate(((60, 170, 70), (84, 196, 80))): ridge(c, .56 + i * .04, .1, col, i * 2 + 1, rough=0)
    c.poly([(w * .62, h * .5), (w * .7, h * .5), (w * 1.3, h), (-w * .3, h)], (92, 92, 104))
    for i in range(9):
        t0, t1 = (i / 9) ** 1.7, ((i + 1) / 9) ** 1.7; col = (230, 40, 40) if i % 2 else W_
        for a0, a1, b0, b1 in ((.62, .605, -.3, -.42), (.7, .715, 1.3, 1.42)):
            f = lambda q, t: w * (q[0] + (q[1] - q[0]) * t)
            c.poly([(f((a0, b0), t0), h * (.5 + .5 * t0)), (f((a1, b1), t0), h * (.5 + .5 * t0)), (f((a1, b1), t1), h * (.5 + .5 * t1)), (f((a0, b0), t1), h * (.5 + .5 * t1))], col)
    def kart(x, y, s, col, skin, hat):
        c.ell(x, y + s * .1, s * 1.05, s * .16, (60, 60, 70))
        for sx in (-1, 1): c.rect(x + sx * s * .86 - s * .2, y - s * .5, x + sx * s * .86 + s * .2, y + s * .1, (26, 26, 32), s * .1); c.rect(x + sx * s * .86 - s * .09, y - s * .34, x + sx * s * .86 + s * .09, y - s * .06, (250, 210, 60), s * .04)
        c.poly([(x - s * .62, y - s * .1), (x - s * .5, y - s * .62), (x + s * .5, y - s * .62), (x + s * .62, y - s * .1)], col); c.rect(x - s * .72, y - s * .18, x + s * .72, y + s * .04, mix(col, W_, .3), s * .08)
        c.ell(x, y - s * .38, s * .17, None, W_); c.text("7", x, y - s * .38, s * .2, s * .2, "bangers", K_)
        c.ell(x, y - s * 1.02, s * .42, s * .4, skin); c.poly([(x - s * .45, y - s * 1.08), (x - s * .34, y - s * 1.5), (x + s * .34, y - s * 1.5), (x + s * .45, y - s * 1.08)], hat); c.ell(x, y - s * 1.46, s * .35, s * .18, hat); c.rect(x - s * .5, y - s * 1.16, x + s * .5, y - s * 1.04, mix(hat, K_, .25), s * .05)
        for sx in (-1, 1): c.ell(x + sx * s * .15, y - s * .96, s * .1, s * .12, W_); c.ell(x + sx * s * .13, y - s * .94, s * .05, s * .07, K_); c.ell(x + sx * s * .5, y - s * .62, s * .14, None, W_)
        c.arc(x, y - s * .86, s * .2, s * .15, 15, 165, K_, s * .05)
    kart(w * .72, h * .66, w * .1, (60, 110, 230), (120, 210, 120), (250, 180, 40)); kart(w * .4, h * .92, w * .27, (232, 40, 44), (250, 206, 160), (40, 90, 220))
    c.poly([(w * .82, h * .86), (w * .9, h * .8), (w * .98, h * .86), (w * .98, h * .93), (w * .9, h * .97), (w * .82, h * .93)], (160, 60, 220)); c.text("?", w * .9, h * .885, w * .1, h * .09, "luckiest-guy", (255, 230, 60))


def g_skyknight(c):
    w, h = c.w, c.h
    c.grad((40, 60, 150), (250, 190, 130), stops=[(0, (34, 50, 140)), (.5, (120, 140, 210)), (1, (255, 200, 140))]); c.cloud(W_, .7, w * .5, .48, h * .2, h); c.rays(w * .8, h * .25, 26, h, (255, 240, 200), .3); c.glow(w * .8, h * .25, w * .5, (255, 230, 170), .9)
    def castle(x, y, s, col):
        c.poly([(x - s, y), (x - s * .3, y + s * 1.1), (x + s * .4, y + s * .9), (x + s, y)], mix(col, (90, 60, 80), .4)); c.rect(x - s * .7, y - s * .5, x + s * .7, y + 1, col)
        for u, t in ((-.7, 1), (-.25, 1.5), (.3, 1.25), (.7, .9)): c.rect(x + u * s - s * .13, y - t * s, x + u * s + s * .13, y, mix(col, W_, .1)); c.poly([(x + u * s - s * .18, y - t * s), (x + u * s, y - t * s - s * .42), (x + u * s + s * .18, y - t * s)], (150, 50, 70))
    castle(w * .22, h * .52, w * .13, (150, 150, 190)); castle(w * .88, h * .6, w * .07, (170, 160, 190))
    x, y, s = w * .52, h * .73, w * .4; b, d = (190, 48, 44), (110, 20, 40)          # the dragon
    c.poly([(x - s * .1, y - s * .1), (x - s * .5, y - s * .95), (x - s * 1.15, y - s * .7), (x - s * .92, y - s * .5), (x - s * .86, y - s * .2), (x - s * .6, y - s * .26), (x - s * .48, y + s * .02), (x - s * .3, y - s * .1)], d)
    c.line([(x - s * .6, y + s * .42), (x - s * .85, y + s * .3), (x - s * .5, y + s * .12), (x, y + s * .02), (x + s * .35, y - s * .06), (x + s * .52, y - s * .3), (x + s * .72, y - s * .42)], b, s * .17); c.ell(x, y + s * .03, s * .36, s * .19, b); c.ell(x + s * .02, y + s * .1, s * .28, s * .11, (240, 170, 90))
    c.poly([(x + s * .6, y - s * .54), (x + s * .82, y - s * .56), (x + s * 1.1, y - s * .36), (x + s * .84, y - s * .3), (x + s * .62, y - s * .32)], b); c.poly([(x + s * .64, y - s * .5), (x + s * .42, y - s * .74), (x + s * .74, y - s * .54)], (250, 226, 170)); c.ell(x + s * .8, y - s * .45, s * .035, None, (255, 240, 90))
    c.poly([(x + s * .1, y - s * .04), (x + s * .02, y - s * 1.05), (x + s * .66, y - s * .98), (x + s * .5, y - s * .78), (x + s * .52, y - s * .52), (x + s * .34, y - s * .54), (x + s * .32, y - s * .26), (x + s * .24, y - s * .28)], mix(b, W_, .12))
    c.soft(lambda t: t.poly([(x + s * 1.06, y - s * .38), (x + s * 1.5, y - s * .1), (x + s * 1.5, y - s * .5)], W_), 3, 1, "add", (255, 150, 40))
    kx, ky = x - s * .02, y - s * .1; c.poly([(kx - s * .1, ky - s * .3), (kx - s * .52, ky - s * .22), (kx - s * .5, ky - s * .02), (kx - s * .08, ky)], (40, 80, 200)); c.poly([(kx - s * .11, ky - s * .32), (kx + s * .11, ky - s * .32), (kx + s * .09, ky + s * .06), (kx - s * .1, ky + s * .06)], (206, 212, 226)); c.ell(kx, ky - s * .43, s * .1, s * .12, (226, 230, 240)); c.rect(kx + s * .0, ky - s * .46, kx + s * .1, ky - s * .42, K_); c.line([(kx + s * .08, ky - s * .22), (kx + s * .62, ky - s * .72)], W_, s * .045)
    c.poly([(kx - s * .02, ky - s * .54), (kx - s * .24, ky - s * .68), (kx - s * .2, ky - s * .5)], (230, 40, 40))


def g_monstermaze(c):
    w, h = c.w, c.h
    c.grad((28, 90, 60), (12, 34, 40)); cx, cy = w * .5, h * .5
    r = 0
    for i in range(7, 0, -1):                                           # a hedge maze corridor
        s = (i / 7) ** 1.6; X, Y = w * .72 * s, h * .52 * s; col = mix((20, 60, 40), (90, 200, 90), s if i % 2 else s * .75)
        c.poly([(cx - X, cy - Y * .6), (cx + X, cy - Y * .6), (cx + X, cy + Y), (cx - X, cy + Y)], col)
        c.poly([(cx - X, cy + Y), (cx + X, cy + Y), (cx + X * .72, cy + Y * .7), (cx - X * .72, cy + Y * .7)], mix((90, 70, 40), (230, 200, 120), s))
        if i > 2:
            for _ in range(26): a = c.r.choice((-1, 1)); c.ell(cx + a * X * c.r.uniform(.78, 1), cy + Y * c.r.uniform(-.6, .8), 2.6 * s + .6, None, mix(col, W_, c.r.random() * .3))
    c.glow(cx, h * .5, w * .5, (30, 10, 60), .75, 1.2, mode="mix")
    x, y, s = cx, h * .69, w * .33; g = (150, 74, 214)
    for i in range(15):
        a = math.pi * (1 + i / 14); c.line([(x + math.cos(a) * s * .8, y - s * .1 + math.sin(a) * s * .9), (x + math.cos(a) * s * 1.05, y - s * .1 + math.sin(a) * s * 1.14)], g, s * .16)
    c.ell(x, y, s, s * 1.02, mix(g, K_, .3)); c.ell(x - s * .05, y - s * .06, s * .93, s * .93, g); c.ell(x, y + s * .5, s * .56, s * .44, mix(g, W_, .35))
    for sx in (-1, 1): c.poly([(x + sx * s * .42, y - s * .84), (x + sx * s * .86, y - s * 1.34), (x + sx * s * .72, y - s * .62)], (255, 230, 150))
    for sx, q in ((-1, .3), (1, .36)): c.ell(x + sx * s * .34, y - s * .3, s * q, None, W_); c.ell(x + sx * s * .28, y - s * .22, s * q * .45, None, (30, 160, 70)); c.ell(x + sx * s * .27, y - s * .21, s * q * .24, None, K_); c.ell(x + sx * s * .2, y - s * .32, s * .06, None, W_)
    c.poly([(x - s * .58, y + s * .16), (x + s * .58, y + s * .16), (x + s * .4, y + s * .56), (x - s * .4, y + s * .56)], (70, 10, 40))
    for i in range(6): c.poly([(x - s * .52 + i * s * .2, y + s * .16), (x - s * .36 + i * s * .2, y + s * .16), (x - s * .44 + i * s * .2, y + s * .34)], W_)
    c.ell(x, y + s * .5, s * .25, s * .1, (255, 100, 130)); man(c, w * .2, h * .95, h * .2, (255, 120, 40), "run", .05); c.ell(w * .2 + h * .009, h * .95 - h * .184, h * .02, h * .02, (250, 210, 170))


def g_puckblast(c):
    w, h = c.w, c.h
    c.grad((14, 30, 80), (120, 200, 240)); 
    for i in range(130): c.ell(c.r.random() * w, h * c.r.uniform(.2, .42), 1.4, None, mix((30, 50, 100), c.r.choice([(230, 60, 60), (240, 230, 120), W_, (90, 140, 230)]), .55))
    for x in (.15, .5, .85): c.glow(w * x, h * .17, w * .3, (220, 240, 255), .8)
    c.grad((210, 240, 252), (150, 206, 236), h * .44, h); c.rect(0, h * .42, w, h * .46, W_); c.rect(0, h * .45, w, h * .465, (240, 200, 40)); c.poly([(w * .1, h * .47), (w * .2, h * .47), (-w * .1, h), (-w * .4, h)], (40, 90, 210)); c.ell(w * .8, h * .62, w * .3, h * .06, None, (220, 40, 50), 1.6)
    x, y, s = w * .66, h * .8, h * .5; j = (214, 30, 44)                     # the player winding up
    c.line([(x - s * .02, y - s * .34), (x - s * .16, y - s * .16), (x - s * .2, y)], (30, 40, 90), s * .13); c.line([(x + s * .06, y - s * .34), (x + s * .2, y - s * .2), (x + s * .3, y)], (30, 40, 90), s * .13)
    for a, b in ((-.3, -.08), (.2, .42)): c.line([(x + a * s, y + s * .02), (x + b * s, y + s * .02)], (80, 90, 110), s * .03)
    c.poly([(x - s * .2, y - s * .68), (x + s * .18, y - s * .74), (x + s * .17, y - s * .3), (x - s * .12, y - s * .3)], j); c.poly([(x - s * .13, y - s * .42), (x + s * .17, y - s * .42), (x + s * .17, y - s * .37), (x - s * .12, y - s * .37)], W_); c.text("9", x + s * .01, y - s * .55, s * .2, s * .18, "bowlby-one", W_, K_, 1)
    c.ell(x - s * .05, y - s * .82, s * .1, s * .11, (240, 190, 150)); c.ell(x - s * .04, y - s * .87, s * .125, s * .09, W_); c.line([(x - s * .16, y - s * .64), (x - s * .34, y - s * .52), (x - s * .3, y - s * .4)], j, s * .12); c.line([(x + s * .14, y - s * .68), (x + s * .32, y - s * .84), (x + s * .24, y - s * .98)], j, s * .12); c.line([(x + s * .3, y - s * 1.12), (x - s * .5, y - s * .06), (x - s * .66, y - s * .04)], (90, 54, 26), s * .035)
    px, py = w * .2, h * .84; c.soft(lambda t: [t.poly([(px - w * .08, py + (i - 3) * 2), (w * .62 + i * 6, h * .76 + (i - 3) * 9), (px + w * .02, py - 3 + i)], W_) for i in range(7)], 2.4, 1, "add", (255, 130, 20)); c.glow(px, py, w * .3, (255, 190, 60), 1.1, 1.5)
    c.ell(px, py + h * .02, w * .13, h * .035, (10, 10, 14)); c.rect(px - w * .13, py - h * .01, px + w * .13, py + h * .02, (10, 10, 14)); c.ell(px, py - h * .01, w * .13, h * .035, (54, 54, 62)); c.ell(px, py - h * .01, w * .07, h * .018, None, (240, 200, 60), 1.2)


def g_robofist(c):
    w, h = c.w, c.h
    c.grad((250, 180, 40), (190, 30, 30)); c.rays(w * .38, h * .62, 22, h * 1.2, (255, 236, 120), .55); skyline(c, 1.0, .34, (90, 20, 34))
    m, d, l = (110, 128, 156), (50, 60, 84), (196, 210, 230); x, y, s = w * .62, h * .56, w * .3
    c.poly([(x - s * 1.1, y + s * .8), (x - s * .8, y + s * .5), (x + s * .9, y + s * .5), (x + s * 1.5, y + s * .9), (x + s * 1.4, h), (x - s * 1.2, h)], d); c.poly([(x - s * .7, y + s * .62), (x + s * .75, y + s * .62), (x + s * .5, h), (x - s * .5, h)], (196, 40, 44)); c.ell(x, y + s * 1.05, s * .24, None, (90, 230, 255)); c.glow(x, y + s * 1.05, s * .5, (90, 230, 255), .8)
    c.rect(x - s * .24, y + s * .3, x + s * .24, y + s * .62, d); c.poly([(x - s * .55, y - s * .4), (x - s * .3, y - s * .66), (x + s * .36, y - s * .66), (x + s * .6, y - s * .4), (x + s * .54, y + s * .3), (x + s * .24, y + s * .5), (x - s * .24, y + s * .5), (x - s * .52, y + s * .3)], m); c.poly([(x - s * .55, y - s * .4), (x - s * .3, y - s * .66), (x + .02 * s, y - s * .66), (x - s * .08, y + s * .5), (x - s * .24, y + s * .5), (x - s * .52, y + s * .3)], l)
    c.rect(x - s * .46, y - s * .2, x + s * .5, y + s * .04, (30, 20, 30), 2); c.rect(x - s * .38, y - s * .14, x + s * .42, y - s * .03, (255, 60, 50), 1); c.glow(x, y - s * .08, s * .8, (255, 50, 40), .8, 1.6)
    for i in range(5): c.line([(x - s * .24 + i * s * .13, y + s * .2), (x - s * .22 + i * s * .12, y + s * .42)], d, 1.4)
    c.poly([(x - s * .06, y - s * .66), (x + s * .03, y - s * 1.0), (x + s * .12, y - s * .66)], (230, 60, 50))
    fx, fy, f = w * .3, h * .76, w * .29                                  # the fist, straight at you
    c.poly([(fx + f * .2, fy - f * .3), (x + s * .9, y + s * .7), (x + s * .9, y + s * 1.2), (fx + f * .4, fy + f * .7)], d); c.rect(fx - f, fy - f * .8, fx + f * .95, fy + f * .85, mix(m, K_, .5), f * .26); c.rect(fx - f * .96, fy - f * .78, fx + f * .88, fy + f * .76, m, f * .24)
    for i in range(4): c.rect(fx - f * .94 + i * f * .46, fy - f * .82, fx - f * .54 + i * f * .46, fy + f * .1, l, f * .12); c.rect(fx - f * .88 + i * f * .46, fy - f * .3, fx - f * .6 + i * f * .46, fy + f * .02, m, f * .05); c.ell(fx - f * .74 + i * f * .46, fy - f * .56, f * .07, None, d)
    c.rect(fx - f * .7, fy + f * .16, fx + f * .5, fy + f * .52, l, f * .16); c.ell(fx + f * .3, fy + f * .34, f * .08, None, d)
    for i in range(9): a = i * .7; c.line([(fx + math.cos(a) * f * 1.15, fy + math.sin(a) * f * 1.1), (fx + math.cos(a) * f * 1.5, fy + math.sin(a) * f * 1.45)], W_, 1.6)


def g_deepreef(c):
    w, h = c.w, c.h
    c.grad((60, 200, 220), (4, 20, 60), stops=[(0, (90, 220, 230)), (.35, (20, 120, 180)), (1, (2, 16, 50))]); c.rays(w * .4, -h * .1, 30, h * 1.1, (190, 250, 255), .35, .5, 2.1, .4)
    ridge(c, .8, .12, (6, 50, 90), 1); 
    def shark(x, y, s, col, f=1):
        c.poly([(x + f * s, y + s * .02), (x + f * s * .4, y - s * .2), (x + f * s * .12, y - s * .22), (x - f * s * .08, y - s * .5), (x - f * s * .16, y - s * .19), (x - f * s * .75, y - s * .03), (x - f * s * 1.02, y - s * .32), (x - f * s * .92, y + s * .02), (x - f * s * 1.0, y + s * .22), (x - f * s * .72, y + s * .06), (x, y + s * .18), (x - f * s * .12, y + s * .42), (x + f * s * .3, y + s * .17), (x + f * s * .8, y + s * .12)], col)
    shark(w * .58, h * .47, w * .4, (10, 60, 100)); c.ell(w * .82, h * .465, 1.6, None, (190, 240, 250)); shark(w * .2, h * .42, w * .12, (30, 120, 160), -1)
    x, y, s = w * .3, h * .7, w * .2                                       # a diver with a lamp
    c.soft(lambda t: t.poly([(x + s * .9, y - s * .06), (w * 1.05, h * .74), (w * 1.05, h * .98)], W_), 5, .55, "add", (255, 240, 170))
    c.line([(x - s * .9, y - s * .2), (x - s * .3, y - s * .02), (x + s * .45, y - s * .04)], (240, 130, 30), s * .28); c.line([(x - s * .9, y - s * .2), (x - s * 1.5, y - s * .1)], (240, 130, 30), s * .15); c.poly([(x - s * 1.4, y - s * .2), (x - s * 1.95, y - s * .22), (x - s * 1.9, y + s * .05), (x - s * 1.4, y)], (250, 220, 60)); c.rect(x - s * .5, y - s * .42, x + s * .25, y - s * .16, (250, 210, 50), s * .12); c.ell(x + s * .6, y - s * .08, s * .26, s * .24, (26, 30, 40)); c.ell(x + s * .7, y - s * .09, s * .15, s * .13, (150, 230, 250)); c.line([(x + s * .3, y), (x + s * .8, y + s * .2), (x + s * 1.02, y + s * .06)], (240, 130, 30), s * .12)
    for i in range(9): c.ell(x + s * (.6 + .07 * math.sin(i * 2)), y - s * (.5 + i * .24), .8 + (i % 3) * .7, None, None, (210, 250, 255), .7)
    for i in range(20):                                                 # coral
        X, q, col = c.r.random() * w, c.r.uniform(.05, .13) * h, c.r.choice([(250, 90, 110), (255, 160, 60), (190, 80, 210), (60, 210, 170), (250, 220, 90)])
        for j in range(5): c.line([(X, h), (X + (j - 2) * q * .16, h - q * .5), (X + (j - 2) * q * .34, h - q * (1 - abs(j - 2) * .14))], mix(col, (4, 30, 70), c.r.random() * .4), q * .1)
    for i in range(14): X, Y = w * c.r.uniform(.5, .95), h * c.r.uniform(.6, .72); c.ell(X, Y, 3, 1.5, (255, 200, 60)); c.poly([(X - 2.4, Y), (X - 5, Y - 1.8), (X - 5, Y + 1.8)], (255, 200, 60))


def g_ninjarun(c):
    w, h = c.w, c.h
    c.grad((30, 8, 40), (190, 30, 50)); c.ell(w * .6, h * .5, w * .36, None, (255, 236, 196)); c.glow(w * .6, h * .5, w * .7, (255, 80, 60), .6); c.cloud((60, 10, 40), .75, w * .4, .5, h * .35, h * .75)
    def pagoda(x, y, s, n, col):
        for i in range(n):
            q = s * (1 - i * .17); Y = y - i * s * .55; c.rect(x - q * .5, Y - s * .4, x + q * .5, Y, col); c.poly([(x - q * 1.0, Y - s * .32), (x - q * .8, Y - s * .42), (x - q * .4, Y - s * .62), (x + q * .4, Y - s * .62), (x + q * .8, Y - s * .42), (x + q * 1.0, Y - s * .32), (x + q * .7, Y - s * .36), (x - q * .7, Y - s * .36)], col)
            if i < n - 1: c.rect(x - q * .12, Y - s * .28, x + q * .12, Y - s * .08, (255, 190, 70))
        c.line([(x, y - (n - 1) * s * .55 - s * .6), (x, y - n * s * .55 - s * .55)], col, 1.4)
    pagoda(w * .16, h * .9, w * .17, 4, (40, 10, 34)); pagoda(w * .92, h * .95, w * .12, 3, (54, 12, 40))
    c.poly([(0, h * .92), (w * .2, h * .86), (w * .9, h * .9), (w, h * .88), (w, h), (0, h)], (12, 6, 16))
    for i in range(24): c.arc(i * w / 23, h * .93, w * .024, h * .02, 180, 360, (60, 20, 40), 1)
    x, y, s = w * .56, h * .76, h * .42; man(c, x, y, s, (10, 8, 14), "leap", .16); hx, hy = x + .147 * s, y - .92 * s; c.poly([(hx - s * .04, hy - s * .02), (hx - s * .3, hy - s * .14), (hx - s * .44, hy - s * .02), (hx - s * .28, hy - s * .04), (hx - s * .04, hy + s * .04)], (226, 30, 40)); c.rect(hx - s * .02, hy - s * .02, hx + s * .07, hy + s * .015, (250, 210, 170)); c.line([(x - s * .3, y - s * .98), (x + s * .2, y - s * .56)], (170, 180, 200), s * .022)
    for i, (u, v) in enumerate(((.86, .3), (.93, .4), (.78, .22))):
        for k in range(4): a = i + k * 1.571; c.poly([(w * u, h * v), (w * u + math.cos(a) * 7, h * v + math.sin(a) * 7), (w * u + math.cos(a + .7) * 2.6, h * v + math.sin(a + .7) * 2.6)], (220, 226, 240))


def g_farmdays(c):
    w, h = c.w, c.h
    c.grad((100, 190, 250), (220, 244, 230), 0, h * .75); c.rays(w * .16, h * .28, 18, h, (255, 250, 190), .5); c.ell(w * .16, h * .28, w * .1, None, (255, 226, 80))
    for i, col in enumerate(((150, 206, 100), (110, 186, 80), (84, 160, 66))): ridge(c, .56 + i * .06, .08, col, i * 1.7, rough=0)
    c.poly([(w * .52, h * .66), (w * 1.0, h * .64), (w, h), (-w * .1, h)], (130, 84, 46))
    for i in range(9): c.line([(w * (.54 + i * .055), h * .65), (w * (-.1 + i * .16), h)], (92, 56, 30), 2)
    for r_ in range(6):
        for i in range(8):
            t = ((r_ + .5) / 6) ** 1.4; X = w * (.56 + i * .055 + (-.12 + i * .16 - (.56 + i * .055)) * t) + 5; Y = h * (.66 + .34 * t)
            if X < w * (.12 + .3 * (1 - t)): continue
            q = 2 + 5 * t; c.ell(X, Y, q * .6, q * .5, (255, 130, 40) if i % 2 else (224, 50, 50)); c.poly([(X, Y - q * .3), (X - q * .7, Y - q * 1.2), (X, Y - q * .8), (X + q * .7, Y - q * 1.2)], (50, 150, 60))
    x, y, s = w * .7, h * .62, w * .19; c.rect(x - s, y - s * .9, x + s, y, (200, 44, 40)); c.poly([(x - s * 1.1, y - s * .86), (x - s * .75, y - s * 1.4), (x, y - s * 1.75), (x + s * .75, y - s * 1.4), (x + s * 1.1, y - s * .86)], (236, 236, 236)); c.poly([(x - s * .92, y - s * .86), (x - s * .66, y - s * 1.28), (x, y - s * 1.58), (x + s * .66, y - s * 1.28), (x + s * .92, y - s * .86)], (206, 50, 44)); c.rect(x - s * .4, y - s * .75, x + s * .4, y, W_); c.rect(x - s * .34, y - s * .69, x + s * .34, y, (170, 36, 34)); c.line([(x - s * .34, y - s * .69), (x + s * .34, y)], W_, 1.6); c.line([(x + s * .34, y - s * .69), (x - s * .34, y)], W_, 1.6); c.ell(x, y - s * 1.14, s * .16, None, (60, 30, 30))
    x, y, s = w * .26, h * .86, w * .17; c.ell(x, y, s, s * .82, W_); c.poly([(x - s * .7, y - s * .2), (x - s * 1.35, y - s * .9), (x - s * .4, y - s * .6)], W_); c.ell(x + s * .62, y - s * .78, s * .45, s * .48, W_); c.poly([(x + s * 1.0, y - s * .84), (x + s * 1.4, y - s * .68), (x + s * 1.0, y - s * .58)], (255, 170, 30)); c.ell(x + s * .72, y - s * .86, s * .08, None, K_); c.ell(x + s * .98, y - s * .46, s * .1, s * .16, (226, 40, 40))
    for i in range(3): c.ell(x + s * (.4 + i * .2), y - s * (1.24 + (i == 1) * .08), s * .14, None, (226, 40, 40))
    c.arc(x - s * .1, y - s * .05, s * .5, s * .4, 20, 170, (206, 206, 214), 2); c.line([(x - s * .2, y + s * .75), (x - s * .2, y + s * 1.12)], (255, 160, 30), 2); c.line([(x + s * .2, y + s * .75), (x + s * .2, y + s * 1.12)], (255, 160, 30), 2)


def g_zerolap(c):
    w, h = c.w, c.h
    c.grad((14, 14, 20), (70, 6, 14)); c.rays(w * .5, h * .5, 44, h * 1.2, (255, 60, 50), .4, duty=.25); c.glow(w * .5, h * .5, w * .4, (255, 220, 190), .9)
    c.poly([(w * .4, h * .55), (w * .6, h * .55), (w * 1.3, h), (-w * .3, h)], (34, 34, 42))
    for i in range(12):
        for j in range(2): c.rect(w * (i / 12), h * (.26 + j * .035), w * ((i + 1) / 12), h * (.295 + j * .035), W_ if (i + j) % 2 else K_)
    x, y, s = w * .5, h * .86, w * .44; r_, d = (226, 26, 34), (120, 8, 20)      # an open-wheel racer, head on
    c.ell(x, y + s * .1, s * 1.05, s * .12, K_)
    for sx in (-1, 1): c.rect(x + sx * s * .78 - s * .2, y - s * .5, x + sx * s * .78 + s * .2, y + s * .1, (22, 22, 26), s * .08); c.rect(x + sx * s * .78 - s * .2, y - s * .3, x + sx * s * .78 + s * .2, y - s * .26, (240, 200, 40)); c.line([(x + sx * s * .2, y - s * .3), (x + sx * s * .66, y - s * .22)], (60, 60, 70), 2)
    c.rect(x - s * .7, y - s * 1.05, x + s * .7, y - s * .9, d); c.rect(x - s * .7, y - s * 1.1, x + s * .7, y - s * 1.0, r_); c.line([(x - s * .3, y - s * .9), (x - s * .24, y - s * .5)], d, 3); c.line([(x + s * .3, y - s * .9), (x + s * .24, y - s * .5)], d, 3)
    c.poly([(x - s * .34, y - s * .55), (x + s * .34, y - s * .55), (x + s * .5, y - s * .1), (x - s * .5, y - s * .1)], d); c.ell(x, y - s * .62, s * .22, s * .24, W_); c.rect(x - s * .19, y - s * .7, x + s * .19, y - s * .56, (20, 30, 60), 2); c.rect(x - s * .15, y - s * .68, x - s * .02, y - s * .63, (150, 200, 250)); c.poly([(x - s * .3, y - s * .5), (x + s * .3, y - s * .5), (x + s * .13, y + s * .06), (x - s * .13, y + s * .06)], r_); c.poly([(x - s * .08, y - s * .5), (x + s * .08, y - s * .5), (x + s * .04, y + s * .06), (x - s * .04, y + s * .06)], W_)
    c.poly([(x - s * .98, y + s * .02), (x + s * .98, y + s * .02), (x + s * .9, y + s * .13), (x - s * .9, y + s * .13)], r_); c.text("00", x, y + s * .076, s * .3, s * .09, "black-ops-one", W_)
    for sx in (-1, 1):
        for i in range(8): Y = h * c.r.uniform(.4, .95); c.line([(w * (.5 + sx * .3), h * .5 + (Y - h * .5) * .5), (w * (.5 + sx * .62), Y)], (255, 160, 130), .8)


def _sprite(c, x, y, s, rows, pal):
    for j, r_ in enumerate(rows):
        for i, ch in enumerate(r_):
            if ch in pal: c.d.rectangle(((x + i * s) * 3, (y + j * s) * 3, (x + (i + 1) * s) * 3, (y + (j + 1) * s) * 3), fill=pal[ch])


def g_pixelpilot(c):
    w, h = c.w, c.h
    c.grad((6, 6, 18), (10, 20, 52)); s = w / 84
    for i in range(70): x, y = int(c.r.random() * 84) * s, int(c.r.random() * h / s) * s; c.rect(x, y, x + s, y + s, c.r.choice([(70, 80, 130), W_, (40, 220, 220)]))
    inv = ["..a.....a..", "...a...a...", "..aaaaaaa..", ".aa.aaa.aa.", "aaaaaaaaaaa", "a.aaaaaaa.a", "a.a.....a.a", "...aa.aa..."]; inv2 = ["....bbbb....", ".bbbbbbbbbb.", "bbb..bb..bbb", "bbbbbbbbbbbb", "..bb.bb.bb..", ".bb......bb.", "..bb....bb.."]
    for r_ in range(3):
        for k in range(5): _sprite(c, w * .1 + k * 14 * s, h * (.32 + r_ * .09), s, inv if r_ % 2 == 0 else inv2, {"a": [(80, 250, 120), 0, (255, 90, 160)][r_] if r_ != 1 else W_, "b": (255, 210, 60)})
    ship = ["......w......", "......w......", ".....wcw.....", ".....wcw.....", "r....wcw....r", "w...wwcww...w", "w..wwwwwww..w", "wwwwwrwrwwwww", "wwwwwrwrwwwww", "ww..wwrww..ww", "w....wrw....w", ".....yyy.....", "......y......"]
    S = s * 2.3; _sprite(c, w * .5 - 6.5 * S, h * .74, S, ship, {"w": (220, 226, 240), "c": (60, 220, 255), "r": (240, 50, 70), "y": (255, 200, 40)}); c.glow(w * .5, h * .74 + 12 * S, w * .16, (255, 140, 30), .8)
    for x, y in ((.36, .66), (.5, .62), (.66, .69)): c.rect(w * x, h * y, w * x + s * 1.4, h * y + s * 5, (60, 240, 255)); c.glow(w * x + s, h * y + 2 * s, w * .06, (60, 200, 255), .7)
    burst(c, w * .72, h * .41, w * .09, (255, 120, 30), 8, .5); burst(c, w * .72, h * .41, w * .055, (255, 240, 120), 7, .5)
    for i in range(0, int(h), 3): c.line([(0, i), (w, i)], (4, 4, 12), .4)


def g_gravehour(c):
    w, h = c.w, c.h
    c.grad((10, 20, 26), (60, 100, 84)); x, y, s = w * .52, h * .47, w * .33; c.glow(x, y, w * .75, (150, 220, 170), .6); c.ell(x, y, s, None, (214, 230, 190)); c.ell(x, y, s * .9, None, (232, 240, 208))
    for i in range(12): a = i * math.pi / 6; c.line([(x + math.cos(a) * s * .72, y + math.sin(a) * s * .72), (x + math.cos(a) * s * .86, y + math.sin(a) * s * .86)], (40, 50, 44), 2.4 if i % 3 == 0 else 1.2)
    c.line([(x, y), (x, y - s * .72)], (30, 40, 36), 2); c.line([(x, y), (x - s * .26, y - s * .42)], (30, 40, 36), 3); c.ell(x, y, 3, None, (30, 40, 36)); c.cloud((30, 50, 46), .7, w * .4, .52, h * .3, h * .66)
    tree(c, w * .08, h * .93, h * .42, (8, 14, 14), -1.35, 6); tree(c, w * .97, h * .9, h * .3, (12, 20, 20), -1.8, 5); ridge(c, .84, .06, (10, 20, 18), 3)
    def stone(X, Y, q, col, cross=False, lean=0.0):
        if cross: c.line([(X, Y), (X + lean * q, Y - q * 1.7)], col, q * .28); c.line([(X - q * .5 + lean * q * .7, Y - q * 1.15), (X + q * .5 + lean * q * .7, Y - q * 1.15)], col, q * .26)
        else: c.poly([(X - q * .5, Y), (X - q * .5 + lean * q, Y - q), (X + q * .5 + lean * q, Y - q), (X + q * .5, Y)], col); c.ell(X + lean * q, Y - q, q * .5, q * .42, col); c.text("RIP", X + lean * q * .7, Y - q * .85, q * .6, q * .26, "special-elite", mix(col, K_, .55))
    stone(w * .28, h * .84, w * .09, (54, 74, 70)); stone(w * .7, h * .83, w * .08, (50, 68, 66), True, .1); stone(w * .88, h * .88, w * .12, (66, 86, 80), False, .12); stone(w * .14, h * .94, w * .15, (76, 96, 88), False, -.08)
    c.fog(h * .76, h * .98, (150, 190, 170), .75, w * .3); hx, hy, q = w * .54, h * .93, w * .085; c.ell(hx, h * .955, w * .19, h * .035, (14, 12, 12)); g = (120, 150, 112)       # a hand out of the grave
    c.line([(hx, hy + q * .5), (hx + q * .1, hy - q * 1.2)], g, q * .85); c.ell(hx + q * .12, hy - q * 1.6, q * .62, q * .6, g)
    for i, (u, v) in enumerate(((-.95, -2.1), (-.46, -2.9), (.05, -3.05), (.55, -2.85), (1.0, -2.2))): mx = hx + u * q * .8; c.line([(hx + q * .12 + u * q * .4, hy - q * 1.7), (mx + q * .1, hy + v * q * .82), (mx + q * .22, hy + v * q)], g, q * .25); c.ell(mx + q * .22, hy + v * q, q * .09, q * .13, (60, 60, 40))
    c.line([(hx - q * .5, hy - q * .4), (hx + q * .5, hy - q * .8)], (150, 20, 24), 2)


def g_blockbay(c):
    w, h = c.w, c.h
    c.grad((255, 190, 90), (255, 240, 190), 0, h * .63); c.ell(w * .74, h * .4, w * .13, None, W_); c.glow(w * .74, h * .4, w * .45, (255, 250, 200), .7); c.grad((40, 170, 210), (10, 70, 140), h * .62, h)
    for i in range(26): x, y = c.r.random() * w, h * c.r.uniform(.64, .98); c.line([(x, y), (x + c.r.uniform(6, 22), y)], (150, 230, 240), .9)
    q = w * .094
    def blk(i, j, col):
        x, y = w * .03 + i * q, h * .9 - j * q
        c.rect(x, y - q, x + q, y, mix(col, K_, .4)); c.poly([(x, y - q), (x + q, y - q), (x + q * .8, y - q * .8), (x + q * .2, y - q * .8)], mix(col, W_, .5)); c.poly([(x, y - q), (x + q * .2, y - q * .8), (x + q * .2, y - q * .2), (x, y)], mix(col, W_, .25)); c.rect(x + q * .18, y - q * .82, x + q * .82, y - q * .18, col)
    P = {"r": (232, 50, 60), "b": (50, 110, 230), "y": (250, 200, 40), "g": (60, 190, 90), "p": (170, 70, 210), "o": (250, 130, 30), "c": (40, 200, 220)}
    for j, row in enumerate(["bbrryygggo", "bbprrycg.o", "pppy.ycccо".replace("о", "o"), "y.p....c.o", "y........."]):
        for i, ch in enumerate(row):
            if ch in P: blk(i, j, P[ch])
    for i, j in ((4, 6.2), (5, 6.2), (6, 6.2), (5, 7.2)): blk(i, j, P["p"])
    for i in (4.2, 5.4, 6.6): c.line([(w * .03 + i * q, h * .9 - 8.5 * q), (w * .03 + i * q, h * .9 - 7.6 * q)], W_, 1.4)
    c.poly([(0, h * .9), (w, h * .9), (w, h), (0, h)], (240, 210, 140)); c.line([(0, h * .9), (w, h * .9)], W_, 1.6)
    x, y, s = w * .86, h * .905, w * .09; c.ell(x, y, s, s * .62, (236, 80, 50)); c.ell(x - s * .3, y - s * .72, s * .17, None, W_); c.ell(x + s * .3, y - s * .72, s * .17, None, W_); c.ell(x - s * .28, y - s * .7, s * .08, None, K_); c.ell(x + s * .32, y - s * .7, s * .08, None, K_)
    for sx in (-1, 1): c.line([(x + sx * s * .8, y - s * .1), (x + sx * s * 1.2, y - s * .5)], (236, 80, 50), 2); c.arc(x + sx * s * 1.25, y - s * .7, s * .24, s * .24, 0 if sx > 0 else 60, 300 if sx < 0 else 240, (236, 80, 50), 3)


def g_hollowhill(c):
    """the protagonist's game: a lone house on a dead hill, one lit window, something standing by the tree"""
    w, h = c.w, c.h
    c.grad((8, 10, 18), (74, 82, 88), 0, h * .8); c.cloud((26, 30, 40), .85, w * .5, .42, 0, h * .55); c.glow(w * .34, h * .47, w * .7, (150, 164, 160), .55, 1.6); c.ell(w * .34, h * .44, w * .085, None, (206, 214, 200)); c.glow(w * .34, h * .44, w * .22, (190, 206, 196), .6); c.cloud((60, 68, 76), .6, w * .5, .5, h * .36, h * .62)
    ridge(c, .74, .05, (38, 44, 50), 1)
    for i in range(16): pine(c, w * i / 15, h * (.74 + .012 * math.sin(i * 3)), h * c.r.uniform(.05, .11), (34, 40, 46))
    c.fog(h * .62, h * .8, (130, 140, 142), .7, w * .4)
    hill = [(-1, h)] + [(w * t / 20, h * (.93 - .22 * math.exp(-((t / 20 - .62) / .27) ** 2))) for t in range(21)] + [(w + 1, h)]; c.poly(hill, (10, 11, 14))
    x, y, s = w * .64, h * .725, w * .15; k = (9, 9, 13)                    # the house
    c.rect(x - s * .8, y - s * .95, x + s * .75, y + 3, k); c.poly([(x - s * .95, y - s * .9), (x - s * .3, y - s * 1.75), (x + s * .15, y - s * 1.45), (x + s * .9, y - s * .9)], k); c.rect(x + s * .2, y - s * 1.75, x + s * .75, y - s * .6, k); c.poly([(x + s * .12, y - s * 1.7), (x + s * .47, y - s * 2.4), (x + s * .83, y - s * 1.7)], k); c.rect(x - s * .62, y - s * 1.8, x - s * .46, y - s * 1.2, k); c.line([(x + s * .47, y - s * 2.4), (x + s * .47, y - s * 2.62)], k, 1)
    c.rect(x + s * .36, y - s * 1.5, x + s * .58, y - s * 1.12, (255, 196, 90)); c.line([(x + s * .47, y - s * 1.5), (x + s * .47, y - s * 1.12)], k, .8); c.line([(x + s * .36, y - s * 1.32), (x + s * .58, y - s * 1.32)], k, .8); c.glow(x + s * .47, y - s * 1.3, s * 1.3, (255, 160, 50), .75, 2)
    for u in (-.55, -.15): c.rect(x + u * s, y - s * .7, x + (u + .2) * s, y - s * .38, (26, 30, 36))
    c.poly([(x + s * .3, y), (x + s * .5, y), (w * .52, h), (w * .3, h)], (34, 36, 40)); tree(c, w * .14, h * .925, h * .4, (7, 7, 10), -1.42, 6, w * .035); tree(c, w * .95, h * .86, h * .17, (9, 9, 12), -1.7, 5)
    for i in range(34): X = c.r.random() * w; Y = h * c.r.uniform(.93, 1); c.line([(X, Y), (X + c.r.uniform(-3, 3), Y - c.r.uniform(4, 10))], (22, 24, 26), .7)
    man(c, w * .285, h * .915, h * .145, (5, 5, 8), "stand", 0, True); c.line([(w * .285 - h * .012, h * .85), (w * .285 - h * .03, h * .895)], (5, 5, 8), 1.4); c.ell(w * .285 - 1.5, h * .915 - h * .135, .6, None, (230, 60, 50)); c.ell(w * .285 + 1.5, h * .915 - h * .135, .6, None, (230, 60, 50))
    c.fog(h * .8, h * 1.0, (150, 158, 158), .5, w * .35, .42)


# ====================================================================== films
def m_nighttide(c):
    w, h = c.w, c.h
    c.grad((4, 8, 20), (30, 60, 90), 0, h * .5); stars(c, 50, .4); c.ell(w * .5, h * .4, w * .17, None, (236, 226, 200)); c.glow(w * .5, h * .4, w * .6, (120, 150, 190), .7); c.grad((14, 34, 56), (0, 2, 8), h * .5, h)
    for i in range(46): t = c.r.random(); y = h * (.505 + .3 * t); q = w * (.04 + .16 * t) * c.r.random(); x = w * .5 + c.r.uniform(-1, 1) * w * (.06 + .16 * t); c.line([(x - q, y), (x + q, y)], mix((236, 226, 200), (30, 60, 90), t), .8)
    for i, u in enumerate((-.34, -.17, 0, .17, .33)):                       # fingers the size of ships
        top = h * (.6 + abs(u) * .35 + (.02 if i in (0, 4) else 0)); x = w * (.5 + u); q = w * .05
        c.line([(x + u * 10, h * .93), (x, h * .75), (x - u * 14, top)], (4, 10, 14), q * 2); c.line([(x + u * 10 - q * .6, h * .93), (x - q * .6, h * .75), (x - u * 14 - q * .5, top + 3)], (30, 60, 66), q * .3); c.poly([(x - u * 14 - q * .7, top), (x - u * 18, top - q * 1.5), (x - u * 14 + q * .7, top)], (60, 80, 76))
    c.poly([(w * .4, h * .515), (w * .6, h * .515), (w * .57, h * .54), (w * .43, h * .54)], (6, 8, 12)); c.line([(w * .5, h * .515), (w * .5, h * .46)], (6, 8, 12), 1); c.ell(w * .5, h * .465, 1.2, None, (255, 200, 90)); c.fog(h * .84, h, (20, 40, 56), .9, w * .4, .2)


def m_redattic(c):
    w, h = c.w, c.h
    c.grad((40, 0, 4), (8, 0, 2)); c.poly([(w * .5, h * .12), (w * 1.2, h * .75), (w * 1.2, h), (-w * .2, h), (-w * .2, h * .75)], (54, 4, 8))
    for i in range(9): t = i / 8; c.line([(w * .5, h * .12), (w * (-.3 + 1.6 * t), h * .9)], (20, 0, 4), 2.6)
    x, y, r_ = w * .5, h * .5, w * .21; c.glow(x, y, w * .95, (255, 30, 20), .75, 1.6); c.ell(x, y, r_ * 1.15, None, (20, 0, 4)); c.ell(x, y, r_, None, (255, 90, 60)); c.glow(x, y, r_, (255, 210, 160), .8, .8, mode="mix")
    c.poly([(0, h * .82), (w, h * .82), (w, h), (0, h)], (18, 0, 4))
    for i in range(9): c.line([(w * (.5 + (i - 4) * .1), h * .82), (w * (.5 + (i - 4) * .26), h)], (44, 2, 8), 1)
    c.soft(lambda t: t.poly([(w * .36, h * .82), (w * .64, h * .82), (w * .85, h), (w * .15, h)], W_), 5, .5, "add", (170, 20, 16)); man(c, x, h * .845, h * .42, (8, 0, 3), "stand"); c.line([(x - r_, y), (x + r_, y)], (14, 0, 3), 2.4); c.line([(x, y - r_), (x, y + r_)], (14, 0, 3), 2.4)
    c.rect(w * .74, h * .74, w * 1.0, h * .84, (8, 0, 2)); c.rect(w * .02, h * .76, w * .2, h * .85, (8, 0, 2)); c.poly([(x - 2, h * .845), (w * .4, h), (w * .6, h), (x + 2, h * .845)], (4, 0, 2))


def m_orbit9(c):
    w, h = c.w, c.h
    c.grad((2, 4, 14), (6, 14, 34)); stars(c, 120, 1, 3); c.glow(w * .5, h * 1.12, w * 1.1, (60, 170, 230), .9, 2.4); c.ell(w * .5, h * 1.32, w * .95, None, (12, 50, 90)); c.glow(w * .3, h * .98, w * .5, (110, 210, 230), .5)
    x, y, r_ = w * .52, h * .5, w * .34
    for q, col, lw in ((1, (70, 80, 100), 9), (1.0, (150, 166, 190), 4), (.62, (90, 100, 124), 4)): c.arc(x, y, r_ * q, r_ * q * .5, 0, 360, col, lw)
    for i in range(8): a = i * math.pi / 4 + .2; c.line([(x, y), (x + math.cos(a) * r_, y + math.sin(a) * r_ * .5)], (100, 112, 136), 2)
    for i in range(30): a = i * .2094; c.ell(x + math.cos(a) * r_, y + math.sin(a) * r_ * .5, 1, None, (255, 220, 130) if i % 9 else (255, 40, 40))
    c.ell(x, y, r_ * .2, r_ * .24, (190, 202, 220)); c.ell(x - 2, y - 3, r_ * .13, r_ * .14, (236, 242, 250)); c.line([(x, y - r_ * .24), (x, y - r_ * .75)], (170, 180, 200), 2); c.ell(x, y - r_ * .76, 2, None, (255, 40, 40)); c.glow(x, y - r_ * .76, 14, (255, 30, 30), .9)
    s = w * .13; X, Y = w * .26, h * .78; c.ell(X, Y - s, s * .36, s * .38, (226, 232, 240)); c.ell(X + s * .05, Y - s, s * .24, s * .24, (240, 170, 50)); c.rect(X - s * .4, Y - s * .7, X + s * .38, Y + s * .15, (226, 232, 240), 4); c.rect(X - s * .56, Y - s * .7, X - s * .3, Y + s * .05, (150, 160, 180), 2)
    for a in (((-.3, -.5), (-.85, -.8), (-1.05, -1.2)), ((.3, -.5), (.8, -.6), (1.15, -.4)), ((-.18, .1), (-.4, .6), (-.2, 1.0)), ((.18, .1), (.42, .55), (.7, .85))): c.line([(X + u * s, Y + v * s) for u, v in a], (210, 218, 230), s * .25)
    c.line([(X - s * .4, Y)] + [(X + (x - X) * t / 12, Y + (y - Y) * t / 12 + math.sin(t) * 8) for t in range(1, 12)], (240, 240, 240), .7)


def m_starwake(c):
    w, h = c.w, c.h
    c.grad((6, 14, 60), (70, 40, 120)); c.cloud((70, 110, 230), .7, w * .6, .45); c.cloud((240, 150, 200), .5, w * .4, .55, h * .3, h); stars(c, 100, 1, 5); c.glow(w * .72, h * .38, w * .5, (255, 236, 170), 1, 1.6)
    for i in range(9): c.soft(lambda t: t.line([(w * .72, h * .38), (w * (-.1 + .02 * i), h * (.62 + i * .06))], W_, 1 + i * .4), 1.5, .35, "add", [(255, 220, 120), (120, 200, 255), (255, 130, 200)][i % 3])
    shipshape(c, w * .66, h * .44, w * .11, -.72, (230, 226, 210), (255, 200, 110))
    for i, (u, col) in enumerate(((.3, (30, 14, 50)), (.55, (24, 10, 44)))): man(c, w * u, h * 1.0, h * (.3 - i * .04), col, "stand" if i == 0 else "point"); 
    c.poly([(0, h * .985), (w * .5, h * .955), (w, h * .985), (w, h), (0, h)], (16, 6, 34))


def m_hardbrake(c):
    w, h = c.w, c.h
    c.grad((255, 180, 60), (140, 30, 10)); c.glow(w * .72, h * .46, w * .7, (255, 240, 150), 1, 1.4); c.cloud((60, 20, 14), .85, w * .35, .5, 0, h * .7)
    for i in range(3): burst(c, w * .72, h * .5, w * (.36 - i * .1), [(236, 90, 20), (255, 170, 40), (255, 244, 170)][i], 11, .62, i * .3)
    skyline(c, .66, .24, (60, 16, 14)); c.poly([(0, h * .66), (w, h * .63), (w, h), (0, h)], (44, 38, 42))
    for i in range(2): c.line([(w * (.52 + i * .1), h * .67), (w * (.7 + i * .2), h * .8), (w * (.5 + i * .3), h * 1.02)], (16, 14, 16), 4)
    x, y, s = w * .42, h * .83, w * .4; b = (28, 90, 190)
    c.soft(lambda t: t.ell(x + s * .5, y + s * .1, s * .9, s * .22, W_), 8, .7, "mix", (190, 170, 160)); c.ell(x, y + s * .16, s * .95, s * .1, (16, 12, 14)); c.poly([(x - s * .95, y + s * .08), (x - s * .98, y - s * .18), (x - s * .5, y - s * .3), (x - s * .24, y - s * .58), (x + s * .4, y - s * .6), (x + s * .68, y - s * .3), (x + s * .98, y - s * .24), (x + s * .96, y + s * .08)], b); c.poly([(x - s * .4, y - s * .3), (x - s * .2, y - s * .53), (x + s * .06, y - s * .54), (x + s * .06, y - s * .3)], (170, 214, 236)); c.poly([(x + s * .12, y - s * .3), (x + s * .12, y - s * .54), (x + s * .36, y - s * .55), (x + s * .56, y - s * .3)], (120, 170, 200)); c.poly([(x - s * .98, y - s * .18), (x - s * .5, y - s * .3), (x + s * .98, y - s * .24), (x + s * .98, y - s * .18), (x - s * .98, y - s * .1)], mix(b, W_, .35)); c.rect(x - s * .96, y - s * .13, x - s * .8, y - s * .03, (255, 250, 200)); c.glow(x - s * .95, y - s * .08, s * .5, (255, 250, 190), .9)
    for u in (-.56, .58): c.ell(x + u * s, y + s * .07, s * .21, None, (16, 16, 20)); c.ell(x + u * s, y + s * .07, s * .11, None, (190, 190, 200))
    for i in range(14): a = c.r.uniform(3.4, 6.0); q = c.r.uniform(.2, .55) * w; X, Y = w * .72 + math.cos(a) * q, h * .5 + math.sin(a) * q; c.poly([(X, Y), (X + 5, Y + 2), (X + 2, Y + 6)], (40, 14, 10))


def m_irondock(c):
    w, h = c.w, c.h
    c.grad((60, 70, 84), (226, 130, 60), stops=[(0, (40, 48, 62)), (.6, (190, 110, 70)), (1, (250, 170, 80))]); c.cloud((36, 40, 50), .7, w * .5, .48, 0, h * .5); c.glow(w * .3, h * .62, w * .5, (255, 200, 110), .8)
    def crane(x, y, s, f):
        k = (24, 24, 32); c.line([(x - s * .12, y), (x - s * .05, y - s)], k, 3); c.line([(x + s * .12, y), (x + s * .05, y - s)], k, 3)
        for i in range(7): t, t2 = i / 7, (i + 1) / 7; c.line([(x - s * (.12 - .07 * t), y - s * t), (x + s * (.12 - .07 * t2), y - s * t2)], k, 1)
        c.line([(x - f * s * .4, y - s * .94), (x + f * s * .95, y - s * 1.12)], k, 4); c.line([(x, y - s * 1.35), (x + f * s * .9, y - s * 1.12)], k, 1); c.line([(x, y - s * 1.35), (x - f * s * .4, y - s * .94)], k, 1); c.line([(x, y - s), (x, y - s * 1.35)], k, 2.4); c.line([(x + f * s * .7, y - s * 1.08), (x + f * s * .7, y - s * .6)], k, .8); c.rect(x + f * s * .7 - 7, y - s * .6, x + f * s * .7 + 7, y - s * .54, (120, 40, 30))
    crane(w * .82, h * .76, w * .42, -1); crane(w * .1, h * .74, w * .26, 1); c.poly([(w * .3, h * .7), (w * 1.0, h * .68), (w, h * .78), (w * .36, h * .78)], (34, 30, 38)); c.grad((90, 60, 54), (20, 22, 32), h * .77, h)
    for i in range(3):
        for j in range(4): c.rect(w * (.02 + j * .12), h * (.86 - i * .045), w * (.135 + j * .12), h * (.9 - i * .045), [(130, 44, 34), (46, 84, 110), (150, 110, 40), (60, 90, 60)][(i * 3 + j) % 4]) if j < 4 - i else None
    c.rect(0, h * .9, w, h, (18, 18, 24)); man(c, w * .62, h * .97, h * .46, (8, 8, 12), "stand", 0, True); c.line([(w * .62 + h * .068, h * .775), (w * .62 + h * .1, h * .93)], (70, 74, 84), 2.6); c.soft(lambda t: t.line([(w * .62 - h * .06, h * .6), (w * .62 - h * .055, h * .87)], W_, 1), 1, .8, "add", (255, 150, 70))


def m_summerdad(c):
    w, h = c.w, c.h
    c.grad((70, 190, 240), (200, 244, 250), 0, h * .5); c.ell(w * .84, h * .3, w * .1, None, (255, 236, 90)); c.rays(w * .84, h * .3, 14, w * .4, (255, 240, 120), .5); c.grad((30, 150, 200), (90, 210, 220), h * .48, h * .64); c.grad((250, 224, 150), (236, 196, 110), h * .63, h)
    for i in range(6): c.line([(w * i / 6, h * (.52 + .02 * (i % 3))), (w * (i / 6 + .1), h * (.52 + .02 * (i % 3)))], W_, 1)
    c.poly([(w * .02, h * .5), (w * .2, h * .36), (w * .42, h * .5)], (232, 50, 60)); c.poly([(w * .1, h * .5), (w * .2, h * .36), (w * .18, h * .5)], W_); c.poly([(w * .26, h * .5), (w * .2, h * .36), (w * .34, h * .5)], W_); c.line([(w * .22, h * .5), (w * .24, h * .78)], (150, 100, 60), 2)
    x, y, s = w * .56, h * .96, h * .5; sk = (246, 190, 150)              # dad, in a duck ring, burnt nose, socks
    for sx in (-1, 1): c.line([(x + sx * s * .09, y - s * .3), (x + sx * s * .1, y)], sk, s * .07); c.line([(x + sx * s * .1, y - s * .13), (x + sx * s * .1, y - s * .02)], W_, s * .075); c.rect(x + sx * s * .1 - s * .055, y - s * .03, x + sx * s * .1 + s * .07, y, (110, 70, 40), 2)
    c.poly([(x - s * .19, y - s * .46), (x + s * .19, y - s * .46), (x + s * .17, y - s * .22), (x + s * .01, y - s * .25), (x - s * .17, y - s * .22)], (240, 90, 40)); c.ell(x, y - s * .56, s * .2, s * .19, sk); c.poly([(x - s * .17, y - s * .72), (x + s * .17, y - s * .72), (x + s * .2, y - s * .5), (x + s * .05, y - s * .52), (x, y - s * .68), (x - s * .05, y - s * .52), (x - s * .2, y - s * .5)], (60, 170, 190))
    for i in range(8): c.ell(x + c.r.choice((-1, 1)) * s * c.r.uniform(.09, .17), y - s * c.r.uniform(.53, .7), s * .02, None, (255, 230, 90))
    c.ell(x, y - s * .42, s * .3, s * .1, (250, 214, 50)); c.ell(x, y - s * .45, s * .19, s * .045, mix(sk, K_, .2)); c.line([(x + s * .24, y - s * .42), (x + s * .3, y - s * .6)], (250, 214, 50), s * .08); c.ell(x + s * .31, y - s * .63, s * .065, None, (250, 214, 50)); c.poly([(x + s * .36, y - s * .65), (x + s * .45, y - s * .62), (x + s * .36, y - s * .59)], (250, 130, 30)); c.ell(x + s * .33, y - s * .65, 1.3, None, K_)
    c.line([(x - s * .17, y - s * .68), (x - s * .32, y - s * .78), (x - s * .3, y - s * .98)], sk, s * .06); c.line([(x + s * .17, y - s * .68), (x + s * .27, y - s * .55)], sk, s * .06); c.ell(x, y - s * .86, s * .115, s * .13, sk); c.rect(x - s * .12, y - s * .91, x + s * .12, y - s * .85, (30, 30, 36), 3); c.ell(x, y - s * .83, s * .028, None, (236, 70, 60)); c.arc(x, y - s * .81, s * .06, s * .05, 10, 170, (120, 40, 40), 1.4); c.ell(x, y - s * .97, s * .2, s * .045, (240, 220, 160)); c.ell(x, y - s * 1.0, s * .11, s * .07, (240, 220, 160)); c.rect(x - s * .35, y - s * 1.09, x - s * .25, y - s * .96, (240, 90, 160), 2)


def m_twins(c):
    w, h = c.w, c.h
    c.grad((250, 210, 60), (250, 160, 60)); c.rect(0, 0, w / 2, h, (70, 180, 110)); c.rays(w * .5, h * .55, 20, h, (255, 255, 230), .3)
    def head(x, f, shirt, hair, neat):
        s = w * .22; y = h * .66; sk = (244, 196, 160)
        c.poly([(x - s * 1.1, h), (x - s * .8, y + s * 1.1), (x + s * .8, y + s * 1.1), (x + s * 1.1, h)], shirt); c.rect(x - s * .25, y + s * .6, x + s * .25, y + s * 1.2, mix(sk, K_, .15)); c.ell(x, y, s * .8, s, sk)
        for sx in (-1, 1): c.ell(x + sx * s * .8, y + s * .05, s * .15, s * .22, sk); c.ell(x + sx * s * .3, y - s * .05, s * .17, s * .19, W_); c.ell(x + sx * s * .3 + f * s * .09, y - s * .02, s * .08, None, (50, 70, 60))
        if neat:
            c.poly([(x - s * .84, y - s * .1), (x - s * .8, y - s * .8), (x, y - s * 1.12), (x + s * .8, y - s * .8), (x + s * .84, y - s * .1), (x + s * .62, y - s * .5), (x - s * .4, y - s * .55)], hair); c.ell(x - s * .3, y - s * .05, s * .24, None, None, (30, 30, 40), 1.8); c.ell(x + s * .3, y - s * .05, s * .24, None, None, (30, 30, 40), 1.8); c.poly([(x - s * .14, y + s * 1.12), (x + s * .14, y + s * 1.12), (x + s * .1, h), (x - s * .1, h)], (190, 30, 40)); c.line([(x - s * .25, y + s * .55), (x + s * .25, y + s * .52)], (150, 70, 60), 1.8)
        else:
            for i in range(9): a = math.pi * (1.02 + i * .12); c.poly([(x + math.cos(a - .16) * s * .78, y + math.sin(a - .16) * s * .85), (x + math.cos(a) * s * 1.35, y + math.sin(a) * s * 1.42), (x + math.cos(a + .16) * s * .78, y + math.sin(a + .16) * s * .85)], hair)
            c.ell(x, y - s * .62, s * .76, s * .36, hair); c.ell(x, y + s * .48, s * .32, s * .2, (140, 30, 40)); c.rect(x - s * .24, y + s * .33, x + s * .24, y + s * .42, W_); c.rect(x + s * .1, y - s * .42, x + s * .42, y - s * .3, W_)
        for sx in (-1, 1): c.line([(x + sx * s * .16, y - s * (.33 if neat else .3 + .1 * sx)), (x + sx * s * .46, y - s * (.33 if neat else .4 - .1 * sx))], mix(hair, K_, .3), 2.2)
        c.arc(x, y + s * .14, s * .1, s * .14, 0, 180, mix(sk, K_, .4), 1.6)
    head(w * .26, 1, (40, 60, 110), (120, 70, 30), True); head(w * .74, -1, (220, 50, 60), (120, 70, 30), False); c.rect(w * .5 - 1.4, h * .3, w * .5 + 1.4, h, W_)


def m_lastclue(c):
    w, h = c.w, c.h
    c.grad((44, 52, 36), (14, 16, 12)); c.cloud((80, 86, 60), .4, w * .5, .45)
    for i, (x, y, a) in enumerate(((.2, .5, 9), (.75, .82, -7), (.22, .86, 5))): t = C(int(w * .34), int(h * .2), (222, 214, 190), i); [t.line([(6, 8 + j * 6), (t.w - c.r.uniform(6, 30), 8 + j * 6)], (120, 116, 104), 1) for j in range(5)]; c.sub(t, w * x - w * .17, h * y - h * .1, rot=a)
    c.line([(w * .2, h * .46), (w * .62, h * .6), (w * .76, h * .8), (w * .24, h * .84), (w * .2, h * .46)], (190, 24, 24), 1.4)
    x, y, r_ = w * .56, h * .6, w * .27; c.line([(x - r_ * .72, y + r_ * .72), (x - r_ * 1.75, y + r_ * 1.75)], (60, 30, 16), 12); c.line([(x - r_ * .72, y + r_ * .72), (x - r_ * 1.0, y + r_ * 1.0)], (200, 170, 90), 8); c.ell(x, y, r_ * 1.1, None, (190, 156, 80)); c.ell(x, y, r_ * .98, None, (236, 228, 200))
    for i in range(12):                                               # the fingerprint under the glass
        q = r_ * (.08 + i * .066); g = C(1, 1); c.arc(x, y + r_ * .08 - i * .6, q * .8, q * 1.05, 200 - i * 6 + (i % 3) * 14, 340 + i * 9 - (i % 4) * 16 + 40, (120, 20, 20), 1.7)
    c.soft(lambda t: t.arc(x, y, r_ * .8, r_ * .8, 200, 250, W_, 5), 1.4, .8, "mix", W_); c.shade(.8)
    man(c, w * .86, h * .5, h * .2, (10, 12, 10), "stand", 0, True); c.rect(w * .86 - h * .03, h * .5 - h * .2, w * .86 + h * .03, h * .5 - h * .188, (10, 12, 10)); c.rect(w * .86 - h * .018, h * .5 - h * .222, w * .86 + h * .018, h * .5 - h * .19, (10, 12, 10))


def m_fogharbor(c):
    w, h = c.w, c.h
    c.grad((70, 84, 96), (170, 180, 180)); x, y = w * .66, h * .4
    c.soft(lambda t: (t.poly([(x, y), (-w * .2, h * .26), (-w * .2, h * .5)], W_), t.poly([(x, y), (w * 1.3, h * .32), (w * 1.3, h * .46)], W_)), 6, .75, "mix", (250, 244, 210)); c.fog(h * .2, h * .7, (190, 198, 198), .6, w * .5)
    c.poly([(w * .36, h * .82), (w * .5, h * .72), (w * .62, h * .69), (w * .78, h * .7), (w * 1.0, h * .78), (w, h * .86), (w * .3, h * .86)], (44, 50, 56)); c.poly([(x - w * .06, y + h * .04), (x + w * .06, y + h * .04), (x + w * .09, h * .71), (x - w * .09, h * .71)], (226, 226, 220))
    for i in range(3): t0, t1 = .1 + i * .3, .24 + i * .3; Y = lambda t: y + h * .04 + (h * .67 - y) * t; X = lambda t: w * (.06 + .03 * t); c.poly([(x - X(t0), Y(t0)), (x + X(t0), Y(t0)), (x + X(t1), Y(t1)), (x - X(t1), Y(t1))], (170, 40, 40))
    c.rect(x - w * .075, y + h * .03, x + w * .075, y + h * .045, (30, 34, 40)); c.rect(x - w * .045, y - h * .025, x + w * .045, y + h * .03, (255, 246, 190)); c.poly([(x - w * .06, y - h * .02), (x, y - h * .07), (x + w * .06, y - h * .02)], (150, 34, 34)); c.glow(x, y, w * .4, (255, 246, 200), .9, 1.8)
    c.grad((90, 104, 112), (30, 40, 48), h * .84, h)
    for i in range(20): X_, Y_ = c.r.random() * w, h * c.r.uniform(.85, .98); c.line([(X_, Y_), (X_ + 16, Y_)], (150, 162, 166), .8)
    c.poly([(w * .08, h * .87), (w * .44, h * .87), (w * .38, h * .92), (w * .14, h * .92)], (30, 26, 28)); man(c, w * .25, h * .885, h * .13, (18, 18, 22), "stand", 0, True); c.ell(w * .33, h * .845, 2, None, (255, 200, 90)); c.glow(w * .33, h * .845, w * .12, (255, 190, 80), .9); c.fog(h * .7, h * 1.0, (196, 204, 204), .7, w * .4, .4)


# variant: (scene, line 1, line 2, font, top colour, bottom colour, outline, strap line, spine colour, publisher, title height, tag)
G = {
    "game_starforge": (g_starforge, "STAR", "FORGE", "orbitron", (255, 246, 200), (255, 150, 40), (60, 10, 30), "BUILD THE FLEET. LIGHT THE SUN.", (30, 16, 70), "NOVA WORKS", "E"),
    "game_duskrider": (g_duskrider, "DUSK", "RIDER", "black-ops-one", (255, 240, 130), (255, 60, 140), (30, 8, 60), "OUTRUN THE NIGHT", (120, 20, 100), "HI-WAY SOFT", "T"),
    "game_kartrally": (g_kartrally, "KART", "RALLY", "luckiest-guy", (255, 240, 60), (255, 130, 20), (30, 50, 150), "4 PLAYER MAYHEM!", (226, 40, 44), "BIG TOP GAMES", "E"),
    "game_skyknight": (g_skyknight, "SKY", "KNIGHT", "alfa-slab-one", (255, 250, 210), (230, 170, 60), (50, 20, 60), "THE DRAGON WAR SAGA", (44, 60, 140), "CASTLEGATE", "T"),
    "game_monstermaze": (g_monstermaze, "MONSTER", "MAZE", "chewy", (190, 255, 90), (60, 190, 60), (40, 10, 60), "DON'T LOOK BEHIND YOU!", (20, 80, 50), "GOBLIN HOUSE", "E"),
    "game_puckblast": (g_puckblast, "PUCK", "BLAST", "bowlby-one", W_, (110, 200, 250), (16, 30, 90), "HOCKEY WITH NO RULES", (18, 60, 140), "SLAPSHOT", "E"),
    "game_robofist": (g_robofist, "ROBO", "FIST", "black-ops-one", W_, (150, 170, 200), (70, 6, 14), "PILOT. PUNCH. REPEAT.", (190, 30, 30), "NOVA WORKS", "T"),
    "game_deepreef": (g_deepreef, "DEEP", "REEF", "righteous", W_, (90, 240, 230), (0, 40, 80), "HOW FAR DOWN WILL YOU GO?", (6, 60, 100), "TIDEPOOL", "E"),
    "game_ninjarun": (g_ninjarun, "NINJA", "RUN", "bangers", (255, 236, 90), (240, 60, 40), (16, 6, 20), "ONE NIGHT. 100 ROOFTOPS.", (24, 10, 30), "RED LANTERN", "T"),
    "game_farmdays": (g_farmdays, "FARM", "DAYS", "chewy", (255, 250, 200), (250, 190, 50), (110, 50, 20), "SOW, GROW & MAKE FRIENDS", (80, 160, 70), "BIG TOP GAMES", "E"),
    "game_zerolap": (g_zerolap, "ZERO", "LAP", "anton", W_, (255, 90, 80), (60, 0, 8), "GRAND PRIX CHAMPIONSHIP", (190, 16, 26), "HI-WAY SOFT", "E"),
    "game_pixelpilot": (g_pixelpilot, "PIXEL", "PILOT", "press-start-2p", (120, 250, 255), (60, 130, 255), (16, 10, 60), "50 ARCADE STAGES", (10, 14, 40), "8-TRACK", "E"),
    "game_gravehour": (g_gravehour, "GRAVE", "HOUR", "creepster", (230, 255, 170), (110, 170, 60), (10, 16, 14), "IT STRIKES AT MIDNIGHT", (24, 44, 38), "GOBLIN HOUSE", "M"),
    "game_blockbay": (g_blockbay, "BLOCK", "BAY", "bungee", (255, 246, 120), (250, 120, 40), (120, 30, 60), "STACK 'EM BEFORE THE TIDE!", (240, 140, 40), "TIDEPOOL", "E"),
    "game_hollowhill": (g_hollowhill, "HOLLOW", "HILL", "special-elite", (236, 232, 214), (170, 40, 34), (6, 6, 10), "IT KNOWS WHICH ROOM YOU'RE IN", (12, 13, 18), "ASHWORK", "M"),
}
M = {
    "movie_nighttide": (m_nighttide, "NIGHT", "TIDE", "oswald", (220, 236, 240), (110, 160, 180), (2, 6, 16), "THE WATER REMEMBERS", (6, 16, 34), "ATTRACTION FILMS", "R"),
    "movie_redattic": (m_redattic, "RED", "ATTIC", "special-elite", (255, 220, 200), (240, 40, 30), (14, 0, 2), "SOMEONE NEVER MOVED OUT", (70, 4, 8), "ATTRACTION FILMS", "R"),
    "movie_orbit9": (m_orbit9, "ORBIT 9", "", "audiowide", W_, (90, 190, 240), (4, 10, 30), "CREW OF NINE. EIGHT CAME BACK.", (8, 18, 44), "MERIDIAN", "PG-13"),
    "movie_starwake": (m_starwake, "STAR", "WAKE", "righteous", (255, 250, 220), (255, 190, 90), (24, 10, 60), "FOLLOW THE LIGHT HOME", (30, 26, 90), "MERIDIAN", "PG"),
    "movie_hardbrake": (m_hardbrake, "HARD", "BRAKE", "anton", (255, 250, 220), (255, 190, 40), (50, 10, 6), "HE ONLY STOPS ONCE", (150, 40, 14), "REDLINE", "R"),
    "movie_irondock": (m_irondock, "IRON", "DOCK", "alfa-slab-one", (240, 226, 206), (220, 130, 60), (20, 18, 24), "THE UNION WANTS HIM GONE", (60, 50, 54), "REDLINE", "R"),
    "movie_summerdad": (m_summerdad, "SUMMER", "DAD", "shrikhand", W_, (255, 236, 90), (220, 60, 60), "THIS YEAR HE'S IN CHARGE", (40, 160, 200), "SUNNYSIDE", "PG"),
    "movie_twins": (m_twins, "TWINS", "", "chewy", W_, (255, 246, 160), (190, 40, 50), "ONE JOB. TWO IDIOTS.", (60, 160, 96), "SUNNYSIDE", "PG"),
    "movie_lastclue": (m_lastclue, "LAST", "CLUE", "oswald", (250, 236, 180), (214, 176, 80), (16, 16, 10), "A DETECTIVE HARLOW MYSTERY", (40, 46, 30), "MERIDIAN", "PG-13"),
    "movie_fogharbor": (m_fogharbor, "FOG", "HARBOR", "oswald", W_, (206, 220, 222), (34, 44, 54), "EVERY LIGHT IS A WARNING", (76, 90, 100), "ATTRACTION FILMS", "PG-13"),
}
ALL = list(G) + list(M)


def art(v, w, h, poster=False):
    s = (G.get(v) or M.get(v)); is_g = v in G
    fn, a, b, fnt, c1, c2, out, strap, spine, pub, rate = s
    c = C(w, h, seed=sum(map(ord, v))); fn(c); c.shade(.42)
    top_ = h * (.115 if (is_g and not poster) else .03)
    ls = [x for x in (a, b) if x]
    th = h * (.115 if len(ls) == 2 else .13)
    for i, t in enumerate(ls):
        sq = fnt in ("oswald", "anton", "press-start-2p", "special-elite")
        c.text(t, w * .5, top_ + th * (.55 + i * .98), w * (.88 if len(t) > 3 else .62), th * .86, fnt, c1, out, max(1.6, w * .012), max(1.5, w * .012), mix(out, K_, .4), c2, 0 if sq else (3 if i == 0 else -2) * (fnt in ("bangers", "luckiest-guy", "chewy", "bungee")))
    if poster:
        c.text(strap, w * .5, h * .935, w * .8, h * .022, "oswald", W_, out, 1.2); c.text(pub + ("  -  OUT NOW" if is_g else "  PRESENTS"), w * .5, h * .967, w * .6, h * .018, "archivo-black", W_, out, 1)
        return c
    if is_g:                                                          # the console's own band across the top
        c.grad((36, 38, 48), (12, 12, 16), 0, h * .085); c.rect(0, h * .085, w, h * .094, (214, 40, 44)); c.text("POLYSTATION", w * .34, h * .043, w * .56, h * .046, "righteous", W_); c.ell(w * .9, h * .043, h * .028, None, (214, 40, 44)); c.ell(w * .9, h * .043, h * .013, None, (30, 30, 38))
        c.rect(w * .04, h * .885, w * .16, h * .975, W_, 1); c.text(rate, w * .1, h * .92, w * .08, h * .05, "archivo-black", K_); c.rect(w * .04, h * .952, w * .16, h * .975, K_)
        c.text(pub, w * .82, h * .955, w * .26, h * .03, "archivo-black", W_, K_, 1)
    else:
        c.rect(w * .84, h * .925, w * .96, h * .97, None, 1, W_, 1); c.text(rate, w * .9, h * .948, w * .09, h * .024, "archivo-black", W_); c.text(pub, w * .2, h * .95, w * .3, h * .02, "oswald", W_, K_, 1)
    c.text(strap, w * .52, h * (.86 if is_g else .895), w * .84, h * .026, "oswald", W_, K_, 1.1)
    return c


def back(v, w, h):
    s = (G.get(v) or M.get(v)); is_g = v in G; fn, a, b, fnt, c1, c2, out, strap, spine, pub, rate = s
    c = C(w, h, spine, 3); c.grad(mix(spine, W_, .12), mix(spine, K_, .55)); c.text((a + " " + b).strip(), w * .5, h * .07, w * .84, h * .075, fnt, c1, out, 1.4, 0, None, c2)
    big = C(w, h, seed=9); fn(big)
    for i in range(3 if is_g else 2):                                    # stills: pieces of the scene in different places
        q = (int(w * .27), int(h * .15)) if is_g else (int(w * .42), int(h * .19)); x0 = [.02, .36, .6][i] * w; y0 = [.35, .5, .62][i] * h
        im = big.im.crop((int(x0 * 3), int(y0 * 3), int((x0 + w * .38) * 3), int((y0 + h * .26) * 3))); X, Y = w * (.055 + i * (.31 if is_g else .47)), h * .15
        c.rect(X - 1, Y - 1, X + q[0] + 1, Y + q[1] + 1, W_); c.im.paste(im.resize((q[0] * 3, q[1] * 3)), (int(X * 3), int(Y * 3)))
    y = h * (.36 if is_g else .4); c.text(strap, w * .5, y, w * .84, h * .035, "oswald", W_)
    for i in range(7): c.rect(w * .07, y + h * (.04 + i * .032), w * (.93 - (.3 if i in (3, 6) else .05 * (i % 2))), y + h * (.052 + i * .032), mix(spine, W_, .55))
    c.rect(w * .05, h * .77, w * .5, h * .94, (20, 20, 24), 1)
    for i in range(4): c.rect(w * .08, h * (.795 + i * .033), w * (.2 + .06 * ((i * 3) % 4)), h * (.808 + i * .033), (170, 170, 176))
    barcode(c, w * .58, h * .77, w * .36, h * .17, len(v)); return c


def sheet(v, pack):
    s = (G.get(v) or M.get(v)); is_g = v in G; a, b, fnt, c1, spine, rate = s[1], s[2], s[3], s[4], s[8], s[10]
    w, h, d = .136, .17 if is_g else .19, .014; px = 1500 if is_g else 1350
    W, H, D = int(w * px), int(h * px), max(20, int(d * px))
    sp = C(H, D, spine, 1); sp.grad(mix(spine, W_, .14), mix(spine, K_, .2)); sp.text((a + " " + b).strip(), H * (.52 if is_g else .47), D * .5, H * .58, D * .62, fnt, c1, mix(spine, K_, .7), 1)
    if is_g: sp.rect(0, 0, H * .15, D, (14, 14, 18)); sp.rect(H * .15, 0, H * .165, D, (214, 40, 44)); sp.ell(H * .07, D * .5, D * .28, None, (214, 40, 44)); sp.text(rate, H * .94, D * .5, H * .05, D * .5, "archivo-black", W_)
    else: sp.text(s[9], H * .88, D * .5, H * .18, D * .3, "oswald", W_)
    pan = {"front": art(v, W, H), "back": back(v, W, H), "spine": sp.out().rotate(-90, expand=True)}
    sw = {"body": (30, 32, 38) if is_g else (22, 22, 26), "cap": (56, 60, 70) if is_g else (44, 44, 50), "metal": (200, 204, 212), "dark": (12, 12, 15)}
    im, reg = pack(pan, sw)
    return v, "case", [w, h, d], im, reg
