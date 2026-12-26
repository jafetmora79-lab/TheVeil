#!/usr/bin/env python3
"""THE VEIL - what the Colossus's foot leaves in the ground.   python3 game/tools/make_colossus_print.py   (then --import)
The shape is the sole of the model's own foot (MON_tripod.glb, what stands lowest), one picture per foot: ground pressed in and crushed inside it, dark along its edge, broken rings and cracks round it, and
nothing at all further out. game/enemies/colossus_stomps.gd lays it on the ground. soles.json: where each sole is and how far it reaches."""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
sys.dont_write_bytecode = True
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H)
from glb_tris import tris
OUT = os.path.join(H, "..", "enemies", "colossus_print"); os.makedirs(OUT, exist_ok=True)
N, SIZE = 768, 3.6                         # pixels, model units across
R = np.random.default_rng(5)


def blur_noise(s): 
    x = nd.gaussian_filter(R.standard_normal((N, N)), s, mode="wrap"); return x / x.std()


T, _, _ = tris(os.path.join(H, "..", "prototypes", "monsters_meshy", "MON_tripod.glb"))
low = T[T[:, :, 1].min(1) < .3]; c = low.mean(1)
edge = {}
who = {"b": (c[:, 2] > 0), "l": (c[:, 2] <= 0) & (c[:, 0] < 0), "r": (c[:, 2] <= 0) & (c[:, 0] >= 0)}
for k, m in who.items():
    t = low[m][:, :, [0, 2]]; mid = (t.reshape(-1, 2).min(0) + t.reshape(-1, 2).max(0)) / 2
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im)
    for q in t: d.polygon([tuple(((p - mid) / SIZE + .5) * N) for p in q], fill=255)
    a = nd.binary_fill_holes(nd.binary_closing(np.array(im) > 0, iterations=9)); a = nd.gaussian_filter(a.astype(float), 5) + blur_noise(5) * .035 > .5
    ins, out = nd.distance_transform_edt(a), nd.distance_transform_edt(~a); u = SIZE / N; ins, out = ins * u, out * u         # (model units)
    an = np.arctan2(np.nonzero(a)[0] - N / 2, np.nonzero(a)[1] - N / 2); ra = np.hypot(np.nonzero(a)[0] - N / 2, np.nonzero(a)[1] - N / 2) * u
    edge[k] = {"mid": mid.round(3).tolist(), "edge": [round(float(ra[np.abs((an - b + np.pi) % (2 * np.pi) - np.pi) < .1].max()), 3) for b in np.arange(16) * np.pi / 8]}      # how far the sole reaches, every 22.5 degrees
    # broken ground: cells whose borders are the cracks, finer inside the foot
    def cells(n, r0, r1):
        an, ra = R.uniform(0, 2 * np.pi, n), R.uniform(r0, r1, n); P = np.stack([np.cos(an) * ra, np.sin(an) * ra], 1); g = (np.indices((N, N))[::-1].reshape(2, -1).T + .5) * u - SIZE / 2
        g = g + np.stack([blur_noise(9).ravel(), blur_noise(9).ravel()], 1) * .018
        from scipy.spatial import cKDTree
        q, i = cKDTree(P).query(g, 2); return (q[:, 1] - q[:, 0]).reshape(N, N), R.uniform(-1, 1, n)[i[:, 0]].reshape(N, N)
    e1, v1 = cells(420, 0, 1.3); e2, v2 = cells(95, .2, 1.75)
    reach = .5 + .16 * blur_noise(38)                                   # how far out it is broken, uneven
    rim = np.minimum(np.indices((N, N)).min(0), (N - 1 - np.indices((N, N))).min(0)) / N
    k2 = np.clip(rim * 9, 0, 1) * np.clip(1 - out / np.maximum(reach, .12), 0, 1)                                      # 1 at the foot, 0 where the ground is whole
    crack = np.clip(1 - e2 / (.012 + .035 * k2), 0, 1) * np.clip(k2 * 2.2, 0, 1); fine = np.clip(1 - e1 / .03, 0, 1)
    wall = np.exp(-ins / .10) * a                                                     # the wall of the hole, in its own shade
    sh = np.clip(.5 + .5 * (nd.gaussian_filter(a.astype(float), 6) - np.roll(nd.gaussian_filter(a.astype(float), 6), (10, 10), (0, 1))) * 2, 0, 1)
    grit = blur_noise(1.1) * .5 + blur_noise(4) * .5
    lum = np.where(a, .115 + .03 * v1 + .02 * grit - .06 * fine - .07 * wall + .05 * (sh - .5), .20 + .045 * v2 + .02 * grit - .17 * crack)
    alp = np.where(a, .90 + .08 * wall, np.maximum(crack * .92, np.clip(k2 * 1.5 - .15, 0, 1) * .62))
    alp = np.clip(alp, 0, 1); lum = np.clip(lum, .02, .5); rgb = np.stack([lum * 1.03, lum * .98, lum * .92], 2)
    Image.fromarray((np.dstack([rgb, alp]) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "print_%s.png" % k))
    print(k, "sole centre", mid.round(3), "size", np.ptp(t.reshape(-1, 2), axis=0).round(2), "covers %.0f%%" % (a.mean() * 100), "edge alpha", alp[0].max().round(2))
json.dump({"size": SIZE, **edge}, open(os.path.join(OUT, "soles.json"), "w"))
W = Image.new("RGB", (3 * N, N), (92, 94, 96))
for i, k in enumerate("blr"): q = Image.open(os.path.join(OUT, "print_%s.png" % k)); W.paste(q, (i * N, 0), q)
if len(sys.argv) > 1: W.resize((1200, 400)).save(sys.argv[1])
