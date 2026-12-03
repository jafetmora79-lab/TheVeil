/* creature_sprites.js - sprite drawing branches for Creature (extends the prototype; no animation logic here).
 * Every method returns true when it drew the component with sprites, false => the caller draws the procedural version (per-component fallback). */
(function () {
  const clamp = PXU.clamp, P = Creature.prototype;
  const LEGSETS = { 1: { up: 'leg_stub_upper_s1', lo: 'leg_stub_lower_s1', cap: null, mound: 'hip_mound_s1' }, 2: { up: 'leg_upper_flesh_s2', lo: 'leg_lower_bone_s2', cap: 'knee_cap_s2', mound: 'hip_mound_s2' } };
  const TENTSETS = { 1: { crown: 'nub_s1_a', flank: 'nub_s1_a' }, 2: { crown: 'antenna_s2_a' } };

  P.beginSprites = function (opt, cam) {
    this._sp = null; if (opt.renderer !== 'sprite' || !Sprites.pack || !Sprites.pack.parts) return false;
    if (!Sprites.get('core_s' + (this.gStage('core') + 1))) { Sprites.miss('core stage ' + (this.gStage('core') + 1)); return false; }
    this._sp = { sc: Sprites.artScale(cam), lut: Sprites.lut(this.themeName, (this.pulse + this.evoPulse) > 0.05 ? 1 : 0) };
    return true;
  };
  /* attachment point from the core manifest -> fraction of the visible half-size (replaces the rig fraction; physics unchanged) */
  P.anchorFr = function (key) {
    if (!this.spriteMode || this.evo || !Sprites.pack) return null;
    const c = Sprites.get('core_s' + (this.gStage('core') + 1)); if (!c || !c.anchors[key]) return null; const a = c.anchors[key];
    return { fx: (a[0] - c.pivot[0]) / (c.visible[0] / 2), fy: -(a[1] - c.pivot[1]) / (c.visible[1] / 2) };
  };
  /* whole-body art (pack core_sN.whole): the supplied creature is one sprite with eye / spikes baked in -> nothing else is drawn for that stage */
  P.wholeBody = function () { if (!this.spriteMode || !Sprites.pack) return false; const c = Sprites.get('core_s' + (this.gStage('core') + 1)); return !!(c && c.whole); };
  P.coreSprite = function (R, csx, csy, crx, cry, S, rot, face) {
    const st = this.gStage('core') + 1, p = Sprites.pick('core_s' + st, this.mirror ? 1 : 0, face < 0); if (!p) return false;
    if (p.whole) { const rr = this._crr || [1, 1], sc = this._sp.sc; Sprites.drawSprite(R, p, csx, csy, rot, sc * rr[0], sc * rr[1], face < 0 && !(p.left), this._sp.lut); return true; }   // art scale (integer), breathing / squash applied on top
    Sprites.drawSprite(R, p, csx, csy, rot, crx * 2 * S / p.visible[0], cry * 2 * S / p.visible[1], face < 0 && !(p.left), this._sp.lut); return true;
  };
  P.eyeSprite = function (R, ex, ey, r, e, emerge) {
    if (this.wholeBody()) return true;
    const st = this.gStage('eyes') + 1, g = n => Sprites.get(n + '_s' + st), socket = g('eye_socket'), ball = g('eye_ball'), iris = g('eye_iris'), pupil = g('eye_pupil');
    if (!socket || !ball || !iris || !pupil) { Sprites.miss('eye s' + st); return false; }
    const lut = this._sp.lut, k = (r * 2) / ball.visible[0];
    Sprites.drawSprite(R, socket, ex, ey, 0, k, k, false, lut); Sprites.drawSprite(R, ball, ex, ey, 0, k, k, false, lut);
    const ix = ex + e.lx * r * 0.34, iy = ey + e.ly * r * 0.3, ir = r * 0.68;
    Sprites.drawSprite(R, iris, ix, iy, 0, k, k, false, lut); Sprites.drawSprite(R, pupil, ix, iy, 0, k * (1 + this.widen * 0.2), k * (1 + this.widen * 0.2), false, lut);
    const glint = Sprites.get('eye_glint'); const lid = clamp(e.blink + (1 - emerge) * 1.05, 0, 1) * (1 - this.widen * 0.35);
    if (glint && lid < 0.5) Sprites.drawSprite(R, glint, ix - ir * 0.32, iy - ir * 0.34, 0, k, k, false, lut);
    if (lid > 0.04) {
      const up = g('eyelid_upper'), lo = g('eyelid_lower');
      if (up) Sprites.drawSprite(R, up, ex, ey + (-1 + 2 * lid * 1.05) * r, 0, k, k, false, lut);          // pivot = lid's free edge
      if (lo) Sprites.drawSprite(R, lo, ex, ey + (1 - lid * 0.55) * r, 0, k, k, false, lut);
    }
    return true;
  };
  /* one limb segment: pivot on the joint, stretched along the axis to the IK length, mirrored (not upside-down) when it points left */
  function limb(self, p, x0, y0, x1, y1, thick, left, side) {
    const dx = x1 - x0, dy = y1 - y0, L = Math.hypot(dx, dy) || 1e-6, ref = p.anchors.knee || p.anchors.tip, Lnat = Math.max(1, ref[0] - p.pivot[0]);
    const flip = dx < 0, ang = flip ? Math.atan2(-dy, -dx) : Math.atan2(dy, dx), sc = self._sp.sc, back = p.overlap * sc;
    Sprites.drawSprite(Sprites._R, p, x0 - dx / L * back, y0 - dy / L * back, ang, (L + back) / Lnat, thick, flip, self._sp.lut);
    return { flip, ang };
  }
  P.legSprite = function (R, l, hx, hy, kx, ky, fx, fy) {
    if (this.wholeBody()) return true;
    const st = this.gStage('legs') + 1, set = LEGSETS[st]; if (!set) { Sprites.miss('legs s' + st); return false; }
    const key = l.k + (l.s > 0 ? 0 : 7), left = l.s < 0, up = Sprites.pick(set.up, key, left), lo = Sprites.pick(set.lo, key, left), mound = Sprites.pick(set.mound, key, left);
    if (!up || !lo || !mound) { Sprites.miss('legs s' + st); return false; }
    Sprites._R = R; const sc = this._sp.sc, g = Math.min(1, l.grow), th = sc * g;
    const a = limb(this, up, hx, hy, kx, ky, th, left);
    limb(this, lo, kx, ky, fx, fy, th, left);
    const cap = set.cap ? Sprites.pick(set.cap, key, left) : null;
    if (cap) Sprites.drawSprite(R, cap, kx, ky, a.ang, th, th, a.flip, this._sp.lut);                       // joint cap on top of both segments
    Sprites.drawSprite(R, mound, hx, hy, 0, th, th, left, this._sp.lut);                                    // hip mound hides the root
    return true;
  };
  P.tentSprite = function (R, t, proj) {
    if (this.wholeBody()) return true;
    const st = this.gStage('tent') + 1; let base = TENTSETS[st] && TENTSETS[st][t.tp.id];
    if (!base && this.evo) for (const q of [this.evo.from + 1, this.evo.to + 1]) if (!base && TENTSETS[q]) base = TENTSETS[q][t.tp.id];   // parts that are shrinking away keep their old sprite
    if (!base) { if (TENTSETS[st] || st <= 2) Sprites.miss('tent ' + t.tp.id + ' s' + st); return false; }
    const key = (t.tp.id === 'crown' ? 0 : 2) + (t.s > 0 ? 0 : 1), p = Sprites.pick(base, key, t.s < 0); if (!p) { Sprites.miss('tent s' + st); return false; }
    const nom = (t.tp.len[st - 1] || 1) * t.lenJ, thick = this._sp.sc * clamp(t.len / nom, 0.15, 1.3);
    Sprites.drawBent(R, p, proj, thick, this._sp.lut); return true;
  };
})();
