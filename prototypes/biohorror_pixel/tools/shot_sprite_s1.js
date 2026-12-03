// Preview shots of the sprite renderer, stage I:  node tools/shot_sprite_s1.js <outdir>
const { chromium } = require('playwright'); const path = require('path'), fs = require('fs');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 } }); const errs = []; p.on('pageerror', e => errs.push(e.message));
  await p.goto('file://' + path.resolve(__dirname, '..') + '/index.html?manual=1'); await p.waitForFunction(() => window.Lab && !document.getElementById('loading'));
  const grab = async (name, fn) => { const u = await p.evaluate(fn); fs.writeFileSync(process.argv[2] + '/' + name, Buffer.from(u.split(',')[1], 'base64')); };
  const frame = () => { const t = document.createElement('canvas'); t.width = Lab.R.w; t.height = Lab.R.h; t.getContext('2d').putImageData(Lab.R.img, 0, 0); return t.toDataURL(); };
  await grab('sp_native_idle.png', () => { Lab.setPack('native'); Lab.setRenderer('sprite'); Lab.selectStage(0); Lab.setView('close'); Lab.C.x = 0; Lab.C.z = 0; Lab.C.resetFeet(); Lab.sim(3, { mx: 0, mz: 0 }); return (window.__f = (() => { const t = document.createElement('canvas'); t.width = Lab.R.w; t.height = Lab.R.h; t.getContext('2d').putImageData(Lab.R.img, 0, 0); return t.toDataURL(); })()); });
  await grab('sp_x2_idle.png', () => { Lab.setPack('x2'); Lab.sim(2, { mx: 0, mz: 0 }); const t = document.createElement('canvas'); t.width = Lab.R.w; t.height = Lab.R.h; t.getContext('2d').putImageData(Lab.R.img, 0, 0); return t.toDataURL(); });
  console.log('stats', JSON.stringify(await p.evaluate(() => ({ s: Lab.Sprites.stats, w: Lab.R.w })))); console.log('errors', errs); await b.close();
})();
