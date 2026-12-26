"""THE VEIL - the texture sheet of the two clothes shops and the gas station's mart: cloth, shoes, signs, curtain, till.   python3 game/tools/blender/make_street_art.py
Output: game/prototypes/shop_products/tex/_street.png + street.json (the panels). Next: make_street_shops.py."""
import json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import C, mix
from make_shop_art import pack

OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "prototypes", "shop_products"))
K_, W_ = (18, 18, 22), (236, 234, 226)
SW = {"chrome": (168, 172, 178), "dchrome": (104, 108, 116), "black": (26, 26, 30), "dark": (48, 48, 54), "grey": (128, 128, 130), "white": (222, 220, 212), "cream": (214, 202, 174),
      "wood": (142, 100, 62), "woodd": (92, 62, 40), "woodl": (178, 138, 92), "skin": (206, 186, 160), "navy": (40, 50, 84), "red": (150, 40, 40), "green": (56, 88, 62), "tan": (176, 144, 98),
      "brown": (96, 62, 40), "leather": (70, 42, 28), "sole": (34, 30, 28), "lampw": (255, 240, 206), "mustard": (190, 146, 52), "plum": (92, 44, 74), "teal": (52, 106, 110), "carpet": (104, 58, 54)}


def cloth(w, h, col, seed, wear=.16):
    """cloth with folds that run down and a darker hem"""
    c = C(w, h, col, seed=seed); r = random.Random(seed)
    for i in range(7):
        x = r.uniform(0, w); d = r.uniform(-3, 3); t = r.uniform(.05, wear)
        c.poly([(x, h * .25), (x + 2.4, h * .25), (x + 3.4 + d, h), (x - 1 + d, h)], mix(col, K_ if i % 3 else W_, t))
    return c


def hem(c, col):
    c.rect(0, c.h - 2, c.w, c.h, mix(col, K_, .3))


def placket(c, col, btn=W_, x=None):
    x = c.w / 2 if x is None else x
    c.line([(x, 4), (x, c.h)], mix(col, K_, .45), 1.1)
    for y in range(10, int(c.h) - 3, 9): c.ell(x + 2.2, y, 1.0, None, btn)


def shirt(col, seed, kind, col2=None):
    c = cloth(48, 60, col, seed); w, h = 48, 60; col2 = col2 or mix(col, K_, .5)
    if kind == "plaid":
        for x in range(3, w, 10): c.rect(x, 0, x + 4, h, mix(col, col2, .55)); c.line([(x + 7, 0), (x + 7, h)], mix(col, W_, .45), .6)
        for y in range(2, h, 10): c._blend(__import__("numpy").pad(__import__("numpy").ones((4 * 3, w * 3)), ((y * 3, max(0, h * 3 - y * 3 - 12)), (0, 0)))[:h * 3] * .55, col2); c.line([(0, y + 7), (w, y + 7)], mix(col, W_, .35), .6)
    if kind == "stripe":
        for y in range(4, h, 8): c.rect(0, y, w, y + 3.4, col2)
    if kind == "pin":
        for x in range(2, w, 5): c.line([(x, 0), (x, h)], col2, .7)
    if kind == "floral":
        r = random.Random(seed)
        for _ in range(34):
            x, y = r.uniform(0, w), r.uniform(0, h); q = r.choice(((226, 170, 160), (232, 214, 150), (170, 190, 150)))
            for a, b in ((-1.3, 0), (1.3, 0), (0, -1.3), (0, 1.3)): c.ell(x + a, y + b, 1.2, None, q)
            c.ell(x, y, .8, None, (120, 60, 40))
    if kind in ("plaid", "pin", "solid", "denim"): placket(c, col)
    if kind == "denim":
        for x in (8, 29): c.rect(x, 17, x + 11, 28, mix(col, K_, .12), 1, mix(col, (230, 170, 80), .6), .8); c.line([(x, 20), (x + 11, 20)], mix(col, (230, 170, 80), .6), .7)
    if kind == "knit":
        for y in range(1, h, 3): c.line([(0, y), (w, y)], mix(col, K_, .16), .7)
        c.rect(0, h - 7, w, h, mix(col, K_, .2))
    if kind == "coat":
        c.poly([(24, 24), (13, 2), (20, 0), (24, 6)], mix(col, W_, .12)); c.poly([(24, 24), (35, 2), (28, 0), (24, 6)], mix(col, W_, .12)); c.line([(24, 22), (24, h)], mix(col, K_, .5), 1.1)
        for y in (26, 36, 46): [c.ell(x, y, 1.3, None, mix(col, K_, .7)) for x in (20, 28)]
        for x in (6, 33): c.rect(x, 38, x + 9, 40.4, mix(col, K_, .35))
    if kind == "suit":
        c.poly([(16, 0), (32, 0), (24, 22)], W_); c.poly([(22.4, 2), (25.6, 2), (26, 19), (24, 22), (22, 19)], col2); c.poly([(16, 0), (24, 24), (12, 14)], mix(col, W_, .1)); c.poly([(32, 0), (24, 24), (36, 14)], mix(col, W_, .1))
        c.line([(24, 23), (24, h)], mix(col, K_, .5), 1); c.ell(25.6, 30, 1.1, None, K_); c.rect(33, 15, 40, 16.6, W_)
        for x in (7, 32): c.rect(x, 40, x + 9, 42, mix(col, K_, .4))
    hem(c, col); return c


