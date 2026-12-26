"""THE VEIL - the painted lines on the roads (crossings, centre lines, parking bays): worn paint, but whole: fine grain, a few hairline cracks and chips, softer edges to the wear. The old sheets had a third of the
paint missing in big holes, so a crossing looked like torn paper (the owner, 2026-12-26).   python3 game/tools/make_road_paint.py"""
import os
import numpy as np
from PIL import Image, ImageDraw
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "THE_VEIL_ASSETS_V2", "01_Textures", "Roads")


def noise(n, cells, r):
    a = r.random((cells, cells)); p = np.arange(n) * cells / n; i = p.astype(int); f = p % 1; f = f * f * (3 - 2 * f); k = (i + 1) % cells
    return (a[np.ix_(i, i)] * (1 - f)[None] + a[np.ix_(i, k)] * f[None]) * (1 - f)[:, None] + (a[np.ix_(k, i)] * (1 - f)[None] + a[np.ix_(k, k)] * f[None]) * f[:, None]


for name, col, seed in (("White", (214, 212, 202), 3), ("Yellow", (206, 160, 48), 4)):
    p = os.path.join(R, "T_Road_Marking%s.png" % name); old = Image.open(p); n = old.size[0]; r = np.random.default_rng(seed)
    o = np.asarray(old.convert("RGBA")).astype(float); print(name, old.size, old.mode, "paint before %.2f" % (o[..., 3].mean() / 255), "colour", o[..., :3][o[..., 3] > 200].mean(0).round())
    big = noise(n, 6, r) * .5 + noise(n, 14, r) * .5; fine = noise(n, max(8, n // 4), r) * .6 + r.random((n, n)) * .4
    a = .95 - .34 * np.clip((big - .52) * 3.2, 0, 1) - .22 * np.clip((fine - .62) * 4, 0, 1)
    a[(fine > .80) & (big > .5)] = .12                                                  # chips, a pixel or two, only where it is worn anyway
    im = Image.new("L", (n, n)); d = ImageDraw.Draw(im)
    for _ in range(3):                                                                     # hairline cracks
        x, y = r.uniform(0, n, 2)
        for _ in range(9):
            q = (x + r.uniform(-.09, .09) * n, y + r.uniform(.02, .08) * n); d.line([(x, y), q], fill=255, width=max(1, n // 256)); x, y = q
    a = np.where(np.asarray(im) > 0, .25, a)
    v = .84 + .16 * noise(n, 10, r) + .06 * (r.random((n, n)) - .5)
    out = np.dstack([np.clip(v * c, 0, 255) for c in col] + [np.clip(a, 0, 1) * 255]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(p); print("   now %.2f" % a.mean())
