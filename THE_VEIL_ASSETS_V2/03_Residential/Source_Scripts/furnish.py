"""Furniture layouts per house plan.

Entries (house-local frame, rooms from plans.py):
  ("Model", ROOM, "wall", side, at)            floor item, back against wall side F/B/L/R, `at` = x (F/B) or z (L/R)
  ("Model", ROOM, "wall", side, at, extra)      extra: dict(off=+m from the wall, yaw=deg added)
  ("Model", ROOM, "c", (x, z), yaw_deg)         free-standing at an absolute point
  ("Model", ROOM, "mount", side, at, y)         wall-mounted (y = height above the room floor; default from the model)
  ("Model", ROOM, "on", index, (dx, dz), yaw)   sits on top of a previously placed item (index in this list, or the
                                                model name of the latest earlier piece of that kind in the room)
  ("Model", ROOM, "seat", "Table", deg)         a chair pushed up to the latest `Table` in the room, `deg` round it
  ("Model", ROOM, "over", "Sink")               wall piece centred above the latest `Sink` (follows it when it slides)

Every piece you open or stand at keeps its FRONT distance clear, and every bed keeps one long side free: a piece
that cannot have that slides along the walls until it can, or is left out. `check()` and `walk_check()` enforce it.
"""
import math

# metres kept free in front of a piece (doors, drawers, room to stand)
FRONT = {"Wardrobe": 0.75, "Dresser": 0.7, "Fridge": 0.8, "Stove": 0.8, "Counter": 0.75, "Toilet": 0.48, "BathSink": 0.6,
         "WashingMachine": 0.7, "Dryer": 0.7, "Bookshelf": 0.5, "Desk": 0.75, "StorageChest": 0.6, "Bathtub": 0.5,
         "ShowerStall": 0.55, "Workbench": 0.7, "Shelving": 0.6, "Nightstand": 0.3, "ShoeRack": 0.4, "Sofa": 0.35, "TV": 0.6}
BED_SIDE = 0.6
NO_BLOCK = ("Chair",)                           # chairs are pushed aside, they block nothing


def clear_rects(model, x, z, yaw, w, d):
    """Alternatives (any one is enough) of floor rects a piece needs free; [] when it needs none."""
    if any(q in model for q in NO_BLOCK) or "RES_TV_CRT_Small" in model:
        return []
    fx, fz = round(math.sin(yaw)), round(math.cos(yaw))
    if abs(math.sin(yaw) - fx) > 0.05 or abs(math.cos(yaw) - fz) > 0.05:
        return []
    ex, ez = (w / 2, d / 2) if fz else (d / 2, w / 2)
    if "RES_Bed_" in model:
        a, b = -d / 2 + 0.5, d / 2 - 0.2        # along the bed, from the pillow end
        out = []
        for s in (-1, 1):
            p, q = s * w / 2, s * (w / 2 + BED_SIDE)
            pts = [(x + fz * u + fx * v, z - fx * u + fz * v) for u in (p, q) for v in (a, b)]
            out.append((min(t[0] for t in pts), min(t[1] for t in pts), max(t[0] for t in pts), max(t[1] for t in pts)))
        return out
    need = next((v for k, v in FRONT.items() if "RES_" + k in model), None)
    if need is None:
        return []
    if fz:
        zz = sorted((z + fz * ez, z + fz * (ez + need)))
        return [(x - ex + 0.04, zz[0], x + ex - 0.04, zz[1])]
    xx = sorted((x + fx * ex, x + fx * (ex + need)))
    return [(xx[0], z - ez + 0.04, xx[1], z + ez - 0.04)]


def _hits(a, b, m=0.01):
    return min(a[2], b[2]) - max(a[0], b[0]) > m and min(a[3], b[3]) - max(a[1], b[1]) > m


