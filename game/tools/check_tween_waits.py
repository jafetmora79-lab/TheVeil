"""Finds `await tween.finished` that comes after another await: if the tween is over by then the scene waits for ever (chapter 15's "Keep moving" froze that way).
Guard such a wait with `if tween.is_running():`. Run from the repository root: python3 game/tools/check_tween_waits.py"""
import glob
import re
bad = 0
# "await X.finished" where another await stands between X's creation and it (a tween that already ended never emits again)
for f in sorted(glob.glob('game/**/*.gd',recursive=True)):
    if '/tests/' in f or '/tools/' in f: continue
    L=open(f).read().split('\n'); made={}; aw=[]
    for n,l in enumerate(L):
        if re.match(r'(static )?func ',l): made={}; aw=[]
        m=re.search(r'(?:var )?(\w+)\s*(?::[^=]*)?:?=\s*.*create_tween\(',l)
        if m: made[m[1]]=n
        m=re.search(r'await (\w+)\.finished',l)
        if m and m[1] in made:
            b=[a for a in aw if a>made[m[1]]]
            if b and f'if {m[1]}.is_running()' not in L[n - 1]:
                bad += 1
                print(f"{f}:{n+1}: {m[1]} made {made[m[1]]+1}, awaits between {[x+1 for x in b]}")
        if re.search(r'\bawait\b',l.split('#')[0]): aw.append(n)
print('RESULT', 'FAIL' if bad else 'PASS')
