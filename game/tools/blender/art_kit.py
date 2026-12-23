"""THE VEIL - a small drawing kit on top of Pillow for product labels, game covers and posters: supersampled shapes, gradients, glows, fog, and display lettering."""
import os, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

FONTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fonts")
SS = 3
_fc = {}


def font(name, size):
    k = (name, int(size))
    if k not in _fc:
        _fc[k] = ImageFont.truetype(os.path.join(FONTS, name + ".ttf"), max(4, int(size)))
    return _fc[k]


def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def lum(c):
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


def noise(w, h, cell, rng, octaves=4):
    """smooth fractal noise 0..1, w x h"""
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        c = max(2, cell / 2 ** o)
        gw, gh = int(w / c) + 3, int(h / c) + 3
        g = Image.fromarray((rng.random((gh, gw)) * 255).astype(np.uint8)).resize((int(gw * c), int(gh * c)), Image.BICUBIC)
        out += np.asarray(g, np.float32)[:h, :w] / 255 * amp
        tot += amp
        amp *= 0.5
    return out / tot


class C:
    """A canvas in output pixels (drawn SS times larger)."""
    def __init__(self, w, h, col=(0, 0, 0), seed=1):
        self.w, self.h = w, h
        self.im = Image.new("RGB", (int(w * SS), int(h * SS)), col)
        self.d = ImageDraw.Draw(self.im)
        self.r = random.Random(seed)
        self.rng = np.random.default_rng(seed)

    def _p(self, pts):
        return [(x * SS, y * SS) for x, y in pts]

    # ---- fills
    def grad(self, a, b, y0=0.0, y1=None, x0=0.0, x1=None, stops=None):
        y1 = self.h if y1 is None else y1
        x1 = self.w if x1 is None else x1
        n = max(1, int((y1 - y0) * SS))
        t = np.linspace(0, 1, n)
        st = stops or [(0, a), (1, b)]
        ch = [np.interp(t, [s[0] for s in st], [s[1][i] for s in st]) for i in range(3)]
        arr = np.repeat(np.stack(ch, 1)[:, None, :], max(1, int((x1 - x0) * SS)), 1).astype(np.uint8)
        self.im.paste(Image.fromarray(arr), (int(x0 * SS), int(y0 * SS)))

    def rect(self, x0, y0, x1, y1, col, r=0, line=None, lw=1):
        self.d.rounded_rectangle((x0 * SS, y0 * SS, x1 * SS, y1 * SS), r * SS, fill=col, outline=line, width=int(lw * SS))

    def poly(self, pts, col):
        self.d.polygon(self._p(pts), fill=col)

    def ell(self, cx, cy, rx, ry=None, col=(255, 255, 255), line=None, lw=1):
        ry = rx if ry is None else ry
        self.d.ellipse(((cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS), fill=col, outline=line, width=int(lw * SS))

    def line(self, pts, col, w=1.0):
        self.d.line(self._p(pts), fill=col, width=max(1, int(w * SS)), joint="curve")

    def arc(self, cx, cy, rx, ry, a0, a1, col, w=1.0):
        self.d.arc(((cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS), a0, a1, fill=col, width=max(1, int(w * SS)))

    # ---- light
    def _blend(self, mask, col, mode="mix"):
        a = np.asarray(self.im, np.float32)
        m = np.clip(mask, 0, 1)[..., None]
        c = np.array(col, np.float32)
        out = a * (1 - m) + c * m if mode == "mix" else a + c * m if mode == "add" else a * (1 - m + m * c / 255)
        self.im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
        self.d = ImageDraw.Draw(self.im)

    def glow(self, cx, cy, r, col, k=1.0, p=2.0, ry=None, mode="add"):
        ry = r if ry is None else ry
        yy, xx = np.mgrid[0:self.im.height, 0:self.im.width].astype(np.float32) / SS
        q = np.sqrt(((xx - cx) / r) ** 2 + ((yy - cy) / ry) ** 2)
        self._blend(k * np.clip(1 - q, 0, 1) ** p, col, mode)

    def fog(self, y0, y1, col, k=0.8, cell=40, bias=0.35):
        n = noise(self.im.width, self.im.height, cell * SS, self.rng)
        yy = np.mgrid[0:self.im.height, 0:self.im.width][0].astype(np.float32) / SS
        band = np.clip((yy - y0) / max(1e-3, (y1 - y0)), 0, 1)
        band = np.sin(band * math.pi / 2)
        self._blend(k * band * np.clip((n - bias) * 2.2, 0, 1), col)

    def cloud(self, col, k=0.6, cell=40, bias=0.45, y0=0, y1=None, mode="mix"):
        y1 = self.h if y1 is None else y1
        n = noise(self.im.width, self.im.height, cell * SS, self.rng, 5)
        yy = np.mgrid[0:self.im.height, 0:self.im.width][0].astype(np.float32) / SS
        band = np.clip(np.minimum(yy - y0, y1 - yy) / max(1.0, (y1 - y0) * 0.25), 0, 1)
        self._blend(k * band * np.clip((n - bias) * 3.5, 0, 1), col, mode)

    def shade(self, k=0.5, p=1.6):
        yy, xx = np.mgrid[0:self.im.height, 0:self.im.width].astype(np.float32)
        q = np.sqrt(((xx / self.im.width - 0.5) * 1.35) ** 2 + ((yy / self.im.height - 0.5) * 1.35) ** 2)
        self._blend(k * np.clip(q * 1.25, 0, 1) ** p, (0, 0, 0))

    def grain(self, k=6):
        a = np.asarray(self.im, np.float32)
        n = self.rng.normal(0, k, (self.im.height // SS + 1, self.im.width // SS + 1)).repeat(SS, 0).repeat(SS, 1)[:self.im.height, :self.im.width, None]
        self.im = Image.fromarray(np.clip(a + n, 0, 255).astype(np.uint8))
        self.d = ImageDraw.Draw(self.im)

    def soft(self, fn, blur, k=1.0, mode="mix", col=(255, 255, 255)):
        """draw fn(canvas) white on black, blur it, and lay `col` through it"""
        t = C(self.w, self.h, (0, 0, 0))
        fn(t)
        m = np.asarray(t.im.convert("L").filter(ImageFilter.GaussianBlur(blur * SS)), np.float32) / 255 * k
        self._blend(m, col, mode)

    def rays(self, cx, cy, n, r, col, k=0.35, a0=0.0, spread=math.tau, duty=0.5):
        def f(t):
            for i in range(n):
                a = a0 + spread * i / n
                b = a + spread / n * duty
                t.poly([(cx, cy), (cx + math.cos(a) * r, cy + math.sin(a) * r), (cx + math.cos(b) * r, cy + math.sin(b) * r)], (255, 255, 255))
        self.soft(f, 0.3, k, "mix", col)

    # ---- lettering
    def text(self, s, cx, cy, w, h, fnt, col, out=None, ow=2.0, ext=0, extcol=None, col2=None, rot=0.0, anchor="mm", squash=False, skew=0.0):
        """Lettering fitted in a w x h box centred on (cx, cy): outline, drop extrusion, vertical two-colour fill."""
        if not s:
            return 0
        f0 = font(fnt, 200)
        b = f0.getbbox(s, anchor="ls")
        tw, th = b[2] - b[0], b[3] - b[1]
        k = min(w / tw, h / th)
        kx, ky = (w / tw, h / th) if squash else (k, k)
        size = 200 * max(kx, ky) * SS
        f = font(fnt, size)
        b = f.getbbox(s, anchor="ls")
        pad = int((ow + ext + 2) * SS) + 4
        W, H = b[2] - b[0] + 2 * pad, b[3] - b[1] + 2 * pad
        m = Image.new("L", (W, H), 0)
        ImageDraw.Draw(m).text((pad - b[0], pad - b[1]), s, font=f, fill=255, anchor="ls")
        if squash:
            iw, ih = int(tw * kx * SS), int(th * ky * SS)
            core = m.crop((pad, pad, W - pad, H - pad)).resize((max(1, iw), max(1, ih)), Image.LANCZOS)
            W, H = iw + 2 * pad, ih + 2 * pad
            m = Image.new("L", (W, H), 0)
            m.paste(core, (pad, pad))
        if skew:
            m = m.transform((W + int(abs(skew) * H), H), Image.AFFINE, (1, skew, -max(0, skew) * H if skew > 0 else 0, 0, 1, 0), Image.BICUBIC)
            W = m.width
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        fat = m
        if out is not None and ow > 0:
            fat = m.filter(ImageFilter.GaussianBlur(ow * SS * 0.55)).point(lambda v: min(255, max(0, (v - 18) * 9)))
        if ext:
            ec = extcol or (0, 0, 0)
            for i in range(int(ext * SS), 0, -1):
                sh = ImageChops.offset(fat, int(i * 0.5), i)
                layer.paste(ec + (255,), (0, 0), sh)
        if out is not None and ow > 0:
            layer.paste(tuple(out) + (255,), (0, 0), fat)
        fill = Image.new("RGBA", (W, H), tuple(col) + (255,))
        if col2 is not None:
            t = np.linspace(0, 1, H)
            t = np.clip((t - pad / H) / max(1e-3, 1 - 2 * pad / H), 0, 1)
            arr = np.zeros((H, W, 4), np.uint8)
            for i in range(3):
                arr[..., i] = (col[i] + (col2[i] - col[i]) * t)[:, None]
            arr[..., 3] = 255
            fill = Image.fromarray(arr)
        layer.paste(fill, (0, 0), m)
        if rot:
            layer = layer.rotate(rot, Image.BICUBIC, expand=True)
        px = cx * SS - layer.width / 2 if anchor[0] == "m" else cx * SS - pad if anchor[0] == "l" else cx * SS - layer.width + pad
        self.im.paste(layer, (int(px), int(cy * SS - layer.height / 2)), layer)
        self.d = ImageDraw.Draw(self.im)
        return (W - 2 * pad) / SS

    def sub(self, other, x, y, w=None, h=None, rot=0):
        im = other.im
        if w:
            im = im.resize((int(w * SS), int(h * SS)), Image.LANCZOS)
        if rot:
            im = im.rotate(rot, expand=True)
        self.im.paste(im, (int(x * SS), int(y * SS)))

    def out(self):
        return self.im.resize((int(self.w), int(self.h)), Image.LANCZOS)


def burst(c, cx, cy, r, col, n=14, k=0.78, rot=0.1):
    c.poly([(cx + math.cos(rot + i * math.pi / n) * (r if i % 2 == 0 else r * k), cy + math.sin(rot + i * math.pi / n) * (r if i % 2 == 0 else r * k)) for i in range(2 * n)], col)


def barcode(c, x, y, w, h, seed=3):
    r = random.Random(seed)
    c.rect(x, y, x + w, y + h, (245, 245, 245))
    q = x + w * 0.07
    while q < x + w * 0.92:
        b = r.choice([0.6, 0.6, 1.2, 1.8])
        c.rect(q, y + h * 0.1, q + b, y + h * 0.78, (15, 15, 15))
        q += b + r.choice([0.7, 0.9, 1.6])
