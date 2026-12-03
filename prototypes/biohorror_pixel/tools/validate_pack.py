"""Validate a sprite pack folder (pack.json + palette.json + PNGs).  python3 -I tools/validate_pack.py assets/sprites/native
Checks: files exist, PNG size == manifest size, pivot/anchors/visible inside canvas, binary alpha, palette conformity, transparent padding."""
import json, os, sys
from PIL import Image
def validate(d, quiet=False):
    errs, warns = [], []
    pk = json.load(open(f'{d}/pack.json')); pal = json.load(open(f'{d}/{pk.get("palette","palette.json")}'))
    cols = {}
    for r, lst in pal['ramps'].items():
        for h in lst: cols[tuple(int(h[i:i+2],16) for i in (1,3,5))] = r
    names = set(pk['parts'])
    for n, e in pk['parts'].items():
        f = f'{d}/{e["file"]}'
        if not os.path.exists(f): errs.append(f'{n}: missing file {e["file"]}'); continue
        im = Image.open(f).convert('RGBA'); w, h = im.size
        if [w, h] != e['size']: errs.append(f'{n}: PNG is {w}x{h}, manifest says {e["size"]}')
        for k, p in [('pivot', e['pivot'])] + list(e.get('anchors', {}).items()):
            if not (0 <= p[0] < w and 0 <= p[1] < h): errs.append(f'{n}: {k} {p} outside canvas {w}x{h}')
        vw, vh = e['visible']
        if vw > w or vh > h: errs.append(f'{n}: visible {e["visible"]} larger than canvas')
        for v in e.get('variants', []) + ([e['left']] if e.get('left') else []):
            if v not in names: errs.append(f'{n}: references unknown part {v}')
        px = im.load(); semi = off = 0; pad = 0
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a not in (0, 255): semi += 1
                if a and (r, g, b) not in cols: off += 1
                if a and (x < 2*pk["res"] or y < 2*pk["res"] or x >= w-2*pk["res"] or y >= h-2*pk["res"]): pad += 1
        if semi: errs.append(f'{n}: {semi} semi-transparent pixels (alpha must be 0 or 255)')
        if off: warns.append(f'{n}: {off} pixels not in palette (they will not be recoloured)')
        if pad: warns.append(f'{n}: {pad} opaque pixels inside the 2 px padding border')
    if not quiet:
        print(f'{d}: {len(pk["parts"])} parts, res x{pk["res"]}'); [print('  ERROR', e) for e in errs]; [print('  warn ', w) for w in warns]
        print('  RESULT', 'FAIL' if errs else 'PASS')
    return errs, warns
if __name__ == '__main__':
    bad = 0
    for d in sys.argv[1:]: bad += bool(validate(d)[0])
    sys.exit(1 if bad else 0)
