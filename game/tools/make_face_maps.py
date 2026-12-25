"""THE VEIL - the faces of the people, seen flat from the front, out of their own model and their own texture.   python3 game/tools/make_face_maps.py [slug ...]
For game/npc/living_face.gd: `game/npc/faces/<slug>.png` is what is seen of the face from straight ahead (colour; alpha = there is something), <slug>.json where on the model it lies.
An expression bends that picture (lids, mouth). The eyebrows are painted anew (`brows`) and lie on it as a layer of their own, <slug>_brow.png, that moves as one piece; <slug>.png has none. Everywhere else the model's own texture is drawn, untouched. Run again after a character's GLB has changed; the marks of eyes, brows and mouth: MARKS below."""
import io, json, os, struct, sys
import numpy as np
from PIL import Image
R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")); NPC = os.path.join(R, "game/prototypes/npc_meshy"); OUT = os.path.join(R, "game/npc/faces"); N = 512; SIZE = .36; DEEP = .30
SLUGS = "eddie bearded_man elderly_woman police_redhair teen_blue_jacket store_clerk police_officer police_cap bomber woman_red_plaid tan_jacket clerk_burgundy plaid_man".split()
BACK = ("clerk_burgundy", "plaid_man")          # these two look towards -z


# read off the pictures when they were 30 cm high (x to the right, y down, 0..1): eyes (x, y, half width, half height) left / right in the picture, brows the same, mouth (x, y, half width)
MARKS = dict(
    eddie=((.425, .478, .05, .025), (.625, .473, .05, .025), (.445, .418, .065, .02), (.605, .418, .065, .02), (.53, .67, .075)),
    bearded_man=((.41, .545, .04, .022), (.598, .543, .04, .022), (.405, .50, .07, .02), (.59, .50, .08, .018), (.50, .745, .075)),
    elderly_woman=((.405, .58, .05, .025), (.62, .58, .055, .025), (.405, .485, .08, .025), (.62, .485, .08, .025), (.53, .797, .085)),
    police_redhair=((.397, .612, .055, .025), (.615, .61, .055, .025), (.38, .547, .09, .032), (.64, .547, .09, .032), (.505, .825, .085)),
    teen_blue_jacket=((.378, .722, .06, .03), (.628, .72, .06, .03), (.372, .665, .095, .03), (.628, .665, .095, .03), (.505, .957, .09)),
    store_clerk=((.40, .595, .06, .028), (.63, .595, .06, .028), (.39, .545, .085, .022), (.64, .54, .085, .022), (.505, .807, .085)),
    police_officer=((.395, .515, .055, .018), (.61, .515, .055, .018), (.39, .473, .09, .022), (.625, .473, .09, .022), (.50, .77, .045)),
    police_cap=((.39, .677, .065, .027), (.61, .677, .065, .027), (.365, .625, .09, .03), (.64, .622, .085, .03), (.497, .90, .08)),
    bomber=((.42, .538, .055, .028), (.64, .54, .05, .028), (.408, .475, .083, .03), (.638, .475, .073, .03), (.525, .757, .075)),
    woman_red_plaid=((.373, .51, .063, .035), (.605, .51, .06, .035), (.375, .432, .082, .028), (.617, .432, .08, .028), (.497, .73, .08)),
    tan_jacket=((.395, .578, .058, .028), (.617, .58, .057, .028), (.392, .52, .088, .028), (.617, .52, .088, .028), (.505, .80, .075)),
    clerk_burgundy=((.393, .648, .048, .022), (.605, .648, .05, .028), (.393, .577, .073, .028), (.607, .578, .07, .025), (.50, .855, .07)),
    plaid_man=((.385, .617, .063, .028), (.635, .617, .063, .028), (.382, .54, .088, .032), (.65, .54, .09, .03), (.51, .853, .09)))


