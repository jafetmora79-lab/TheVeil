"""THE VEIL - the one texture sheet of the shops' fixtures (make_shop_fixtures.py): signs, screens, price cards, console boxes, posters and plain swatches.
   python game/tools/blender/make_fixture_art.py   -> game/prototypes/shop_products/tex_fixtures/fixtures.png + fixtures.json"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import C, mix, burst, barcode
import shop_covers as S
from make_shop_art import pack, OUT

W_, K_ = (255, 252, 244), (12, 12, 16)
SW = dict(cream=(226, 214, 186), white=(236, 236, 230), grey=(136, 140, 148), lgrey=(188, 192, 198), dark=(52, 54, 62), black=(22, 22, 27), chrome=(204, 210, 220), steel=(150, 156, 166), belt=(34, 34, 38), red=(200, 34, 36), dred=(130, 20, 26),
          orange=(240, 132, 26), yellow=(248, 206, 50), green=(60, 150, 60), lgreen=(150, 206, 84), dgreen=(28, 84, 40), pale=(216, 236, 170), purple=(96, 34, 110), tan=(190, 146, 92), brown=(92, 56, 32), navy=(28, 38, 84), pink=(240, 120, 150), blue=(44, 96, 200),
          teal=(40, 160, 170), con=(196, 196, 204), cond=(150, 150, 162), paper=(206, 160, 104), bag=(240, 242, 246), velvet=(34, 20, 44), lamp=(255, 248, 220), onion=(206, 130, 70), rail=(250, 226, 90))
CARDS = [("APPLES", ".99 LB"), ("ORANGES", ".89 LB"), ("BANANAS", ".49 LB"), ("LEMONS", "3 / $1"), ("TOMATOES", "1.29 LB"), ("POTATOES", ".59 LB"), ("PEPPERS", "2 / $1"), ("CARROTS", ".79 EA"), ("LETTUCE", ".99 EA"), ("CORN", "5 / $1"), ("BROCCOLI", "1.19 LB"),
         ("GRAPES", "1.99 LB"), ("ONIONS", ".69 LB"), ("MELONS", "2.99 EA"), ("CABBAGE", ".59 LB"), ("CUCUMBERS", "2 / $1")]


def wood(w, h, a, b, n, seed):
    c = C(w, h, a, seed)
    for i in range(n):
        t = c.r.random(); c.rect(0, i * h / n, w, (i + 1) * h / n - .6, mix(a, b, t))
        for _ in range(5): y = (i + c.r.random()) * h / n; c.line([(c.r.random() * w * .6, y), (w * c.r.uniform(.5, 1), y)], mix(a, b, 1.2 * c.r.random()), .5)
        c.rect(0, (i + 1) * h / n - .8, w, (i + 1) * h / n, mix(a, K_, .55))
    return c


def panels():
    p = {}
    p["wood"], p["woodd"] = wood(96, 64, (196, 146, 90), (164, 112, 62), 4, 1), wood(96, 48, (112, 72, 42), (84, 52, 30), 3, 2)
    c = p["belt"] = C(128, 40, (30, 30, 34), 3)
    for i in range(0, 128, 4): c.rect(i, 0, i + 1.2, 40, (46, 46, 52))
    for _ in range(26): x, y = c.r.random() * 128, c.r.random() * 40; c.line([(x, y), (x + c.r.uniform(6, 24), y)], (62, 62, 68), .5)
    c = p["lanefront"] = C(256, 78, (228, 216, 190), 4); c.grad((236, 226, 202), (204, 190, 160)); c.rect(0, 14, 256, 22, (190, 34, 36)); c.rect(0, 25, 256, 28, (44, 110, 60)); c.rect(0, 70, 256, 78, (60, 58, 62)); c.text("GREYHAVEN MARKET", 160, 48, 150, 18, "alfa-slab-one", (44, 110, 60)); c.text("THANK YOU  -  COME AGAIN", 160, 62, 110, 7, "oswald", (120, 90, 70))
    for x in (64, 192): c.line([(x, 0), (x, 78)], (170, 158, 132), 1)
    for n in range(1, 5):
        c = p["lane%d" % n] = C(72, 60, (250, 246, 226), n); c.grad((255, 252, 236), (250, 232, 180)); c.rect(0, 0, 72, 15, (190, 34, 36)); c.text("LANE", 36, 7.5, 40, 10, "archivo-black", W_); c.text(str(n), 36, 38, 44, 42, "alfa-slab-one", (30, 60, 130))
    c = p["express"] = C(96, 26, (44, 110, 60)); c.text("10 ITEMS OR FEWER", 48, 13, 88, 16, "oswald", W_)
    c = p["regscreen"] = C(64, 48, (8, 30, 22)); [c.rect(4, 6 + i * 6, 4 + [30, 24, 36, 20][i], 8.6 + i * 6, (70, 220, 130)) for i in range(4)]; [c.rect(48, 6 + i * 6, 58, 8.6 + i * 6, (70, 220, 130)) for i in range(4)]; c.rect(4, 32, 60, 33, (70, 220, 130)); c.text("12.47", 44, 40, 32, 11, "press-start-2p", (150, 255, 190))
    c = p["pole"] = C(64, 20, (6, 16, 14)); c.text("$12.47", 32, 10, 54, 13, "press-start-2p", (90, 255, 210))
    c = p["keys"] = C(72, 48, (70, 72, 80), 6)
    for i in range(8):
        for j in range(5): col = (206, 206, 200) if i < 5 else [(200, 60, 50), (60, 130, 80), (230, 190, 70)][(i + j) % 3]; c.rect(3 + i * 8.6, 4 + j * 8.6, 10 + i * 8.6, 11 + j * 8.6, mix(col, K_, .35), 1); c.rect(3 + i * 8.6, 3.4 + j * 8.6, 10 + i * 8.6, 9.8 + j * 8.6, col, 1)
    c = p["scan"] = C(48, 40, (20, 22, 28)); c.rect(3, 3, 45, 37, (34, 10, 14), 2); [c.line([(6, 8 + i * 6), (42, 8 + (4 - i) * 6)], (230, 30, 30), .8) for i in range(5)]; c.glow(24, 20, 20, (255, 30, 30), .5)
    c = p["reader"] = C(32, 52, (60, 62, 70)); c.rect(4, 4, 28, 17, (150, 190, 150)); c.text("SWIPE", 16, 10, 20, 7, "oswald", K_); [c.rect(5 + i * 8, 22 + j * 7, 10.5 + i * 8, 27 + j * 7, (220, 220, 214), .6) for i in range(3) for j in range(4)]
    c = p["divider"] = C(128, 14, (190, 34, 36)); c.text("NEXT CUSTOMER PLEASE", 64, 7, 118, 10, "oswald", W_)
    c = p["candyhead"] = C(120, 28, (250, 200, 40)); c.rays(60, 14, 18, 90, (255, 236, 130), .8); c.text("TREAT YOURSELF!", 60, 14, 108, 17, "luckiest-guy", (200, 30, 40), W_, 1.5)
    c = p["rail"] = C(192, 10, (250, 226, 90))
    for i in range(6): c.rect(4 + i * 32, 1, 28 + i * 32, 9, W_); c.text("$%.2f" % (.49 + i * .3), 16 + i * 32, 5, 20, 7, "archivo-black", (190, 24, 30))
    c = p["baglogo"] = C(64, 72, (240, 242, 246)); c.text("GREYHAVEN", 32, 34, 50, 11, "alfa-slab-one", (44, 110, 60)); c.text("MARKET", 32, 45, 34, 9, "alfa-slab-one", (190, 34, 36)); [c.line([(6 + i * 9, 0), (8 + i * 9 + c.r.uniform(-4, 4), 72)], (216, 220, 228), .8) for i in range(7)]
    c = p["mag1"] = C(40, 52, (200, 40, 60)); c.text("STAR", 20, 7, 34, 11, "anton", W_); c.ell(20, 32, 11, 13, (240, 196, 160)); c.ell(20, 24, 13, 9, (90, 50, 30)); c.poly([(4, 52), (12, 43), (28, 43), (36, 52)], (40, 60, 120))
    c = p["mag2"] = C(40, 52, (60, 140, 90)); c.text("HOME", 20, 7, 34, 11, "lobster", W_); c.poly([(8, 32), (20, 20), (32, 32)], (180, 60, 40)); c.rect(11, 32, 29, 45, W_); c.rect(17, 36, 23, 45, (90, 56, 32))
    c = p["producesign"] = C(256, 36, (34, 92, 46)); c.grad((44, 120, 56), (22, 70, 36)); c.rect(3, 3, 253, 33, None, 3, (220, 236, 180), 1.2); c.text("FARM FRESH PRODUCE", 128, 18, 200, 24, "alfa-slab-one", (250, 246, 214), (14, 46, 24), 1.4)
    for x in (18, 238): c.ell(x, 19, 8, 8, (214, 40, 36)); c.poly([(x, 12), (x + 6, 7), (x + 2, 13)], (150, 206, 84))
    for i, (a, b) in enumerate(CARDS): c = p["card%d" % i] = C(52, 30, W_); c.rect(0, 0, 52, 11, (34, 92, 46)); c.text(a, 26, 5.5, 46, 8, "archivo-black", W_); c.text(b, 26, 20.5, 44, 15, "alfa-slab-one", (200, 30, 34))
    c = p["melon"] = C(96, 32, (70, 140, 60), 8)
    for i in range(9): x = i * 10.67; c.poly([(x + (3 if j % 2 else 0) + c.r.uniform(-1, 1), j * 4) for j in range(9)] + [(x + 5 + (0 if j % 2 else 3), j * 4) for j in range(8, -1, -1)], (24, 74, 34))
    # ---- the video shop
    c = p["consolehead"] = C(256, 32, (28, 38, 84)); c.grad((40, 56, 130), (16, 22, 56)); c.text("CONSOLES & CONTROLLERS", 128, 16, 220, 20, "righteous", (255, 226, 90), K_, 1.4)
    def cons(c, x, y, s, body=(196, 196, 204)):
        d = mix(body, K_, .3); c.poly([(x - s, y - s * .12), (x - s * .8, y - s * .5), (x + s * .8, y - s * .5), (x + s, y - s * .12), (x + s, y + s * .22), (x - s, y + s * .22)], d); c.poly([(x - s, y - s * .12), (x - s * .8, y - s * .5), (x + s * .8, y - s * .5), (x + s, y - s * .12)], body); c.ell(x, y - s * .3, s * .42, s * .15, mix(body, K_, .12), mix(body, K_, .4), 1); c.ell(x, y - s * .3, s * .07, s * .03, d)
        for sx in (-1, 1): c.rect(x + sx * s * .5 - s * .2, y - s * .02, x + sx * s * .5 + s * .2, y + s * .13, K_, 1); c.ell(x + sx * s * .72, y - s * .27, s * .08, s * .035, d)
    def pad(c, x, y, s, body=(196, 196, 204)):
        for sx in (-1, 1): c.line([(x + sx * s * .55, y), (x + sx * s * .72, y + s * .62)], mix(body, K_, .12), s * .42); c.ell(x + sx * s * .55, y, s * .42, s * .34, body)
        c.rect(x - s * .55, y - s * .24, x + s * .55, y + s * .24, body); c.rect(x - s * .74, y - s * .06, x - s * .36, y + s * .06, K_); c.rect(x - s * .61, y - s * .19, x - s * .49, y + s * .19, K_)
        for dx, dy, col in ((0, -.16, (60, 190, 120)), (.15, 0, (220, 50, 60)), (0, .16, (90, 140, 230)), (-.15, 0, (230, 130, 190))): c.ell(x + s * (.55 + dx), y + s * dy, s * .075, None, col)
    c = p["cbox"] = C(112, 80, (240, 240, 246)); c.grad((250, 250, 254), (188, 196, 220)); c.poly([(0, 58), (112, 42), (112, 80), (0, 80)], (28, 38, 84)); c.poly([(0, 56), (112, 40), (112, 43), (0, 59)], (214, 40, 44)); cons(c, 50, 38, 32); pad(c, 88, 58, 14); c.text("POLYSTATION", 46, 8, 84, 11, "righteous", (28, 38, 84)); c.text("CD-ROM GAME SYSTEM", 34, 71, 56, 7, "oswald", W_)
    c = p["cbox2"] = C(112, 80, (20, 20, 28)); c.grad((40, 14, 60), (10, 8, 20)); c.rays(56, 40, 18, 90, (120, 40, 190), .5); cons(c, 56, 44, 34, (60, 62, 76)); c.text("NOVA 64", 56, 11, 80, 15, "orbitron", (120, 240, 255), K_, 1.4); c.text("4 PLAYERS! 64 BITS!", 56, 71, 90, 8, "bangers", (255, 226, 60))
    c = p["pbox"] = C(56, 70, (28, 38, 84)); c.grad((50, 72, 160), (18, 24, 60)); pad(c, 28, 38, 20); c.text("DUAL PAD", 28, 9, 48, 11, "righteous", W_); c.rect(0, 60, 56, 70, (214, 40, 44)); c.text("OFFICIAL", 28, 65, 34, 7, "archivo-black", W_)
    c = p["pbox2"] = C(56, 70, (20, 90, 90)); c.grad((40, 170, 160), (10, 50, 60)); pad(c, 28, 38, 20, (230, 120, 40)); c.text("TURBO PAD", 28, 9, 48, 11, "bangers", (255, 230, 90))
    c = p["mem"] = C(40, 56, (250, 214, 60)); c.rect(8, 16, 32, 46, W_, 2); c.rect(12, 20, 28, 42, (120, 124, 136), 2); c.rect(14, 23, 26, 31, (220, 40, 50)); c.text("MEMORY", 20, 8, 34, 8, "archivo-black", (190, 24, 30)); c.text("1 MB", 20, 51, 20, 7, "archivo-black", K_)
    c = p["used"] = C(96, 24, (250, 226, 90)); c.text("PRE-OWNED - TESTED", 48, 12, 86, 13, "archivo-black", (190, 24, 30))
    c = p["marquee"] = C(144, 40, (16, 16, 30)); c.grad((90, 20, 130), (20, 14, 60)); c.rays(72, 20, 22, 100, (190, 60, 220), .5); c.text("PLAY NOW!", 72, 21, 120, 27, "bungee", (255, 240, 90), (190, 20, 80), 2.4, 0, None, (255, 150, 40))
    c = p["demofront"] = C(128, 140, (28, 24, 60)); S.g_monstermaze(q := C(128, 140, seed=4)); c.im.paste(q.im); c.shade(.7); c.poly([(0, 0), (128, 0), (128, 18), (0, 34)], (20, 14, 60)); c.text("MONSTER MAZE", 64, 15, 110, 17, "chewy", (190, 255, 90), (40, 10, 60), 1.8); c.rect(0, 126, 128, 140, K_)
    c = p["screen"] = C(160, 120, K_); q = C(160, 120, seed=11); S.g_monstermaze(q); c.im.paste(q.im); c.rect(0, 0, 160, 13, (10, 10, 30)); c.text("SCORE 004210", 40, 7, 66, 7, "press-start-2p", W_); c.text("LIVES 2", 132, 7, 40, 7, "press-start-2p", (255, 90, 90)); c.text("PRESS START", 80, 106, 88, 9, "press-start-2p", (255, 240, 90), K_, 1.5); [c.line([(0, i), (160, i)], (0, 0, 0), .5) for i in range(0, 120, 3)]
    c = p["counterfront"] = C(256, 40, (28, 38, 84)); c.grad((44, 58, 130), (18, 24, 60)); c.rect(0, 0, 256, 3, (214, 40, 44)); c.text("GAME HAVEN", 74, 21, 120, 24, "righteous", (255, 226, 90), K_, 1.4); c.text("WE BUY, SELL & TRADE", 196, 21, 104, 11, "oswald", W_)
    c = p["flyer"] = C(48, 60, (255, 240, 120)); c.text("MIDNIGHT", 24, 9, 40, 10, "bangers", (200, 20, 40)); c.text("LAUNCH", 24, 20, 36, 10, "bangers", (200, 20, 40)); c.ell(24, 39, 12, None, (24, 24, 40)); c.text("12", 24, 39, 14, 12, "press-start-2p", (120, 255, 160)); c.text("FRIDAY!", 24, 55, 30, 7, "archivo-black", K_)
    c = p["contop"] = C(64, 48, (196, 196, 204)); c.ell(32, 22, 17, None, (184, 184, 194), (140, 140, 152), 1.2); c.ell(32, 22, 4, None, (214, 40, 44)); c.ell(9, 38, 4, None, (150, 150, 162)); c.ell(55, 38, 4, None, (150, 150, 162)); c.rect(24, 42, 40, 45, (28, 38, 84))
    c = p["confront"] = C(64, 14, (150, 150, 162)); [c.rect(x, 3, x + 17, 11, K_, 1) for x in (8, 39)]; c.rect(30, 5, 34, 8, (60, 230, 90))
    c = p["padface"] = C(64, 36, (196, 196, 204)); c.rect(5, 15, 23, 21, K_, 1); c.rect(11, 9, 17, 27, K_, 1); [c.ell(50 + a, 18 + b, 3.4, None, col) for a, b, col in ((0, -8, (60, 190, 120)), (8, 0, (220, 50, 60)), (0, 8, (90, 140, 230)), (-8, 0, (230, 130, 190)))]; c.rect(27, 20, 31, 22, K_); c.rect(33, 20, 37, 22, K_)
    for v in ("game_hollowhill", "game_monstermaze", "game_starforge", "movie_nighttide", "movie_hardbrake", "game_kartrally"): p["poster_" + v] = S.art(v, 190, 260, True)
    return p


if __name__ == "__main__":
    im, reg = pack(panels(), SW)
    d = os.path.join(OUT, "tex"); im.save(os.path.join(d, "_fixtures.png"), optimize=True)
    json.dump(dict(size=list(im.size), panels=reg), open(os.path.join(OUT, "fixtures.json"), "w", newline="\n"), separators=(",", ":")); print(im.size)
