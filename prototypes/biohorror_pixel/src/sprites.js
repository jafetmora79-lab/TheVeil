/* sprites.js - sprite-pack runtime. Pure drawing/data: no animation logic lives here.
 *  - loads a pack (pack.json + palette.json + PNGs) over http(s), or the embedded copy (src/sprites_data.js) from file://
 *  - stores each part as palette-INDEX arrays so themes can recolour and the heartbeat can shift shades (palette is configurable, any size)
 *  - drawSprite: rotate/scale/flip with nearest-neighbour (+ optional 5-tap majority vote that keeps edges crisp, "rotsprite-lite")
 *  - drawBent: textured strip bent along a spine (tentacles), inverse-mapped so there are no gaps
 * Manifest coordinates are in the pack's own pixels (top-left origin, y down). */
(function () {
  const PPU_BASE = 1.6;                 // art px per rig unit at res 1
  const Sprites = { packs: {}, pack: null, name: null, on: false, stats: { drawn: 0, fallback: 0, missing: {} }, lutCache: {}, hex2id: null };

  const hexToPacked = h => PX.pack(parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16));
  function loadImage(src) { return new Promise((res, rej) => { const im = new Image(); im.onload = () => res(im); im.onerror = () => rej(new Error('image ' + src)); im.src = src; }); }

  async function fetchPack(name) {
    const base = 'assets/sprites/' + name + '/';
    const pack = await (await fetch(base + 'pack.json', { cache: 'no-store' })).json();
    const palette = await (await fetch(base + (pack.palette || 'palette.json'), { cache: 'no-store' })).json();
    const images = {}; for (const p of Object.values(pack.parts)) images[p.file] = base + p.file + '?v=' + Date.now();
    return { pack, palette, images };
  }
  async function decode(raw) {
    const { pack, palette, images } = raw, ent = [null], map = new Map();
    for (const rn of Object.keys(palette.ramps)) palette.ramps[rn].forEach((h, k, a) => { ent.push({ ramp: rn, k, n: a.length, hex: h, packed: hexToPacked(h) }); map.set(h.slice(1).toLowerCase(), ent.length - 1); });
    const parts = {}, off = { n: 0 };
    for (const [name, def] of Object.entries(pack.parts)) {
      const im = await loadImage(images[def.file]), c = document.createElement('canvas'); c.width = im.width; c.height = im.height;
      const g = c.getContext('2d', { willReadFrequently: true }); g.drawImage(im, 0, 0); const d = g.getImageData(0, 0, c.width, c.height).data;
      const n = c.width * c.height, idx = new Uint16Array(n), rawc = new Uint32Array(n);
      for (let i = 0; i < n; i++) {
        const a = d[i * 4 + 3]; if (a < 128) continue;
        const key = ((1 << 24) | (d[i * 4] << 16) | (d[i * 4 + 1] << 8) | d[i * 4 + 2]).toString(16).slice(1), id = map.get(key);
        if (id) idx[i] = id; else { idx[i] = 0xFFFF; rawc[i] = PX.pack(d[i * 4], d[i * 4 + 1], d[i * 4 + 2]); off.n++; }
      }
      parts[name] = { name, w: c.width, h: c.height, idx, raw: rawc, pivot: def.pivot, anchors: def.anchors || {}, visible: def.visible || [c.width, c.height], overlap: def.overlap_px || 0, variants: [name].concat(def.variants || []), left: def.left || null, whole: !!def.whole };
    }
    return { name: pack.name, res: pack.res || 1, ppu: pack.art_px_per_unit || PPU_BASE * (pack.res || 1), rotation: pack.rotation || 'vote', placeholder: !!pack.placeholder, entries: ent, parts, offPalette: off.n };
  }
  Sprites.load = async function (name, opt) {
    opt = opt || {}; let raw = null, via = '';
    const embedded = window.SPRITE_PACKS && window.SPRITE_PACKS[name];
    if (location.protocol !== 'file:' && !opt.embeddedOnly) { try { raw = await fetchPack(name); via = 'files'; } catch (e) { raw = null; } }
    if (!raw && embedded) { raw = { pack: embedded.pack, palette: embedded.palette, images: embedded.images }; via = 'embedded'; }
    if (!raw) throw new Error('sprite pack not found: ' + name);
    const p = await decode(raw); p.via = via; this.packs[name] = p; this.lutCache = {}; return p;
  };
  Sprites.use = function (name) { this.pack = this.packs[name] || null; this.name = name; this.lutCache = {}; };
  Sprites.reset = function () { this.stats.drawn = 0; this.stats.fallback = 0; this.stats.missing = {}; };
  Sprites.get = function (name) { return this.pack ? this.pack.parts[name] || null : null; };
  Sprites.miss = function (what) { this.stats.fallback++; this.stats.missing[what] = 1; };
  /* pick one of a part's interchangeable variants (asymmetry without extra logic); a left-specific variant wins on the left side */
  Sprites.pick = function (base, key, left) {
    const p = this.get(base); if (!p) return null;
    if (left && p.left && this.pack.parts[p.left]) return this.pack.parts[p.left];
    const v = p.variants; return this.pack.parts[v[Math.abs(key | 0) % v.length]] || p;
  };
  Sprites.artScale = function (cam) { return cam.S / this.pack.ppu; };

  /* palette-index -> packed colour for a theme (+ heartbeat shift). CRIMSON = colours exactly as painted. */
  Sprites.lut = function (themeName, shift) {
    const key = this.name + '|' + themeName + '|' + shift; let l = this.lutCache[key]; if (l) return l;
    const ent = this.pack.entries, th = THEMES[themeName]; l = new Uint32Array(ent.length);
    // shades by ramp for shifting (entries of one ramp are consecutive)
    for (let i = 1; i < ent.length; i++) {
      const e = ent[i]; let src = e;
      if (shift && e.k < e.n - 1) src = ent[i + 1];
      if (themeName === 'CRIMSON' || !th || !th[e.ramp]) { l[i] = src.packed; continue; }
      const t = e.n > 1 ? src.k / (src.n - 1) : 0, r = th[e.ramp], pos = t * (r.length - 1), i0 = Math.floor(pos), i1 = Math.min(r.length - 1, i0 + 1);
      l[i] = PX.mixColor(r[i0], r[i1], pos - i0);
    }
    return this.lutCache[key] = l;
  };

  /* ------- drawSprite: pivot of the part lands on (px,py) in buffer px; ang rotates; sx,sy buffer px per art px; flip mirrors x about the pivot ------- */
  const OFF5 = [[0, 0], [-0.25, -0.25], [0.25, -0.25], [-0.25, 0.25], [0.25, 0.25]];
  Sprites.drawSprite = function (R, p, px, py, ang, sx, sy, flip, lut) {
    if (!p || sx <= 0 || sy <= 0) return;
    const cs = Math.cos(ang), sn = Math.sin(ang), fx = flip ? -1 : 1, pu = p.pivot[0] + 0.5, pv = p.pivot[1] + 0.5;
    let x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9;
    for (const [u, v] of [[0, 0], [p.w, 0], [0, p.h], [p.w, p.h]]) {
      const lx = fx * (u - pu) * sx, ly = (v - pv) * sy, X = px + cs * lx - sn * ly, Y = py + sn * lx + cs * ly;
      if (X < x0) x0 = X; if (X > x1) x1 = X; if (Y < y0) y0 = Y; if (Y > y1) y1 = Y;
    }
    x0 = Math.max(0, Math.floor(x0)); y0 = Math.max(0, Math.floor(y0)); x1 = Math.min(R.w - 1, Math.ceil(x1)); y1 = Math.min(R.h - 1, Math.ceil(y1));
    const idx = p.idx, raw = p.raw, w = p.w, h = p.h, buf = R.buf, vote = this.pack.rotation !== 'nearest' && !(Math.abs(ang) < 1e-4 && Math.abs(sx - Math.round(sx)) < 1e-3 && Math.abs(sy - Math.round(sy)) < 1e-3);
    const isx = 1 / (sx * fx), isy = 1 / sy; this.stats.drawn++;
    const ids = [0, 0, 0, 0, 0];
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      let best = -1;
      const taps = vote ? 5 : 1; let opaque = 0;
      for (let t = 0; t < taps; t++) {
        const dx = x + 0.5 + (vote ? OFF5[t][0] : 0) - px, dy = y + 0.5 + (vote ? OFF5[t][1] : 0) - py;
        const lx = cs * dx + sn * dy, ly = -sn * dx + cs * dy, u = Math.floor(pu + lx * isx), v = Math.floor(pv + ly * isy);
        let id = -1; if (u >= 0 && v >= 0 && u < w && v < h) { const i = v * w + u; if (idx[i]) id = i; }
        ids[t] = id; if (id >= 0) opaque++;
      }
      if (vote ? opaque < 3 : opaque < 1) continue;
      if (!vote) best = ids[0]; else {                       // majority colour among the opaque taps (centre tap breaks ties)
        let bc = 0; for (let a = 0; a < 5; a++) { if (ids[a] < 0) continue; let c = 0; for (let b = 0; b < 5; b++) if (ids[b] >= 0 && idx[ids[b]] === idx[ids[a]] && raw[ids[b]] === raw[ids[a]]) c++; if (c > bc || (c === bc && a === 0)) { bc = c; best = ids[a]; } }
      }
      const e = idx[best]; buf[y * R.w + x] = e === 0xFFFF ? raw[best] : lut[e];
    }
  };

  /* ------- drawBent: strip painted straight along +x, pivot at the root, anchors.tip at the tip; spine = [[x,y],...] buffer px ------- */
  Sprites.drawBent = function (R, p, spine, thick, lut) {
    if (!p || spine.length < 2) return;
    const tip = p.anchors.tip || [p.w - 3, p.pivot[1]], pu = p.pivot[0] + 0.5, pv = p.pivot[1] + 0.5, Lart = tip[0] - p.pivot[0];
    const n = spine.length, cum = [0], segs = [];
    for (let i = 1; i < n; i++) { const dx = spine[i][0] - spine[i - 1][0], dy = spine[i][1] - spine[i - 1][1], l = Math.hypot(dx, dy) || 1e-6; segs.push([dx / l, dy / l, l]); cum.push(cum[i - 1] + l); }
    const total = cum[n - 1]; if (total < 0.5) return;
    const kArt = Lart / total, rootExt = pu / kArt, tipExt = Math.max(0, p.w - pu - Lart) / kArt;       // spine arc px -> art px, and how far the strip overhangs each end
    let x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9; for (const q of spine) { x0 = Math.min(x0, q[0]); x1 = Math.max(x1, q[0]); y0 = Math.min(y0, q[1]); y1 = Math.max(y1, q[1]); }
    const m = (p.h / 2 + 2) * thick + rootExt + tipExt + 2; x0 = Math.max(0, Math.floor(x0 - m)); y0 = Math.max(0, Math.floor(y0 - m)); x1 = Math.min(R.w - 1, Math.ceil(x1 + m)); y1 = Math.min(R.h - 1, Math.ceil(y1 + m));
    const idx = p.idx, raw = p.raw, buf = R.buf, w = p.w, h = p.h; this.stats.drawn++;
    for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
      const X = x + 0.5, Y = y + 0.5; let bd = 1e18, bi = 0, bt = 0;
      for (let i = 0; i < n - 1; i++) {                                  // closest point on the polyline (end segments extend past the ends)
        const q = spine[i], s = segs[i]; let t = (X - q[0]) * s[0] + (Y - q[1]) * s[1];
        const lo = i === 0 ? -rootExt : 0, hi = i === n - 2 ? s[2] + tipExt : s[2]; t = t < lo ? lo : t > hi ? hi : t;
        const dx = X - (q[0] + s[0] * t), dy = Y - (q[1] + s[1] * t), d = dx * dx + dy * dy; if (d < bd) { bd = d; bi = i; bt = t; }
      }
      const q = spine[bi], sg = segs[bi], sign = sg[0] >= 0 ? 1 : -1;     // normal that points screen-up whichever way the spine runs (keeps the lighting right)
      const side = (X - (q[0] + sg[0] * bt)) * sg[1] * sign + (Y - (q[1] + sg[1] * bt)) * -sg[0] * sign;
      const u = Math.floor(pu + (cum[bi] + bt) * kArt), v = Math.floor(pv - side / thick);
      if (u < 0 || v < 0 || u >= w || v >= h) continue;
      const i = v * w + u, e = idx[i]; if (!e) continue; buf[y * R.w + x] = e === 0xFFFF ? raw[i] : lut[e];
    }
  };
  window.Sprites = Sprites;
})();
