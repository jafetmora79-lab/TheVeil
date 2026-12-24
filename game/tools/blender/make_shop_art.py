"""THE VEIL - texture sheets for the shops' products (food, household, games, films), one PNG per product, plus the posters and the fixtures' printed panels. Pillow and numpy only.
   python game/tools/blender/make_shop_art.py [variant...]
Output: game/prototypes/shop_products/tex/<variant>.png and sheets.json (where every panel sits on its sheet; read by make_shop_products.py)."""
import os, sys, json
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shop_labels as L

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(ROOT, "game", "prototypes", "shop_products")
TEX = os.path.join(OUT, "tex")
W_ = L.W_


def pack(panels, swatches):
    """panels {name: canvas or Image}: placed in rows on the smallest sheet; swatches {name: rgb} as 8 px squares along the bottom"""
    ims = {k: (v.out() if hasattr(v, "out") else v) for k, v in panels.items()}
    order = sorted(ims, key=lambda k: -ims[k].height)
    best = None
    for W in range(64, 1025, 32):
        if W < max(i.width for i in ims.values()) + 2 or W < 10 * len(swatches):
            continue
        x = y = rowh = 0
        pos = {}
        for k in order:
            i = ims[k]
            if x + i.width + 2 > W:
                x, y, rowh = 0, y + rowh + 2, 0
            pos[k] = (x + 1, y + 1)
            x += i.width + 2
            rowh = max(rowh, i.height)
        H = y + rowh + 2 + (10 if swatches else 0)
        H = (H + 31) // 32 * 32
        cost = W * H * (1 + 0.15 * abs(W - H) / max(W, H))
        if best is None or cost < best[0]:
            best = (cost, W, H, pos)
    _, W, H, pos = best
    sheet = Image.new("RGB", (W, H), next(iter(swatches.values())) if swatches else (0, 0, 0))
    reg = {}
    for k, (x, y) in pos.items():
        i = ims[k]
        sheet.paste(i.resize((i.width + 2, i.height + 2)), (x - 1, y - 1))          # (a one-pixel bleed)
        sheet.paste(i, (x, y))
        reg[k] = [x, y, i.width, i.height]
    for n, (k, c) in enumerate(swatches.items()):
        sheet.paste(Image.new("RGB", (10, 10), tuple(c)), (n * 10, H - 10))
        reg["sw_" + k] = [n * 10 + 2, H - 8, 6, 6]
    return sheet, reg


BODY = {"milk_whole": (244, 246, 248), "milk_two": (244, 246, 248), "eggs_large": (186, 190, 182), "bottle_water": (196, 224, 240), "bottle_sport": (110, 226, 130), "bottle_cola": (44, 20, 14), "bottle_orange": (244, 140, 34), "bottle_lime": (150, 214, 70), "bottle_tea": (150, 84, 30),
        "bottle_volt": (226, 220, 50), "bottle_berry": (150, 50, 150), "soda_cola": (40, 18, 14), "soda_orange": (244, 136, 30), "soda_rootbeer": (52, 26, 14), "jar_sauce_a": (176, 40, 22), "jar_sauce_b": (238, 228, 198),
        "jar_pickle": (116, 150, 56), "jar_peanut_a": (190, 130, 66), "jar_peanut_b": (176, 116, 56), "jar_jam_a": (160, 20, 36), "jar_jam_b": (50, 36, 96), "btl_ketchup": (186, 24, 22), "btl_mustard": (244, 196, 30),
        "btl_syrup": (110, 50, 16), "btl_oil": (236, 196, 70), "jug_detergent": (240, 110, 24), "jug_bleach": (244, 246, 250), "spray_cleaner": (110, 190, 236)}
CAP = {"milk_whole": (200, 34, 40), "milk_two": (34, 92, 180), "juice_orange": (250, 250, 246), "juice_apple": (250, 250, 246), "milk_choc": (250, 240, 226), "tub_yogurt_a": (226, 70, 100), "tub_yogurt_b": (84, 92, 190), "tub_cottage": (30, 120, 150), "ice_vanilla": (206, 150, 60), "ice_chocolate": (60, 32, 20), "ice_strawberry": (190, 40, 80), "bottle_water": (50, 120, 210), "bottle_cola": (190, 20, 26), "soda_cola": (190, 20, 26), "bottle_orange": (230, 100, 10), "soda_orange": (230, 100, 10), "bottle_lime": (30, 110, 40), "bottle_volt": (20, 20, 22),
       "jar_sauce_a": (186, 34, 28), "jar_sauce_b": (34, 80, 52), "jar_pickle": (60, 110, 40), "jar_peanut_a": (176, 44, 32), "jar_peanut_b": (30, 78, 150), "btl_ketchup": (250, 250, 246), "btl_mustard": (190, 26, 28),
       "btl_syrup": (150, 30, 24), "btl_oil": (30, 110, 60), "jug_detergent": (30, 60, 160), "jug_bleach": (30, 80, 180), "spray_cleaner": (240, 60, 50)}


