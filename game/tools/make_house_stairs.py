#!/usr/bin/env python3
"""THE VEIL - game/data/house_stairs.json (the solid ramps and guards of game/world/stair_assist.gd) out of the house plans.
Run it after every change to plans.py: two designs had been re-planned without it, and an invisible guard stood half a metre into the stairs.
  python3 game/tools/make_house_stairs.py [--check]"""
import json, os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.dont_write_bytecode = True
sys.path[:0] = [os.path.join(ROOT, "THE_VEIL_ASSETS_V2", p) for p in ("02_Town/Source_Scripts", "Source_Scripts", "03_Residential/Source_Scripts")]
import house, placement, plans  # noqa: E402

OUT = os.path.join(ROOT, "game/data/house_stairs.json")
old = json.load(open(OUT))
new = {"_comment": old.get("_comment", "")}
for key in plans.PLANS:
    for mirror in (False, True):
        try:
            p = placement.plan_for(key, mirror)
        except Exception:                                  # (not every design is mirrored)
            continue
        h = house.House(p)
        h.build()
        fl = [dict(origin=[round(v, 4) + 0.0 for v in s["origin"]], yaw=round(s["yaw"], 6), width=round(s["width"], 4), run=round(s["run"], 4),
                   height=round(s["y_to"] - s["y_from"], 4), open=list(q.get("open", ("r",))),
                   void=round(s["run"] - (s["void"][3] - s["void"][1] if s["dir"][1] == "z" else s["void"][2] - s["void"][0]), 4)) for s, q in zip(h.meta["stairs"], p.get("stairs", []))]
        if fl:
            new[key + ("_Mirror" if mirror else "")] = fl
changed = [k for k in new if new[k] != old.get(k)]
if "--check" not in sys.argv:
    json.dump(new, open(OUT, "w"), indent=1)
print("RESULT", "PASS" if not changed else ("FAIL out of date: " if "--check" in sys.argv else "written, changed: ") + ", ".join(changed))