def usable(o, others, room):
    """True when `o` (a placed instance) has its clearance inside its room and free of `others`."""
    alts = o.get("clear") or []
    if not alts:
        return True
    x0, z0, x1, z1 = room
    solid = [q["footprint"] for q in others if q is not o and q["footprint"] and abs(q["floor_y"] - o["floor_y"]) < 0.05
             and not any(k in q["model"] for k in NO_BLOCK)]
    return any(r[0] >= x0 + 0.04 and r[1] >= z0 + 0.04 and r[2] <= x1 - 0.04 and r[3] <= z1 - 0.04
               and not any(_hits(r, f) for f in solid) for r in alts)

SIDE_YAW = {"F": 0.0, "B": math.pi, "L": math.pi / 2, "R": -math.pi / 2}


def _wall_half(house, room, side, at):
    """0.1 for exterior walls, 0.06 for partitions."""
    for (r, s, axis, c, lo, hi) in house.ext_pieces:
        if r["id"] == room["id"] and s == side and lo - 0.01 <= at <= hi + 0.01:
            return 0.10
    return 0.06


def _door_zone_points(house):
    """Per floor height: sample points of door passages (0.9 m each side) and leaf swing arcs."""
    import numpy as np
    zones = []
    for dr in house.meta["doors"]:
        if dr["kind"] == "garage":
            n = np.array(dr["normal"])
            t = np.array([-n[1], n[0]])
            c0 = np.array([dr["center"][0], dr["center"][2]])
            pts = [c0 + t * s_ + n * a_ for s_ in np.linspace(-dr["w"] / 2, dr["w"] / 2, 7) for a_ in np.linspace(-2.5, 0.0, 8)]
            zones.append((0.0, pts))
            continue
        n = np.array(dr["normal"])
        t = np.array([-n[1], n[0]])
        c0 = np.array([dr["center"][0], dr["center"][2]])
        pts = [c0 + t * s_ + n * a_ for s_ in np.linspace(-dr["w"] / 2 + 0.05, dr["w"] / 2 - 0.05, 5) for a_ in np.linspace(-0.95, 0.95, 12)]
        if "hinge" in dr:
            hp = np.array(dr["hinge"])
            for ang in np.linspace(0, abs(dr["open_deg"]), 10):
                yaw = dr["yaw"] + math.radians(ang) * (1 if dr["open_deg"] > 0 else -1)
                v = np.array([math.cos(yaw), -math.sin(yaw)])
                for rr in (0.3, 0.6, dr["leaf"]):
                    pts.append(hp + v * rr)
        if dr.get("steps"):
            for a_ in np.linspace(0, dr["steps"]["run"] + 0.9, 8):
                for s_ in np.linspace(-dr["w"] / 2, dr["w"] / 2, 4):
                    pts.append(c0 + t * s_ + n * dr["steps"]["side"] * a_)
        zones.append((dr["center"][1], pts))
    return zones


def _stair_rects(house):
    """Stair footprints + approach/arrival zones, with the floor height they block."""
    out = []
    for s in house.meta["stairs"]:
        a, b, c, d = s["foot"]
        out.append((s["y_from"], (a - 0.05, b - 0.05, c + 0.05, d + 0.05)))
        ap = {"+z": (a, b - 1.0, c, b), "-z": (a, d, c, d + 1.0), "+x": (a - 1.0, b, a, d), "-x": (c, b, c + 1.0, d)}[s["dir"]]
        out.append((s["y_from"], ap))
        va, vb, vc, vd = s["void"]
        out.append((s["y_to"], (va - 0.3, vb - 0.3, vc + 0.3, vd + 0.3)))
        ar = {"+z": (a, d, c, d + 1.0), "-z": (a, b - 1.0, c, b), "+x": (c, b, c + 1.0, d), "-x": (a - 1.0, b, a, d)}[s["dir"]]
        out.append((s["y_to"], ar))
    return out


