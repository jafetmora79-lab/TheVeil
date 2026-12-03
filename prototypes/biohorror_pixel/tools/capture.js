// Produces all screenshots / sheets / component PNGs:  node tools/capture.js
const { chromium } = require('playwright'); const path = require('path'), fs = require('fs'), { execFileSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..'), SS = ROOT + '/assets/screenshots', CP = ROOT + '/assets/components';
const save = (f, url) => fs.writeFileSync(f, Buffer.from(url.split(',')[1], 'base64'));
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message)); 
  await p.goto('file://' + ROOT + '/index.html?manual=1'); await p.waitForFunction(() => window.Lab && !document.getElementById('loading'));
  for (let s = 1; s <= 6; s++) {                       // full UI screenshots, close-up + gameplay scale
    for (const v of ['close', 'game']) {
      await p.evaluate(([s, v]) => { Lab.selectStage(s - 1); Lab.setView(v); Lab.C.x = 0; Lab.C.z = 0; Lab.C.resetFeet(); Lab.sim(3, { mx: 0, mz: 0 }); }, [s, v]);
      await p.screenshot({ path: `${SS}/stage_${s}_${v === 'close' ? 'closeup' : 'gameplay'}.png` });
    }
  }
  // evolve strip I -> II -> ... -> VI (every stage transition, 6 frames each is too many: 8 frames of I->II and V->VI)
  for (const [from, name] of [[0, 'I_to_II'], [4, 'V_to_VI']]) {
    const url = await p.evaluate(([from]) => {
      Lab.selectStage(from); Lab.setView('close'); Lab.C.x = 0; Lab.C.z = 0; Lab.sim(1.5, { mx: 0, mz: 0 }); Lab.doEvolve();
      const W = 320, H = 200, sc = 2, n = 8, sh = document.createElement('canvas'); sh.width = 4 * W * sc; sh.height = 2 * H * sc; const g = sh.getContext('2d'); g.imageSmoothingEnabled = false;
      const t = document.createElement('canvas'); t.width = W; t.height = H;
      for (let i = 0; i < n; i++) { Lab.sim(0.23, { mx: 0, mz: 0 }); t.getContext('2d').putImageData(Lab.R.img, 0, 0); g.drawImage(t, (i % 4) * W * sc, Math.floor(i / 4) * H * sc, W * sc, H * sc); }
      return sh.toDataURL();
    }, [from]);
    save(`${SS}/evolve_${name}.png`, url);
  }
  // modular lab: grafts + recolor
  const mod = await p.evaluate(() => {
    const W = 320, H = 200, sc = 2, sh = document.createElement('canvas'); sh.width = 4 * W * sc; sh.height = 1 * H * sc; const g = sh.getContext('2d'); g.imageSmoothingEnabled = false; const t = document.createElement('canvas'); t.width = W; t.height = H;
    const cfgs = [
      { st: 1, graft: { plates: 5 } }, { st: 1, graft: { plates: 5, tent: 5 } }, { st: 3, graft: { eyes: 5, mouth: 5 }, mirror: true }, { st: 5, theme: 'NECROTIC', graft: { core: 2 } }];
    cfgs.forEach((c, i) => { Lab.selectStage(c.st); for (const k in Lab.C.graft) Lab.C.graft[k] = c.graft[k] === undefined ? null : c.graft[k]; Lab.C.mirror = !!c.mirror; Lab.C.themeName = c.theme || 'CRIMSON'; Lab.C.resetFeet(); Lab.C.x = 0; Lab.C.z = 0; Lab.setView('close'); Lab.sim(3, { mx: 0, mz: 0 }); t.getContext('2d').putImageData(Lab.R.img, 0, 0); g.drawImage(t, i * W * sc, 0, W * sc, H * sc); });
    for (const k in Lab.C.graft) Lab.C.graft[k] = null; Lab.C.mirror = false; Lab.C.themeName = 'CRIMSON';
    return sh.toDataURL();
  });
  save(`${SS}/modular_grafts.png`, mod);
  // component PNGs (transparent, x4)
  const comps = await p.evaluate(() => {
    const out = {}, th = THEMES.CRIMSON, C = Lab.C;
    const mk = (name, w, h, fn, sc = 4) => { const r = new PX.Raster(w, h); fn(r); const c = document.createElement('canvas'); c.width = w * sc; c.height = h * sc; const g = c.getContext('2d'); g.imageSmoothingEnabled = false; const t = document.createElement('canvas'); t.width = w; t.height = h; t.getContext('2d').putImageData(r.img, 0, 0); g.drawImage(t, 0, 0, w * sc, h * sc); out[name] = c.toDataURL(); };
    const e0 = { blink: 0, lx: 0.2, ly: 0.1 };
    mk('core_stage1', 48, 44, r => r.blob(24, 22, 15, 14, 0, th.flesh, { tex: 0.62, spec: true }));
    mk('core_stage6_lumpy', 110, 90, r => { r.blob(55, 45, 38, 30, 0, th.flesh, { tex: 0.62, spec: true }); r.blob(30, 40, 12, 10, 1, th.flesh, { tex: 0.6, outline: false }); r.blob(76, 36, 14, 11, 2, th.flesh, { tex: 0.6, outline: false }); });
    mk('eye_bone_iris', 40, 40, r => C.drawEye(r, 20, 20, 12, e0, th, 0, 0.42, 1, th.flesh, 1, []));
    mk('eye_glowing_orange', 40, 40, r => C.drawEye(r, 20, 20, 12, e0, th, 1, 0.34, 1, th.flesh, 1, []));
    mk('eye_closed_blink', 40, 40, r => C.drawEye(r, 20, 20, 12, { blink: 1, lx: 0, ly: 0 }, th, 0, 0.42, 1, th.flesh, 1, []));
    mk('leg_upper_flesh', 50, 20, r => r.capsule(6, 10, 4.5, 44, 10, 3.6, th.flesh, { tex: 0.3 }));
    mk('leg_lower_bone_claw', 24, 70, r => r.capsule(12, 6, 3.4, 12, 66, 0.6, th.bone, { bands: 3, tex: 0.12 }));
    mk('tentacle_segmented', 100, 40, r => { for (let i = 12; i >= 0; i--) { const f0 = i / 13, f1 = (i + 1) / 13, x0 = 6 + i * 7, y0 = 20 + Math.sin(i * 0.5) * 8, x1 = 6 + (i + 1) * 7, y1 = 20 + Math.sin((i + 1) * 0.5) * 8; r.capsule(x0, y0, 6 * (1 - 0.8 * f0), x1, y1, 6 * (1 - 0.8 * f1), th.flesh, { tex: 0.2, bias: i & 1 ? -0.025 : 0.02 }); } });
    mk('armor_spike', 30, 60, r => r.poly([[6, 56], [4, 30], [15, 3], [24, 30], [22, 56]], th.bone, { g: [15, 56, 15, 3], bands: 3, bevel: 1.8, tex: 0.3 }));
    mk('armor_scale', 36, 24, r => r.blob(18, 12, 15, 9, 0.2, th.bone, { tex: 0.3, bias: -0.12 }));
    const mouth = (name, open) => mk(name, 70, 50, r => { C.mouthOpen = open; C.t = 0; C.drawMouth(r, 35, 25, 56 / 1.0, th, 1, [], 28); });
    mouth('mouth_jaws_closed', 0); mouth('mouth_jaws_open', 1);
    for (const n of ['NECROTIC', 'ABYSS', 'ALBINO']) mk('recolor_' + n.toLowerCase() + '_eye_core', 80, 44, r => { const t = THEMES[n]; r.blob(26, 22, 20, 18, 0, t.flesh, { tex: 0.62, spec: true }); C.drawEye(r, 26, 22, 9, e0, t, 1, 0.34, 1, t.flesh, 1, []); r.poly([[56, 38], [52, 14], [62, 2], [72, 14], [70, 38]], t.bone, { g: [62, 38, 62, 2], bands: 3, bevel: 1.8 }); });
    C.mouthOpen = 0; return out;
  });
  for (const k in comps) save(`${CP}/${k}.png`, comps[k]);
  console.log('errors:', errs.length ? errs.join('\n') : 'none'); await b.close();
  const SC = ROOT + '/tools/sheet.js';
  for (const [st, an, n, dt] of [[1, 'walk', 8, 0.08], [1, 'attack', 8, 0.09], [1, 'jump', 8, 0.07], [2, 'walk', 8, 0.1], [2, 'attack', 8, 0.1], [2, 'jump', 8, 0.07], [6, 'walk', 8, 0.16], [6, 'attack', 8, 0.11], [6, 'jump', 8, 0.06]])
    execFileSync('node', [SC, st, an, `${SS}/anim_stage${st}_${an}.png`, n, dt]);
})();
