/* raster.js - tiny software pixel rasteriser.
 * Everything in the lab is drawn into a W x H Uint32 framebuffer by hand (no canvas paths, so no anti-aliasing):
 * shaded blobs, tapered capsules, bevelled polygons. Shading picks a colour from a limited palette ramp with
 * a narrow Bayer-dithered transition, so the result is real pixel art at one consistent pixel density. */
(function () {
  const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5].map(v => (v + 0.5) / 16);
  const LL = Math.hypot(-0.42, -0.62, 0.66);
  const LX = -0.42 / LL, LY = -0.62 / LL, LZ = 0.66 / LL;       // light from upper-left, towards viewer
  const L2 = Math.hypot(LX, LY), L2X = LX / L2, L2Y = LY / L2;

  function hex(c) { return [parseInt(c.slice(1, 3), 16), parseInt(c.slice(3, 5), 16), parseInt(c.slice(5, 7), 16)]; }
  function pack(r, g, b) { return (0xff000000 | (b << 16) | (g << 8) | r) >>> 0; }
  function ramp(list) { return list.map(c => { const [r, g, b] = hex(c); return pack(r, g, b); }); }
  function mixColor(a, b, t) {
    const ar = a & 255, ag = (a >> 8) & 255, ab = (a >> 16) & 255, br = b & 255, bg = (b >> 8) & 255, bb = (b >> 16) & 255;
    return pack((ar + (br - ar) * t) | 0, (ag + (bg - ag) * t) | 0, (ab + (bb - ab) * t) | 0);
  }
  const _mixCache = new Map();
  function mixRamp(a, b, t) {                       // palette-quantised blend of two ramps (for transitions)
    t = Math.max(0, Math.min(1, t)); const q = Math.round(t * 8); if (q === 0) return a; if (q === 8) return b;
    const k = a.id + '|' + b.id + '|' + q; let r = _mixCache.get(k);
    if (!r) { r = a.map((c, i) => mixColor(c, b[Math.min(i, b.length - 1)], q / 8)); r.id = k; _mixCache.set(k, r); }
    return r;
  }
  let _id = 0;
  function mk(list) { const r = ramp(list); r.id = 'r' + (_id++); return r; }

  // tissue height-field (extracted from the reference image, mirror-tiled -> seamless). filled by init()
  let TEX = null, TS = 48;
  function loadTissue(src) {
    return new Promise(res => {
      const im = new Image(); im.onload = () => {
        const c = document.createElement('canvas'); c.width = im.width; c.height = im.height;
        const x = c.getContext('2d'); x.drawImage(im, 0, 0); const d = x.getImageData(0, 0, c.width, c.height).data;
        TS = c.width; TEX = new Float32Array(TS * TS);
        for (let i = 0; i < TS * TS; i++) TEX[i] = d[i * 4] / 127.5 - 1; res();
      }; im.onerror = () => { fallbackTex(); res(); }; im.src = src;
    });
  }
  function fallbackTex() { TS = 48; TEX = new Float32Array(TS * TS); for (let i = 0; i < TEX.length; i++) TEX[i] = (Math.sin(i * 12.9898) * 43758.5453 % 1) * 2 - 1; }
  function tex(x, y, s) { if (!TEX) fallbackTex(); const tx = ((Math.floor(x * s) % TS) + TS) % TS, ty = ((Math.floor(y * s) % TS) + TS) % TS; return TEX[ty * TS + tx]; }

  function shade(v, x, y, n) {                      // ramp index 1..n-1 (0 is reserved for outlines), narrow dither band
    v = v < 0 ? 0 : v > 1 ? 1 : v;
    const f = 1 + v * (n - 2), i = Math.floor(f); let fr = f - i;
    fr = (fr - 0.38) / 0.3; if (fr < 0) fr = 0; else if (fr > 1) fr = 1;
    const k = i + (fr > BAYER[((y & 3) << 2) | (x & 3)] ? 1 : 0);
    return k > n - 1 ? n - 1 : k;
  }

  class Raster {
    constructor(w, h) {
      this.w = w; this.h = h; this.buf = new Uint32Array(w * h); this.mask = new Uint8Array(w * h);
      this.img = new ImageData(new Uint8ClampedArray(this.buf.buffer), w, h);
    }
    clear(c) { this.buf.fill(c); }
    clearMask() { this.mask.fill(0); }
    px(x, y, c) { x |= 0; y |= 0; if (x >= 0 && y >= 0 && x < this.w && y < this.h) this.buf[y * this.w + x] = c; }
    blend(x, y, c, t) { x |= 0; y |= 0; if (x < 0 || y < 0 || x >= this.w || y >= this.h) return; const i = y * this.w + x; this.buf[i] = mixColor(this.buf[i], c, t); }
    get(x, y) { x |= 0; y |= 0; return (x < 0 || y < 0 || x >= this.w || y >= this.h) ? 0 : this.buf[y * this.w + x]; }
    line(x0, y0, x1, y1, c, maskOnly) {
      x0 = Math.round(x0); y0 = Math.round(y0); x1 = Math.round(x1); y1 = Math.round(y1);
      const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1; let e = dx + dy, g = 0;
      while (g++ < 800) {
        if (!maskOnly || (x0 >= 0 && y0 >= 0 && x0 < this.w && y0 < this.h && this.mask[y0 * this.w + x0] && (maskOnly !== 'dot' || ((x0 + y0) & 1) === 0))) this.px(x0, y0, c);
        if (x0 === x1 && y0 === y1) break; const e2 = 2 * e; if (e2 >= dy) { e += dy; x0 += sx; } if (e2 <= dx) { e += dx; y0 += sy; }
      }
    }
    /* shaded ellipse. o: tex, texScale, bias, pulse, outline(false), mask(true), rim, spec */
    blob(cx, cy, rx, ry, rot, rp, o) {
      o = o || {}; const w = this.w, h = this.h, buf = this.buf, n = rp.length;
      rx = Math.max(rx, 0.7); ry = Math.max(ry, 0.7);
      const cs = Math.cos(rot), sn = Math.sin(rot), ex = Math.max(rx, ry) + 1;
      const x0 = Math.max(0, Math.floor(cx - ex)), x1 = Math.min(w - 1, Math.ceil(cx + ex)), y0 = Math.max(0, Math.floor(cy - ex)), y1 = Math.min(h - 1, Math.ceil(cy + ex));
      const ta = o.tex === undefined ? 0.28 : o.tex, ts = o.texScale || 1, bias = o.bias || 0, pulse = o.pulse || 0, rim = o.rim === undefined ? 0.9 : o.rim;
      const mr = Math.min(rx, ry), thr = 1 - Math.min(0.55, 1.15 / mr), thr2 = thr * thr, ol = o.outline !== false;
      const ox = Math.round(cx), oy = Math.round(cy);
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
        const dx = x + 0.5 - cx, dy = y + 0.5 - cy, u = (dx * cs + dy * sn) / rx, v = (-dx * sn + dy * cs) / ry, d2 = u * u + v * v;
        if (d2 > 1) continue;
        const i = y * w + x;
        if (ol && d2 > thr2 && mr > 1.6) { buf[i] = rp[0]; if (o.mask) this.mask[i] = 1; continue; }
        const nz = Math.sqrt(1 - d2), nx = u * cs - v * sn, ny = u * sn + v * cs;
        const l = nx * LX + ny * LY + nz * LZ;
        let val = 0.46 + 0.5 * l + bias + pulse - (d2 > 0.55 ? (d2 - 0.55) * rim * 0.5 : 0);
        if (ta) val += tex(x - ox, y - oy, ts) * ta * 0.5;
        if (o.spec && l > 0.9 && val > 0.9) val = 1.2;
        buf[i] = rp[shade(val, x, y, n)];
        if (o.mask) this.mask[i] = 1;
      }
    }
    /* tapered capsule from (x0,y0,r0) to (x1,y1,r1) with cylinder shading. o: bands, tex, bias, outline, tipDark */
    capsule(ax, ay, r0, bx, by, r1, rp, o) {
      o = o || {}; const w = this.w, h = this.h, buf = this.buf, n = rp.length;
      const MINR = 0.75; r0 = Math.max(r0, MINR); r1 = Math.max(r1, MINR);
      const ex = Math.max(r0, r1) + 1;
      const x0 = Math.max(0, Math.floor(Math.min(ax, bx) - ex)), x1 = Math.min(w - 1, Math.ceil(Math.max(ax, bx) + ex));
      const y0 = Math.max(0, Math.floor(Math.min(ay, by) - ex)), y1 = Math.min(h - 1, Math.ceil(Math.max(ay, by) + ex));
      const dx = bx - ax, dy = by - ay, len2 = dx * dx + dy * dy || 1e-6;
      const ta = o.tex === undefined ? 0.2 : o.tex, bias = o.bias || 0, ol = o.outline !== false, bands = o.bands || 0, ts = o.texScale || 1;
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
        const px = x + 0.5, py = y + 0.5;
        let t = ((px - ax) * dx + (py - ay) * dy) / len2; t = t < 0 ? 0 : t > 1 ? 1 : t;
        const cx = ax + dx * t, cy = ay + dy * t, r = r0 + (r1 - r0) * t, ox = px - cx, oy = py - cy, d2 = (ox * ox + oy * oy) / (r * r);
        if (d2 > 1) continue;
        const i = y * w + x;
        if (ol && r > 1.5 && d2 > (1 - 1.1 / r) * (1 - 1.1 / r)) { buf[i] = rp[0]; if (o.mask) this.mask[i] = 1; continue; }
        const nz = Math.sqrt(1 - d2), nx = ox / r, ny = oy / r, l = nx * LX + ny * LY + nz * LZ;
        let val = 0.44 + 0.52 * l + bias;
        if (r <= 1.5) val = 0.5 + bias * 0.5 + (l > 0 ? 0.12 : -0.2);
        if (bands) { const f = (t * bands) % 1; if (f < 0.16) val -= 0.2; }
        if (ta) val += tex(x, y, ts) * ta * 0.4;
        if (o.tipDark) val -= t * 0.08;
        buf[i] = rp[shade(val, x, y, n)];
        if (o.mask) this.mask[i] = 1;
      }
    }
    /* bevelled polygon (bone plates, spikes, teeth). o: g (axis [x0,y0,x1,y1]), bands, bevel, bias, tex */
    poly(pts, rp, o) {
      o = o || {}; const w = this.w, h = this.h, buf = this.buf, n = rp.length, m = pts.length;
      let minx = 1e9, maxx = -1e9, miny = 1e9, maxy = -1e9;
      for (const p of pts) { if (p[0] < minx) minx = p[0]; if (p[0] > maxx) maxx = p[0]; if (p[1] < miny) miny = p[1]; if (p[1] > maxy) maxy = p[1]; }
      const x0 = Math.max(0, Math.floor(minx)), x1 = Math.min(w - 1, Math.ceil(maxx)), y0 = Math.max(0, Math.floor(miny)), y1 = Math.min(h - 1, Math.ceil(maxy));
      const bw = o.bevel === undefined ? 2.2 : o.bevel, ola = o.outline === undefined ? 0.95 : o.outline, bias = o.bias || 0, ta = o.tex === undefined ? 0.35 : o.tex;
      const ax = o.g ? o.g[0] : 0, ay = o.g ? o.g[1] : 0, gx = o.g ? o.g[2] - o.g[0] : 0, gy = o.g ? o.g[3] - o.g[1] : 1, gl = gx * gx + gy * gy || 1;
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
        const px = x + 0.5, py = y + 0.5; let inside = false;
        for (let i = 0, j = m - 1; i < m; j = i++) {
          const a = pts[i], b = pts[j];
          if ((a[1] > py) !== (b[1] > py) && px < (b[0] - a[0]) * (py - a[1]) / (b[1] - a[1]) + a[0]) inside = !inside;
        }
        if (!inside) continue;
        let md = 1e9, nxo = 0, nyo = 0;
        for (let i = 0; i < m; i++) {
          const a = pts[i], b = pts[(i + 1) % m], ex = b[0] - a[0], ey = b[1] - a[1], el = ex * ex + ey * ey || 1e-6;
          let t = ((px - a[0]) * ex + (py - a[1]) * ey) / el; t = t < 0 ? 0 : t > 1 ? 1 : t;
          const qx = a[0] + ex * t, qy = a[1] + ey * t, d = Math.hypot(px - qx, py - qy);
          if (d < md) { md = d; nxo = d > 1e-4 ? (qx - px) / d : 0; nyo = d > 1e-4 ? (qy - py) / d : 0; }
        }
        const i = y * w + x;
        if (md < ola) { buf[i] = rp[0]; continue; }
        const g = o.g ? ((px - ax) * gx + (py - ay) * gy) / gl : 0.5;
        let val = 0.58 - 0.22 * g + bias;
        if (md < bw) { const k = 1 - md / bw, facing = nxo * L2X + nyo * L2Y; val += k * 0.42 * facing - k * 0.08; }
        if (o.bands) { const f = (g * o.bands) % 1; if (f < 0.13) val -= 0.2; }
        if (ta) val += tex(x, y, 1) * ta * 0.4;
        buf[i] = rp[shade(val, x, y, n)];
      }
    }
    /* dithered dark ellipse on the ground (shadow) */
    shadow(cx, cy, rx, ry, k) {
      const w = this.w, h = this.h, buf = this.buf; rx = Math.max(rx, 1); ry = Math.max(ry, 1);
      for (let y = Math.max(0, Math.floor(cy - ry)); y <= Math.min(h - 1, Math.ceil(cy + ry)); y++)
        for (let x = Math.max(0, Math.floor(cx - rx)); x <= Math.min(w - 1, Math.ceil(cx + rx)); x++) {
          const u = (x + 0.5 - cx) / rx, v = (y + 0.5 - cy) / ry, d = u * u + v * v; if (d > 1) continue;
          const t = (1 - d) * k * 2.2, thr = BAYER[((y & 3) << 2) | (x & 3)];
          const a = t > 1 ? 1 : t; if (a > thr * 0.95) { const i = y * w + x; buf[i] = mixColor(buf[i], 0xff030102, d < 0.45 ? 0.82 : 0.66); }
        }
    }
  }
  window.PX = { Raster, mk, ramp, hex, pack, mixColor, mixRamp, loadTissue, tex, shade, BAYER };
})();
