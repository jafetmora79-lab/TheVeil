"""THE VEIL - checks every house design's rooms: furniture inside its walls, nothing overlapping, doors and their swing clear, and every bed, closet, stove, desk and chair
has free floor to be used from, with a walkable way to it from the door.   python game/tools/check_house_layouts.py [design ...]   (no Blender; exit code 1 on a problem)"""
import os, sys
sys.dont_write_bytecode = True
V2 = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "THE_VEIL_ASSETS_V2")
for p in ("02_Town/Source_Scripts", "Source_Scripts", "03_Residential/Source_Scripts"):
    sys.path.insert(0, os.path.join(V2, p))
import plans, house, furnish, furnish_build
meta = {n: m["meta"] for n, m in furnish_build.specs().items()}
bad = 0
for k in [a for a in sys.argv[1:] if a != "-v"] or plans.PLANS:
    h = house.House(plans.PLANS[k]).build()
    rep = []
    inst = furnish.place_all(h, furnish.L[k], meta, rep)
    notes = [str(r) for r in rep]                                  # what the placer nudged to make the piece fit: not a problem
    issues = [n for n in notes if n.startswith("dropped")] + furnish.check(h, inst, meta)
    bad += len(issues)
    print("%-12s %2d of %2d pieces placed, %s" % (k, len(inst), len(furnish.L[k]), "ok" if not issues else "%d PROBLEMS" % len(issues)))
    for i in issues + ["(%s)" % n for n in notes if "-v" in sys.argv]:
        print("    ", i)
sys.exit(1 if bad else 0)
