"""THE VEIL - the texture sheet for the insides of the cars (engine bays, the panel under the wheel).   python3 game/tools/blender/make_bay_art.py
Output: game/props/car_parts/tex/bay.png + bay.json. Next: make_engine_bays.py."""
import json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_kit import C, mix
from make_shop_art import pack

OUT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "props", "car_parts", "tex"))
K_, W_ = (14, 14, 16), (226, 224, 214)
SW = {"black": (30, 31, 34), "plastic": (44, 46, 50), "plastic2": (58, 60, 65), "rubber": (22, 22, 24), "alu": (142, 146, 150), "alud": (100, 104, 108), "steel": (120, 118, 114), "iron": (74, 70, 66), "rust": (112, 66, 38), "bolt": (168, 166, 158),
      "yellow": (206, 172, 48), "blue": (56, 116, 176), "red": (164, 40, 34), "tank": (206, 198, 170), "coolant": (176, 92, 92), "brake": (222, 214, 186), "green": (64, 128, 74), "orange": (190, 104, 40), "white": (212, 210, 200), "copper": (170, 104, 62), "carpet": (52, 48, 46), "void": (10, 10, 12), "brass": (164, 138, 74)}


def grime(c, k=.3, seed=1):
    r = random.Random(seed)
    for _ in range(int(c.w * c.h / 42)):
        x, y = r.uniform(0, c.w), r.uniform(0, c.h); q = r.uniform(.8, 3.2)
        c.rect(x, y, x + q * r.uniform(.6, 2), y + q * r.uniform(.4, 1), mix(c.im.getpixel((min(c.im.width - 1, int(x * 3)), min(c.im.height - 1, int(y * 3)))), r.choice((K_, K_, (96, 70, 46), (150, 146, 136))), r.uniform(.08, k)))
    return c


