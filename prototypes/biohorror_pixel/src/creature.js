/* creature.js - the procedural, modular creature: rig evaluation, animation state machines, drawing.
 * Components: core(+lumps, veins) / eyes / legs (2-bone IK, planted feet) / tentacles (verlet chains) / plates / mouth. */
(function () {
  const { mixRamp } = PX;
  const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
  const lerp = (a, b, t) => a + (b - a) * t;
  const smooth = t => { t = clamp(t, 0, 1); return t * t * (3 - 2 * t); };
  const easeOutBack = t => { t = clamp(t, 0, 1); const c = 1.9; return 1 + (c + 1) * Math.pow(t - 1, 3) + c * Math.pow(t - 1, 2); };
  const easeIn = t => { t = clamp(t, 0, 1); return t * t * t; };
  const easeOut = t => { t = clamp(t, 0, 1); return 1 - Math.pow(1 - t, 3); };
  function rngf(seed) { let a = seed >>> 0; return () => { a = (a + 0x6D2B79F5) >>> 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
  const NJ = 14;                                    // joints per tentacle
  const GROUP_DELAY = { core: 0, plates: 0.12, legs: 0.2, tent: 0.28, eyes: 0.5, mouth: 0.55 };

  class Creature {
    constructor() {
      this.rng = rngf(1337); this.stage = 0; this.evo = null;
      this.graft = { core: null, eyes: null, legs: null, tent: null, plates: null, mouth: null };
      this.themeName = 'CRIMSON'; this.mirror = false; this.compScale = 1;
      this.x = 0; this.z = 0; this.vx = 0; this.vz = 0; this.face = 1; this.faceT = 1; this.t = 0;
      this.bobY = 0; this.bobV = 0; this.sq = 0; this.sqv = 0; this.lean = 0; this.leanV = 0; this.leanZ = 0;
      this.breathP = 0; this.deep = 0; this.nextDeep = 4; this.beatT = 0; this.pulse = 0; this.evoPulse = 0;
      this.jump = null; this.atk = null; this.jy = 0; this.grounded = true; this.atkOff = { x: 0, z: 0 };
      this.flare = 0; this.widen = 0; this.mouthOpen = 0; this.moveAmt = 0; this.walkClock = 0; this.footfall = 0;
      this.dbg = [];
      this.legs = []; for (const s of [-1, 1]) RIG.legSlots.forEach((slot, k) => this.legs.push(this.makeLeg(s, k, slot)));
      this.tents = []; RIG.tents.forEach(tp => { for (const s of [1, -1]) this.tents.push(this.makeTent(tp, s)); });
      this.eyes = RIG.eyes.map((e, i) => ({ def: e, blink: 0, blinkT: 99, next: 1 + this.rng() * 4, lx: 0, ly: 0, tlx: 0, tly: 0, sac: 0.5 + this.rng() * 2, open: 1 }));
      this.veins = []; for (let i = 0; i < 9; i++) {
        let a = this.rng() * Math.PI * 2, px = 0, py = 0, pts = [[px, py]];
        for (let k = 0; k < 7; k++) { a += (this.rng() - 0.5) * 1.3; px += Math.cos(a) * 0.17; py += Math.sin(a) * 0.17; pts.push([px, py]); }
        this.veins.push(pts);
      }
      this.plateT = RIG.plates.map(() => ({ ph: this.rng() * 6.28, fr: 0.4 + this.rng() * 0.5 }));
      this.spawnedEvo = {};
    }
    makeLeg(s, k, slot) {
      return { s, k, slot, group: (k + (s > 0 ? 0 : 1)) % 2, foot: { x: 0, y: 0, z: 0 }, stepping: false, st: 0, from: null, to: null, dur: 0.2,
        twY: 0, twV: 0, twX: 0, twXV: 0, ex: 0, exV: 0, airY: 0, airV: 0, override: null, ovW: 0, init: false, knee: null, hip: null, nextTw: 1 + Math.random() * 4, lift: 0 };
    }
    makeTent(tp, s) {
      const r = this.rng, left = s < 0;
      const t = { tp, s, pts: [], prev: [], desired: [], len: 0, lenJ: lerp(0.85, 1.15, r()) * (tp.jitter || 1) * 0.92 + 0.08, angJ: (r() - 0.5) * 0.5, curlJ: lerp(0.8, 1.2, r()),
        ph: r() * 6.28, fq: 0.5 + r() * 0.7, ph2: r() * 6.28, init: false, nextKick: 1 + r() * 5, barbJ: 0.8 + r() * 0.4, atkDelay: r() * 0.06 };
      if (tp.jitter && tp.jitter > 1.2) t.lenJ *= 0.88;
      return t;
    }
    get theme() { return THEMES[this.themeName]; }

    /* ---------- rig evaluation (current stage, or tween between stages) ---------- */
    A(arr, group) {
      const g = this.graft[group]; if (g !== null && g !== undefined) return arr[g];
      if (!this.evo) return arr[this.stage];
      const a = arr[this.evo.from], b = arr[this.evo.to]; if (a === b) return a;
      const d = GROUP_DELAY[group] || 0, t = clamp((this.evo.u - d) / (1 - d * 0.75), 0, 1);
      if (a === 0 && b > 0) return b * easeOutBack(t);
      if (b === 0 && a > 0) return a * (1 - smooth(t * 1.3));
      return lerp(a, b, smooth(t));
    }
    evoT(group) { if (!this.evo) return 1; const d = GROUP_DELAY[group] || 0; return clamp((this.evo.u - d) / (1 - d * 0.75), 0, 1); }
    curStage() { return this.evo ? (this.evo.u > 0.5 ? this.evo.to : this.evo.from) : this.stage; }
    gStage(group) { const g = this.graft[group]; return (g !== null && g !== undefined) ? g : this.curStage(); }
    setStage(i) { this.stage = clamp(i, 0, 5); this.evo = null; this.resetFeet(); }
    evolve() { if (this.evo || this.stage >= 5) return false; this.evo = { from: this.stage, to: this.stage + 1, u: 0, dur: 1.7 }; this.evoEmit = 0; return true; }
    resetFeet() { for (const l of this.legs) l.init = false; for (const t of this.tents) t.init = false; }
    extent() { return this.A(RIG.ext, 'core'); }

    /* ---------- actions ---------- */
    startJump(dirx, dirz) {
      if (this.jump || this.atk || !this.grounded) return false;
      const st = this.gStage('legs'); this.jump = { ph: 'crouch', t: 0, dx: dirx, dz: dirz, st, vy: 0, air: 0 };
      return true;
    }
    startAttack(world) {
      if (this.atk || this.jump) return false;
      const st = this.curStage(); world.ensureTarget(this, RIG.atk.range[st]);
      const d = world.dummy; let dx = d.x - this.x, dz = d.z - this.z; const L = Math.hypot(dx, dz) || 1; dx /= L; dz /= L;
      this.atk = { ph: 0, t: 0, st, dx, dz, tx: d.x, tz: d.z, struck: false, r: 0, order: this.rng() < 0.5 ? 1 : -1, ox: this.x, oz: this.z };
      this.faceT = dx >= 0 ? 1 : -1; return true;
    }

    /* ---------- simulation ---------- */
    update(dt, ctl, world) {
      this.world = world; this.acc = (this.acc || 0) + Math.min(dt, 0.1);
      let n = 0; while (this.acc >= 1 / 60 && n++ < 6) { this.acc -= 1 / 60; this.step(1 / 60, ctl, world); }
    }
    step(h, ctl, world) {
      const st = this.curStage(), M = RIG.move; this.t += h;
      // --- evolution tween ---
      if (this.evo) {
        this.evo.u += h / this.evo.dur;
        const u = this.evo.u, rate = 70 * Math.sin(Math.PI * clamp(u, 0, 1));
        this.evoEmit += rate * h; while (this.evoEmit > 1) { this.evoEmit -= 1; this.emitOrganic(); }
        this.evoPulse = Math.sin(u * Math.PI * 7) * (1 - u) * 0.1 + Math.sin(u * Math.PI) * 0.1;
        if (u >= 1) { this.stage = this.evo.to; this.evo = null; this.evoPulse = 0; this.sqv += 40; world.shake = 4; }
      } else this.evoPulse *= 0.9;
      // --- input -> velocity ---
      let mx = ctl.mx, mz = ctl.mz; const ml = Math.hypot(mx, mz); if (ml > 1) { mx /= ml; mz /= ml; }
      const speed = this.A(M.speed, 'legs'), heavy = this.A(M.heavy, 'legs');
      let tvx = mx * speed, tvz = mz * speed * 0.9;
      const locked = !!this.atk, jumping = !!this.jump;
      if (locked) { tvx *= 0.1; tvz *= 0.1; }
      if (jumping && this.jump.ph === 'air') { tvx = this.jump.vx + mx * 8; tvz = this.jump.vz + mz * 8; }
      if (jumping && this.jump.ph !== 'air') { tvx = 0; tvz = 0; }
      const acc = jumping && this.jump.ph === 'air' ? 3 : (10 - heavy * 5.5);
      this.vx += (tvx - this.vx) * Math.min(1, h * acc); this.vz += (tvz - this.vz) * Math.min(1, h * acc);
      this.x += this.vx * h; this.z += this.vz * h;
      const sp = Math.hypot(this.vx, this.vz); this.moveAmt += (clamp(sp / Math.max(1, speed), 0, 1) - this.moveAmt) * Math.min(1, h * 8);
      if (Math.abs(mx) > 0.2 && !this.atk) this.faceT = mx > 0 ? 1 : -1;
      this.face += (this.faceT - this.face) * Math.min(1, h * 9);
      // lean toward velocity (secondary body response), springs
      const lt = clamp(this.vx / 90, -1, 1) * 0.5, ltz = clamp(this.vz / 90, -1, 1);
      this.leanV += ((lt - this.lean) * 90 - this.leanV * 9) * h; this.lean += this.leanV * h;
      this.leanZ += (ltz - this.leanZ) * Math.min(1, h * 6);
      // --- body springs: bob (vertical) and squash ---
      this.bobV += (-300 * this.bobY - 15 * this.bobV) * h; this.bobY += this.bobV * h;
      this.sqv += ((this.sqT || 0) - this.sq) * 230 * h - this.sqv * 11 * h * 1; this.sq += this.sqv * h;
      // --- breathing / pulse (irregular) ---
      this.nextDeep -= h; if (this.nextDeep < 0) { this.deep = 1; this.nextDeep = 5 + this.rng() * 6; }
      this.deep *= 0.992;
      this.breathP += h * (1.5 + 0.35 * Math.sin(this.t * 0.31) + 0.2 * Math.sin(this.t * 0.83 + 1)) * (this.moveAmt > 0.1 ? 1.6 : 1);
      this.beatT -= h; if (this.beatT < 0) { this.beatT = 0.95 + this.rng() * 0.5; this.beat = 1; } this.beat = (this.beat || 0) * 0.93;
      this.pulse = this.beat * 0.07 + Math.sin(this.t * 2.3) * 0.015;
      // --- jump state machine ---
      this.jumpUpdate(h, ctl, world);
      // --- attack state machine ---
      this.atkUpdate(h, world);
      // --- parts ---
      this.updateLegs(h, st, world, speed);
      this.updateTents(h, world);
      this.updateEyes(h, world);
      this.coreH = this.A(RIG.core.h, 'core');
    }

    jumpUpdate(h, ctl, world) {
      const J = this.jump, JR = RIG.jump;
      if (!J) { if (this.grounded) this.sqT = this.atk ? this.sqT : 0; return; }
      const st = J.st;
      if (J.ph === 'crouch') {
        J.t += h; const D = JR.crouch[st]; this.sqT = 0.30 * smooth(J.t / D);
        if (J.t >= D) {
          J.ph = 'air'; J.t = 0; const g = 520; J.g = g; J.vy = Math.sqrt(2 * g * JR.h[st]); this.jy = 0.01; this.grounded = false;
          J.air = 2 * J.vy / g; const L = Math.hypot(J.dx, J.dz) || 1; const dist = JR.dist[st];
          J.vx = J.dx / L * dist / J.air * (L > 0.01 ? 1 : 0); J.vz = J.dz / L * dist / J.air * (L > 0.01 ? 1 : 0);
          this.sqT = -0.2; this.sq = Math.max(this.sq, 0.2); this.sqv = -28; this.bobV += 12;
          this.emitDust(this.x, this.z, 4 + st * 2, 0.5 + st * 0.15);
        }
      } else if (J.ph === 'air') {
        J.t += h; this.jy += J.vy * h; J.vy -= J.g * h; this.sqT = J.vy > 0 ? -0.16 : -0.05;
        if (this.jy <= 0 && J.vy < 0) {
          this.jy = 0; this.grounded = true; J.ph = 'land'; J.t = 0; const LA = JR.land[st];
          this.sq = LA * 1.6; this.sqv = 0; this.sqT = 0; this.bobV -= 30 + 120 * (st / 5);
          for (const l of this.legs) { l.exV += l.s * (60 + 120 * st / 5); l.airV = 0; l.init = false; }
          for (const t of this.tents) { if (t.hidden || !t.init) continue; for (let i = 1; i < NJ; i++) t.prev[i].y += 1.2 * (i / NJ) * (1 + st * 0.5); }   // whip downward then settle
          this.emitDust(this.x, this.z, 8 + st * 5, 0.9 + st * 0.3); world.shake = 1.5 + st * 1.2;
          this.footfall = 1;
        }
      } else if (J.ph === 'land') {
        J.t += h; if (J.t > RIG.jump.land[st] + 0.15) { this.jump = null; }
      }
    }

    atkUpdate(h, world) {
      const A = this.atk; this.flareT = 0; this.widenT = 0; this.mouthT = 0;
      if (!A) { this.atkOff.x *= 0.8; this.atkOff.z *= 0.8; this.flare += (0 - this.flare) * Math.min(1, h * 5); this.widen += (0 - this.widen) * Math.min(1, h * 5); this.mouthOpen += (0 - this.mouthOpen) * Math.min(1, h * 6); this.atkR = 0; return; }
      const st = A.st, R = RIG.atk, ant = R.ant[st], str = R.str[st], rec = R.rec[st]; A.t += h;
      let r, ph, p;
      if (A.t < ant) { ph = 0; p = A.t / ant; r = -0.45 * easeOut(p); this.sqT = 0.26 * smooth(p); this.flareT = 0.7 * p; this.widenT = p; this.mouthT = 0.55 * p; }
      else if (A.t < ant + str) { ph = 1; p = (A.t - ant) / str; r = -0.45 + 1.5 * easeIn(p); this.sqT = -0.2; this.flareT = 1.3; this.widenT = 1; this.mouthT = p < 0.65 ? lerp(0.55, 1.15, p / 0.65) : lerp(1.15, 0.0, (p - 0.65) / 0.35); }
      else if (A.t < ant + str + rec) { ph = 2; p = (A.t - ant - str) / rec; r = 1.05 * (1 - smooth(p)); this.sqT = lerp(-0.1, 0, smooth(p)); this.flareT = 1.3 * (1 - smooth(p)); this.widenT = 1 - p; this.mouthT = 0.05 * (1 - p); }
      else { this.atk = null; this.sqT = 0; return; }
      A.ph = ph; A.p = p; A.r = r; this.atkR = r;
      const lunge = R.lunge[st]; this.atkOff.x = A.dx * lunge * r; this.atkOff.z = A.dz * lunge * r;
      this.flare += (this.flareT - this.flare) * Math.min(1, h * 22); this.widen += (this.widenT - this.widen) * Math.min(1, h * 22);
      this.mouthOpen += (this.mouthT - this.mouthOpen) * Math.min(1, h * (ph === 1 ? 40 : 14));
      if (!A.struck && r >= 0.85) {
        A.struck = true; const hit = world.hitDummy(this, A.dx, A.dz, 0.5 + st * 0.18); this.bobV -= 10 + st * 6; world.shake = 2 + st * 0.8;
        if (hit) this.emitDust(this.x + A.dx * 30, this.z + A.dz * 30, 3, 0.4);
      }
    }

    updateLegs(h, st, world, speed) {
      const M = RIG.move, core = RIG.core; const rx = this.A(core.rx, 'core'), ry = this.A(core.ry, 'core');
      const L1 = this.A(RIG.leg.L1, 'legs'), L2 = this.A(RIG.leg.L2, 'legs'), stepDur = this.A(M.stepDur, 'legs'), lift = this.A(M.lift, 'legs'), thr = this.A(M.thr, 'legs'), heavy = this.A(M.heavy, 'legs');
      const baseH = this.A(core.h, 'core'), bodyH = baseH + this.bobY - this.sq * baseH * 0.55 + this.jy;
      const A = this.atk, J = this.jump; let steppingNow = 0;
      for (const l of this.legs) {
        const sl = l.slot, grow = this.A(sl.grow, 'legs'); l.grow = grow; if (grow < 0.04) { l.init = false; l.hidden = true; continue; } l.hidden = false;
        const reach = (L1 + L2) * grow, sc = rx / 24;
        l.L1 = L1 * grow; l.L2 = L2 * grow; l.th = this.A(sl.th, 'legs');
        const hxo = l.s * (rx * 0.85 + reach * sl.spread * 0.62), hzo = sl.hz * sc;
        const an = this.anchorFr('leg' + l.k + '_R'), axf = an ? an.fx : sl.ax, ayf = an ? an.fy : sl.ay;
        const hipX = this.x + this.atkOff.x + l.s * axf * rx, hipZ = this.z + this.atkOff.z + sl.z * sc, hipY = bodyH + ayf * ry;
        l.hip = { x: hipX, y: hipY, z: hipZ };
        const lead = 0.12; let hx = this.x + hxo + this.vx * lead, hz = this.z + hzo + this.vz * lead;
        l.home = { x: hx, z: hz };
        if (!l.init) { l.foot.x = this.x + hxo; l.foot.z = this.z + hzo; l.foot.y = 0; l.stepping = false; l.init = true; l.airY = 0; }
        if (l.stepping) steppingNow++;
        // twitches
        l.nextTw -= h; if (l.nextTw < 0 && this.moveAmt < 0.2 && !A && !J) { l.nextTw = 1.5 + Math.random() * 5; l.twV += 22 + Math.random() * 30; l.twXV += (Math.random() - 0.5) * 40; }
        l.twV += (-220 * l.twY - 12 * l.twV) * h; l.twY = Math.max(0, l.twY + l.twV * h); if (l.twY === 0 && l.twV < 0) l.twV = 0;
        l.twXV += (-200 * l.twX - 11 * l.twXV) * h; l.twX += l.twXV * h;
        l.exV += (-110 * l.ex - 9 * l.exV) * h; l.ex += l.exV * h;
        if (J && J.ph === 'air') { this.legAir(l, J, hipX, hipY, hipZ, reach, h); continue; }
        // ----- attack override (front legs jab / sweep) -----
        if (A && (st >= 1) && sl === RIG.legSlots[0] && !(this.graft.legs !== null && st < 1)) { this.legAttack(l, A, hipX, hipY, hipZ, reach, h); continue; }
        l.ovW = Math.max(0, l.ovW - h * 5); if (l.override && l.ovW > 0) { l.foot.x = lerp(l.foot.x, l.home.x, 1 - l.ovW); l.foot.z = lerp(l.foot.z, l.home.z, 1 - l.ovW); l.foot.y = lerp(l.override.y, 0, 1 - l.ovW); if (l.ovW <= 0) l.override = null; continue; }
        // ----- stepping gait -----
        const dxh = l.foot.x - l.home.x, dzh = l.foot.z - l.home.z, dist = Math.hypot(dxh, dzh);
        const idleDrift = this.moveAmt < 0.05 ? thr * 1.8 : thr;
        if (l.stepping) {
          l.st += h / l.dur; const u = clamp(l.st, 0, 1), e = u * u * (3 - 2 * u);
          l.foot.x = lerp(l.from.x, l.to.x, e); l.foot.z = lerp(l.from.z, l.to.z, e); l.foot.y = Math.sin(Math.PI * u) * l.lift;
          if (u >= 1) { l.stepping = false; l.foot.y = 0; this.footfallEvent(l, heavy); }
        } else {
          const force = dist > reach * 0.55;
          const other = this.legs.some(o => o.stepping && o.group !== l.group && !o.hidden);
          const maxStep = Math.ceil(this.legs.filter(o => !o.hidden).length * 0.5);
          if ((dist > reach * idleDrift || force) && (!other || force) && steppingNow < maxStep + (force ? 2 : 0)) {
            l.stepping = true; l.st = 0; l.dur = stepDur * (0.85 + Math.random() * 0.3) * (force ? 0.8 : 1); l.from = { x: l.foot.x, z: l.foot.z };
            const lead2 = l.dur * 0.7; l.to = { x: l.home.x + this.vx * lead2 * 0.9 + (Math.random() - 0.5) * 2 * this.A(M.wobble, 'legs') * (this.moveAmt > 0.1 ? 3 : 0.6), z: l.home.z + this.vz * lead2 * 0.9 };
            l.lift = lift * (0.8 + Math.random() * 0.4) * (this.moveAmt > 0.1 ? 1 : 0.55); steppingNow++;
          }
        }
        // reach clamp: foot is dragged if the body outran it
        const hdx = l.foot.x - hipX, hdz = l.foot.z - hipZ, hd = Math.hypot(hdx, hdz), maxH = Math.sqrt(Math.max(1, (reach * 0.985) ** 2 - Math.max(0, hipY - l.foot.y) ** 2));
        if (hd > maxH) { l.foot.x = hipX + hdx / hd * maxH; l.foot.z = hipZ + hdz / hd * maxH; }
      }
      // body reacts to limb motion: sink while many feet are in the air, sway toward the stepping side
      const lifted = this.legs.filter(o => o.stepping).length;
      this.footLoad = lerp(this.footLoad || 0, lifted * 0.35 * (1 + heavy), Math.min(1, h * 9));
      if (this.moveAmt > 0.1) { this.walkClock += h * (1 / stepDur) * 0.5 * this.moveAmt; }
      this.sway = lerp(this.sway || 0, (this.legs.filter(o => o.stepping && o.s > 0).length - this.legs.filter(o => o.stepping && o.s < 0).length) * 0.9, Math.min(1, h * 10));
    }
    footfallEvent(l, heavy) {
      this.bobV -= 6 + 40 * heavy; this.footfall = 1;
      if (heavy > 0.3) this.emitDust(l.foot.x, l.foot.z, 1 + Math.round(heavy * 3), 0.25 + heavy * 0.3);
      if (this.world && heavy > 0.5) this.world.shake = Math.max(this.world.shake || 0, heavy * 0.9);
    }
    legAir(l, J, hipX, hipY, hipZ, reach, h) {
      const T = J.air || 0.4, u = clamp(J.t / T, 0, 1);
      const ext = u < 0.22 ? 0.97 : (u > 0.78 ? 0.96 : lerp(0.97, 0.55, Math.sin(clamp((u - 0.22) / 0.28, 0, 1) * Math.PI / 2)) * (u > 0.5 ? 1 : 1));
      let e2 = ext; if (u >= 0.5 && u <= 0.78) e2 = lerp(0.58, 0.96, (u - 0.5) / 0.28);
      const ty = Math.max(0, hipY - reach * e2 * 0.98);
      l.airV += ((ty - l.airY) * 190 - l.airV * 14) * h; l.airY += l.airV * h;
      l.foot.y = Math.max(0, l.airY); l.foot.x = lerp(l.foot.x, this.x + (l.home.x - this.x) * (0.78 + 0.12 * Math.sin(u * 6 + l.k)), Math.min(1, h * 9)); l.foot.z = lerp(l.foot.z, l.home.z - this.vz * 0.1, Math.min(1, h * 9)); l.stepping = false;
    }
    legAttack(l, A, hx, hy, hz, reach, h) {
      const st = A.st, p = A.p, ph = A.ph, up = 1, s = l.s;
      const px = -A.dz, pz = A.dx;                                  // perpendicular on the ground
      const side = (A.order * s);
      const delay = side > 0 ? 0 : 0.0;
      // raised pos (behind, high), target, follow-through
      const raised = { x: hx - A.dx * reach * 0.25 + s * 8 * (px || 1), y: hy + reach * 0.55, z: hz - A.dz * reach * 0.25 };
      const sweepSpan = st >= 2 ? 30 : 0;
      const t0 = { x: A.tx + px * sweepSpan * side, y: 14 + (st >= 2 ? 6 : 0), z: A.tz + pz * sweepSpan * side };
      const t1 = { x: A.tx - px * sweepSpan * 0.55 * side, y: 3, z: A.tz - pz * sweepSpan * 0.55 * side };
      let pos;
      if (ph === 0) { const q = smooth(p); pos = { x: lerp(l.foot.x, raised.x, q), y: lerp(l.foot.y, raised.y, q), z: lerp(l.foot.z, raised.z, q) }; l.last = { x: l.foot.x, z: l.foot.z }; }
      else if (ph === 1) { const q = easeIn(p) * 0.4 + p * 0.6; const a = q < 0.5 ? q * 2 : 1; const b = q < 0.5 ? 0 : (q - 0.5) * 2; const mid = { x: lerp(raised.x, t0.x, a), y: lerp(raised.y, t0.y, a), z: lerp(raised.z, t0.z, a) }; pos = sweepSpan ? { x: lerp(mid.x, t1.x, b), y: lerp(mid.y, t1.y, b), z: lerp(mid.z, t1.z, b) } : { x: lerp(raised.x, t1.x, easeIn(p)), y: lerp(raised.y, t1.y, easeIn(p)), z: lerp(raised.z, t1.z, easeIn(p)) }; this.lastAtkPos = pos; }
      else { const q = smooth(p); const from = l.atkEnd || t1; pos = { x: lerp(from.x, l.home.x, q), y: lerp(from.y, 0, q), z: lerp(from.z, l.home.z, q) }; }
      if (ph === 1) l.atkEnd = pos;
      l.foot.x = pos.x; l.foot.y = Math.max(0, pos.y); l.foot.z = pos.z; l.stepping = false; l.override = pos; l.ovW = 1;
      const hd = Math.hypot(l.foot.x - hx, l.foot.z - hz, l.foot.y - hy); if (hd > reach * 0.995) { const k = reach * 0.995 / hd; l.foot.x = hx + (l.foot.x - hx) * k; l.foot.y = hy + (l.foot.y - hy) * k; l.foot.z = hz + (l.foot.z - hz) * k; }
    }

    /* tentacles: verlet chain pulled towards a desired pose (idle wave / coil / strike) */
    updateTents(h, world) {
      const rx = this.A(RIG.core.rx, 'core'), ry = this.A(RIG.core.ry, 'core'), A = this.atk, J = this.jump;
      const bodyH = this.A(RIG.core.h, 'core') + this.bobY - this.sq * this.A(RIG.core.h, 'core') * 0.55 + this.jy;
      const cx = this.x + this.atkOff.x, cz = this.z + this.atkOff.z;
      for (const t of this.tents) {
        const tp = t.tp, s = t.s; let len = this.A(tp.len, 'tent') * t.lenJ; const th = this.A(tp.th, 'tent'); t.th = th;
        if (tp.side === 'R' && s < 0 || tp.side === 'L' && s > 0) len = 0;
        t.len = len; if (len < 1.2) { t.hidden = true; t.init = false; continue; } t.hidden = false;
        const tan = this.anchorFr(tp.id + '_R'), taxf = tan ? tan.fx : tp.ax, tayf = tan ? tan.fy : tp.ay;
        const seg = len / (NJ - 1), ax = cx + s * taxf * rx * (1 - 0.1 * this.sq), ay = bodyH + tayf * ry * (1 + this.sq * 0.2), az = cz + tp.z * rx / 24;
        t.anchor = { x: ax, y: ay, z: az };
        // desired pose
        const mir = s > 0 ? 1 : -1, face = this.face * (this.mirror ? -1 : 1);
        const baseA = (s > 0 ? tp.ang : 180 - tp.ang) * Math.PI / 180 + t.angJ * 0.4 * mir;
        const curl = tp.curl * mir * t.curlJ * (s > 0 ? 1 : -1) * (s > 0 ? 1 : 1);
        const des = t.desired; let a = baseA; let px = ax, py = ay, pz = az;
        const sw = this.t * t.fq + t.ph;
        // attack blend
        let wc = 0, ws = 0, atkW = tp.atk || 0;
        if (A && atkW > 0 && this.A(RIG.tents[0].len, 'tent') >= 0) {
          const p = A.p, tt = Math.max(0, A.t - t.atkDelay * (A.ph === 1 ? 0 : 0));
          if (A.ph === 0) wc = smooth(p) * Math.min(1, atkW + 0.3); else if (A.ph === 1) { wc = (1 - easeIn(p)) * Math.min(1, atkW + 0.3); ws = easeIn(p) * Math.min(1, atkW + 0.3); } else { ws = (1 - smooth(clamp(p * 1.4, 0, 1))) * Math.min(1, atkW + 0.3); }
        }
        let tdx = 0, tdy = 0, tdz = 0;
        if (A) { tdx = A.tx - ax; tdy = 14 - ay; tdz = A.tz - az; const L = Math.hypot(tdx, tdy, tdz) || 1; tdx /= L; tdy /= L; tdz /= L; }
        for (let i = 0; i < NJ; i++) {
          const f = i / (NJ - 1);
          if (i > 0) {
            const ang = baseA + curl * Math.pow(f, 1.25) * 0.9 + Math.sin(sw + f * 3.2 + t.ph2) * tp.wave * f * 0.9 + Math.sin(sw * 0.43 + f * 1.4) * 0.12 * f - (this.lean * 0.6 * (s > 0 ? 1 : 1)) * f * 0.3;
            const dxr = Math.cos(ang), dyr = Math.sin(ang);
            // rest direction in x/y, small z drift
            let sx = dxr, sy = dyr, sz = Math.sin(sw * 0.7 + f * 2) * 0.15 * f;
            // coil: curls back and up over the body, away from the target
            if (wc > 0) {
              const ca = 1.15 + 3.0 * Math.pow(f, 1.1) * (s > 0 ? 1 : 1), awx = -A.dx, awz = -A.dz;
              const cc = Math.cos(ca), cs = Math.sin(ca);
              const cx2 = awx * cc, cy2 = cs, cz2 = awz * cc;
              sx = lerp(sx, cx2, wc); sy = lerp(sy, cy2, wc); sz = lerp(sz, cz2, wc);
            }
            if (ws > 0) {
              const wob = Math.sin(f * 7 - this.t * 28) * 0.14 * (1 - f * 0.5);
              const px2 = -tdz, pz2 = tdx;
              const stx = tdx + px2 * wob, sty = tdy + 0.08 * Math.sin(f * 5 - this.t * 20), stz = tdz + pz2 * wob;
              sx = lerp(sx, stx, ws); sy = lerp(sy, sty, ws); sz = lerp(sz, stz, ws);
            }
            const L = Math.hypot(sx, sy, sz) || 1; px += sx / L * seg; py += sy / L * seg; pz += sz / L * seg;
          }
          if (!des[i]) des[i] = { x: 0, y: 0, z: 0 }; des[i].x = px; des[i].y = py; des[i].z = pz;
        }
        if (!t.init) { t.pts = des.map(d => ({ x: d.x, y: d.y, z: d.z })); t.prev = des.map(d => ({ x: d.x, y: d.y, z: d.z })); t.init = true; }
        // verlet
        const stiff = (0.07 + 0.05 * (1 - Math.min(1, t.len / 80))) * (1 + ws * 4 + wc * 1.2), damp = 0.955 - ws * 0.05;
        t.nextKick -= h; if (t.nextKick < 0 && !A) { t.nextKick = 1.5 + this.rng() * 5; const k = (this.rng() - 0.5) * 70, k2 = (this.rng() - 0.5) * 50; for (let i = Math.floor(NJ / 2); i < NJ; i++) { t.prev[i].x -= k * 0.0166 * (i / NJ); t.prev[i].y -= k2 * 0.0166 * (i / NJ); } }
        t.pts[0].x = ax; t.pts[0].y = ay; t.pts[0].z = az; t.prev[0].x = ax; t.prev[0].y = ay; t.prev[0].z = az;
        for (let i = 1; i < NJ; i++) {
          const p = t.pts[i], q = t.prev[i], d = des[i], f = i / (NJ - 1); const sf = stiff * (0.6 + 0.4 * (1 - f * 0.4));
          const vx = (p.x - q.x) * damp, vy = (p.y - q.y) * damp, vz = (p.z - q.z) * damp;
          q.x = p.x; q.y = p.y; q.z = p.z;
          p.x += vx + (d.x - p.x) * sf; p.y += vy + (d.y - p.y) * sf - 0.02 * f; p.z += vz + (d.z - p.z) * sf;
          if (p.y < 1.5) p.y = 1.5;
        }
        for (let it = 0; it < 3; it++) for (let i = 1; i < NJ; i++) {
          const a0 = t.pts[i - 1], b0 = t.pts[i]; let dx = b0.x - a0.x, dy = b0.y - a0.y, dz = b0.z - a0.z; const d = Math.hypot(dx, dy, dz) || 1e-6, k = (d - seg) / d;
          if (i === 1) { b0.x -= dx * k; b0.y -= dy * k; b0.z -= dz * k; } else { a0.x += dx * k * 0.5; a0.y += dy * k * 0.5; a0.z += dz * k * 0.5; b0.x -= dx * k * 0.5; b0.y -= dy * k * 0.5; b0.z -= dz * k * 0.5; }
          t.pts[0].x = ax; t.pts[0].y = ay; t.pts[0].z = az;
        }
        t.seg = seg;
      }
    }

    updateEyes(h, world) {
      const d = world.dummy; const rx = this.A(RIG.core.rx, 'core');
      let tx = clamp((d.x - this.x) / 90, -1, 1), ty = clamp(-(d.z - this.z) / 90, -1, 1) * 0.5 + 0.15;
      if (this.moveAmt > 0.2) { tx = clamp(this.vx / 60, -1, 1); ty = clamp(-this.vz / 60, -1, 1) * 0.6; }
      if (Math.hypot(d.x - this.x, d.z - this.z) > 240 && this.moveAmt < 0.2) { tx = Math.sin(this.t * 0.4) * 0.6; ty = 0.1; }
      for (let i = 0; i < this.eyes.length; i++) {
        const e = this.eyes[i];
        e.sac -= h; if (e.sac < 0) { e.sac = 0.6 + this.rng() * 2.4; e.tlx = (this.rng() - 0.5) * 0.5; e.tly = (this.rng() - 0.5) * 0.4; }
        e.lx += ((tx + e.tlx) - e.lx) * Math.min(1, h * (6 + i)); e.ly += ((ty + e.tly) - e.ly) * Math.min(1, h * (6 + i));
        e.next -= h; if (e.next < 0 && e.blinkT > 1) { e.blinkT = 0; e.next = 2 + this.rng() * 5.5; if (this.rng() < 0.15) e.next = 0.35; }
        if (e.blinkT < 1) { e.blinkT += h / 0.26; }
        const bt = e.blinkT; e.blink = bt >= 1 ? 0 : (bt < 0.32 ? smooth(bt / 0.32) : (bt < 0.45 ? 1 : 1 - smooth((bt - 0.45) / 0.55)));
      }
    }

    emitOrganic() {
      const W = this.world; if (!W) return; const rx = this.A(RIG.core.rx, 'core') * 1.05, ry = this.A(RIG.core.ry, 'core') * 1.05, a = Math.random() * 6.28;
      const h = this.coreH || 20; const bone = Math.random() < 0.25;
      W.emit({ x: this.x + Math.cos(a) * rx, y: h + Math.sin(a) * ry, z: this.z + 6 * Math.sin(a), vx: Math.cos(a) * (14 + Math.random() * 24), vy: Math.sin(a) * 20 + 22 + Math.random() * 22, vz: (Math.random() - 0.5) * 12, life: 0.7 + Math.random() * 0.7, col: bone ? 'bone' : (Math.random() < 0.2 ? 'glow' : 'flesh'), size: Math.random() < 0.3 ? 2 : 1, grav: 150 });
    }
    emitDust(x, z, n, str) { const W = this.world; if (!W) return; for (let i = 0; i < n; i++) { const a = Math.random() * 6.28, v = (10 + Math.random() * 26) * str; W.emit({ x: x + Math.cos(a) * 4, y: 1 + Math.random() * 2, z: z + Math.sin(a) * 3, vx: Math.cos(a) * v, vy: 8 + Math.random() * 20 * str, vz: Math.sin(a) * v * 0.6, life: 0.35 + Math.random() * 0.4, col: 'dust', size: 1, grav: 60 }); } }

    /* ---------- drawing ---------- */
    shadowDraw(R, cam) {
      const P = (x, y, z) => [cam.cx + (x - cam.x) * cam.S, cam.cy + ((z - cam.z) * cam.kZ - y * cam.kY) * cam.S];
      const rx = this.A(RIG.core.rx, 'core'), air = this.jy, S = cam.S;
      const [sx, sy] = P(this.x + this.atkOff.x * 0.6, 0, this.z + this.atkOff.z * 0.6);
      const k = 0.95 / (1 + air / 28), wsz = rx * (1.55 + this.sq * 0.4) * (1 - air * 0.004);
      R.shadow(sx, sy + 1, wsz * S, wsz * 0.5 * S * (cam.kZ * 1.7 + 0.15), k);
      for (const l of this.legs) { if (l.hidden || !l.init) continue; const [fx, fy] = P(l.foot.x, 0, l.foot.z); const hgt = l.foot.y; R.shadow(fx, fy, Math.max(1.5, 3.2 * S * (0.6 + l.th * 0.1)), Math.max(1, 1.5 * S), 0.9 / (1 + hgt * 0.25) * (air > 1 ? 0.5 : 1)); }
    }

    draw(R, cam, opt) {
      opt = opt || {}; const th = this.theme, S = cam.S, items = [], dbg = this.dbg = [];
      const useSp = this.beginSprites(opt, cam);
      const P = (x, y, z) => [cam.cx + (x - cam.x) * S, cam.cy + ((z - cam.z) * cam.kZ - y * cam.kY) * S];
      const core = RIG.core, rx0 = this.A(core.rx, 'core'), ry0 = this.A(core.ry, 'core');
      const breath = Math.sin(this.breathP) * 0.5 + Math.sin(this.breathP * 2.7 + 1) * 0.12;
      const bs = 1 + breath * 0.035 + this.deep * Math.sin(this.breathP * 0.7) * 0.025 + this.evoPulse * 0.9;
      const sqx = 1 + this.sq * 0.5, sqy = 1 - this.sq * 0.55;
      const crx = rx0 * bs * sqx * this.compScale, cry = ry0 * bs * sqy * (1 + breath * 0.02) * this.compScale; this._crr = [bs * sqx, bs * sqy * (1 + breath * 0.02)];
      const baseH = this.A(core.h, 'core'), bodyH = baseH + this.bobY - this.sq * baseH * 0.55 + this.jy;
      const cxw = this.x + this.atkOff.x, czw = this.z + this.atkOff.z;
      const [csx, csy] = P(cxw, bodyH, czw);
      const face = this.face * (this.mirror ? -1 : 1), lean = this.lean;
      const coreRamp = th.flesh;
      const pulse = this.pulse + this.evoPulse * 0.8;
      const coreStageG = this.gStage('core');
      // --- legs ---
      for (const l of this.legs) {
        if (l.hidden || !l.hip) continue;
        items.push({ z: l.slot.hz * (rx0 / 24) - (l.s > 0 ? 0.01 : 0), fn: () => this.drawLeg(R, P, l, th, S, dbg, useSp) });
      }
      // --- tentacles ---
      for (const t of this.tents) { if (t.hidden || !t.init) continue; items.push({ z: t.tp.z + (t.s > 0 ? 0.01 : 0), fn: () => this.drawTent(R, P, t, th, S, dbg, useSp) }); }
      // --- plates: back spikes before core ---
      const pg = this.A(RIG.plates[0].len, 'plates');
      const plateList = [];
      RIG.plates.forEach((pl, i) => { const len = this.A(pl.len, 'plates'), w = this.A(pl.w, 'plates'); if (len > 0.8) plateList.push({ pl, i, len, w }); });
      if (!(useSp && this.wholeBody())) items.push({ z: -3, fn: () => { for (const q of plateList) this.drawSpike(R, P, q, csx, csy, crx, cry, face, th, S, dbg); } });
      // --- core ---
      items.push({ z: 0, fn: () => {
        if (useSp && this.coreSprite(R, csx, csy, crx, cry, S, lean * 0.12 * face, face)) { dbg.push({ x: csx, y: csy, c: 'core' }); return; }
        R.clearMask(); const o = { tex: 0.62, texScale: 1, pulse, mask: true, spec: true };
        const rot = lean * 0.12 * face;
        R.blob(csx - crx * S * 0.16 * face, csy + cry * S * 0.1, crx * S * 0.9, cry * S * 0.94, rot + 0.15, coreRamp, { tex: 0.62, pulse, mask: true });
        R.blob(csx + crx * S * 0.2 * face, csy + cry * S * 0.06, crx * S * 0.88, cry * S * 0.9, rot - 0.2, coreRamp, { tex: 0.62, pulse, mask: true });
        R.blob(csx, csy, crx * S * 0.97, cry * S, rot, coreRamp, o);
        const lumpN = RIG.lumps.length;
        for (let i = 0; i < lumpN; i++) {
          const lp = RIG.lumps[i], r = this.A(lp.r, 'core'); if (r < 0.02) continue;
          const lx = csx + lp.fx * face * crx * S * 0.92, ly = csy - lp.fy * cry * S * 0.92;
          R.blob(lx, ly, r * crx * S, r * crx * S * 0.82, i, coreRamp, { tex: 0.6, texScale: 1, pulse: pulse * 1.2, mask: true, bias: -0.02, outline: false, rim: 1.4 });
        }
        // veins (only where core pixels are)
        const vc = th.flesh[this.beat > 0.5 ? 2 : 1], vd = th.flesh[1];
        const vn = Math.round(3 + 6 * (coreStageG / 5));
        for (let v = 0; v < vn; v++) { const pts = this.veins[v]; for (let k = 1; k < pts.length; k++) {
          const a = pts[k - 1], b = pts[k]; R.line(csx + a[0] * crx * S * 1.9 * face, csy + a[1] * cry * S * 1.9, csx + b[0] * crx * S * 1.9 * face, csy + b[1] * cry * S * 1.9, vc, 'dot'); } }
        dbg.push({ x: csx, y: csy, c: 'core' });
      } });
      // --- armour shell on top of the core (bone scales) ---
      if (!(useSp && this.wholeBody())) items.push({ z: 3, fn: () => { for (const q of plateList) this.drawShell(R, P, q, csx, csy, crx, cry, face, th, S); } });
      // --- mouth ---
      const mw = this.A(RIG.mouth.w, 'mouth');
      if (mw > 1) items.push({ z: 28, fn: () => this.drawMouth(R, csx + RIG.mouth.fx * crx * S * face, csy - this.A([0, 0, 0, 0, 0, RIG.mouth.fy[5]], 'mouth') * cry * S * 1.0 * (mw > 1 ? 1 : 0) - 0 * 0, mw * (crx / rx0), th, S, dbg, cry) });
      // --- eyes ---
      this.eyes.forEach((e, i) => {
        const def = e.def, r = this.A(def.r, 'eyes'); if (r < 0.5) return;
        let fx = this.A(def.fx, 'eyes'), fy = this.A(def.fy, 'eyes'); const ean = def.id === 'main' ? this.anchorFr('eye') : null; if (ean) { fx = ean.fx; fy = ean.fy; }
        const or = this.A(def.orange, 'eyes'), pup = this.A(def.pup, 'eyes');
        const ex = csx + fx * crx * S * face + lean * 2, ey = csy - fy * cry * S;
        const emerge = def.r[this.evo ? this.evo.from : 0] === 0 && this.evo ? this.evoT('eyes') : 1;
        items.push({ z: 30 + i * 0.1, fn: () => { if (useSp && this.eyeSprite(R, ex, ey, r * S * (1 + this.widen * 0.12), e, emerge)) { dbg.push({ x: ex, y: ey, c: 'eye' }); return; } this.drawEye(R, ex, ey, r * S * (1 + this.widen * 0.12), e, th, or, pup, emerge, coreRamp, S, dbg); } });
      });
      items.sort((a, b) => a.z - b.z);
      for (const it of items) it.fn();
      if (opt.points) this.drawPoints(R, dbg);
    }

    drawLeg(R, P, l, th, S, dbg, sp) {
      const hip = l.hip, f = l.foot, L1 = l.L1, L2 = l.L2;
      if (L1 < 0.5) return;
      // 2-bone IK in 3D with knee bias (up + outward) -> insect-like high knees
      let dx = f.x - hip.x, dy = f.y - hip.y, dz = f.z - hip.z; dx += l.twX * 0.4 * l.s; let d = Math.hypot(dx, dy, dz) || 1e-6;
      const dm = Math.min(Math.max(d, Math.abs(L1 - L2) + 0.5), L1 + L2 - 0.01), ux = dx / d, uy = dy / d, uz = dz / d;
      const a = (L1 * L1 - L2 * L2 + dm * dm) / (2 * dm), hh = Math.sqrt(Math.max(0, L1 * L1 - a * a));
      let bx = l.s * l.slot.kOut + 0, by = l.slot.kUp, bz = 0.15; const flex = 1 + l.twY * 0.05 + (this.atk && l.slot === RIG.legSlots[0] ? 0.4 : 0);
      by *= flex; const bd = bx * ux + by * uy + bz * uz; bx -= ux * bd; by -= uy * bd; bz -= uz * bd; const bl = Math.hypot(bx, by, bz) || 1; bx /= bl; by /= bl; bz /= bl;
      const kx = hip.x + ux * a + bx * hh, ky = hip.y + uy * a + by * hh, kz = hip.z + uz * a + bz * hh;
      const fx = hip.x + ux * dm, fy = Math.max(0, hip.y + uy * dm), fz = hip.z + uz * dm;
      l.knee = { x: kx, y: ky, z: kz };
      const [hx, hy] = P(hip.x, hip.y, hip.z), [kx2, ky2] = P(kx, ky, kz), [fx2, fy2] = P(fx + l.ex * 0.0, fy, fz);
      if (sp && this.legSprite(R, l, hx, hy, kx2, ky2, fx2, fy2)) { dbg.push({ x: hx, y: hy, c: 'hip' }, { x: kx2, y: ky2, c: 'knee', l: [hx, hy, kx2, ky2, fx2, fy2] }, { x: fx2, y: fy2, c: 'foot' }); return; }
      const bone = this.A(RIG.leg.bone, 'legs'), lowRamp = mixRamp(th.flesh, th.bone, bone), t = l.th * S;
      R.capsule(hx, hy, t * 1.15, kx2, ky2, t * 0.9, th.flesh, { tex: 0.3, bias: 0.0 });
      R.blob(hx, hy, t * 1.2, t * 1.1, 0, th.flesh, { tex: 0.3 });
      R.capsule(kx2, ky2, t * 0.85, fx2, fy2, Math.max(0.5, t * 0.12), lowRamp, { bands: 3, tex: 0.12, bias: 0.04 });
      R.blob(kx2, ky2, t * 1.0, t * 0.95, 0, bone > 0.5 ? mixRamp(th.flesh, th.bone, 0.25) : th.flesh, { tex: 0.3 });
      if (bone > 0.5 && this.gStage('legs') >= 3 && t > 2.4) {            // bony knee spike
        const kd = Math.hypot(kx2 - hx, ky2 - hy) || 1; const nx = -(ky2 - hy) / kd * l.s * -1, ny = (kx2 - hx) / kd * l.s * -1;
        const tipx = kx2 + (kx2 - hx) / kd * 1.2 * t + nx * 0.0 + l.s * 1.1 * t, tipy = ky2 - 2.2 * t;
        R.poly([[kx2 - t * 0.55, ky2 - t * 0.2], [tipx, tipy], [kx2 + t * 0.55, ky2 + t * 0.35]], th.bone, { bevel: 1.3, tex: 0.1 });
      }
      dbg.push({ x: hx, y: hy, c: 'hip' }, { x: kx2, y: ky2, c: 'knee', l: [hx, hy, kx2, ky2, fx2, fy2] }, { x: fx2, y: fy2, c: 'foot' });
    }

    drawTent(R, P, t, th, S, dbg, sp) {
      const pts = t.pts, N = NJ, proj = []; for (let i = 0; i < N; i++) proj.push(P(pts[i].x, pts[i].y, pts[i].z));
      if (sp && this.tentSprite(R, t, proj)) { dbg.push({ x: proj[0][0], y: proj[0][1], c: 'root' }, { x: proj[N - 1][0], y: proj[N - 1][1], c: 'tip' }); return; }
      const tp = t.tp, base = t.th * S;
      const bonus = this.atk && (tp.atk || 0) > 0 ? 0 : 0;
      for (let i = N - 2; i >= 0; i--) {
        const f0 = i / (N - 1), f1 = (i + 1) / (N - 1);
        const wv0 = 1 + 0.1 * Math.sin(this.t * 2.2 - i * 0.9 + t.ph), wv1 = 1 + 0.1 * Math.sin(this.t * 2.2 - (i + 1) * 0.9 + t.ph);
        const r0 = base * (1 - 0.8 * Math.pow(f0, 0.85)) * wv0, r1 = base * (1 - 0.8 * Math.pow(f1, 0.85)) * wv1;
        R.capsule(proj[i][0], proj[i][1], Math.max(0.8, r0), proj[i + 1][0], proj[i + 1][1], Math.max(0.8, r1), th.flesh, { tex: 0.2, bias: (i & 1) ? -0.025 : 0.02, texScale: 1 });
      }
      // sucker dots along the underside
      for (let i = 2; i < N - 2; i += 2) { const f = i / (N - 1), r = base * (1 - 0.8 * f); if (r < 1.8) continue; const a = proj[i], b = proj[i + 1], dx = b[0] - a[0], dy = b[1] - a[1], dl = Math.hypot(dx, dy) || 1; R.px(a[0] - dy / dl * r * 0.45 * t.s, a[1] + dx / dl * r * 0.45 * t.s, th.flesh[5]); }
      // root bulge where it joins the core
      R.blob(proj[0][0], proj[0][1], base * 1.25, base * 1.15, 0, th.flesh, { tex: 0.25 });
      if (tp.barb && t.len > 20) {                                    // bone barb at the tip
        const a = proj[N - 2], b = proj[N - 1], dx = b[0] - a[0], dy = b[1] - a[1], dl = Math.hypot(dx, dy) || 1, ux = dx / dl, uy = dy / dl, bl = 8 * S * t.barbJ * (t.len / 90 + 0.4), bw = 2.4 * S;
        const tx = b[0] + ux * bl, ty = b[1] + uy * bl;
        R.poly([[b[0] - uy * bw - ux, b[1] + ux * bw - uy], [b[0] + ux * bl * 0.45 + (-uy) * bw * 0.2 + uy * 0.0, b[1] + uy * bl * 0.45 + ux * bw * 0.2], [tx, ty], [b[0] + ux * bl * 0.45 + uy * bw * 0.6, b[1] + uy * bl * 0.45 - ux * bw * 0.6], [b[0] + uy * bw - ux, b[1] - ux * bw - uy]], th.bone, { bevel: 1.2, tex: 0.1 });
      }
      dbg.push({ x: proj[0][0], y: proj[0][1], c: 'root' }, { x: proj[N - 1][0], y: proj[N - 1][1], c: 'tip' });
      if (dbg.length < 400) for (let i = 1; i < N - 1; i += 3) dbg.push({ x: proj[i][0], y: proj[i][1], c: 'seg' });
    }

    plateGeom(q, csx, csy, crx, cry, face, S) {
      const { pl, i, len, w } = q, tn = this.plateT[i], flare = this.flare;
      const ang = (pl.ang * face * (1 + flare * 0.1) + Math.sin(this.t * tn.fr + tn.ph) * 2.2 + this.lean * 8) * Math.PI / 180;
      const sa = Math.sin(ang), ca = Math.cos(ang);
      const bx = csx + crx * S * sa * 0.9, by = csy - cry * S * ca * 0.92;
      let nx = sa / crx, ny = -ca / cry; const nl = Math.hypot(nx, ny) || 1; nx /= nl; ny /= nl;
      const tx = -ny, ty = nx;                        // tangent
      const L = len * S * (1 + flare * 0.16 + Math.sin(this.t * 0.8 + tn.ph) * 0.03), Wd = w * S * (1 + flare * 0.18), lean = pl.lean * face * 1.4;
      return { bx, by, nx, ny, tx, ty, L, Wd, lean, ang };
    }
    drawSpike(R, P, q, csx, csy, crx, cry, face, th, S, dbg) {
      const g = this.plateGeom(q, csx, csy, crx, cry, face, S), { bx, by, nx, ny, tx, ty, L, Wd, lean } = g;
      const ink = 3 * S;
      const bl = [bx - tx * Wd / 2 - nx * ink, by - ty * Wd / 2 - ny * ink], br = [bx + tx * Wd / 2 - nx * ink, by + ty * Wd / 2 - ny * ink];
      const ml = [bx + nx * L * 0.5 - tx * Wd * 0.34 + tx * lean * L * 0.2, by + ny * L * 0.5 - ty * Wd * 0.34 + ty * lean * L * 0.2];
      const mr = [bx + nx * L * 0.5 + tx * Wd * 0.34 + tx * lean * L * 0.2, by + ny * L * 0.5 + ty * Wd * 0.34 + ty * lean * L * 0.2];
      const tip = [bx + nx * L + tx * lean * L * 0.55, by + ny * L + ty * lean * L * 0.55];
      R.poly([bl, ml, tip, mr, br], th.bone, { g: [bx, by, tip[0], tip[1]], bands: 3, bevel: 1.8, tex: 0.3 });
      dbg.push({ x: bx, y: by, c: 'plate' });
    }
    drawShell(R, P, q, csx, csy, crx, cry, face, th, S) {
      const { pl, i, len, w } = q; if (len < 12) return;
      const tn = this.plateT[i], ang = (pl.ang * face + Math.sin(this.t * tn.fr + tn.ph) * 1.4) * Math.PI / 180, sa = Math.sin(ang), ca = Math.cos(ang);
      const gs = Math.min(1, len / 16), sx = csx + crx * S * sa * 0.74, sy = csy - cry * S * ca * 0.74;
      R.blob(sx, sy, Math.max(2.5, w * S * 0.78 * gs + 2 * S * gs), Math.max(2, w * S * 0.52 * gs + 1.6 * S * gs), ang, th.bone, { tex: 0.3, bias: -0.12 });
    }

    drawMouth(R, mx, my, w, th, S, dbg, cry) {
      const idle = 0.17 + 0.08 * Math.sin(this.t * 0.9) + 0.04 * Math.sin(this.t * 2.3 + 1), ww = w * S, op = clamp(this.mouthOpen + idle * (1 - this.mouthOpen), 0, 1.2), gap = 1 + op * 0.36 * ww, y0 = my;
      const tup = 4 + Math.round(ww / 9);
      // maw (inside)
      R.blob(mx, y0, ww * 0.5, gap * 0.5 + 1.2, 0, th.maw, { tex: 0.15, rim: 0.2, outline: false });
      // inner tongue-ish mass
      if (op > 0.2) R.blob(mx + Math.sin(this.t * 3) * ww * 0.06, y0 + gap * 0.22, ww * 0.2, gap * 0.2 + 0.5, 0, th.fleshDark, { tex: 0.3, outline: false });
      // jaws: upper lip arc and lower lip arc
      const n = RIG.mouth.teeth + 2;
      for (let k = 0; k < n; k++) {
        const u = (k / (n - 1)) * 2 - 1, ax = mx + u * ww * 0.5;
        const upY = y0 - gap * 0.5 * Math.sqrt(1 - u * u) - 1 + Math.abs(u) * ww * 0.06, loY = y0 + gap * 0.5 * Math.sqrt(1 - u * u) + 1 - Math.abs(u) * ww * 0.02;
        const tl = (2.2 + (k % 3) * 1.1 + (1 - Math.abs(u)) * 2.2) * S * (0.5 + 0.6 * clamp(op + 0.35, 0, 1)), tw = 1.6 * S + 0.6;
        const jag = (k * 7 % 5) * 0.12;
        R.poly([[ax - tw, upY - 1], [ax + tw, upY - 1], [ax + jag, upY + tl]], th.bone, { bevel: 1, outline: 0.55, tex: 0.1 });
        const tl2 = tl * (0.8 + ((k * 3) % 4) * 0.1);
        R.poly([[ax - tw, loY + 1], [ax + tw, loY + 1], [ax - jag, loY - tl2]], th.bone, { bevel: 1, outline: 0.55, tex: 0.1 });
      }
      // lips (flesh rim) over the tooth roots
      let px0 = null;
      for (let k = 0; k <= 8; k++) {
        const u = k / 8 * 2 - 1, ax = mx + u * ww * 0.5, upY = y0 - gap * 0.5 * Math.sqrt(1 - u * u) - 1 + Math.abs(u) * ww * 0.06;
        if (px0) R.capsule(px0[0], px0[1], 1.9 * S * 0.8 + 0.4, ax, upY - 1.2, 1.9 * S * 0.8 + 0.4, th.flesh, { tex: 0.2 }); px0 = [ax, upY - 1.2];
      }
      let p1 = null;
      for (let k = 0; k <= 8; k++) {
        const u = k / 8 * 2 - 1, ax = mx + u * ww * 0.5, loY = y0 + gap * 0.5 * Math.sqrt(1 - u * u) + 1 - Math.abs(u) * ww * 0.02;
        if (p1) R.capsule(p1[0], p1[1], 2.2 * S * 0.8 + 0.4, ax, loY + 1.4, 2.2 * S * 0.8 + 0.4, th.flesh, { tex: 0.2 }); p1 = [ax, loY + 1.4];
      }
      dbg.push({ x: mx, y: y0, c: 'mouth' });
    }

    drawEye(R, ex, ey, r, e, th, orange, pup, emerge, coreRamp, S, dbg) {
      if (r < 1.2) { R.blob(ex, ey, 1.2, 1.2, 0, th.glow, { outline: false, tex: 0 }); return; }
      const w = R.w, h = R.h;
      // halo for glowing eyes (dithered)
      if (orange > 0.3) {
        const hr = r * 1.7;
        for (let y = Math.floor(ey - hr); y <= Math.ceil(ey + hr); y++) for (let x = Math.floor(ex - hr); x <= Math.ceil(ex + hr); x++) {
          const d = Math.hypot(x + 0.5 - ex, y + 0.5 - ey); if (d < r * 0.95 || d > hr) continue; const k = 1 - (d - r) / (hr - r);
          if (k > PX.BAYER[((y & 3) << 2) | (x & 3)] * 1.2 && ((x + y) & 1) === 0) R.blend(x, y, th.glow[2], 0.45 * orange * (0.7 + 0.3 * Math.sin(this.t * 2.5)));
        }
      }
      // socket
      R.blob(ex, ey, r * 1.28 + 0.8, r * 1.2 + 0.8, 0, th.fleshDark, { tex: 0.2, rim: 0.4 });
      const lid = clamp(e.blink + (1 - emerge) * 1.05, 0, 1) * (1 - this.widen * 0.35), lidLine = -1 + 2 * lid * 1.05, botLine = 1 - lid * 0.55;
      const ix = ex + e.lx * r * 0.34, iy = ey + e.ly * r * 0.3, ir = r * (0.68 + orange * 0.2), pr = ir * clamp(pup + this.widen * 0.2 - orange * 0.04, 0.2, 0.7);
      const scl = orange > 0.5 ? th.glow : th.bone;
      for (let y = Math.floor(ey - r) - 1; y <= Math.ceil(ey + r) + 1; y++) for (let x = Math.floor(ex - r) - 1; x <= Math.ceil(ex + r) + 1; x++) {
        const dx = x + 0.5 - ex, dy = y + 0.5 - ey, d2 = (dx * dx + dy * dy) / (r * r); if (d2 > 1) continue;
        const v = dy / r, i0 = (y * w + x);
        if (x < 0 || y < 0 || x >= w || y >= h) continue;
        if (d2 > (1 - 1.2 / r) * (1 - 1.2 / r) && r > 2.2) { R.buf[i0] = scl[0 ? 0 : 0]; if (orange < 0.5) R.buf[i0] = th.bone[1]; else R.buf[i0] = th.glow[0]; continue; }
        if (v < lidLine || v > botLine) {                                    // eyelid (flesh)
          const edge = Math.abs(v - lidLine) < 0.2 / r * 2 || Math.abs(v - botLine) < 0.12 / r * 2;
          R.buf[i0] = edge ? th.flesh[0] : th.flesh[PX.shade(0.38 + (-dy / r) * 0.22 + PX.tex(x, y, 1) * 0.1, x, y, th.flesh.length)]; continue;
        }
        // sclera / iris / pupil
        const nz = Math.sqrt(Math.max(0, 1 - d2)), l = (dx / r) * -0.42 + (dy / r) * -0.62 + nz * 0.66, idx = Math.hypot(x + 0.5 - ix, y + 0.5 - iy);
        let col;
        if (idx < pr) col = th.maw[0];
        else if (idx < ir) {
          const k = (idx - pr) / (ir - pr);
          if (orange > 0.5) col = th.glow[clamp(Math.round(4 - k * 2.4 + l * 0.8 - 0.4), 1, 4)];
          else col = th.iris[clamp(Math.round(1 + (1 - k) * 2.2 + l * 0.9), 0, 4)];
        } else {
          const k = (idx - ir) / Math.max(1, r - ir);
          if (orange > 0.5) col = th.glow[clamp(Math.round(1 + l * 1.8 + (1 - d2) * 0.6), 1, 3)];
          else col = th.bone[clamp(Math.round(3 + l * 2.4 - d2 * 1.1), 2, 6)];
          if (k > 0.55 && orange < 0.5 && (x * 7 + y * 13) % 11 === 0) col = th.flesh[4];
        }
        R.buf[i0] = col;
      }
      // specular
      if (lid < 0.5) { R.px(ix - ir * 0.32 - 0.2, iy - ir * 0.34 - 0.2, th.bone[6]); if (ir > 4) R.px(ix + ir * 0.28, iy + ir * 0.3, th.bone[4]); }
      dbg.push({ x: ex, y: ey, c: 'eye' });
    }

    drawPoints(R, dbg) {
      const C = { hip: [60, 220, 255], knee: [255, 230, 60], foot: [80, 255, 100], root: [255, 70, 255], tip: [255, 130, 40], plate: [255, 255, 255], eye: [255, 120, 60], mouth: [255, 255, 255], seg: [255, 120, 255], core: [255, 255, 255] };
      for (const d of dbg) {
        if (d.l) { const c = PX.pack(255, 230, 60); R.line(d.l[0], d.l[1], d.l[2], d.l[3], PX.mixColor(R.get(d.l[0], d.l[1]), c, 0.6)); R.line(d.l[2], d.l[3], d.l[4], d.l[5], PX.mixColor(R.get(d.l[2], d.l[3]), c, 0.6)); }
      }
      for (const d of dbg) {
        const c = C[d.c] || [255, 255, 255], col = PX.pack(c[0], c[1], c[2]); if (d.c === 'seg') { R.px(d.x, d.y, col); continue; }
        R.px(d.x, d.y, col); R.px(d.x - 1, d.y, col); R.px(d.x + 1, d.y, col); R.px(d.x, d.y - 1, col); R.px(d.x, d.y + 1, col);
      }
    }
  }
  window.Creature = Creature; window.PXU = { clamp, lerp, smooth, easeOut, easeIn, rngf };
})();