def place_all(house, layout, fmeta, report=None):
    """Place every entry; a piece that collides slides along its wall (or spirals outward if free-standing)
    until it clears walls, other furniture, door passages/swings and stair zones. Returns instances:
    dict(model, x, y, z, yaw, room, footprint=(x0,z0,x1,z1) or None, top_y)."""
    rooms = {r["id"]: r for r in house.p["rooms"]}
    zones = _door_zone_points(house)
    stairs = _stair_rects(house)
    stair_solid = [(s["y_from"], tuple(s["foot"])) for s in house.meta["stairs"]] + [(s["y_to"], tuple(s["void"])) for s in house.meta["stairs"]]
    out = []
    report = report if report is not None else []

    def fp_of(pos, yaw, w, d):
        c, s_ = abs(math.cos(yaw)), abs(math.sin(yaw))
        ex, ez = (w * c + d * s_) / 2, (w * s_ + d * c) / 2
        return (pos[0] - ex, pos[1] - ez, pos[0] + ex, pos[1] + ez)

    def ok(fp, r, fy, model, pose=None):
        a, b, c, d = fp
        x0, z0, x1, z1 = r.get("walk", r["rect"])
        if a < x0 + 0.05 or b < z0 + 0.05 or c > x1 - 0.05 or d > z1 - 0.05:
            return False
        for o in out:
            if o["footprint"] and abs(o["floor_y"] - fy) < 0.05:
                e, f, g, h = o["footprint"]
                if min(c, g) - max(a, e) > 0.02 and min(d, h) - max(b, f) > 0.02:
                    return False
        for (zy, pts) in zones:
            if abs(zy - fy) > 0.7:
                continue
            for p in pts:
                if a - 0.05 < p[0] < c + 0.05 and b - 0.05 < p[1] < d + 0.05:
                    return False
        for (sy, (e, f, g, h)) in stairs:
            if abs(sy - fy) < 0.05 and min(c, g) - max(a, e) > 0 and min(d, h) - max(b, f) > 0:
                return False
        if pose is not None:                       # usable itself, and it leaves everything already there usable
            me = dict(model=model, footprint=fp, floor_y=fy, clear=clear_rects(model, *pose))
            if not usable(me, out + solids(fy), r.get("walk", r["rect"])):
                return False
            if not any(k in model for k in NO_BLOCK):
                for o in out:
                    if o["room"] == r["id"] and o.get("clear") and not usable(o, out + [me] + solids(fy), rooms[o["room"]].get("walk", r["rect"])):
                        return False
        return True

    def solids(fy):                                # stair flights / stairwells count as walls for clearances
        return [dict(model="stair", footprint=q, floor_y=fy) for (sy, q) in stair_solid if abs(sy - fy) < 0.05]

    FALLBACK = {"RES_Sofa_Plaid": "RES_Sofa_Loveseat_Leather", "RES_Bathtub": "RES_ShowerStall",
                "RES_Bed_Double": "RES_Bed_Single", "RES_Bed_Double_Unmade": "RES_Bed_Single", "RES_Counter_Base_1.2": "RES_Counter_Base_0.6",
                "RES_Wardrobe": "RES_Dresser", "RES_Dresser_Mirror": "RES_Dresser", "RES_TV_CRT_Console": "RES_TV_CRT_Small",
                "RES_Bookshelf_Tall": "RES_Bookshelf_Low", "RES_Workbench": "RES_Shelving_Metal", "RES_DiningTable_Rect": "RES_DiningTable_Round"}
    expanded = []
    for e in layout:
        expanded.append(e)
    for e in expanded:
        if e[2] in ("seat", "over"):
            res = _place_with(e, out, rooms, house, fmeta, ok, fp_of)
            if res is None:
                report.append(f"dropped {e[0]} in {e[1]}")
            else:
                res["_idx"] = None
                out.append(res)
            continue
        if e[2] == "on" and isinstance(e[3], str):
            e = e[:3] + (max((i for i, x in enumerate(layout) if x[0] == e[3] and x[1] == e[1]), default=len(layout)),) + e[4:]
        res = _place_one(e, layout, out, rooms, house, fmeta, ok, fp_of, report)
        tried = [e[0]]
        while res is None and e[2] in ("wall", "c") and FALLBACK.get(e[0]) and FALLBACK[e[0]] not in tried:
            e = (FALLBACK[e[0]],) + tuple(e[1:])
            tried.append(e[0])
            res = _place_one(e, layout, out, rooms, house, fmeta, ok, fp_of, report, quiet=True, idx=layout.index(expanded[expanded.index(e)]) if False else None)
            if res is not None:
                report.append(f"substituted {tried[0]} -> {e[0]} in {e[1]}")
        if res is None:
            report.append(f"dropped {tried[0]} in {e[1]}")
            continue
        res["_idx"] = next((n for n, x in enumerate(layout) if x[1:] == e[1:]), None)
        w_, d_, _ = fmeta[res["model"]]["size"]
        res["clear"] = clear_rects(res["model"], res["x"], res["z"], res["yaw"], w_, d_) if res["footprint"] else []
        out.append(res)
    return out


