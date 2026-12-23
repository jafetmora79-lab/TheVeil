"""THE VEIL - do products on the shop shelves cut into each other, or into the shelves? (oriented boxes, separating axes)
   python3 game/tools/check_shop_shelves.py"""
import json, math, os, sys
sys.dont_write_bytecode = True
import numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
V2 = os.path.join(R, "THE_VEIL_ASSETS_V2", "04_Commercial")
lay = json.load(open(os.path.join(V2, "Merchandise", "MERCH_LAYOUT.json")))
man = json.load(open(os.path.join(V2, "Documentation", "COMMERCIAL_MANIFEST.json")))
sheets = json.load(open(os.path.join(R, "game", "prototypes", "shop_products", "sheets.json")))
TOL = 0.002                       # (a loaf gives a little)


def ry(a): c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rx(a): c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def obb(v, r):
    w, h, d = sheets[v]["dims"]
    B = ry(r[3]) @ rx(r[4])
    return np.array(r[:3]) + B @ np.array([0, h / 2, 0]), B, np.array([w, h, d]) / 2


def depth(a, b):
    """how deep two boxes cut into each other (0 = apart)"""
    (ca, A, ea), (cb, B, eb) = a, b
    ax = [A[:, i] for i in range(3)] + [B[:, i] for i in range(3)] + [np.cross(A[:, i], B[:, j]) for i in range(3) for j in range(3)]
    best = 9.0
    for n in ax:
        l = np.linalg.norm(n)
        if l < 1e-4:
            continue
        n = n / l
        o = (np.abs(A.T @ n) @ ea) + (np.abs(B.T @ n) @ eb) - abs((cb - ca) @ n)
        if o <= 0:
            return 0.0
        best = min(best, o)
    return best


def panels(key):
    """the boards of the video shop's shelves (com_fixtures.py: wall_shelf / game_rack)"""
    out = []
    for i in [l for l in man["locations"] if l["id"] == key][0]["fixtures"]:
        m, bx = i["model"], []
        if m.startswith("COM_GameWallShelf"):
            bx = [((-1, .12, -.175), (1, 2.1, -.135))] + [((s - .03, 0, -.175), (s + .03, 2.1, .175)) for s in (-1, 1)] + [((-.97, .12 + .38 * k - .03, -.135), (.97, .12 + .38 * k, .175)) for k in range(1, 5)]
        elif m.startswith("COM_GameRack"):
            bx = [((-.9, .15, -.05), (.9, 1.35, .05))] + [((s - .03, 0, -.45), (s + .03, 1.35, .45)) for s in (-.9, .9)]
            for sd in (1, -1):
                for k in range(4):
                    z = sd * (.4 - k * .07); y = .15 + k * .29
                    bx.append(((-.87, y - .02, min(.05 * sd, z)), (.87, y, max(.05 * sd, z))))
        a = math.radians(i["yaw_deg"])
        for lo, hi in bx:
            lo, hi = np.array(lo), np.array(hi)
            out.append((m, (np.array([i["x"], .04, i["z"]]) + ry(a) @ ((lo + hi) / 2), ry(a), (hi - lo) / 2)))
    return out


bad_total = 0
for key, L in lay.items():
    items = [(v, obb(v, r)) for v, rs in L["static"].items() for r in rs] + [(g["variant"], obb(g["variant"], r)) for g in L["groups"] for r in g["inst"]]
    grid, bad, deep = {}, 0, []
    for n, (v, b) in enumerate(items):
        grid.setdefault(tuple(np.floor(b[0] / .5).astype(int)), []).append(n)
    for n, (v, b) in enumerate(items):
        c = np.floor(b[0] / .5).astype(int)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    for m in grid.get((c[0] + dx, c[1] + dy, c[2] + dz), ()):
                        if m > n and np.linalg.norm(items[m][1][0] - b[0]) < np.linalg.norm(items[m][1][2]) + np.linalg.norm(b[2]):
                            q = depth(b, items[m][1])
                            if q > TOL:
                                bad += 1; deep.append((round(q * 1000, 1), v, items[m][0], [round(float(t), 2) for t in b[0]]))
    for m, p in panels(key):
        for v, b in items:
            if np.linalg.norm(p[0] - b[0]) < np.linalg.norm(p[2]) + .2:
                q = depth(p, b)
                if q > TOL:
                    bad += 1; deep.append((round(q * 1000, 1), v, m, [round(float(t), 2) for t in b[0]]))
    deep.sort(reverse=True)
    print(key, len(items), "products,", bad, "cut into something (mm, product, into, where):", deep[:12])
    bad_total += bad
print("RESULT", "PASS" if not bad_total else "FAIL")
sys.exit(1 if bad_total else 0)
