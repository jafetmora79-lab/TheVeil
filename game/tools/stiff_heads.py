#!/usr/bin/env python3
"""THE VEIL - the whole head turns. The rigs that came with the Meshy / Mixamo models tie the jaw half to the neck, so when somebody turned to look, the eyes went round and the chin stayed where it was.
Everything above a line from under the chin up to the nape is tied to the Head bone alone; a hand's breadth below it the neck takes over. Nothing but the bone weights of the GLB is changed.
  python3 game/tools/stiff_heads.py            how far the chin goes along with the head (1 = all the way)
  python3 game/tools/stiff_heads.py --fix      set it right, then import again. Run it on every new character GLB (after make_face_maps.py: it needs the mouth's place in game/npc/faces/<slug>.json)
"""
import glob, json, os, re, struct, sys
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CT = {5121: ('u1', 1), 5123: ('<u2', 2), 5125: ('<u4', 4), 5126: ('<f4', 4)}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
SLOPE = 0.45               # how steeply the line climbs from the chin to the nape
BLEND = 0.05               # metres below it over which the neck takes over


def read(p):
    b = open(p, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    return b[:20 + n], json.loads(b[20:20 + n]), bytearray(b[20 + n:])


def view(j, bn, i):
    """the accessor as a writable array over the file's own bytes"""
    a = j['accessors'][i]
    v = j['bufferViews'][a['bufferView']]
    t, s = CT[a['componentType']]
    c = NC[a['type']]
    o = 8 + v.get('byteOffset', 0) + a.get('byteOffset', 0)
    st = v.get('byteStride', 0) or s * c
    return np.ndarray((a['count'], c), t, bn, o, (st, s))


def one(p, fix):
    slug = re.match(r'CHR_(.+?)_(Mixamo|Meshy|FaceTex)', os.path.basename(p)).group(1)
    fj = os.path.join(ROOT, 'game/npc/faces', slug + '.json')
    if not os.path.exists(fj):
        return
    f = json.load(open(fj))
    raw, j, bn = read(p)
    sk = j['skins'][0]
    names = [j['nodes'][i].get('name', '') for i in sk['joints']]
    head = next(i for i, n in enumerate(names) if n.split(':')[-1] == 'Head')
    heads = [i for i, n in enumerate(names) if n.split(':')[-1] in ('Head', 'HeadTop_End', 'headfront')]
    front = f['front']
    done = False
    for m in j['meshes']:
        for pr in m['primitives']:
            a = pr['attributes']
            V = view(j, bn, a['POSITION']).astype(float)
            if np.ptp(V[:, 1]) < 1.2:
                continue
            H = np.ptp(V[:, 1])
            y_m = f['y0'] + f['size'] * (1 - f['marks'][4][1])               # the mouth
            z = V[:, 2] * front
            mid = np.abs(V[:, 0] - f['cx']) < 0.03
            z_m = z[mid & (np.abs(V[:, 1] - y_m) < 0.015)].max()
            # down the profile from the mouth to where the chin turns under
            chin = y_m - 0.035
            while chin > y_m - 0.10:
                s = mid & (np.abs(V[:, 1] - chin) < 0.008)
                if s.any() and z[s].max() < z_m - 0.03:
                    break
                chin -= 0.004
            z_c = z_m - 0.015
            line = chin - 0.004 + np.clip(z_c - z, 0, 0.16) * SLOPE
            up = np.clip((V[:, 1] - line + BLEND) / BLEND, 0, 1)
            up = up * up * (3 - 2 * up)
            up[(np.abs(V[:, 0] - f['cx']) > 0.16) | (V[:, 1] < chin - 0.12)] = 0
            J, W = view(j, bn, a['JOINTS_0']), view(j, bn, a['WEIGHTS_0'])
            assert 'JOINTS_1' not in a and W.dtype.kind == 'f', p
            w = W.astype(float)
            w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
            is_h = np.isin(J, heads)
            old = (w * is_h).sum(1)
            jaw = mid & (V[:, 1] > chin) & (V[:, 1] < y_m) & (z > z_m - 0.05)
            new = np.maximum(old, up)
            if fix:
                for i in np.nonzero(new > old + 1e-4)[0]:
                    r = np.where(is_h[i], 0, w[i]) * ((1 - new[i]) / max(1 - old[i], 1e-9))
                    k = np.nonzero(J[i] == head)[0]
                    k = k[0] if len(k) else (np.nonzero(is_h[i])[0][0] if is_h[i].any() else int(np.argmin(r)))
                    r[k] = 0
                    r *= (1 - new[i]) / max(r.sum(), 1e-9) if r.sum() > 0 else 0
                    J[i, k] = head
                    r[k] = 1 - r.sum()
                    for q in range(4):
                        if r[q] <= 0 and q != k:
                            J[i, q] = 0
                    W[i] = r
                done = True
            print('%-34s mouth %.3f chin %.3f   chin on the head %.2f (least %.2f) -> %.2f   corners moved %d' % (os.path.basename(p), y_m, chin, old[jaw].mean(), old[jaw].min(), new[jaw].min(), (new > old + 0.01).sum()))
    if done:
        open(p, 'wb').write(raw + bytes(bn))


for p in sorted(glob.glob(ROOT + '/game/prototypes/npc_meshy/CHR_*_M*.glb')):
    one(p, '--fix' in sys.argv)
