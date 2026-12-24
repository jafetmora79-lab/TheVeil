#!/usr/bin/env python3
"""Scenes must stand still behind the pause menu: no `create_timer(s)` without `false`, no `await ...process_frame` / `physics_frame` in the story code (use Game.clock, see game/autoload/frame_clock.gd).
   python3 game/tools/check_pause.py [--fix]"""
import re, sys, pathlib
ROOT = pathlib.Path(__file__).resolve().parents[2]
DIRS = ["world", "encounters", "minigames", "enemies", "animals", "player", "props", "easter_egg", "npc", "interaction", "animation"]
OWN_CLOCK = {"intro_cinematic.gd"}          # (cannot be paused: it runs in PROCESS_MODE_ALWAYS and is skipped instead)
fix, bad = "--fix" in sys.argv, 0


def timers(s):
    out, i, n = [], 0, 0
    while True:
        j = s.find("create_timer(", i)
        if j < 0:
            return "".join(out) + s[i:], n
        k, depth, comma = j + len("create_timer("), 1, False
        while depth:
            c = s[k]
            depth += c in "([{"
            depth -= c in ")]}"
            comma |= c == "," and depth == 1
            k += 1
        if comma:
            out.append(s[i:k])
        else:
            out.append(s[i:k - 1] + ", false)")
            n += 1
        i = k


for d in DIRS:
    for f in sorted((ROOT / "game" / d).glob("**/*.gd")):
        if f.name in OWN_CLOCK:
            continue
        s = f.read_text()
        t, n = timers(s)
        t, a = re.subn(r"await [\w.()]*?\.process_frame\b", "await Game.clock.frame", t)
        t, b = re.subn(r"await [\w.()]*?\.physics_frame\b", "await Game.clock.tick", t)
        if n + a + b:
            bad += n + a + b
            print(f"{f.relative_to(ROOT)}: {n} timers, {a} frames, {b} steps" + (" (fixed)" if fix else ""))
            if fix:
                f.write_text(t)
print("PASS" if not bad else ("FIXED" if fix else "FAIL"), bad)
sys.exit(1 if bad and not fix else 0)