def panels():
    p = {}
    c = p["pan"] = C(96, 96, (52, 54, 58), seed=1)                                      # painted metal, seams, spot welds
    c.line([(0, 30), (96, 30)], (36, 38, 42), 1.6); c.line([(0, 31.6), (96, 31.6)], (74, 76, 80), .8); c.line([(58, 30), (58, 96)], (38, 40, 44), 1.4)
    for x in range(6, 96, 12): c.ell(x, 25, 1.3, None, (40, 42, 46))
    for x, y in ((8, 88), (88, 88), (50, 60), (88, 8)): c.ell(x, y, 2.6, None, (92, 92, 90)); c.ell(x, y, 1.2, None, (50, 50, 50))
    grime(c, .5, 2)
    c = p["liner"] = C(96, 48, (34, 35, 38), seed=2); [c.line([(x, 0), (x, 48)], (24, 25, 27), 1) for x in range(12, 96, 24)]; [c.ell(x, y, 2.2, None, (62, 62, 64)) for x in range(6, 96, 28) for y in (7, 41)]; grime(c, .35, 3)
    c = p["pad"] = C(96, 48, (60, 57, 52), seed=4)                                      # the insulation on the firewall: quilted
    for x in range(-48, 96, 12): c.line([(x, 0), (x + 48, 48)], (44, 42, 38), .9); c.line([(x + 48, 0), (x, 48)], (44, 42, 38), .9)
    [c.ell(x, y, 2, None, (98, 96, 90)) for x in (12, 48, 84) for y in (8, 40)]; grime(c, .4, 5)
    c = p["cover"] = C(120, 72, (42, 44, 48), seed=6); c.rect(3, 3, 117, 69, (48, 50, 55), 6, (30, 31, 34), 1.4)
    for x in range(14, 110, 8): c.line([(x, 46), (x, 64)], (32, 33, 36), 2.2); c.line([(x + 2, 46), (x + 2, 64)], (66, 68, 73), .8)
    c.rect(20, 12, 100, 38, (36, 38, 42), 3, (74, 76, 82), 1); c.text("MERIDIAN", 60, 20, 66, 11, "oswald", (170, 172, 172)); c.text("2.2  16-VALVE", 60, 31, 56, 8, "oswald", (170, 62, 50)); [c.ell(x, y, 2.4, None, (100, 100, 98)) for x in (9, 111) for y in (9, 63)]; grime(c, .28, 7)
    c = p["rocker"] = C(96, 28, (120, 60, 44), seed=8); [c.rect(8 + i * 12, 7, 15 + i * 12, 21, (92, 44, 32), 1) for i in range(7)]; [c.ell(x, 14, 2, None, (170, 168, 160)) for x in (4, 92)]; grime(c, .5, 9)
    c = p["fins"] = C(96, 48, (24, 25, 27)); [c.line([(0, y), (96, y)], (92, 94, 94), .8) for y in range(2, 48, 3)]; [c.line([(x, 0), (x, 48)], (52, 54, 56), 1) for x in range(6, 96, 9)]; grime(c, .4, 10)
    c = p["ribs"] = C(48, 24, (30, 31, 34)); [c.rect(x, 0, x + 2.6, 24, (52, 54, 58)) for x in range(0, 48, 6)]; [c.rect(x + 3.2, 0, x + 5, 24, (14, 14, 16)) for x in range(0, 48, 6)]
    c = p["warn"] = C(48, 20, (212, 206, 190)); c.rect(0, 0, 48, 6, (196, 52, 38)); c.text("CAUTION", 24, 3.2, 30, 5, "archivo-black", W_); [c.line([(4, y), (44 - y % 5 * 3, y)], (70, 68, 64), .8) for y in (9, 12, 15, 18)]
    c = p["warn2"] = C(40, 20, (206, 170, 44)); c.poly([(10, 3), (17, 16), (3, 16)], K_); c.text("!", 10, 11, 5, 8, "archivo-black", (206, 170, 44)); [c.line([(20, y), (37, y)], (50, 44, 20), .9) for y in (5, 9, 13, 16)]
    c = p["tank"] = C(40, 32, (206, 196, 166), seed=11); c.rect(0, 17, 40, 32, (184, 104, 98)); c.rect(0, 16, 40, 17.6, (150, 80, 76)); c.text("MAX", 9, 10, 12, 5, "archivo-black", (110, 100, 80)); c.line([(3, 13.4), (15, 13.4)], (110, 100, 80), .9); c.line([(3, 25), (15, 25)], (110, 100, 80), .9); c.text("MIN", 9, 22, 11, 5, "archivo-black", (110, 100, 80)); grime(c, .3, 12)
    c = p["fan"] = C(64, 64, (16, 16, 18));
    import math
    for i in range(7): a = i * math.tau / 7; c.poly([(32 + math.cos(a) * 7, 32 + math.sin(a) * 7), (32 + math.cos(a - .1) * 29, 32 + math.sin(a - .1) * 29), (32 + math.cos(a + .42) * 29, 32 + math.sin(a + .42) * 29), (32 + math.cos(a + .6) * 8, 32 + math.sin(a + .6) * 8)], (50, 52, 56))
    c.ell(32, 32, 8, None, (70, 72, 76)); c.ell(32, 32, 3, None, (120, 120, 116)); c.ell(32, 32, 30.5, None, None, (60, 62, 66), 1.6)
    c = p["grain"] = C(96, 64, (56, 58, 62), seed=13)                                    # the dash's plastic
    r = random.Random(3); [c.rect(x := r.uniform(0, 96), y := r.uniform(0, 64), x + 1, y + .8, mix((56, 58, 62), r.choice((K_, W_)), r.uniform(.05, .16))) for _ in range(900)]; c.rect(0, 0, 96, 2, (76, 78, 82)); c.rect(0, 61, 96, 64, (36, 37, 40)); grime(c, .2, 14)
    c = p["pedal"] = C(24, 24, (30, 30, 32)); [c.line([(x, 0), (x + 24, 24)], (66, 66, 68), 1.4) for x in range(-24, 24, 6)]; [c.line([(x + 24, 0), (x, 24)], (66, 66, 68), 1.4) for x in range(-24, 24, 6)]; c.rect(0, 0, 24, 24, None, 1, (90, 90, 90), 1.4)
    c = p["fusemap"] = C(40, 28, (222, 218, 204)); c.rect(0, 0, 40, 6, (60, 62, 66)); c.text("FUSES", 20, 3, 22, 5, "archivo-black", W_); [c.rect(3 + i % 6 * 6, 9 + i // 6 * 9, 7.6 + i % 6 * 6, 15 + i // 6 * 9, [(200, 60, 50), (70, 110, 180), (210, 180, 60), (90, 160, 90)][(i * 5) % 4]) for i in range(12)]
    c = p["knob"] = C(20, 20, (34, 35, 38)); c.ell(10, 10, 8.5, None, (46, 48, 52), (80, 82, 86), 1); c.line([(10, 3), (10, 9)], W_, 1.4)
    c = p["switch"] = C(28, 16, (30, 31, 34)); [c.rect(x, 2, x + 10, 14, (46, 48, 52), 1, (74, 76, 80), .8) for x in (3, 15)]; c.ell(8, 6, 1.4, None, (90, 190, 110)); c.ell(20, 6, 1.4, None, (200, 140, 50))
    c = p["carpetp"] = C(64, 64, (54, 49, 46), seed=15); r = random.Random(9); [c.rect(x := r.uniform(0, 64), y := r.uniform(0, 64), x + 1.2, y + 1.2, mix((54, 49, 46), r.choice((K_, (120, 112, 100))), r.uniform(.1, .4))) for _ in range(900)]; [c.line([(10, y), (54, y)], (34, 32, 30), 2) for y in range(12, 54, 7)]
    c = p["batfront"] = C(78, 48, (34, 35, 38), seed=21); [c.line([(x, 0), (x, 48)], (24, 25, 27), 1) for x in range(6, 78, 9)]
    c.rect(8, 7, 70, 41, (206, 172, 48), 1); c.rect(8, 7, 70, 19, (150, 34, 30)); c.text("VOLTMAR", 39, 13, 54, 10, "archivo-black", W_); c.text("12V", 22, 30, 22, 12, "archivo-black", K_); c.text("60 AH", 52, 26, 30, 7, "oswald", K_); c.text("480 A (EN)", 52, 35, 32, 6, "oswald", K_); grime(c, .4, 22)
    c = p["batside"] = C(51, 48, (34, 35, 38), seed=23); [c.line([(x, 0), (x, 48)], (24, 25, 27), 1) for x in range(5, 51, 8)]; c.poly([(25, 12), (36, 32), (14, 32)], (206, 172, 48)); c.text("!", 25, 25, 6, 12, "archivo-black", K_); grime(c, .3, 24)
    c = p["battop"] = C(78, 51, (46, 48, 52), seed=25); c.rect(4, 5, 74, 27, (38, 40, 44), 2, (64, 66, 70), 1)
    for i in range(6): c.ell(11 + i * 11.2, 16, 4.4, None, (62, 64, 68), (28, 29, 31), .9); c.line([(8 + i * 11.2, 16), (14 + i * 11.2, 16)], (28, 29, 31), 1.2)
    c.ell(10.5, 40.5, 7, None, None, (120, 124, 128), 1); c.ell(67.5, 40.5, 7, None, None, (196, 52, 44), 1.4); c.text("-", 22, 40, 8, 13, "archivo-black", (190, 192, 192)); c.text("+", 56, 40, 8, 13, "archivo-black", (214, 60, 50)); c.text("DANGER  ACID", 39, 47, 26, 4.5, "archivo-black", (206, 172, 48)); grime(c, .4, 26)
    return p


if __name__ == "__main__":
    im, reg = pack(panels(), SW)
    os.makedirs(OUT, exist_ok=True); im.save(os.path.join(OUT, "bay.png"), optimize=True)
    json.dump(dict(size=list(im.size), panels=reg), open(os.path.join(OUT, "bay.json"), "w", newline="\n"), separators=(",", ":")); print(im.size)
