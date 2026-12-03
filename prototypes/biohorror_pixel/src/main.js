/* main.js - UI, camera, main loop, and the window.Lab API used by the screenshot tool. */
(function () {
  const W = 320, H = 200;
  const { clamp, lerp, smooth } = PXU;
  const $ = id => document.getElementById(id);
  const cv = document.getElementById('view'), ctx = cv.getContext('2d');
  let R = new PX.Raster(W, H), RES = 1, Rp = null, Rs = null; const PW = 160;      // PW = width of one compare panel
  const C = new Creature();
  const S = { renderer: 'procedural', pack: 'native', compare: false, view: 'close', anim: 'idle', speed: 1, zoom: 1, points: false, ref: false, keys: {}, camS: 3, cd: 0, t: 0, auto: { mx: 0, mz: 0 }, shotMode: false };
  const cam = { x: 0, z: 0, S: 3, kY: 0.87, kZ: 0.5, cx: W / 2, cy: H * 0.66 };
  const GROUPS = [['core', 'CORE'], ['eyes', 'EYES'], ['legs', 'LEGS'], ['tent', 'TENTACLES'], ['plates', 'ARMOR'], ['mouth', 'MOUTH']];
  const THEME_NAMES = Object.keys(THEMES);

  /* ---------------- resolution / canvas ---------------- */
  const refImgs = {}; for (const k in window.REF_CROPS) { const im = new Image(); im.src = window.REF_CROPS[k]; refImgs[k] = im; }
  function applyCanvas() {
    const lw = S.compare ? 3 * PW : W; cv.width = lw * RES; cv.height = H * RES;
    if (S.compare) { Rp = new PX.Raster(PW * RES, H * RES); Rs = new PX.Raster(PW * RES, H * RES); } else R = new PX.Raster(W * RES, H * RES);
    $('cmplabels').hidden = !S.compare; layout();
  }
  function setRes(r) { RES = r; S.camS = 0; applyCanvas(); }
  function spriteReady() { return !!(Sprites.pack && Sprites.pack.parts); }
  function setPack(n) { if (!Sprites.packs[n]) return; S.pack = n; Sprites.use(n); setRes(Sprites.pack.res); refreshUI(); }
  function setRenderer(r) { S.renderer = r; S.camS = 0; refreshUI(); }
  function setCompare(b) { S.compare = !!b; S.camS = 0; applyCanvas(); refreshUI(); }

  /* ---------------- UI ---------------- */
  function buildStages() {
    const f = $('stages'); f.innerHTML = '';
    STAGES.forEach((s, i) => { const b = document.createElement('button'); b.className = 'stg'; b.dataset.i = i; b.innerHTML = '<b>' + s.n + '</b> ' + s.name + '<small>' + s.desc + '</small>'; b.onclick = () => selectStage(i); f.appendChild(b); });
  }
  function buildGraft() {
    const g = $('graft'); g.innerHTML = '';
    GROUPS.forEach(([k, label]) => { const b = document.createElement('button'); b.className = 'btn'; b.id = 'g-' + k; b.innerHTML = label + '<b>AUTO</b>'; b.onclick = () => cycleGraft(k); g.appendChild(b); });
  }
  function cycleGraft(k) { const cur = C.graft[k]; C.graft[k] = cur === null ? 0 : (cur >= 5 ? null : cur + 1); C.resetFeet(); refreshUI(); }
  function selectStage(i) { C.setStage(i); refreshUI(); }
  function refreshUI() {
    const st = C.stage; document.querySelectorAll('.stg').forEach(b => b.classList.toggle('on', +b.dataset.i === st));
    $('sc-name').textContent = 'STAGE ' + STAGES[st].n + ' - ' + STAGES[st].name; $('sc-desc').textContent = STAGES[st].desc;
    GROUPS.forEach(([k]) => { const b = $('g-' + k), v = C.graft[k]; b.querySelector('b').textContent = v === null ? 'AUTO' : STAGES[v].n; b.classList.toggle('on', v !== null); });
    $('evolve').disabled = st >= 5 && !C.evo; $('evolve').innerHTML = st >= 5 && !C.evo ? 'FINAL FORM' : '&#9650; EVOLVE';
    document.querySelectorAll('.anim').forEach(b => b.classList.toggle('on', b.dataset.anim === S.anim));
    document.querySelectorAll('.tab').forEach(b => b.classList.toggle('on', b.dataset.view === S.view));
    $('state').textContent = S.anim.toUpperCase(); $('t-points').classList.toggle('on', S.points); $('t-ref').classList.toggle('on', S.ref); $('t-mirror').classList.toggle('on', C.mirror);
    $('t-recolor').textContent = 'RECOLOR: ' + C.themeName;
    document.querySelectorAll('.rend').forEach(b => b.classList.toggle('on', b.dataset.r === S.renderer)); document.querySelectorAll('.pack').forEach(b => b.classList.toggle('on', b.dataset.p === S.pack)); $('t-compare').classList.toggle('on', S.compare); $('ref').hidden = !S.ref; if (S.ref) $('ref').src = window.REF_CROPS[C.stage + 1];
  }
  function setAnim(a) { S.anim = a; S.cd = 0.3; refreshUI(); if (a === 'attack') triggerAttack(); if (a === 'jump') triggerJump(); }
  function triggerAttack() { C.startAttack(World); }
  function triggerJump() { const k = S.keys; let mx = (k.d || k.arrowright ? 1 : 0) - (k.a || k.arrowleft ? 1 : 0), mz = (k.s || k.arrowdown ? 1 : 0) - (k.w || k.arrowup ? 1 : 0); if (!mx && !mz && S.anim === 'jump') { mx = C.faceT * 0.8; mz = Math.sin(S.t * 0.7) * 0.4; if (Math.abs(C.x) > 120) mx = -Math.sign(C.x); } C.startJump(mx, mz); }
  function doEvolve() { if (C.evolve()) refreshUI(); }
  function layout() {
    const LW = S.compare ? 3 * PW : W, side = $('side').offsetWidth + 10, k = Math.max(1, Math.floor(Math.min((innerWidth - side - 40) / LW, (innerHeight - $('stages').offsetHeight - 120) / H)));
    cv.style.width = LW * k + 'px'; cv.style.height = H * k + 'px'; S.px = k;
  }
  function wire() {
    document.querySelectorAll('.anim').forEach(b => b.onclick = () => setAnim(b.dataset.anim));
    document.querySelectorAll('.tab').forEach(b => b.onclick = () => { S.view = b.dataset.view; refreshUI(); });
    $('evolve').onclick = doEvolve;
    document.querySelectorAll('.rend').forEach(b => b.onclick = () => setRenderer(b.dataset.r));
    document.querySelectorAll('.pack').forEach(b => b.onclick = () => setPack(b.dataset.p));
    $('t-compare').onclick = () => setCompare(!S.compare);
    $('spd').oninput = e => { S.speed = +e.target.value; $('spd-v').textContent = S.speed.toFixed(1) + 'x'; };
    $('zoom').oninput = e => { S.zoom = +e.target.value; $('zoom-v').textContent = S.zoom.toFixed(1) + 'x'; };
    $('cs').oninput = e => { C.compScale = +e.target.value; $('cs-v').textContent = C.compScale.toFixed(1) + 'x'; };
    $('t-points').onclick = () => { S.points = !S.points; refreshUI(); };
    $('t-ref').onclick = () => { S.ref = !S.ref; refreshUI(); };
    $('t-mirror').onclick = () => { C.mirror = !C.mirror; refreshUI(); };
    $('t-recolor').onclick = () => { C.themeName = THEME_NAMES[(THEME_NAMES.indexOf(C.themeName) + 1) % THEME_NAMES.length]; refreshUI(); };
    $('t-reset').onclick = () => { for (const k in C.graft) C.graft[k] = null; C.mirror = false; C.compScale = 1; C.themeName = 'CRIMSON'; $('cs').value = 1; $('cs-v').textContent = '1.0x'; C.resetFeet(); refreshUI(); };
    addEventListener('resize', layout);
    addEventListener('keydown', e => {
      const k = e.key.toLowerCase(); S.keys[k] = true;
      if (k === ' ') { e.preventDefault(); if (!e.repeat) triggerJump(); }
      else if (k === 'f' && !e.repeat) triggerAttack();
      else if (k === 'e' && !e.repeat) doEvolve();
      else if (k === 'v' && !e.repeat) { S.view = S.view === 'close' ? 'game' : 'close'; refreshUI(); }
      else if (k === 'p' && !e.repeat) { S.points = !S.points; refreshUI(); }
      else if (k === 'r' && !e.repeat) setRenderer(S.renderer === 'sprite' ? 'procedural' : 'sprite');
      else if (k === 'x' && !e.repeat) setPack(S.pack === 'native' ? 'x2' : 'native');
      else if (k === 'c' && !e.repeat) setCompare(!S.compare);
      else if (k >= '1' && k <= '6') selectStage(+k - 1);
      if (k.startsWith('arrow')) e.preventDefault();
    });
    addEventListener('keyup', e => { S.keys[e.key.toLowerCase()] = false; });
    addEventListener('blur', () => { S.keys = {}; });
  }

  /* ---------------- camera ---------------- */
  function updateCamera(dt) {
    const sprites = (S.renderer === 'sprite' || S.compare) && spriteReady();
    const tilt = S.view === 'close' ? [0.87, 0.5] : [0.58, 0.84]; cam.kY = tilt[0]; cam.kZ = tilt[1];
    const lw = S.compare ? PW : W;
    if (sprites) {                                     // integer art scale: sprite pixels are never fractionally scaled
      const base = (S.compare || S.view !== 'close' || (!C.evo && (cp => cp && cp.whole)(Sprites.get('core_s' + (C.gStage('core') + 1))))) ? 1 : Math.max(1, Math.floor(250 / ((C.evo ? RIG.ext[C.evo.to] : C.extent()) * 1.6))), F = clamp(Math.round(base * S.zoom), 1, 3);
      S.camS = 1.6 * F * RES; cam.S = S.camS; cam.cy = H * RES * (S.view === 'close' ? 0.70 : 0.60);
    } else {
      let target;
      if (S.view === 'close') { const ext = C.extent(), fit = clamp(0.62 * lw / Math.max(40, ext), 0.7, 5.2); cam.cy = H * RES * 0.70; target = fit * S.zoom * RES; }
      else { cam.cy = H * RES * 0.58; target = 0.56 * S.zoom * RES; }
      if (!S.camS) S.camS = target; S.camS += (target - S.camS) * Math.min(1, dt * (S.view === 'close' ? 6 : 8)); cam.S = S.camS;
    }
    const d = World.dummy, near = Math.hypot(d.x - C.x, d.z - C.z) < 230 && (C.atk || S.anim === 'attack') ? 0.32 : 0;
    const tx = C.x + (d.x - C.x) * near + C.atkOff.x * 0.4, tz = C.z + (d.z - C.z) * near + C.atkOff.z * 0.4;
    cam.x += (tx - cam.x) * Math.min(1, dt * 7); cam.z += (tz - cam.z) * Math.min(1, dt * 7);
    World.camSnap(cam);
    cam.cx = lw * RES / 2 + (World.shake > 0.01 && !S.compare ? Math.round((Math.random() - 0.5) * World.shake * 1.5) * RES : 0);
  }

  /* ---------------- autopilot for the animation buttons ---------------- */
  function control(dt) {
    const k = S.keys; let mx = (k.d || k.arrowright ? 1 : 0) - (k.a || k.arrowleft ? 1 : 0), mz = (k.s || k.arrowdown ? 1 : 0) - (k.w || k.arrowup ? 1 : 0);
    S.cd -= dt;
    if (!mx && !mz) {
      if (S.anim === 'walk') {                         // patrol an ellipse so the gait is visible at any stage
        const a = S.t * 0.42, tx = Math.cos(a) * 90, tz = Math.sin(a) * 52 * (S.view === 'game' ? 1.3 : 1), dx = tx - C.x, dz = tz - C.z, L = Math.hypot(dx, dz);
        mx = dx / (L || 1); mz = dz / (L || 1); if (L < 4) { mx = 0; mz = 0; }
      } else if (S.anim === 'attack' && !C.atk && S.cd <= 0) { triggerAttack(); S.cd = 0.55; }
      else if (S.anim === 'jump' && !C.jump && S.cd <= 0) { triggerJump(); S.cd = 0.55; }
    }
    return { mx, mz };
  }

  /* ---------------- frame ---------------- */
  let last = performance.now(), fpsN = 0, fpsT = 0;
  function frame(now) {
    const rdt = Math.min(0.1, (now - last) / 1000); last = now;
    tick(rdt); render();
    fpsN++; fpsT += rdt; if (fpsT > 0.5) { $('fps').textContent = 'FPS ' + Math.round(fpsN / fpsT); fpsN = 0; fpsT = 0; }
    if (C.evo) { $('evolve').disabled = true; } else if ($('evolve').disabled && C.stage < 5) refreshUI();
    if (!C.evo && S._lastStage !== C.stage) { S._lastStage = C.stage; refreshUI(); }
    requestAnimationFrame(frame);
  }
  function tick(rdt) {
    const dt = rdt * S.speed; S.t += dt; const ctl = control(dt);
    World.update(dt); C.update(dt, ctl, World); updateCamera(rdt);
  }
  function drawScene(Rr, cm, renderer) {
    World.drawGround(Rr, cm, true); World.decals(Rr, cm); C.shadowDraw(Rr, cm);
    const P = (x, y, z) => [cm.cx + (x - cm.x) * cm.S, cm.cy + ((z - cm.z) * cm.kZ - y * cm.kY) * cm.S], o = { points: S.points, renderer };
    if (World.dummy.z < C.z) { World.drawDummy(Rr, cm, P); C.draw(Rr, cm, o); } else { C.draw(Rr, cm, o); World.drawDummy(Rr, cm, P); }
    World.drawParticles(Rr, cm, C.theme);
  }
  function render() {
    C.spriteMode = (S.renderer === 'sprite' || S.compare) && spriteReady(); Sprites.reset();
    if (!S.compare) { drawScene(R, cam, S.renderer); ctx.putImageData(R.img, 0, 0); }
    else {
      const pw = PW * RES, ph = H * RES, cp = Object.assign({}, cam, { cx: pw / 2 }), cs2 = Object.assign({}, cam, { cx: pw / 2 });
      ctx.fillStyle = '#07050a'; ctx.fillRect(0, 0, pw, ph);
      const im = refImgs[C.curStage() + 1]; if (im && im.complete) { const m = 14 * RES, sc = Math.min((pw - 2 * m) / im.width, (ph * 0.8 - m) / im.height); ctx.imageSmoothingEnabled = true; ctx.drawImage(im, (pw - im.width * sc) / 2, ph * 0.62 - im.height * sc / 2, im.width * sc, im.height * sc); }
      drawScene(Rp, cp, 'procedural'); ctx.putImageData(Rp.img, pw, 0);
      drawScene(Rs, cs2, spriteReady() ? 'sprite' : 'procedural'); ctx.putImageData(Rs.img, 2 * pw, 0);
    }
    const st = Sprites.stats, miss = Object.keys(st.missing);
    $('spstat').textContent = !spriteReady() ? 'sprite packs: not loaded' : (Sprites.pack.placeholder ? 'PLACEHOLDER PACK ' : 'PACK ') + S.pack + ' (res x' + RES + ', ' + Sprites.pack.via + ')' + (S.renderer === 'sprite' || S.compare ? '\nsprites drawn ' + st.drawn + ' | fallback ' + st.fallback + (miss.length ? '\nprocedural for: ' + miss.join(', ') : '') : '\nrenderer: procedural');
  }

  /* ---------------- test API ---------------- */
  window.Lab = {
    get R() { return S.compare ? Rs : R; }, get RES() { return RES; }, Sprites, setPack, setRenderer, setCompare, setRes, C, S, cam, World, selectStage, setAnim, doEvolve, triggerAttack, triggerJump, refreshUI, render, tick,
    sim(seconds, ctl) { const n = Math.round(seconds * 60); for (let i = 0; i < n; i++) { S.t += 1 / 60 * S.speed; const c = ctl || control(1 / 60); World.update(1 / 60); C.update(1 / 60, c, World); updateCamera(1 / 60); } render(); },
    setView(v) { S.view = v; S.camS = 0; refreshUI(); },
    frameImage() { return cv.toDataURL('image/png'); },
    setPoints(b) { S.points = b; refreshUI(); }
  };

  /* ---------------- boot ---------------- */
  async function boot() {
    buildStages(); buildGraft(); wire(); layout();
    await PX.loadTissue(window.TISSUE_TILE);
    try { await Sprites.load('native'); await Sprites.load('x2'); Sprites.use('native'); S.renderer = 'sprite'; } catch (e) { console.warn('sprite packs unavailable', e); }
    refreshUI(); $('loading').remove(); applyCanvas();
    const q = new URLSearchParams(location.search);
    if (q.has('stage')) selectStage(+q.get('stage') - 1);
    if (q.has('anim')) setAnim(q.get('anim'));
    if (q.has('view')) { S.view = q.get('view'); refreshUI(); }
    if (q.has('pack')) setPack(q.get('pack'));
    if (q.has('renderer')) setRenderer(q.get('renderer'));
    if (q.get('compare') === '1') setCompare(true);
    if (q.get('manual') === '1') { window.__manual = true; render(); return; }       // screenshot tool drives the sim
    requestAnimationFrame(frame);
  }
  boot();
})();