def _wall_free(house, r, side, at, w, y, h, meta, out, pos):
    """A wall piece must hang on bare wall: no window, doorway, corner or other wall piece behind it."""
    x0, z0, x1, z1 = r["rect"]
    lo, hi = (x0, x1) if side in "FB" else (z0, z1)
    if at - w / 2 < lo + 0.12 or at + w / 2 > hi - 0.12:
        return False
    c = {"F": z0, "B": z1, "L": x0, "R": x1}[side]
    for d in house.meta["doors"] + house.meta["windows"]:
        if "center" not in d:
            continue
        q = d["center"]
        across, along = (q[2], q[0]) if side in "FB" else (q[0], q[2])
        if abs(across - c) < 0.2 and abs(q[1] - r_floor(house, r)) < 2.4 and abs(along - at) < (w + d["w"]) / 2 + 0.14:
            return False
    for o in out:
        if o["mount"] and o["room"] == r["id"] and math.hypot(o["x"] - pos[0], o["z"] - pos[1]) < w / 2 + 0.35:
            return False
    return True


def r_floor(house, r):
    return house.floor_y(r)


def _place_with(e, out, rooms, house, fmeta, ok, fp_of):
    """Pieces that belong to another one: chairs at a table / desk ("seat"), mirrors above a sink ("over")."""
    model, rid, mode, want = e[:4]
    base = next((o for o in reversed(out) if o["room"] == rid and want in o["model"]), None)
    if base is None:
        return None
    w, d, h = fmeta[model]["size"]
    bw, bd, _ = fmeta[base["model"]]["size"]
    fy = house.floor_y(rooms[rid])
    by = base["yaw"]
    if mode == "over":
        y = fy + (e[4] if len(e) > 4 else fmeta[model].get("mount_y", 1.5))
        back = -bd / 2 - 0.013 + d / 2
        return dict(model=model, x=base["x"] + math.sin(by) * back, y=y, z=base["z"] + math.cos(by) * back, yaw=by, room=rid,
                    footprint=None, floor_y=fy, top_y=y + h, mount=True, on=False)
    a = math.radians(e[4])
    reach = abs(math.sin(a)) * bw / 2 + abs(math.cos(a)) * bd / 2 + 0.2
    if "Desk" in want:
        reach = bd / 2 + 0.3
    side = e[5] if len(e) > 5 else 0.0             # along the table edge
    ox, oz = math.sin(a) * reach + math.cos(a) * side, math.cos(a) * reach - math.sin(a) * side
    x = base["x"] + math.cos(by) * ox + math.sin(by) * oz
    z = base["z"] - math.sin(by) * ox + math.cos(by) * oz
    yaw = by + a + math.pi
    fp = fp_of((x, z), yaw, w, d)
    base_fp, base["footprint"] = base["footprint"], None
    fine = ok(fp, rooms[rid], fy, model)
    base["footprint"] = base_fp
    if not fine:
        return None
    return dict(model=model, x=float(x), y=float(fy), z=float(z), yaw=float(yaw), room=rid, footprint=fp, floor_y=fy, top_y=fy + h,
                mount=False, on=False, clear=[])