def marks(slug, img):
    """the marks in the picture as it is now; the eyes drawn in to what is really white and black there"""
    k = .30 / SIZE; out = []
    for i, m in enumerate(MARKS[slug]):
        q = [.5 + (m[0] - .5) * k, m[1] * k] + [v * k for v in m[2:]]
        if i < 2:
            g = 1.35; x0, x1, y0, y1 = [int(v * N) for v in (q[0] - q[2] * g, q[0] + q[2] * g, q[1] - q[3] * 1.15, q[1] + q[3] * 1.5)]
            c = img[y0:y1, x0:x1, :3]; sat = c.max(2) - c.min(2); eye = ((c.min(2) > 150) & (sat < 60)) | (c.max(2) < 45); ys, xs = np.where(eye)
            if len(xs) > 30:
                a, b = np.percentile(xs, [1, 99]); u, v = np.percentile(ys, [1, 99]); q = [(x0 + (a + b + 1) / 2) / N, (y0 + (u + v + 1) / 2) / N, (b - a + 1) / 2 / N, (v - u + 1) / 2 / N]
        out.append([round(float(v), 4) for v in q])
    return out


def brows(slug, img, Z, mk):
    """The eyebrows painted anew, each as one clean stroke in the person's own colour: `bare` = the face without any (skin drawn on over them), `art` = R: the stroke, G: its light and dark, B: 0 nothing / 128 the old brow stood here / 255 hair hangs in front.
    The old ones tear when they are moved: ragged ones (Marcus), and ones that stand out of the head."""
    from scipy import ndimage as nd
    Y, X = np.mgrid[0:N, 0:N]; rgb = img[..., :3].copy(); old = np.zeros((N, N), bool); hair = np.zeros((N, N), bool); dark = np.zeros((N, N), bool); art = np.zeros((N, N, 3)); cols = []
    for side in (0, 1):
        e, b = mk[side], mk[side + 2]; x, y, w, h = [v * N for v in b]; ey, eh, ex, ew = e[1] * N, e[3] * N, e[0] * N, e[2] * N
        gw, gh = {"eddie": (1.12, 1.7), "bearded_man": (1.4, 3.0)}.get(slug, (1.22, 2.6)); near = (abs(X - x) < w * gw) & (Y > y - h * gh) & ((Y < ey - eh * 1.05) | ((Y < ey - eh * .6) & (abs(X - ex) > ew * (.8 if slug == "teen_blue_jacket" else .5)))); core = (abs(X - x) < w * .8) & (abs(Y - y) < h * .55)
        ref = near | ((abs(X - ex) < ew * 1.2) & (Y > ey + eh * 1.6) & (Y < ey + eh * 4)); z0 = np.median(Z[core & (Z > -8)]); front = near & (Z > z0 + .009) & ((X - x) * (-1 if side == 0 else 1) > -w * .55)      # (towards the nose the face itself comes forward)
        if slug == "eddie":                                      # (his locks hang down over it, close in front)
            inner = core & ((X - x) * (-1 if side == 0 else 1) < 0); fit = np.polyfit(X[inner], Z[inner], 1); lean = .00035 * np.maximum((X - x) * (-1 if side == 0 else 1), 0); front = near & (Z > np.polyval(fit, x) - lean + .0045) & ((X - x) * (-1 if side == 0 else 1) > 0)
        c = np.median(rgb[core & ~front], 0); sk = np.median(rgb[(abs(X - ex) < ew) & (Y > ey + eh * 2.2) & (Y < ey + eh * 4) & (Z > -8)], 0); d = sk - c; t = ((sk - rgb) @ d) / (d @ d)
        m = near & (t > .33) & ~front; dark |= nd.binary_dilation((((sk - rgb) @ d) / (d @ d) > .30) & (abs(X - x) < w * 3) & (abs(Y - y) < h * 7), iterations=2); lab, k = nd.label(m); seeds = np.unique(lab[core & m]); m = np.isin(lab, seeds[seeds > 0]) if slug != "bearded_man" else m
        # hair that hangs down across it: goes on far above the brow
        up = m & (Y < y - h * 2.0); m &= ~up; hair |= front | nd.binary_dilation(up, iterations=2) & near
        xs = X[m]; x0, x1 = np.percentile(xs, [2, 98]); q = np.array([[a, Y[:, a][m[:, a]].mean(), m[:, a].sum()] for a in range(int(x0), int(x1)) if m[:, a].sum() > 1])
        out = -1 if side == 0 else 1; cx, L = (x0 + x1) / 2, (x1 - x0) / 2 * .97; k, c0 = np.polyfit(q[:, 0] - cx, q[:, 1], 1); k = np.clip(k * out, -.16, .10) * out; th = np.clip(np.median(q[:, 2]), 8, 15) * .47; print("  brow", side, "half length %.0f, half thick %.1f, tilt %.2f" % (L, th, k))
        old |= nd.binary_dilation(m, iterations=4) & near & ~((Y > ey - eh * 1.3) & (rgb.min(2) > 135) & (rgb.max(2) - rgb.min(2) < 60)); cy = min(q[:, 1].mean(), ey - eh * 1.05 - th * 1.2)
        # the stroke: full at the nose, thinnest at the temple, a slight arch at two thirds
        u = (X + .5 - cx) / L * out; v = Y + .5 - (cy + k * (X - cx)) + 1.7 * np.exp(-((u - .30) / .5) ** 2) - .8; half = th * np.interp(u, [-1, -.86, -.3, .35, .8, 1.0], [.62, .92, 1.0, .88, .52, .12]) + .35 * np.sin(X * 1.9 + Y * .6)
        a = np.clip(half - abs(v) + .5, 0, 1) * (abs(u) <= 1); art[..., 0] = np.maximum(art[..., 0], a * 255)
        strand = np.sin((X * out * .75 + Y * 1.5) * 1.05) * .5 + np.sin(X * .37 + side) * .5; art[..., 1] = np.where(a > 0, np.clip(150 + strand * 16 - v / max(th, 1) * 14, 0, 255), art[..., 1]); cols.append([round(float(z) / 255, 4) for z in c])
    old &= ~hair; keep = old.copy(); eyes = np.zeros((N, N), bool)
    for e in mk[:2]: eyes |= (abs(X - e[0] * N) < e[2] * N * 1.25) & (abs(Y - e[1] * N) < e[3] * N * 1.35)
    src = (Z > -8) & ~dark & ~old & ~hair & ~eyes; f = np.where(src[..., None], rgb, 0); wt = src.astype(float); g = np.zeros_like(rgb); gw = np.zeros((N, N))
    for sg in (3, 7, 16):                                        # the skin round about, the nearest first
        ww = nd.gaussian_filter(wt, sg); ff = np.stack([nd.gaussian_filter(f[..., i], sg) for i in range(3)], 2); a = np.clip(ww / .12, 0, 1) * (1 - gw); g += ff / np.maximum(ww, 1e-6)[..., None] * a[..., None]; gw += a
    g /= np.maximum(gw, 1e-6)[..., None]; g = np.stack([nd.gaussian_filter(np.where(old, g[..., i], rgb[..., i]), 1.5) for i in range(3)], 2); bare = img.copy(); soft = nd.gaussian_filter(old.astype(float), 5) * 1.6 * ~(hair | eyes | dark); soft = np.where(keep, 1, np.where(soft > .06, soft.clip(0, 1), 0)); soft[Z < -8] = 0; bare[..., :3] = rgb * (1 - soft[..., None]) + g * soft[..., None]; art[..., 2] = np.where(hair, 255, np.where(soft > 0, 128, 0)); return bare, art, cols


