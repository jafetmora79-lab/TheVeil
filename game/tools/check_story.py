#!/usr/bin/env python3
"""Story check: every dialogue id the code names exists, David is never "she", and nobody speaks of Noah as lost in a chapter where he can be home without a second version of the line.
Run from the repository root: python3 game/tools/check_story.py"""
import glob, json, re, sys
D = json.load(open("game/data/dialogue.json", encoding="utf-8"))
bad = []
for f in glob.glob("game/world/*.gd"):
    src = open(f, encoding="utf-8").read()
    for m in re.finditer(r'(?:Dialogue\.say|_talk|_talk_start|_say_wait|_talk_group|_tg|_say|_cast)\((?:_cid\(|_pick\(|_cast\(|_pick\()*"([a-z0-9]+_[A-Za-z0-9_]*[a-z0-9])"\s*[,)]', src):
        if m[1] not in D:
            bad.append("%s: line %d says %s, which does not exist" % (f, src[:m.start()].count("\n") + 1, m[1]))
for k, v in D.items():
    if not isinstance(v, dict) or "lines" not in v:
        continue
    text = " ".join(l["text"] for l in v["lines"])
    if re.match(r"c8_(cashier|after)_", k) and re.search(r"\b(she|her)\b", text, re.I) and "Sarah" not in text:
        bad.append("%s: David is a man: %s" % (k, text))
    if re.match(r"c1[345]_", k) and not k.endswith("_noah") and re.search(r"Noah('s| is)? (still )?out|think of Noah|Find Noah|If Noah", text) and k + "_noah" not in D:
        bad.append("%s: Noah may be home by now, and there is no %s_noah: %s" % (k, k, text))
print("\n".join(bad) if bad else "check_story: PASS (%d dialogue entries)" % len(D))
sys.exit(1 if bad else 0)