def trousers(col, seed, stitch=None):
    c = cloth(40, 64, col, seed); c.rect(0, 0, 40, 4, mix(col, K_, .25)); c.line([(20, 4), (20, 64)], mix(col, K_, .45), 1.4)
    for x in (10, 30): c.line([(x, 5), (x, 64)], mix(col, W_, .12), .8)
    if stitch: c.line([(4, 5), (9, 14)], stitch, .8); c.line([(36, 5), (31, 14)], stitch, .8); c.rect(18.4, 1, 21.6, 3.4, (190, 150, 80))
    hem(c, col); return c


def panels():
    p = {}
    p["sh_redplaid"] = shirt((150, 44, 40), 1, "plaid", (40, 26, 30)); p["sh_blueplaid"] = shirt((66, 92, 130), 2, "plaid", (28, 34, 56)); p["sh_greenplaid"] = shirt((74, 100, 66), 3, "plaid", (40, 40, 26))
    p["sh_white"] = shirt((214, 210, 198), 4, "solid"); p["sh_pin"] = shirt((186, 198, 212), 5, "pin", (110, 130, 170)); p["sh_denim"] = shirt((72, 92, 124), 6, "denim")
    p["kn_mustard"] = shirt((182, 138, 56), 7, "knit"); p["kn_plum"] = shirt((104, 52, 78), 8, "knit"); p["kn_stripe"] = shirt((206, 198, 180), 9, "stripe", (64, 78, 116)); p["kn_grey"] = shirt((122, 122, 124), 10, "knit")
    p["dr_floral"] = shirt((92, 58, 76), 11, "floral"); p["dr_floral2"] = shirt((62, 92, 98), 12, "floral"); p["dr_floral3"] = shirt((196, 178, 146), 13, "floral"); p["dr_teal"] = shirt((58, 112, 112), 14, "none"); p["dr_red"] = shirt((142, 42, 48), 15, "none")
    p["dr_navy"] = shirt((44, 54, 92), 16, "stripe", (200, 196, 184))
    p["co_camel"] = shirt((168, 128, 80), 17, "coat"); p["co_grey"] = shirt((108, 108, 114), 18, "coat"); p["co_red"] = shirt((132, 44, 42), 19, "coat"); p["co_green"] = shirt((66, 80, 58), 20, "coat")
    p["su_navy"] = shirt((44, 50, 74), 21, "suit", (140, 40, 44)); p["su_brown"] = shirt((102, 78, 56), 22, "suit", (52, 86, 66)); p["su_grey"] = shirt((112, 112, 116), 23, "suit", (44, 56, 96))
    p["tr_jean"] = trousers((58, 74, 106), 24, (196, 150, 84)); p["tr_tan"] = trousers((168, 146, 108), 25); p["tr_black"] = trousers((46, 46, 52), 26); p["tr_grey"] = trousers((110, 110, 112), 27)
    c = p["curtain"] = C(64, 96, (112, 40, 44), seed=3)
    for x in range(0, 64, 8): c.rect(x, 0, x + 3, 96, (84, 26, 32)); c.rect(x + 5, 0, x + 6.2, 96, (138, 58, 58))
    c = p["mirror"] = C(40, 96, (150, 164, 170)); c.grad((176, 190, 194), (112, 124, 130)); c.poly([(0, 62), (30, 0), (38, 0), (0, 80)], (196, 208, 210)); c.poly([(12, 96), (40, 40), (40, 46), (15, 96)], (186, 198, 202))
    c = p["shoebox"] = C(48, 20, (196, 96, 44)); c.rect(0, 0, 48, 5, (168, 78, 34)); c.rect(4, 8, 24, 17, W_); c.text("OAKLEY & SON", 14, 11, 18, 4, "archivo-black", K_); c.text("9 1/2", 14, 15, 10, 4, "archivo-black", K_); c.rect(34, 9, 43, 16, (60, 50, 44))
    c = p["shoebox2"] = C(48, 20, (54, 74, 104)); c.rect(0, 0, 48, 5, (42, 58, 84)); c.rect(26, 8, 45, 17, W_); c.text("STRIDER", 35, 11, 17, 4.6, "archivo-black", K_); c.text("SIZE 8", 35, 15, 12, 4, "archivo-black", K_)
    def board(k, w, h, a, b, t, sub, f, col):
        c = p[k] = C(w, h, a); c.grad(a, b); c.rect(3, 3, w - 3, h - 3, None, 3, col, 1.4); c.text(t, w / 2, h * (.42 if sub else .5), w * .86, h * (.5 if sub else .62), f, col, None if sum(a) > 400 else mix(b, K_, .6), 1.2)
        if sub: c.text(sub, w / 2, h * .79, w * .5, h * .2, "oswald", mix(col, W_, .3))
    F = os.listdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "fonts")); f = lambda *a: next((n for n in a if n + ".ttf" in F), "archivo-black")
    board("sign_mabel", 320, 48, (104, 34, 50), (74, 22, 38), "MABEL'S", "DRESSES  -  COATS  -  LADIES' WEAR", f("lobster", "righteous"), (240, 214, 160))
    board("sign_hobb", 320, 48, (34, 56, 48), (22, 38, 34), "HOBB & SON", "MENSWEAR  -  SHOES", f("alfa-slab-one", "rye", "archivo-black"), (232, 204, 138))
    # the two shops of the errands (2026-12-26): painted boards in the family of Mabel's, a frame of gold line, the name large, the trade under it
    c = p["sign_game"] = C(400, 62, (40, 24, 74)); c.grad((52, 28, 92), (24, 16, 50)); c.rect(3, 3, 397, 59, None, 4, (244, 190, 74), 1.6); c.rect(6, 6, 394, 56, None, 3, (150, 70, 150), .8)
    c.text("GAME HAVEN", 200, 25, 236, 32, f("bungee", "bowlby-one"), (255, 208, 84), (150, 34, 60), 2.2); c.text("VIDEO GAMES  -  TAPES  -  CONSOLES BOUGHT & SOLD", 200, 48.5, 214, 8.5, "oswald", (236, 224, 244))
    for x, k in ((42, 1), (358, -1)):                                                     # a pad on either side
        c.rect(x - 23, 20, x + 23, 42, (222, 218, 226), 9, (110, 60, 130), 1.4); c.rect(x - 16, 28.5, x - 5, 33, (52, 44, 66)); c.rect(x - 12.8, 25.2, x - 8.2, 36.4, (52, 44, 66))
        for a, b, q in ((9, 34, (206, 56, 60)), (16, 28.5, (240, 180, 60))): c.ell(x + a, b, 3.3, None, q)
        c.rect(x - 1.8, 35, x + 4, 37, (120, 112, 130), 1)
    c = p["sign_market"] = C(460, 64, (26, 74, 52)); c.grad((34, 88, 60), (16, 50, 36)); c.rect(3, 3, 457, 61, None, 4, (240, 222, 170), 1.6); c.rect(6, 6, 454, 58, None, 3, (98, 150, 104), .8)
    c.text("Greyhaven Market", 230, 26, 292, 38, f("lobster", "pacifico"), (250, 238, 206), (10, 34, 24), 1.6); c.text("FRESH PRODUCE  -  BAKERY  -  DAIRY  -  FAMILY OWNED SINCE 1958", 230, 51, 236, 8.5, "oswald", (232, 210, 140))
    for x in (46, 414):                                                                   # apples in a basket
        for a, b, q in ((-9, 27, (196, 50, 44)), (9, 27, (214, 142, 46)), (0, 22, (180, 38, 40)), (-15, 31, (120, 156, 60)), (15, 31, (190, 44, 42))): c.ell(x + a, b, 7, None, q); c.ell(x + a - 2, b - 2.4, 1.6, None, mix(q, W_, .5)); c.line([(x + a, b - 6), (x + a + 1.6, b - 9)], (92, 66, 40), 1.1)
        c.poly([(x - 24, 32), (x + 24, 32), (x + 18, 48), (x - 18, 48)], (170, 124, 70))
        for y in (36, 40.5, 45): c.line([(x - 22 + (y - 32) * .36, y), (x + 22 - (y - 32) * .36, y)], (124, 84, 46), 1)
    board("sign_lease", 200, 40, (196, 186, 160), (176, 164, 136), "FOR LEASE", "GREYHAVEN REALTY  -  ASK AT THE TOWN HALL", "oswald", (120, 40, 36))
    board("s_fitting", 96, 20, (232, 226, 208), (216, 208, 188), "FITTING ROOMS", "", "oswald", (92, 40, 44)); board("s_shoes", 96, 20, (232, 226, 208), (216, 208, 188), "SHOES", "", "oswald", (40, 60, 52))
    board("s_sale", 40, 30, (176, 40, 40), (146, 30, 32), "SALE", "2 FOR $15", "archivo-black", (250, 236, 200)); board("s_pay", 96, 20, (232, 226, 208), (216, 208, 188), "PLEASE PAY HERE", "", "oswald", (60, 50, 44))
    board("s_snacks", 128, 18, (176, 40, 40), (146, 30, 32), "SNACKS & CANDY", "", "oswald", (250, 236, 200)); board("s_food", 128, 18, (40, 84, 120), (28, 62, 94), "GROCERIES", "", "oswald", (244, 240, 226)); board("s_travel", 128, 18, (52, 92, 62), (38, 70, 48), "TRAVEL NEEDS", "", "oswald", (244, 240, 226))
    c = p["till"] = C(48, 40, (70, 72, 78))
    for i in range(5):
        for j in range(4): c.rect(5 + i * 8, 6 + j * 8, 11 + i * 8, 12 + j * 8, (206, 204, 196) if i < 4 else ((60, 130, 80), (176, 50, 46), (190, 150, 60), (190, 150, 60))[j], 1)
    c = p["tilldisp"] = C(40, 12, (14, 26, 20)); c.text("0.00", 28, 6, 20, 8, "press-start-2p", (90, 240, 140))
    c = p["bag"] = C(36, 44, (222, 206, 176)); c.ell(18, 20, 10, None, (104, 34, 50)); c.text("M", 18, 20, 12, 13, f("lobster", "righteous"), (240, 214, 160)); c.line([(18, 34), (18, 44)], (190, 174, 146), .8)
    c = p["bagh"] = C(36, 44, (196, 172, 128)); c.rect(6, 12, 30, 28, (34, 56, 48), 2); c.text("HOBB", 18, 20, 20, 9, "archivo-black", (232, 204, 138)); c.line([(18, 34), (18, 44)], (168, 146, 106), .8)
    c = p["rug"] = C(96, 64, (108, 52, 50)); c.rect(4, 4, 92, 60, None, 0, (196, 164, 110), 2); c.rect(9, 9, 87, 55, (92, 42, 44)); [c.poly([(x, 32 - 9), (x + 9, 32), (x, 32 + 9), (x - 9, 32)], (168, 128, 82)) for x in (24, 48, 72)]
    c = p["woodp"] = C(64, 48, (112, 76, 48)); [c.line([(0, y), (64, y + (y % 3) - 1)], (92, 60, 38), .8) for y in range(4, 48, 6)]; c.rect(0, 0, 64, 2, (134, 94, 60)); c.rect(0, 46, 64, 48, (78, 50, 32))
    c = p["peg"] = C(64, 64, (206, 200, 186)); [c.ell(x, y, 1, None, (120, 114, 104)) for x in range(4, 64, 8) for y in range(4, 64, 8)]
    c = p["measure"] = C(20, 50, (150, 154, 160)); c.rect(4, 4, 16, 46, (110, 114, 122), 2); [c.line([(4, y), (9, y)], W_, .8) for y in range(8, 46, 4)]
    return p


if __name__ == "__main__":
    im, reg = pack(panels(), SW)
    im.save(os.path.join(OUT, "tex", "_street.png"), optimize=True)
    json.dump(dict(size=list(im.size), panels=reg), open(os.path.join(OUT, "street.json"), "w", newline="\n"), separators=(",", ":")); print(im.size)
