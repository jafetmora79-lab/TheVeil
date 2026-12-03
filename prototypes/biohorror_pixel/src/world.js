/* world.js - pixel ground plane, training dummy (the fictional target), particles, camera shake. */
(function () {
  const { clamp, lerp } = PXU;
  function hash(x, y) { let h = (x * 374761393 + y * 668265263) | 0; h = (h ^ (h >>> 13)) * 1274126177 | 0; return ((h ^ (h >>> 16)) >>> 0) / 4294967296; }
  const G = PALS.GROUND, WOOD = PALS.WOOD, SACK = PALS.SACK, STR = PALS.BAG_STR;
  const DUST = PX.pack(96, 80, 74);
  const TILE = 64;

  const World = {
    dummy: { x: 140, z: 22, sway: 0, swayV: 0, flash: 0, hits: 0, spawn: 1, lastHit: 0 },
    parts: [], shake: 0, time: 0,
    emit(p) { if (this.parts.length > 600) return; p.t = 0; this.parts.push(p); },
    update(dt) {
      this.time += dt; const d = this.dummy;
      d.swayV += (-90 * d.sway - 5.5 * d.swayV) * dt; d.sway += d.swayV * dt; d.flash = Math.max(0, d.flash - dt * 5); d.spawn = Math.max(0, d.spawn - dt * 2.5);
      this.shake = Math.max(0, this.shake - dt * 9);
      for (let i = this.parts.length - 1; i >= 0; i--) {
        const p = this.parts[i]; p.t += dt; if (p.t > p.life) { this.parts.splice(i, 1); continue; }
        p.vy -= (p.grav || 100) * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt;
        if (p.y < 0) { p.y = 0; p.vy *= -0.25; p.vx *= 0.6; p.vz *= 0.6; }
      }
    },
    ensureTarget(c, range) {
      const d = this.dummy, dist = Math.hypot(d.x - c.x, d.z - c.z), want = range * 0.8;
      if (dist > range * 1.7 || dist < range * 0.35) {
        const side = c.face >= 0 ? 1 : -1; d.x = c.x + side * want; d.z = c.z + want * 0.22; d.sway = 0; d.swayV = 0; d.spawn = 1;
        for (let i = 0; i < 10; i++) this.emit({ x: d.x + (Math.random() - 0.5) * 8, y: 1, z: d.z + (Math.random() - 0.5) * 4, vx: (Math.random() - 0.5) * 30, vy: 10 + Math.random() * 16, vz: (Math.random() - 0.5) * 14, life: 0.5, col: 'dust', size: 1, grav: 70 });
      }
    },
    hitDummy(c, dx, dz, power) {
      const d = this.dummy; const dist = Math.hypot(d.x - c.x, d.z - c.z); if (dist > RIG.atk.range[c.atk ? c.atk.st : 0] * 1.35 + 10) return false;
      d.swayV += dx * 150 * power; d.flash = 1; d.hits++; d.lastHit = this.time;
      for (let i = 0; i < 9 + power * 12; i++) this.emit({ x: d.x, y: 12 + Math.random() * 18, z: d.z + 2, vx: dx * (30 + Math.random() * 80 * power) + (Math.random() - 0.5) * 30, vy: 24 + Math.random() * 40, vz: dz * 30 + (Math.random() - 0.5) * 30, life: 0.5 + Math.random() * 0.6, col: 'straw', size: Math.random() < 0.35 ? 2 : 1, grav: 160 });
      return true;
    },
    camSnap(cam) { cam.x = Math.round(cam.x * cam.S) / cam.S; cam.z = Math.round(cam.z * cam.S * cam.kZ) / (cam.S * cam.kZ); },

    drawGround(R, cam, spot) {
      const w = R.w, h = R.h, S = cam.S, kZ = cam.kZ, buf = R.buf, n = G.length, k = Math.max(1, Math.round(w / 320));   // k = buffer pixels per ground texel (1 at native, 2 on the 2x buffer)
      const tpx = TILE * S, tpz = TILE * S * kZ;
      for (let y = 0; y < h; y += k) {
        const wz = ((y + k / 2 - cam.cy) / (S * kZ)) + cam.z, uz = wz / TILE, cz = Math.floor(uz), fz = uz - cz, dzp = Math.min(fz, 1 - fz) * tpz / k, zl = fz < 0.5 ? 1 : 0;
        for (let x = 0; x < w; x += k) {
          const wx = ((x + k / 2 - cam.cx) / S) + cam.x, ux = wx / TILE, cx = Math.floor(ux), fx = ux - cx, dxp = Math.min(fx, 1 - fx) * tpx / k;
          const hv = hash(cx, cz);
          let v = 0.30 + hv * 0.16;
          const tx = Math.floor((x + cam.x * S) / k), ty = Math.floor((y + cam.z * S * kZ) / k);
          const nz = hash(tx >> 1, ty >> 1), nz2 = hash((tx >> 2) + 77, (ty >> 2) + 31);
          v += (nz - 0.5) * 0.10 + (nz2 - 0.5) * 0.10;
          if (hash(cx + 9, cz - 4) < 0.22) v -= 0.07 * (0.5 + nz2);
          if (dxp < 0.9 || dzp < 0.9) v = 0.02 + (nz > 0.7 ? 0.05 : 0);
          else if (dxp < 1.9 && fx > 0.5 || dzp < 1.9 && zl === 0) v += 0.05;
          const dx = (x + k / 2 - cam.cx) / (w * 0.5), dy = (y + k / 2 - h * 0.55) / (h * 0.55), r2 = dx * dx * 0.7 + dy * dy;
          v += (spot ? 0.20 : 0.1) * (1 - Math.min(1, r2 * 1.1)) - Math.max(0, r2 - 0.55) * 0.55;
          const col = G[PX.shade(v, (x / k) | 0, (y / k) | 0, n)];
          for (let yy = 0; yy < k && y + yy < h; yy++) { const o = (y + yy) * w + x; for (let xx = 0; xx < k && x + xx < w; xx++) buf[o + xx] = col; }
        }
      }
    },
    decals(R, cam) {            // debris from the lab floor: bone shards, ichor puddles, ribs (deterministic per tile)
      const S = cam.S, x0 = Math.floor((cam.x - cam.cx / S) / TILE) - 1, x1 = Math.floor((cam.x + (R.w - cam.cx) / S) / TILE) + 1;
      const z0 = Math.floor((cam.z - cam.cy / (S * cam.kZ)) / TILE) - 1, z1 = Math.floor((cam.z + (R.h - cam.cy) / (S * cam.kZ)) / TILE) + 1;
      const th = THEMES.CRIMSON;
      for (let cz = z0; cz <= z1; cz++) for (let cx = x0; cx <= x1; cx++) {
        const hv = hash(cx * 3 + 1, cz * 7 + 5); if (hv > 0.34) continue;
        const wx = (cx + hash(cx, cz + 11)) * TILE, wz = (cz + hash(cx + 5, cz)) * TILE;
        const sx = cam.cx + (wx - cam.x) * S, sy = cam.cy + (wz - cam.z) * cam.kZ * S;
        if (sx < -20 || sx > R.w + 20 || sy < -20 || sy > R.h + 20) continue;
        const k = hash(cx - 2, cz + 9);
        if (k < 0.45) { R.blob(sx, sy, (5 + k * 8) * S, (2.4 + k * 3) * S * cam.kZ * 1.4, 0, th.fleshDark, { tex: 0.2, outline: false, rim: 0 }); }
        else if (k < 0.8) { const a = hash(cx, cz) * 3.14, l = (2.5 + k * 3) * S; R.capsule(sx - Math.cos(a) * l, sy - Math.sin(a) * l * cam.kZ, 1.1 * S + 0.3, sx + Math.cos(a) * l, sy + Math.sin(a) * l * cam.kZ, 0.8 * S + 0.3, th.bone, { tex: 0.2, bias: -0.42 }); }
        else { for (let q = 0; q < 3; q++) { R.blob(sx + q * 3.5 * S, sy + (q & 1) * S, 1.6 * S + 0.6, 1.0 * S + 0.4, 0.2, th.bone, { tex: 0.2, bias: -0.42 }); } }
      }
    },
    drawDummy(R, cam, P) {
      const d = this.dummy; if (d.spawn > 0.95) return;
      const S = cam.S, Hs = d.sway * 0.55, fl = d.flash * 0.6, drop = d.spawn * 14;
      const pt = (x, y) => P(d.x + x + Hs * (y / 36) * 36 * 0.5 * 0.05 * 10 * (y / 36), y + drop, d.z);
      const [bx, by] = P(d.x, 0, d.z);
      R.shadow(bx, by + 1, 10 * S, 5 * S * cam.kZ * 1.6, 0.8);
      R.blob(bx, by - 1.5 * S, 8.5 * S, 3.2 * S * 1.1, 0, WOOD, { tex: 0.25 });
      const [p0x, p0y] = pt(0, 2), [p1x, p1y] = pt(0, 38);
      R.capsule(p0x, p0y, 2.2 * S, p1x, p1y, 1.8 * S, WOOD, { tex: 0.3, bands: 0 });
      const [c0x, c0y] = pt(-13, 27), [c1x, c1y] = pt(13, 27);
      R.capsule(c0x, c0y, 1.5 * S, c1x, c1y, 1.5 * S, WOOD, { tex: 0.3 });
      const [tx, ty] = pt(0, 24); R.blob(tx, ty, 7.6 * S, 10.5 * S * cam.kY * 1.05, 0, SACK, { tex: 0.35, bias: fl, spec: false });
      const [hx, hy] = pt(0, 38); R.blob(hx, hy, 5.2 * S, 5.6 * S, 0, SACK, { tex: 0.35, bias: fl });
      // stitched X + straw tufts + scratches that accumulate with hits
      const dk = SACK[0];
      R.line(tx - 3.5 * S, ty - 3 * S, tx + 3.5 * S, ty + 3 * S, dk); R.line(tx + 3.5 * S, ty - 3 * S, tx - 3.5 * S, ty + 3 * S, dk);
      R.px(hx - 1.6 * S, hy - 0.8 * S, dk); R.px(hx + 1.6 * S, hy - 0.8 * S, dk); R.line(hx - 1.5 * S, hy + 1.8 * S, hx + 1.5 * S, hy + 1.8 * S, dk);
      const [s0x, s0y] = pt(-12, 26); const [s1x, s1y] = pt(12, 26);
      for (let i = 0; i < 4; i++) { R.line(s0x, s0y, s0x - 2 * S, s0y + (2 + i) * S * 0.6, STR[2 + (i & 1)]); R.line(s1x, s1y, s1x + 2 * S, s1y + (2 + i) * S * 0.6, STR[2 + (i & 1)]); }
      for (let i = 0; i < Math.min(d.hits, 5); i++) R.line(tx - 4 * S + i * 1.8 * S, ty - 5 * S, tx - 1 * S + i * 2 * S, ty + (4 + i % 2) * S, SACK[0]);
    },
    drawParticles(R, cam, th) {
      const S = cam.S;
      for (const p of this.parts) {
        const x = cam.cx + (p.x - cam.x) * S, y = cam.cy + ((p.z - cam.z) * cam.kZ - p.y * cam.kY) * S, k = 1 - p.t / p.life;
        let c;
        switch (p.col) { case 'flesh': c = th.flesh[2 + ((p.t * 20) | 0) % 3]; break; case 'bone': c = th.bone[4]; break; case 'glow': c = th.glow[3]; break; case 'straw': c = STR[2 + ((p.t * 25) | 0) % 3]; break; default: c = k > 0.4 ? DUST : PX.mixColor(DUST, 0xff101010, 0.5); }
        const kk = Math.max(1, Math.round(R.w / 320)), sz = (p.size > 1 ? 2 : 1) * kk; for (let a = 0; a < sz; a++) for (let b = 0; b < sz; b++) R.px(x + a, y + b, c);
      }
    }
  };
  window.World = World; window.hash2 = hash;
})();
