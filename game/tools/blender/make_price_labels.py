"""THE VEIL - the shelf price labels of both shops: one card per product (name, price, stock number, barcode).
   python3 game/tools/blender/make_price_labels.py
Writes game/prototypes/shop_products/tex/_labels.png + labels.json {product: [x, y, w, h] in the sheet} and repaints the pack atlas' old "99" strip as a plain label rail.
Where each label hangs: "labels" in MERCH_LAYOUT.json (game/tools/restock_shops.py). Shown by game/world/store_merch.gd."""
import json, os, random, sys
sys.dont_write_bytecode = True
from PIL import Image, ImageDraw
from art_kit import font
R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
OUT = os.path.join(R, "game", "prototypes", "shop_products")
CW, CH, SS = 168, 64, 4                      # 6.6 x 2.5 cm
lay = json.load(open(os.path.join(R, "THE_VEIL_ASSETS_V2", "04_Commercial", "Merchandise", "MERCH_LAYOUT.json")))
names = json.load(open(os.path.join(OUT, "names.json")))
GAMES = {"game_hollowhill": 39.99, "game_starforge": 49.99, "game_duskrider": 39.99, "game_kartrally": 49.99, "game_skyknight": 49.99, "game_monstermaze": 19.99, "game_puckblast": 29.99,
         "game_robofist": 39.99, "game_deepreef": 29.99, "game_ninjarun": 24.99, "game_farmdays": 34.99, "game_zerolap": 49.99, "game_pixelpilot": 14.99, "game_gravehour": 39.99, "game_blockbay": 19.99}
FILMS = {"movie_starwake": 17.99, "movie_hardbrake": 14.99, "movie_irondock": 12.99, "movie_summerdad": 9.99, "movie_twins": 9.99, "movie_lastclue": 14.99, "movie_fogharbor": 12.99, "movie_nighttide": 17.99,
         "movie_redattic": 14.99, "movie_orbit9": 17.99}
KINDS = [("can_coffee", 4.99, 5.49), ("can_dogfood", .89, 1.19), ("can_tuna", .99, 1.29), ("can_", .79, 1.49), ("bottle_", .99, 1.59), ("soda_", .69, .99), ("candy_", .65, .89), ("choc_", .79, 1.09),
         ("bag_dogfood", 7.99, 8.99), ("bag_rice", 1.79, 2.99), ("bag_beans", 1.19, 1.69), ("bag_chips", 1.99, 2.79), ("bag_tortilla", 1.99, 2.79), ("bag_", 1.89, 2.79), ("box_cereal", 2.99, 3.99),
         ("box_tissue", 1.29, 1.59), ("box_", 1.59, 2.99), ("roll_tp", 3.49, 4.49), ("roll_", 1.29, 1.99), ("jug_detergent", 5.99, 7.49), ("jug_", 1.99, 3.29), ("spray_", 2.49, 3.29), ("jar_", 1.99, 3.29),
         ("btl_", 1.49, 3.49)]


def price(v):
    if v in GAMES or v in FILMS:
        return GAMES.get(v) or FILMS[v]
    r = random.Random(v)
    lo, hi = next(((a, b) for k, a, b in KINDS if v.startswith(k)), (1.49, 2.99))
    c = round(r.uniform(lo, hi) * 100)
    return (c - c % 10 + 9) / 100


def fit(d, s, f, size, w):
    while size > 8 and d.textlength(s, font=font(f, size)) > w:
        size -= 1
    return font(f, size)


def card(v):
    im = Image.new("RGB", (CW * SS, CH * SS), (238, 235, 224))
    d = ImageDraw.Draw(im)
    r = random.Random("n" + v)
    shop = v.startswith(("game_", "movie_"))
    band = ((38, 52, 104) if v.startswith("game_") else (122, 30, 34)) if shop else (36, 92, 66)
    d.rectangle([0, 0, CW * SS, 20 * SS], fill=band)
    nm = names.get(v, v.replace("_", " ").title()).upper()
    d.text((6 * SS, 10 * SS), nm, font=fit(d, nm, "oswald", 17 * SS, (CW - 12) * SS), fill=(248, 246, 236), anchor="lm")
    p = "%.2f" % price(v)
    dol, cen = p.split(".")
    f1, f2, f3 = font("anton", 36 * SS), font("anton", 18 * SS), font("anton", 17 * SS)
    x = 6 * SS
    if price(v) >= 1:
        d.text((x, 25 * SS), "$", font=f3, fill=(20, 20, 22), anchor="lt"); x += d.textlength("$", font=f3) + SS
        d.text((x, 60 * SS), dol, font=f1, fill=(20, 20, 22), anchor="ls"); x += d.textlength(dol, font=f1) + 1.5 * SS
        d.text((x, 25 * SS), cen, font=f2, fill=(20, 20, 22), anchor="lt")
    else:
        d.text((x, 60 * SS), cen, font=f1, fill=(20, 20, 22), anchor="ls"); x += d.textlength(cen, font=f1) + SS
        d.text((x, 25 * SS), "\u00a2", font=f3, fill=(20, 20, 22), anchor="lt")
    x0 = 96
    bx = x0
    while bx < CW - 8:                                            # barcode
        w = r.choice((1, 1, 2, 3))
        d.rectangle([bx * SS, 26 * SS, (bx + w) * SS - 1, 46 * SS], fill=(24, 24, 26))
        bx += w + r.choice((1, 1, 2))
    d.text((x0 * SS, 49 * SS), "%05d %05d" % (r.randrange(99999), r.randrange(99999)), font=font("oswald", 11 * SS), fill=(70, 70, 72), anchor="lt")
    d.rectangle([0, 0, CW * SS - 1, CH * SS - 1], outline=(168, 164, 150), width=SS)
    return im.resize((CW, CH), Image.LANCZOS)


vs = sorted({q[0] for l in lay.values() for q in l["labels"]})
cols = 6
rows = -(-len(vs) // cols)
sheet = Image.new("RGB", (cols * CW, rows * CH), (238, 235, 224))
cells = {}
for i, v in enumerate(vs):
    x, y = i % cols * CW, i // cols * CH
    sheet.paste(card(v), (x, y))
    cells[v] = [x, y, CW, CH]
sheet.save(os.path.join(OUT, "tex", "_labels.png"))
json.dump({"size": list(sheet.size), "cells": cells, "price": {v: price(v) for v in vs}}, open(os.path.join(OUT, "labels.json"), "w", newline="\n"), separators=(",", ":"))
# the pack's own strip ("99" four times, stretched along every shelf): a plain rail, the labels hang on it
ap = os.path.join(R, "THE_VEIL_ASSETS_V2", "04_Commercial", "Textures", "T_Com4_Atlas.png")
at = Image.open(ap)
cell = [416, 300, 64, 8]                    # "pricetags" in com_atlas.py
for j in range(cell[3]):
    c = (92, 94, 96) if j in (0, cell[3] - 1) else (176, 174, 164) if j == 1 else (150, 149, 142)
    for i in range(cell[2]):
        at.putpixel((cell[0] + i, cell[1] + j), c + (255,) if at.mode == "RGBA" else c)
at.save(ap)
print(len(vs), "labels", sheet.size)
