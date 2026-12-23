#!/usr/bin/env python3
"""THE VEIL - put the current Pack 03 houses back on their lots after a change to plans.py / layouts.py.

    python3 THE_VEIL_ASSETS_V2/03_Residential/Source_Scripts/build_residential.py     # 1. models
    python3 game/tools/refit_houses.py                                               # 2. this script
    godot --headless --path . --import ; build_destroyed_houses.gd                   # 3. wrecked versions

build_world.py regenerates the whole town and would throw away later hand edits; this only updates, in place:
  game/world/Greyhaven_Houses.tscn       transform / variant of each house (mirror and position kept wherever they fit)
  game/world/world_data.json             house origins (the map uses them)
  game/world/generated/RES_LotConnections_Game.glb   walkways and garage aprons
  game/data/scavenge_houses.json         furniture placements of the searchable houses, taken from the same layouts
A house that does not fit its lot stops the script: give that lot another design in CHANGE.
"""
import json
import math
import os
import re
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import build_world as bw  # noqa: E402
import placement as pl  # noqa: E402
import plans  # noqa: E402
import build_residential as BR  # noqa: E402

# lots whose former design no longer fits: zone -> (design, colourway, mirrored)
CHANGE = {"HOUSE_22": ("Bungalow", None, True), "EXT_HOUSE_14": ("TwoStorey", None, True),
          "EXT_HOUSE_23": ("Cottage", "B", True), "EXT_HOUSE_40": ("Cottage", None, False)}
# moved by hand onto free ground beside their lot (November audit): left where they are
FREE = ("EXT_HOUSE_24", "EXT_HOUSE_25")

HOUSES = os.path.join(ROOT, "game/world/Greyhaven_Houses.tscn")
DATA = os.path.join(ROOT, "game/world/world_data.json")
SCAV = os.path.join(ROOT, "game/data/scavenge_houses.json")
HV = "res://THE_VEIL_ASSETS_V2/03_Residential/House_Variants/"
NODE = re.compile(r'\[node name="(\w+)" parent="Houses" instance=ExtResource\("([^"]+)"\)\]\ntransform = Transform3D\(([^)]*)\)\n'
                  r'metadata/zone_id = "\w+"\nmetadata/variant = "(\w+)"')


class _Stop(Exception):
    pass


def town_layout():
    """The lots and everything standing on them, as build_world works them out (it stops before writing the town)."""
    out = bw.OUT
    tmp = tempfile.mkdtemp()
    os.makedirs(os.path.join(tmp, "generated"))
    bw.WORLD, bw.OUT = tmp, os.path.join(tmp, "generated")
    got, orig = {}, pl.solve

    def grab(lay=None):
        if len(lay["zones"]) > 20:
            got["l"] = lay
            raise _Stop
        return orig(lay)
    pl.solve = grab
    try:
        bw.main()
    except _Stop:
        pass
    pl.solve = orig
    return got["l"], out


def parse(variant):
    if variant in ("Player_Home", "RES_Player_Home", "RES_PlayerHome"):
        return "PlayerHome", None, False
    names = {p["name"]: k for k, p in plans.PLANS.items()}
    mirror = variant.endswith("_Mirror")
    v = variant[:-7] if mirror else variant
    cw = None
    if v not in names:
        v, cw = v.rsplit("_", 1)
    return names[v], cw, mirror


