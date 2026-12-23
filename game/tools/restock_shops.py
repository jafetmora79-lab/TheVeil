"""THE VEIL - lays the products out on the shelves again (supermarket + video shop) after a change to the plan in com_merch.py (GONDOLA_PLAN ...), without rebuilding the pack:
   python game/tools/restock_shops.py        writes THE_VEIL_ASSETS_V2/04_Commercial/Merchandise/MERCH_LAYOUT.json
Also checks that every product fits under the shelf above it and names every product (game/prototypes/shop_products/names.json)."""
import json, math, os, sys
sys.dont_write_bytecode = True
R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
V2 = os.path.join(R, "THE_VEIL_ASSETS_V2")
for p in ("02_Town/Source_Scripts", "Source_Scripts", "03_Residential/Source_Scripts", "04_Commercial/Source_Scripts"):
    sys.path.insert(0, os.path.join(V2, p))
sys.path.insert(0, os.path.join(R, "game", "tools", "blender"))
import com_merch as cm

man = json.load(open(os.path.join(V2, "04_Commercial", "Documentation", "COMMERCIAL_MANIFEST.json")))
tris = json.load(open(os.path.join(R, "game", "prototypes", "shop_products", "tris.json")))
out = {}
for key, fn in (("supermarket", cm.supermarket), ("video_game_store", cm.game_shop)):
    loc = [l for l in man["locations"] if l["id"] == key][0]
    inst = [dict(model=i["model"], x=i["x"], y=0.04, z=i["z"], yaw=math.radians(i["yaw_deg"])) for i in loc["fixtures"]]
    out[key] = cm.layout_dict(fn(inst))
    t = sum(len(v) * tris[k] for k, v in out[key]["static"].items()) + sum(len(g["inst"]) * tris[g["variant"]] for g in out[key]["groups"])
    print(key, out[key]["counts"], "%d k triangles" % (t / 1000))
high = [(i, side, f, v) for i, sides in cm.GONDOLA_PLAN.items() for side, lv in sides.items() for f in lv for v in cm._fam(f) if cm.dims(v)[1] > 0.37 or cm.dims(v)[2] * 2 + 0.01 > 0.45]
print("TOO BIG FOR THE SHELF", high) if high else print("everything fits its shelf")
json.dump(out, open(os.path.join(V2, "04_Commercial", "Merchandise", "MERCH_LAYOUT.json"), "w", newline="\n"), indent=0, separators=(",", ":"))
import shop_labels as L, shop_covers as S
names = json.load(open(os.path.join(R, "game", "prototypes", "food", "names.json")))
for v, p in L.P.items():
    names.setdefault(v, (str(p[2]) + " " + str(p[3])).title().replace("'S", "'s"))
for v, s in list(S.G.items()) + list(S.M.items()):
    names[v] = (s[1] + " " + s[2]).strip().title()
json.dump(names, open(os.path.join(R, "game", "prototypes", "shop_products", "names.json"), "w", newline="\n"), indent=1)
sys.exit(1 if high else 0)