def _place_one(e, layout, out, rooms, house, fmeta, ok, fp_of, report, quiet=False, idx=None):
    if True:
        model, rid, mode = e[0], e[1], e[2]
        r = rooms[rid]
        fy = house.floor_y(r)
        w, d, h = fmeta[model]["size"]
        x0, z0, x1, z1 = r["rect"]
        meta = fmeta[model]
        floor_item = mode in ("wall", "c") and not meta.get("floor_layer")
        if mode in ("wall", "mount"):
            side, at = e[3], e[4]
            extra = e[5] if len(e) > 5 and isinstance(e[5], dict) else {}
            yaw = SIDE_YAW[side] + math.radians(extra.get("yaw", 0.0))
            wh = _wall_half(house, r, side, at)
            off = (wh + d / 2 + 0.002) if mode == "mount" else (wh + d / 2 + 0.015 + extra.get("off", 0.0))
            y = fy
            if mode == "mount":
                my = e[5] if len(e) > 5 and not isinstance(e[5], dict) else meta.get("mount_y", 1.5)
                y = fy + my
            placed = None
            sides = [side] + ([q for q in "FBLR" if q != side] if floor_item else [])
            for side in sides:
              yaw = SIDE_YAW[side] + math.radians(extra.get("yaw", 0.0))
              wh = _wall_half(house, r, side, at)
              off = (wh + d / 2 + 0.002) if mode == "mount" else (wh + d / 2 + 0.015 + extra.get("off", 0.0))
              span = (x0, x1) if side in "FB" else (z0, z1)
              at0 = at if side == e[3] else (span[0] + span[1]) / 2
              for k in [0] + [s_ * q for q in range(1, 41) for s_ in (1, -1)]:
                a2 = at0 + 0.1 * k
                if not (span[0] <= a2 <= span[1]):
                    continue
                pos = {"F": (a2, z0 + off), "B": (a2, z1 - off), "L": (x0 + off, a2), "R": (x1 - off, a2)}[side]
                if mode == "mount" and "Curtains" not in model and not _wall_free(house, r, side, a2, w, y, h, meta, out, pos):
                    continue
                if not floor_item or ok(fp_of(pos, yaw, w, d), r, fy, model, (pos[0], pos[1], yaw, w, d)):
                    placed = pos
                    break
              if placed is not None:
                break
            if placed is None:
                return None
            if side != e[3]:
                report.append(f"moved {model} in {rid} to wall {side}")
            pos = placed
        elif mode == "c":
            base, yaw, y = e[3], math.radians(e[4] if len(e) > 4 else 0.0), fy
            placed = None
            cands = [(0.0, 0.0)] + [(rr * math.cos(t), rr * math.sin(t)) for rr in (0.15, 0.3, 0.45, 0.6, 0.8, 1.0, 1.25, 1.5, 1.8, 2.2)
                                    for t in [k * math.pi / 6 for k in range(12)]]
            for (dx, dz) in cands:
                pos = (base[0] + dx, base[1] + dz)
                if not floor_item or ok(fp_of(pos, yaw, w, d), r, fy, model, (pos[0], pos[1], yaw, w, d)):
                    placed = pos
                    break
            if placed is None:
                return None
            if placed != tuple(base):
                report.append(f"moved {model} in {rid} by {math.hypot(placed[0] - base[0], placed[1] - base[1]):.2f} m")
            pos = placed
        elif mode == "on":
            idx = e[3]
            if e[3] >= len(layout) or not any(o.get("_idx") == e[3] for o in out):
                report.append(f"dropped {model} (its base item #{e[3]} was dropped)")
                return None
            base = [o for o in out if o.get("_idx") == e[3]][0]
            dx, dz = e[4]
            c, s_ = math.cos(base["yaw"]), math.sin(base["yaw"])
            pos = (base["x"] + c * dx + s_ * dz, base["z"] - s_ * dx + c * dz)
            yaw = base["yaw"] + math.radians(e[5] if len(e) > 5 else 0.0)
            y = base["top_y"]
        else:
            raise ValueError(mode)
        top = meta.get("surface_y")
        return dict(model=model, x=float(pos[0]), y=float(y), z=float(pos[1]), yaw=float(yaw), room=rid,
                    footprint=fp_of(pos, yaw, w, d) if floor_item else None, floor_y=fy,
                    top_y=float(y + (top if top else h)), mount=mode == "mount", on=mode == "on")
    return out


