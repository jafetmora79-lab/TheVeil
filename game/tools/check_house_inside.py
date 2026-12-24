#!/usr/bin/env python3
"""THE VEIL - does anything of the outside of a house (porch, roof, gutters, siding) show in its rooms?   python3 game/tools/check_house_inside.py [-v]
Every triangle of the porches and roofs, all nine designs and their mirrored versions, against every room from floor to ceiling (house.py cuts them off: clip_roofs_inside)."""
import os, sys
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.dont_write_bytecode = True
sys.path[:0] = [os.path.join(ROOT, "THE_VEIL_ASSETS_V2", p) for p in ("02_Town/Source_Scripts", "Source_Scripts", "03_Residential/Source_Scripts")]
import house, placement, plans  # noqa: E402

bad = 0
for key in plans.PLANS:
    for mirror in (False, True):
        try:
            p = placement.plan_for(key, mirror)
        except Exception as e:                                     # (not every design is mirrored)
            print(key, "mirrored: no plan", e); continue
        h = house.House(p)
        ends = {}
        roofs = h.clip_roofs_inside
        def wrap(had):
            if "--uncut" not in sys.argv:
                roofs(had)
            ends.update({k: (had.get(k, 0), len(g["i"])) for k, g in h.ext.parts.items()})
        h.clip_roofs_inside = wrap
        chim = h.clip_gutters_inside
        found = {}
        h.build()
        for k, g in h.ext.parts.items():
            a, b = ends.get(k, (0, 0))
            for t in range(a, min(b, len(g["i"])), 3):
                P = np.array([g["p"][v] for v in g["i"][t:t + 3]])
                for rid, lo, hi in h.room_boxes():
                    Q = P
                    for ax in range(3):
                        for lim, sg in ((lo[ax] + 0.005, -1.0), (hi[ax] - 0.005, 1.0)):
                            if Q is not None:
                                Q = house._split(Q, ax, lim, sg)[1]
                    if Q is not None and len(Q) > 2:
                        found.setdefault((rid, k), []).append((Q.min(0).round(2).tolist(), Q.max(0).round(2).tolist()))
        # siding, brick and shingles seen from a room anywhere else (chimney stacks are meant to be)
        for k, g in h.ext.parts.items():
            if not any(q in k for q in ("Siding", "Shingle", "RoofTiles")) or not g["i"]:
                continue
            for P in np.array(g["p"])[np.array(g["i"]).reshape(-1, 3)]:
                for rid, lo, hi in h.room_boxes():
                    if np.all(P.min(0) < hi - 0.03) and np.all(P.max(0) > lo + 0.03):
                        Q = P
                        for ax in range(3):
                            for lim, sg in ((lo[ax] + 0.03, -1.0), (hi[ax] - 0.03, 1.0)):
                                if Q is not None:
                                    Q = house._split(Q, ax, lim, sg)[1]
                        if Q is not None and len(Q) > 2:
                            found.setdefault((rid, k), []).append((Q.min(0).round(2).tolist(), Q.max(0).round(2).tolist()))
        bad += len(found)
        print(f"{key}{' mirrored' if mirror else ''}: {'ok' if not found else 'IN THE ROOMS'}  ({h.meta.get('roof_pieces_clipped', 0)} pieces cut)")
        if "-v" in sys.argv or "--uncut" in sys.argv:
            for f, v in found.items():
                print("   ", f, len(v), v[0])
print("RESULT", "PASS" if not bad else f"FAIL {bad}")
sys.exit(1 if bad else 0)
