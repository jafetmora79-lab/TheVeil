"""THE VEIL - prepare a BUILD COPY of the project for the demo export (never run it on the repository itself).

    python3 game/tools/demo_prep.py <build_copy_dir>

GitHub refuses files over 100 MB, so the web demo's data file must stay under that. In the build copy:
  - large textures (imported over 1 MB: the 2048 px Meshy character / monster atlases) are capped at 512 px
    (process/size_limit); the faces are already 256 / 128 px and the look is PS1-era, so the drop is hard to see
  - uncompressed WAV sounds (radio, music) are compressed with QOA (compress/mode=2), as the main sound library already is
  - every WAV is resampled to at most 22050 Hz (force/max_rate), and the sound-effect library is made mono
  - character / monster / animal atlases are capped lower still (320 px; their faces were already 256 px)
Then re-import the copy (godot --headless --path <copy> --import) and export the "Web Demo" / "Windows Demo" presets,
whose exclude filters also leave out character files the game no longer loads (old FaceTex models, the plain Meshy
copies of the Mixamo characters, the Chapter 9+ lying-down sources).
"""
import os, re, sys

root = sys.argv[1]
MAX_TEX = 512
MAX_CHAR_TEX = 320          # character / monster / animal atlases (their faces are 256 px already)
CHAR_DIRS = ("game/prototypes/npc_meshy", "game/prototypes/monsters_meshy", "game/prototypes/protagonist_meshy", "game/prototypes/animals", "game/prototypes/sarah_meshy")
if os.path.exists(os.path.join(root, ".git")):
    sys.exit("refusing: this looks like the repository itself, not a build copy")
tex = wav = 0
for d, ds, fs in os.walk(root):
    if d.startswith(os.path.join(root, ".godot")) or os.path.exists(os.path.join(d, ".gdignore")):
        ds[:] = []
        continue
    for f in fs:
        if not f.endswith(".import"):
            continue
        p = os.path.join(d, f)
        t = open(p, encoding="utf-8", errors="ignore").read()
        if 'importer="texture"' in t:
            dests = re.findall(r'"res://(\.godot/imported/[^"]+)"', t)
            size = sum(os.path.getsize(os.path.join(root, x)) for x in set(dests) if os.path.exists(os.path.join(root, x)))
            rel = os.path.relpath(p, root).replace(os.sep, "/")
            cap = MAX_CHAR_TEX if rel.startswith(CHAR_DIRS) else MAX_TEX
            m = re.search(r"process/size_limit=(\d+)", t)
            cur = int(m.group(1)) if m else 0
            if (size > 1_000_000 and cur == 0) or cur > cap:
                t = re.sub(r"process/size_limit=\d+", "process/size_limit=%d" % cap, t)
                open(p, "w", encoding="utf-8").write(t)
                tex += 1
        elif 'importer="wav"' in t:
            n = t.replace("compress/mode=0", "compress/mode=2").replace("force/max_rate=false", "force/max_rate=true")
            n = re.sub(r"force/max_rate_hz=\d+", "force/max_rate_hz=22050", n)
            if "/game/audio/library/" in "/" + os.path.relpath(p, root).replace(os.sep, "/"):
                n = n.replace("force/mono=false", "force/mono=true")      # sound effects and ambience: mono (music / radio stay stereo)
            if n != t:
                open(p, "w", encoding="utf-8").write(n)
                wav += 1
print("textures capped at %d px:" % MAX_TEX, tex, " sounds compressed / resampled:", wav)