def main():
    lay, out_dir = town_layout()
    zones = {z["id"]: z for z in lay["zones"]}
    txt = open(HOUSES).read()
    ext = dict(re.findall(r'path="([^"]+)" id="([^"]+)"', txt))
    fits, bad, origins, variants = [], [], {}, {}
    for zid, _, tr, variant in NODE.findall(txt):
        f = [float(v) for v in tr.split(",")]
        x, z = f[9], f[11]
        key, cw, mirror = parse(variant)
        variants[zid] = variant
        if zid in FREE:
            continue
        if zid in CHANGE:
            key, cw, mirror = CHANGE[zid]
        fr = pl.zone_frame(zones[zid])
        obst, drive = pl.zone_obstacles(lay, zones[zid], fr), pl.driveway_local(lay, zones[zid], fr)
        s0 = pl.to_local(fr, x, z)[0]
        g = pl.geometry(key, mirror)
        for d in sorted((i * 0.05 for i in range(-90, 91)), key=abs):
            s = round(s0 + d, 3)
            if not pl.check_fit(g, s, fr, obst, drive):
                walk = pl.walkway(g, s, fr, obst, drive)
                if walk is not None:
                    break
        else:
            bad.append((zid, variant, pl.check_fit(g, s0, fr, obst, drive)[:2] or "no walkway"))
            continue
        fits.append(dict(zone=zid, key=key, cw=cw, mirror=mirror, shift=s, frame=fr, drive=drive, obst=obst, walk=walk))
        if key != "PlayerHome":
            variants[zid] = pl.variant_name(key, cw, mirror)
        if abs(d) > 1e-6 or variants[zid] != variant:
            origins[zid] = pl.to_world(fr, s, 0.0)
            print(f"{zid}: {variant} -> {variants[zid]}, moved {d:+.2f} m along the street")
    assert not bad, f"houses that do not fit their lot: {bad}"

    def swap(m):
        zid = m.group(1)
        if zid not in origins:
            return m.group(0)
        f = [v.strip() for v in m.group(3).split(",")]
        f[9], f[11] = BR.fnum(origins[zid][0]), BR.fnum(origins[zid][1])
        path = HV + variants[zid] + ".tscn" if parse(variants[zid])[0] != "PlayerHome" else None
        ref = ext[path] if path else m.group(2)
        return (f'[node name="{zid}" parent="Houses" instance=ExtResource("{ref}")]\ntransform = Transform3D({", ".join(f)})\n'
                f'metadata/zone_id = "{zid}"\nmetadata/variant = "{variants[zid]}"')
    with open(HOUSES, "w", newline="\n") as f:
        f.write(NODE.sub(swap, txt))
    data = json.load(open(DATA))
    for h in data["houses"]:
        if h["zone"] in origins:
            h["origin"][0], h["origin"][2] = (round(v, 3) for v in origins[h["zone"]])
            h["variant"] = variants[h["zone"]]
    with open(DATA, "w", newline="\n") as f:
        json.dump(data, f, indent=1)
    spec, _ = BR.lot_connections(fits)
    spec = {k: v for k, v in spec.items() if k != "meta"}
    spec["name"] = "RES_LotConnections_Game"
    spec["children"][0]["name"] = "RES_LotConnections_Game_Mesh"
    bw.GLBWriter(os.path.join(out_dir, "RES_LotConnections_Game.glb")).write(spec)
    scavenge(variants)
    print(f"{len(fits)} houses on their lots")


# ------------------------------------------------------------------ searchable houses
def scavenge(variants):
    d = json.load(open(SCAV))
    specs = {n: s for n, s in BR.furnish_build.specs().items()}
    used, dropped = set(), []
    for zid, h in d["houses"].items():
        h["variant"] = variants[zid]
        key, _, mirror = parse(variants[zid])
        inst, _rep = BR.furnish_instances(key, mirror)
        h["pieces"] = [dict(model=i["model"], pos=[round(float(i[a]), 4) for a in "xyz"], yaw=round(math.remainder(i["yaw"], math.tau), 6),
                            room=i["room"]) for i in inst]
        have = {p["model"] for p in h["pieces"]}
        used |= have
        for l in h["loot"]:
            if l["piece"] not in have:
                dropped.append((zid, l["id"], l["piece"]))
    parts = d["moving_parts"]
    for m in sorted(used - set(parts)):
        found = {}
        for q in BR.interactables_of(specs[m]):
            e = {k: v for k, v in q.items() if k in ("veil_interact", "axis", "open_deg", "distance")}
            if e.get("veil_interact") in ("hinge", "slide"):
                found[q["node"]] = e
        if found:
            parts[m] = found
            print("moving parts added:", m, list(found))
    assert not dropped, f"loot in furniture the house no longer has: {dropped}"
    with open(SCAV, "w", newline="\n") as f:
        json.dump(d, f, indent=1)


if __name__ == "__main__":
    main()
