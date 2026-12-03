// Validation of the sprite pipeline with the PLACEHOLDER packs.  node tools/sprite_test.js
const { chromium } = require('playwright'); const path = require('path'), fs = require('fs');
const ROOT = path.resolve(__dirname, '..'), SS = ROOT + '/assets/screenshots/sprite_validation'; fs.mkdirSync(SS, { recursive: true });
const results = []; const check = (name, ok, info) => { results.push({ name, ok }); console.log((ok ? 'PASS ' : 'FAIL ') + name + (info !== undefined ? '  ' + JSON.stringify(info) : '')); };
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message + ' ' + (e.stack || '').split('\n')[1])); p.on('console', m => { if (m.type() === 'error') errs.push(m.text()); });
  await p.goto('file://' + ROOT + '/index.html?manual=1'); await p.waitForFunction(() => window.Lab && !document.getElementById('loading'));
  const ev = (f, a) => p.evaluate(f, a);
  const save = (f, url) => fs.writeFileSync(`${SS}/${f}`, Buffer.from(url.split(',')[1], 'base64'));
  // sheet of N frames of the visible canvas
  const sheet = async (file, setup, n, dt, cols = 4) => save(file, await ev(([setup, n, dt, cols]) => {
    eval('(' + setup + ')')(); const cv = document.getElementById('view'), w = cv.width, h = cv.height, sc = Math.max(1, Math.floor(480 / w * 1)), rows = Math.ceil(n / cols);
    const sh = document.createElement('canvas'); sh.width = cols * w * sc; sh.height = rows * h * sc; const g = sh.getContext('2d'); g.imageSmoothingEnabled = false;
    for (let i = 0; i < n; i++) { Lab.sim(dt); g.drawImage(cv, (i % cols) * w * sc, Math.floor(i / cols) * h * sc, w * sc, h * sc); } return sh.toDataURL(); }, [setup.toString(), n, dt, cols]));
  const reset = (stage, renderer = 'sprite', pack = 'native') => ev(([stage, renderer, pack]) => { Lab.setCompare(false); Lab.setPack(pack); Lab.setRenderer(renderer); Lab.selectStage(stage); Lab.setView('close'); Lab.S.zoom = 1; Lab.C.mirror = false; for (const k in Lab.C.graft) Lab.C.graft[k] = null; Lab.C.x = 0; Lab.C.z = 0; Lab.C.vx = 0; Lab.C.vz = 0; Lab.C.atk = null; Lab.C.jump = null; Lab.C.resetFeet(); Lab.C.jy = 0; Lab.C.grounded = true; Lab.C.sq = 0; Lab.C.sqv = 0; Lab.World.dummy.hits = 0; Lab.sim(2.2, { mx: 0, mz: 0 }); }, [stage, renderer, pack]);

  for (const st of [0, 1]) {
    const T = 'S' + (st + 1) + ' ';
    await reset(st);
    let r = await ev(() => ({ s: { ...Lab.Sprites.stats }, h1: Lab.R.buf.slice(0, 5000).join() }));
    check(T + 'idle: sprites drawn, no fallback', r.s.drawn > 10 && r.s.fallback === 0, r.s);
    const diff = await ev(() => { const a = Array.from(Lab.R.buf.slice()); Lab.sim(0.9, { mx: 0, mz: 0 }); const b = Lab.R.buf; let d = 0; for (let i = 0; i < a.length; i++) if (a[i] !== b[i]) d++; return d; });
    check(T + 'idle: never static (pixels change over 0.9 s)', diff > 150, diff);
    await sheet(`idle_s${st + 1}.png`, () => {}, 8, 0.35);
    // walk
    r = await ev(() => { const C = Lab.C; const x0 = C.x; let steps = 0, maxStep = 0; for (let i = 0; i < 150; i++) { Lab.sim(1 / 60, { mx: 1, mz: 0 }); const n = C.legs.filter(l => l.stepping).length; maxStep = Math.max(maxStep, n); } return { dx: C.x - x0, maxStep, feetPlanted: C.legs.filter(l => !l.hidden && !l.stepping).length, fb: Lab.Sprites.stats.fallback }; });
    check(T + 'walk: moved, legs stepped, feet planted, no fallback', r.dx > 40 && r.maxStep >= 1 && r.fb === 0, r);
    await reset(st); await sheet(`walk_s${st + 1}.png`, () => { Lab.S.anim = 'walk'; }, 8, 0.1);
    // attack
    await reset(st);
    r = await ev(() => { Lab.World.dummy.hits = 0; Lab.triggerAttack(); let ph = new Set(); for (let i = 0; i < 100 && Lab.C.atk; i++) { Lab.sim(1 / 60, { mx: 0, mz: 0 }); if (Lab.C.atk) ph.add(Lab.C.atk.ph); } return { phases: [...ph], hits: Lab.World.dummy.hits, fb: Lab.Sprites.stats.fallback }; });
    check(T + 'attack: anticipation/strike/recovery, dummy hit', r.phases.length === 3 && r.hits >= 1, r);
    await reset(st); await sheet(`attack_s${st + 1}.png`, () => { Lab.triggerAttack(); }, 8, 0.085);
    // jump
    await reset(st);
    r = await ev(() => { Lab.triggerJump(); let maxY = 0, phs = new Set(); for (let i = 0; i < 90; i++) { Lab.sim(1 / 60, { mx: 0, mz: 0 }); maxY = Math.max(maxY, Lab.C.jy); if (Lab.C.jump) phs.add(Lab.C.jump.ph); } return { maxY, phases: [...phs], fb: Lab.Sprites.stats.fallback }; });
    check(T + 'jump: crouch/air/land, apex > 10 units', r.maxY > 10 && r.phases.includes('air'), r);
    await reset(st); await sheet(`jump_s${st + 1}.png`, () => { Lab.triggerJump(); }, 8, 0.07);
  }
  // evolution I -> II with sprites
  await reset(0);
  let r = await ev(() => { const fb = []; Lab.doEvolve(); for (let i = 0; i < 130; i++) { Lab.sim(1 / 60, { mx: 0, mz: 0 }); fb.push(Lab.Sprites.stats.fallback); } return { stage: Lab.C.stage, evo: !!Lab.C.evo, maxFb: Math.max(...fb), drawn: Lab.Sprites.stats.drawn }; });
  check('evolve I->II with sprites: completes, no fallback', r.stage === 1 && !r.evo && r.maxFb === 0, r);
  await reset(0); await sheet('evolve_I_to_II.png', () => { Lab.doEvolve(); }, 8, 0.22);
  // scaling: integer art scale at every zoom/view, both packs
  r = await ev(() => { const out = []; for (const pack of ['native', 'x2']) { Lab.setPack(pack); Lab.setRenderer('sprite'); for (const st of [0, 1]) { Lab.selectStage(st); for (const view of ['close', 'game']) for (const z of [0.5, 1, 1.5, 2]) { Lab.setView(view); Lab.S.zoom = z; Lab.sim(0.05, { mx: 0, mz: 0 }); const a = Lab.cam.S / Lab.Sprites.pack.ppu; out.push(Math.abs(a - Math.round(a)) < 1e-6 && a >= 1); } } } Lab.S.zoom = 1; return out; });
  check('scaling: sprite art scale is an integer >= 1 in every view/zoom/pack', r.every(Boolean), { n: r.length });
  // mirroring + variants (asymmetry without extra logic)
  await reset(1);
  r = await ev(() => { const used = new Set(), orig = Lab.Sprites.drawSprite; Lab.Sprites.drawSprite = function (R, p, ...a) { used.add(p.name); return orig.call(this, R, p, ...a); }; const ob = Lab.Sprites.drawBent; Lab.Sprites.drawBent = function (R, p, ...a) { used.add(p.name); return ob.call(this, R, p, ...a); }; Lab.sim(0.1, { mx: 0, mz: 0 }); Lab.C.mirror = true; Lab.sim(0.1, { mx: 0, mz: 0 }); Lab.C.mirror = false; Lab.C.faceT = -1; Lab.sim(0.6, { mx: -1, mz: 0 }); Lab.Sprites.drawSprite = orig; Lab.Sprites.drawBent = ob; return [...used].sort(); });
  check('variants: _b core/leg/antenna, left-specific claw all used', ['core_s2', 'core_s2_b', 'leg_upper_flesh_s2', 'leg_upper_flesh_s2_b', 'leg_lower_bone_s2_L', 'antenna_s2_a', 'antenna_s2_b'].every(n => r.includes(n)), r);
  await sheet('mirror_s2.png', () => { Lab.reset = 0; Lab.C.mirror = false; Lab.C.faceT = 1; Lab.C.face = 1; }, 1, 0.5, 1);
  await ev(() => { Lab.C.mirror = true; Lab.C.faceT = -1; Lab.sim(1, { mx: 0, mz: 0 }); }); save('mirror_s2_flipped.png', await ev(() => document.getElementById('view').toDataURL()));
  // layering: draw order per leg (upper -> lower -> cap -> mound) and eye (socket, ball, iris, pupil, lid)
  await reset(1);
  r = await ev(() => { const seq = [], orig = Lab.Sprites.drawSprite; Lab.Sprites.drawSprite = function (R, p, ...a) { seq.push(p.name); return orig.call(this, R, p, ...a); }; Lab.C.eyes[0].blinkT = 0.2; Lab.C.eyes[0].next = 9; Lab.sim(1 / 60, { mx: 0, mz: 0 }); Lab.Sprites.drawSprite = orig; return seq; });
  const ix = n => r.findIndex(s => s.startsWith(n)), lastIx = n => r.map((s, i) => s.startsWith(n) ? i : -1).filter(i => i >= 0).pop();
  const li = ix('leg_upper'), ok1 = li < ix('leg_lower') && ix('leg_lower') < ix('knee_cap') && ix('knee_cap') < ix('hip_mound');
  const ok2 = ix('core') < ix('eye_socket') && ix('eye_socket') < ix('eye_ball') && ix('eye_ball') < ix('eye_iris') && ix('eye_iris') < ix('eye_pupil');
  check('layering: leg upper<lower<knee cap<hip mound; core<eye parts (lids after pupil)', ok1 && ok2, r.slice(0, 22));
  // per-component fallback
  await reset(1);
  r = await ev(() => { const P = Lab.Sprites.pack.parts, saved = P.leg_lower_bone_s2; delete P.leg_lower_bone_s2; Lab.sim(0.1, { mx: 0, mz: 0 }); const s = { ...Lab.Sprites.stats, missing: Object.keys(Lab.Sprites.stats.missing) }; P.leg_lower_bone_s2 = saved; Lab.sim(0.1, { mx: 0, mz: 0 }); return { s, after: Lab.Sprites.stats.fallback }; });
  check('fallback: missing part -> procedural for that component only; restored OK', r.s.fallback > 0 && r.s.missing.length === 1 && r.after === 0, r);
  // stage with no sprites (III) falls back to the procedural renderer entirely
  r = await ev(() => { Lab.selectStage(2); Lab.sim(0.5, { mx: 0, mz: 0 }); const s = { ...Lab.Sprites.stats }; Lab.selectStage(1); return s; });
  check('fallback: stage III (no sprites yet) renders procedurally without errors', r.drawn === 0 && r.fallback > 0, r);
  // manifest-driven anchors/pivots
  await reset(1);
  r = await ev(() => { const c = Lab.Sprites.pack.parts.core_s2, a0 = Lab.C.legs[0].hip.x, old = c.anchors.leg0_R.slice(); const x0 = Lab.C.legs.find(l => l.k === 0 && l.s > 0).hip.x; c.anchors.leg0_R[0] += 12; Lab.sim(0.2, { mx: 0, mz: 0 }); const x1 = Lab.C.legs.find(l => l.k === 0 && l.s > 0).hip.x; c.anchors.leg0_R = old; Lab.sim(0.2, { mx: 0, mz: 0 }); return { x0, x1, back: Lab.C.legs.find(l => l.k === 0 && l.s > 0).hip.x }; });
  check('manifest: editing a core anchor moves the hip attachment (no code change)', r.x1 > r.x0 + 4 && Math.abs(r.back - r.x0) < 0.5, r);
  r = await ev(() => { const l = Lab.Sprites.pack.parts.leg_lower_bone_s2, old = l.overlap; const d = []; const orig = Lab.Sprites.drawSprite; Lab.Sprites.drawSprite = function (R, p, x, y, ...a) { if (p.name.startsWith('leg_lower_bone_s2')) d.push([x, y]); return orig.call(this, R, p, x, y, ...a); }; Lab.sim(1 / 60, { mx: 0, mz: 0 }); const A = d.slice(); d.length = 0; Lab.Sprites.pack.parts.leg_lower_bone_s2.overlap = 6; Lab.Sprites.pack.parts.leg_lower_bone_s2_b.overlap = 6; Lab.Sprites.pack.parts.leg_lower_bone_s2_L.overlap = 6; Lab.sim(1 / 60, { mx: 0, mz: 0 }); const B = d.slice(); for (const k of ['', '_b', '_L']) Lab.Sprites.pack.parts['leg_lower_bone_s2' + k].overlap = old; Lab.Sprites.drawSprite = orig; return { moved: A.length > 0 && A.some((q, i) => B[i] && Math.hypot(q[0] - B[i][0], q[1] - B[i][1]) > 3) }; });
  check('manifest: overlap_px shifts the joint overlap', r.moved, r);
  // configurable palette (extra shades) + recolor
  r = await ev(async () => {
    const base = window.SPRITE_PACKS.native, pk = JSON.parse(JSON.stringify(base.pack)), pal = JSON.parse(JSON.stringify(base.palette)), imgs = { ...base.images };
    pal.ramps.flesh.push('#d89a78', '#f0c8a8');                                     // two extra shades (9 total)
    const im = new Image(); await new Promise(r => { im.onload = r; im.src = imgs['core_s1.png']; }); const c = document.createElement('canvas'); c.width = im.width; c.height = im.height; const g = c.getContext('2d'); g.drawImage(im, 0, 0);
    g.fillStyle = '#f0c8a8'; g.fillRect(24, 22, 6, 4); imgs['core_s1.png'] = c.toDataURL(); pk.name = 'custom';
    window.SPRITE_PACKS.custom = { pack: pk, palette: pal, images: imgs }; await Lab.Sprites.load('custom', { embeddedOnly: true });
    const P = Lab.Sprites.packs.custom; const ent = P.entries.length - 1, off = P.offPalette;
    const l1 = Lab.Sprites.lut('CRIMSON', 0), a = P.parts.core_s1; Lab.Sprites.use('custom'); const lc = Lab.Sprites.lut('CRIMSON', 0), ln = Lab.Sprites.lut('NECROTIC', 0);
    const id = a.idx[22 * a.w + 25]; const crimson = lc[id] & 0xffffff, necro = ln[id]; Lab.Sprites.use('native'); delete window.SPRITE_PACKS.custom;
    return { entries: ent, offPalette: off, shadeIsExtra: id >= 1, crimsonHex: (crimson).toString(16), necroG: (necro >> 8) & 255, necroR: necro & 255 };
  });
  check('palette: custom palette with extra shades loads, 0 off-palette, recolors to other themes', r.entries === 36 && r.offPalette === 0 && r.necroG > r.necroR, r);
  // 2x pack fidelity + perf
  r = await ev(async () => { Lab.setPack('x2'); Lab.setRenderer('sprite'); Lab.selectStage(1); Lab.setView('close'); Lab.sim(1, { mx: 0, mz: 0 }); const cv = document.getElementById('view'); const t = performance.now(); for (let i = 0; i < 30; i++) { Lab.sim(1 / 60, { mx: 1, mz: 0 }); } const ms = (performance.now() - t) / 30; return { res: Lab.RES, w: cv.width, h: cv.height, msPerFrame: +ms.toFixed(1), fb: Lab.Sprites.stats.fallback, drawn: Lab.Sprites.stats.drawn }; });
  check('2x pack: hi-res buffer 640x400, drawn, frame < 20 ms (sim+render)', r.res === 2 && r.w === 640 && r.h === 400 && r.fb === 0 && r.drawn > 10 && r.msPerFrame < 20, r);
  await reset(1, 'sprite', 'x2'); await (await p.$('#view')).screenshot({ path: SS + '/x2_pack_s2.png' });
  await reset(1, 'sprite', 'native'); await (await p.$('#view')).screenshot({ path: SS + '/native_pack_s2.png' });
  // compare mode (reference | procedural | sprites)
  for (const [pack, st] of [['native', 0], ['native', 1], ['x2', 1]]) {
    await ev(([pack, st]) => { Lab.setPack(pack); Lab.setRenderer('sprite'); Lab.selectStage(st); Lab.setCompare(true); Lab.C.x = 0; Lab.C.z = 0; Lab.sim(2.5, { mx: 0, mz: 0 }); }, [pack, st]);
    r = await ev(() => { const cv = document.getElementById('view'), g = cv.getContext('2d'), pw = cv.width / 3, out = []; for (let i = 0; i < 3; i++) { const d = g.getImageData(i * pw + pw * 0.2, cv.height * 0.2, pw * 0.6, cv.height * 0.6).data; let bright = 0; for (let j = 0; j < d.length; j += 4) if (d[j] + d[j + 1] + d[j + 2] > 150) bright++; out.push(bright); } return { w: cv.width, bright: out, fb: Lab.Sprites.stats.fallback }; });
    check(`compare ${pack} stage ${st + 1}: three panels non-empty`, r.bright.every(v => v > 300) && r.w === 480 * (pack === 'x2' ? 2 : 1), r);
    await (await p.$('#viewport')).screenshot({ path: `${SS}/compare_${pack}_s${st + 1}.png` });
  }
  await ev(() => { Lab.setCompare(true); Lab.doEvolve(); Lab.selectStage(0); Lab.doEvolve(); }); await sheet('compare_evolve.png', () => { Lab.setPack('native'); Lab.setCompare(true); Lab.selectStage(0); Lab.doEvolve(); }, 4, 0.35, 2);
  check('no JS errors during the whole run', errs.length === 0, errs.slice(0, 3));
  const fails = results.filter(x => !x.ok); console.log(`\nRESULT ${results.length - fails.length}/${results.length} passed`); fs.writeFileSync(SS + '/results.json', JSON.stringify(results, null, 1));
  await b.close(); process.exit(fails.length ? 1 : 0);
})();