AS = {"carton": "box", "gallon": "jug", "tub": "jar", "eggs": "boxlow"}          # drawn like


def food(v):
    s = L.P[v]
    shape, (w, h, d), a, b = s[0], s[1], s[5], s[6]
    kind = AS.get(shape, shape)
    if shape == "eggs":                                                 # the picture is on the lid
        s = (kind, (w, d, h)) + tuple(s[2:])
        h, d = d, h
    s = (kind,) + tuple(s[1:])
    seed = sum(map(ord, v))
    px = {"box": 950, "chips": 900, "sack": 900, "bread": 800, "boxlow": 1500, "bar": 1900, "slab": 1400, "can": 1400, "bottle": 1500, "soda": 1000, "jar": 1300, "squeeze": 1700, "roll": 1000, "rolls4": 800, "jug": 1000, "spray": 1700}[kind]
    if v in ("can_coffee", "bag_dogfood"):
        px = 700 if v == "bag_dogfood" else 900
    pan, sw = {}, {"body": BODY.get(v, a), "cap": CAP.get(v, (30, 30, 34)), "metal": (186, 190, 198), "dark": (104, 108, 116)}
    if kind in ("can", "bottle", "soda", "jar"):
        frac = {"can": 0.86, "bottle": 0.40, "soda": 0.36, "jar": 0.56}[kind]
        pan["wrap"] = L.wrap(int(3.1416 * w * px), int(h * frac * px), s, seed)
        if kind == "can":
            sw["body"] = b
    elif kind in ("box", "boxlow"):
        pan["front"] = L.front(int(w * px), int(h * px), s, seed)
        pan["side"] = L.side(int(d * px), int(h * px), s, seed)
        pan["top"] = L.top(int(w * px), int(d * px), s, seed)
    elif kind in ("roll", "rolls4"):
        pan["front"] = L.front(int(w * px * (1.35 if kind == "roll" else 1)), int(h * px * .86), s, seed)
        sw.update(body=(248, 248, 250), dark=(206, 204, 200), cap=(190, 160, 120))
    elif kind in ("jug", "spray", "squeeze"):
        fr = {"jug": (.8, .62), "spray": (.86, .5), "squeeze": (1.25, .5)}[kind]
        pan["front"] = L.front(int(w * fr[0] * px), int(h * fr[1] * px), s, seed)
    elif kind in ("bar", "slab"):
        pan["front"] = L.front(int(w * (.84 if kind == "bar" else 1) * px), int((d if kind == "slab" else d * 1.25) * px), s, seed)
        sw["metal"] = (206, 208, 214)
    else:
        pan["front"] = L.front(int(w * px), int(h * px), s, seed)
        sw["body"] = L.mix(a, (0, 0, 0), .12) if kind != "bread" else (196, 132, 70)
        sw["cap"] = L.mix(a, (0, 0, 0), .3)
    sheet, reg = pack(pan, sw)
    return v, shape, list(L.P[v][1]), sheet, reg


def one(v):
    if v in L.P:
        v, kind, dims, sheet, reg = food(v)
    else:
        import shop_covers as S
        v, kind, dims, sheet, reg = S.sheet(v, pack)
    sheet.save(os.path.join(TEX, v + ".png"), optimize=True)
    return v, dict(kind=kind, dims=dims, size=list(sheet.size), panels=reg)


def main(only):
    os.makedirs(TEX, exist_ok=True)
    names = list(L.P)
    try:
        import shop_covers as S
        names += S.ALL
    except ImportError:
        pass
    p = os.path.join(OUT, "sheets.json")
    data = json.load(open(p)) if os.path.exists(p) else {}
    with ProcessPoolExecutor(3) as ex:
        for v, d in ex.map(one, [n for n in names if not only or n in only]):
            data[v] = d
    data = {k: data[k] for k in names if k in data}
    json.dump(data, open(p, "w", newline="\n"), separators=(",", ":"))
    print(len(data), "sheets,", sum(d["size"][0] * d["size"][1] for d in data.values()) // 1024, "k pixels")


if __name__ == "__main__":
    main(sys.argv[1:])