def glb(p):
    b = open(p, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; return json.loads(b[20:20 + n]), b[20 + n + 8:]


def acc(j, b, i):
    a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    t = {5126: "f4", 5123: "u2", 5125: "u4", 5121: "u1"}[a["componentType"]]; c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    st = v.get("byteStride") or c * np.dtype(t).itemsize; raw = np.frombuffer(b, "u1", st * (a["count"] - 1) + c * np.dtype(t).itemsize, o)
    return np.stack([raw[k * st:k * st + c * np.dtype(t).itemsize] for k in range(a["count"])]).copy().view(t).reshape(-1, c)


def head(j, b, p):
    """how much of each vertex hangs on the head"""
    names = [j["nodes"][k].get("name", "").lower() for k in j["skins"][0]["joints"]]
    is_head = np.array([("head" in n) for n in names]); J = acc(j, b, p["attributes"]["JOINTS_0"]); W = acc(j, b, p["attributes"]["WEIGHTS_0"]).astype(float)
    if W.max() > 1.5: W /= W.max()
    return (is_head[J] * W).sum(1)


def bake(slug):
    path = os.path.join(NPC, "CHR_%s_Mixamo.glb" % slug)
    if not os.path.exists(path): path = os.path.join(NPC, "CHR_%s_Meshy.glb" % slug)
    j, b = glb(path); p = j["meshes"][0]["primitives"][0]
    P = acc(j, b, p["attributes"]["POSITION"]).astype(float); U = acc(j, b, p["attributes"]["TEXCOORD_0"]).astype(float); I = acc(j, b, p["indices"]).reshape(-1, 3); H = head(j, b, p)
    m = j["materials"][p["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]; v = j["bufferViews"][j["images"][j["textures"][m]["source"]]["bufferView"]]
    tex = np.asarray(Image.open(io.BytesIO(b[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB")).astype(float)
    hv = P[H > .9]; lo, hi = hv.min(0), hv.max(0); size = SIZE; cx = (lo[0] + hi[0]) / 2; y0 = hi[1] - SIZE                  # a square, 36 cm, from the crown down
    img = np.zeros((N, N, 4)); Z = np.full((N, N), -9.0); S = -1 if slug in BACK else 1          # which way the model looks
    q = np.stack([(P[:, 0] - cx) * S / size + .5, (P[:, 1] - y0) / size], 1) * N
    for t in I:
        if P[t, 1].max() < y0: continue
        a, c, d = q[t]; ar = (c[0] - a[0]) * (d[1] - a[1]) - (c[1] - a[1]) * (d[0] - a[0])
        if abs(ar) < 1e-6: continue
        x0, y1 = np.floor(q[t].min(0)).astype(int); x1, y2 = np.ceil(q[t].max(0)).astype(int); x0, y1 = max(x0, 0), max(y1, 0); x1, y2 = min(x1, N - 1), min(y2, N - 1)
        if x1 < x0 or y2 < y1: continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y1, y2 + 1) + .5)
        w1 = ((X - a[0]) * (d[1] - a[1]) - (Y - a[1]) * (d[0] - a[0])) / ar; w2 = ((c[0] - a[0]) * (Y - a[1]) - (c[1] - a[1]) * (X - a[0])) / ar; w0 = 1 - w1 - w2
        k = (w0 > -1e-4) & (w1 > -1e-4) & (w2 > -1e-4); z = (w0 * P[t[0], 2] + w1 * P[t[1], 2] + w2 * P[t[2], 2]) * S
        sub = Z[y1:y2 + 1, x0:x1 + 1]; k &= z > sub
        if not k.any(): continue
        sub[k] = z[k]; uv = w0[..., None] * U[t[0]] + w1[..., None] * U[t[1]] + w2[..., None] * U[t[2]]
        tx = np.clip((uv[..., 0] % 1.0) * tex.shape[1], 0, tex.shape[1] - 1).astype(int); ty = np.clip((uv[..., 1] % 1.0) * tex.shape[0], 0, tex.shape[0] - 1).astype(int)
        s = img[y1:y2 + 1, x0:x1 + 1]; s[k, :3] = tex[ty[k], tx[k]]
    top = Z.max(); img[..., 3] = np.where(Z > -8, np.clip(255 - (top - Z) / DEEP * 253, 2, 255), 0)                  # alpha: how far back it lies (255 = the foremost)
    return img[::-1], Z[::-1], dict(top=float(top), cx=float(cx), y0=float(y0), size=float(size), front=S)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for s in sys.argv[1:] or SLUGS:
        img, Z, d = bake(s); d["marks"] = marks(s, img); img, art, d["brow"] = brows(s, img, Z, d["marks"]); Image.fromarray(art.clip(0, 255).astype("uint8")).save(os.path.join(OUT, s + "_brow.png")); d.pop("skin", 0); Image.fromarray(img.astype("uint8")).save(os.path.join(OUT, s + ".png")); json.dump(d, open(os.path.join(OUT, s + ".json"), "w")); print(s, d)
