#!/usr/bin/env python3
"""docs/story/script_source.md -> docs/story/SCRIPT_as_played.md. A line '{{id}}' becomes that dialogue entry's real lines, so the script always says what the game says.
Run from the repository root: python3 docs/story/tools/make_script.py"""
import json, re, sys
D = json.load(open("game/data/dialogue.json", encoding="utf-8"))
NAMES = {"": "YOU", "Survivor": "DAVID", "Distant voice": "UNKNOWN VOICE"}
missing = []
def lines(m):
    e = D.get(m[1])
    if not isinstance(e, dict) or "lines" not in e:
        missing.append(m[1]); return "(MISSING: %s)" % m[1]
    return "\n".join("> **%s:** %s  " % (NAMES.get(l["speaker"], l["speaker"].upper()), l["text"]) for l in e["lines"]) + "\n"
src = open("docs/story/script_source.md", encoding="utf-8").read()
open("docs/story/SCRIPT_as_played.md", "w", encoding="utf-8").write(re.sub(r"\{\{(\w+)\}\}", lines, src))
print("missing: %s" % missing if missing else "written"); sys.exit(1 if missing else 0)