from layouts import L  # noqa: E402  (the room-by-room furniture lists)


# ---------------------------------------------------------------------------
def check(house, inst, fmeta):
    """Static furniture checks: inside its room, no overlaps, door passages and swing arcs clear."""
    import numpy as np
    issues = []
    rooms = {r["id"]: r for r in house.p["rooms"]}
    fl = [i for i in inst if i["footprint"]]
    for i in fl:
        r = rooms[i["room"]]["rect"]
        a, b, c, d = i["footprint"]
        if a < r[0] + 0.04 or b < r[1] + 0.04 or c > r[2] - 0.04 or d > r[3] - 0.04:
            issues.append(f"{i['model']} in {i['room']} pokes through a wall {tuple(round(v, 2) for v in i['footprint'])}")
    for k, i in enumerate(fl):
        for j in fl[k + 1:]:
            if i["room"] != j["room"] or abs(i["floor_y"] - j["floor_y"]) > 0.05:
                continue
            a, b, c, d = i["footprint"]
            e, f, g, h = j["footprint"]
            ox, oz = min(c, g) - max(a, e), min(d, h) - max(b, f)
            if ox > 0.03 and oz > 0.03 and not (fmeta[i["model"]].get("chairs") or fmeta[j["model"]].get("chairs")):
                issues.append(f"{i['model']} overlaps {j['model']} in {i['room']}")
    st = [dict(model="stair", footprint=tuple(s[k]), floor_y=s[y]) for s in house.meta["stairs"] for k, y in (("foot", "y_from"), ("void", "y_to"))]
    for i in fl:
        if not usable(i, fl + st, rooms[i["room"]].get("walk", rooms[i["room"]]["rect"])):
            issues.append(f"{i['model']} in {i['room']} cannot be used (no room in front / beside it)")
    issues += walk_check(house, fl, st)
    for dr in house.meta["doors"]:
        if dr["kind"] == "garage":
            continue
        n = np.array(dr["normal"])
        t = np.array([-n[1], n[0]])
        c0 = np.array([dr["center"][0], dr["center"][2]])
        pts = []
        for s_ in np.linspace(-dr["w"] / 2 + 0.1, dr["w"] / 2 - 0.1, 5):     # passage 0.9 m each side of the opening
            for a_ in np.linspace(-0.9, 0.9, 10):
                pts.append(c0 + t * s_ + n * a_)
        if "hinge" in dr:                                                 # swing arc of the leaf
            hp = np.array(dr["hinge"])
            for ang in np.linspace(0, abs(dr["open_deg"]), 10):
                yaw = dr["yaw"] + math.radians(ang) * (1 if dr["open_deg"] > 0 else -1)
                v = np.array([math.cos(yaw), -math.sin(yaw)])
                for rr in (0.4, dr["leaf"] - 0.05):
                    pts.append(hp + v * rr)
        for i in fl:
            if abs(i["floor_y"] - dr["center"][1]) > 0.7:
                continue
            a, b, c, d = i["footprint"]
            if any(a < p[0] < c and b < p[1] < d for p in pts):
                issues.append(f"{i['model']} in {i['room']} blocks {dr['name']}")
    return issues


