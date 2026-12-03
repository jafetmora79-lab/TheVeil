// Real in-engine sprite Stage I (zoom x2) next to the sheet original and the procedural one:  node tools/shot_compare_v2.js <outpng>
const { chromium } = require('playwright'); const path = require('path'), fs = require('fs');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 } }); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + path.resolve(__dirname, '..') + '/index.html?manual=1'); await p.waitForFunction(() => window.Lab && !document.getElementById('loading'));
  const r = await p.evaluate(() => {
    const snap = () => { const t = document.createElement('canvas'); t.width = Lab.R.w; t.height = Lab.R.h; t.getContext('2d').putImageData(Lab.R.img, 0, 0); return t.toDataURL(); }, out = {};
    Lab.setPack('native'); Lab.setRenderer('sprite'); Lab.selectStage(0); Lab.setView('close'); Lab.S.zoom = 2; Lab.C.x = 0; Lab.C.z = 0; Lab.C.resetFeet(); Lab.sim(2, { mx: 0, mz: 0 }); Lab.sim(0.1, { mx: 0, mz: 0 }); out.idle = snap();
    for (const a of ['walk', 'attack', 'jump']) { Lab.setAnim(a); Lab.sim(1.2, null); }
    Lab.setAnim('idle'); Lab.selectStage(0); Lab.doEvolve(); Lab.sim(3, { mx: 0, mz: 0 }); out.evolved = snap();
    return out; });
  fs.writeFileSync(process.argv[2].replace('.png', '_idle.png'), Buffer.from(r.idle.split(',')[1], 'base64')); console.log('errors', errs); await b.close();
})();
