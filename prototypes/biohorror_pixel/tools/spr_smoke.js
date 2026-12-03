const { chromium } = require('playwright'); const path = require('path'), fs = require('fs');
const ROOT = path.resolve(__dirname, '..'), OUT = process.argv[2];
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message + '\n' + (e.stack || '').split('\n').slice(0, 4).join('\n'))); p.on('console', m => { if (m.type() === 'error' || m.type()==='warning') errs.push(m.type()+': ' + m.text()); });
  await p.goto('file://' + ROOT + '/index.html?manual=1'); await p.waitForFunction(() => window.Lab && !document.getElementById('loading'));
  await p.evaluate(() => { Lab.selectStage(1); Lab.setRenderer('sprite'); Lab.C.x = 0; Lab.C.z = 0; Lab.sim(3, { mx: 0, mz: 0 }); });
  await (await p.$('#view')).screenshot({ path: OUT + '/spr_s2.png' });
  await p.evaluate(() => { Lab.selectStage(0); Lab.sim(3, { mx: 0, mz: 0 }); });
  await (await p.$('#view')).screenshot({ path: OUT + '/spr_s1.png' });
  console.log(await p.evaluate(() => JSON.stringify(Lab.Sprites.stats)), 'errors:', errs.length ? errs.join('\n---\n') : 'none'); await b.close();
})();