HALL_MIN = 1.45                                 # wall centre to wall centre


def walk_check(house, fl, st, radius=0.36, cell=0.05):
    """Halls are wide enough, and in every room a person (0.72 m wide) can walk from each door to every other door and
    to the front of every piece that is used."""
    import numpy as np
    from scipy import ndimage
    issues = []
    for r in house.p["rooms"]:
        x0, z0, x1, z1 = r.get("walk", r["rect"])
        if r["type"] == "hall" and min(x1 - x0, z1 - z0) < HALL_MIN:
            issues.append(f"hall {r['id']} is only {min(x1 - x0, z1 - z0):.2f} m wide")
        if r["type"] == "attic":
            continue
        fy = house.floor_y(r)
        X, Z = np.meshgrid(np.arange(x0 + 0.06, x1 - 0.05, cell), np.arange(z0 + 0.06, z1 - 0.05, cell))
        occ = np.zeros(X.shape, bool)
        for o in fl + st:
            if abs(o["floor_y"] - fy) < 0.05 and "DeskChair" not in o["model"]:            # dining chairs are part of the furnishing: they do block
                a, b, c, d = o["footprint"]
                occ |= (X > a) & (X < c) & (Z > b) & (Z < d)
        for d in house.meta["doors"]:                                      # an open door leaf stands in the room it opens into
            if "hinge" in d and abs(d["center"][1] - fy) < 0.3 and r["type"] != "bathroom":     # (a bathroom's is closed behind you)
                yaw = d["yaw"] + math.radians(d["open_deg"])
                for q in np.arange(0.1, d["leaf"], cell / 2):
                    occ |= np.hypot(X - d["hinge"][0] - math.cos(yaw) * q, Z - d["hinge"][1] + math.sin(yaw) * q) < 0.04
        dist = ndimage.distance_transform_edt(np.pad(~occ, 1))[1:-1, 1:-1] * cell
        lab, _ = ndimage.label(dist >= radius)

        def comps(px, pz, reach):
            m = (np.hypot(X - px, Z - pz) < reach) & (lab > 0)
            return set(np.unique(lab[m]))
        targets = []
        for d in house.meta["doors"]:
            cx, cy, cz = d["center"]
            if d["kind"] != "garage" and abs(cy - fy) < 0.9 and x0 - 0.2 < cx < x1 + 0.2 and z0 - 0.2 < cz < z1 + 0.2:
                targets.append((d["name"], comps(cx, cz, 0.6)))
        for o in fl:
            if o["room"] == r["id"] and o.get("clear") and not any(k in o["model"] for k in ("Sofa", "ShoeRack")):
                got = set()
                for q in o["clear"]:
                    got |= comps((q[0] + q[2]) / 2, (q[1] + q[3]) / 2, 0.85 if "Nightstand" in o["model"] else 0.55)
                targets.append((o["model"], got))
        main = targets[0][1] if targets else set()
        for n, c in targets:
            if not (c & main):
                issues.append(f"{n} in {r['id']} cannot be reached on foot")
    return issues


# Curtains are 1.9 m drops hung from the floor line by default, so on most windows the rod sat below the window head
# and the cloth pooled on the floor. Hang each one 8 cm above the head of the window it dresses.
def _hang_curtains():
    import plans
    for key, lay in L.items():
        wins = plans.PLANS[key].get("windows", [])
        for i, e in enumerate(lay):
            if e[2] != "mount" or not e[0].startswith("RES_Curtains"):
                continue
            w = next((w for w in wins if w["room"] == e[1] and w["side"] == e[3] and abs(w["at"] - e[4]) < 0.3), None)
            if w is not None:
                lay[i] = e[:5] + (round(max(0.0, w["sill"] + w["h"] + 0.08 - 1.9), 3),)


_hang_curtains()

