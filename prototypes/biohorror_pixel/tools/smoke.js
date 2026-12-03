const { chromium } = require('playwright');
const path = require('path'), fs = require('fs');
const ROOT = path.resolve(__dirname, '..'), OUT = process.argv[2] || '/tmp/smoke';
fs.mkdirSync(OUT, { recursive: true });
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 1 });
  const errs = []; p.on('pageerror', e => errs.push(e.message + '\n' + (e.stack||'').split('\n').slice(0,4).join('\n'))); p.on('console', m => { if (m.type() === 'error') errs.push('console: ' + m.text()); });
  await p.goto('file://' + ROOT + '/index.html?manual=1'); await p.waitForFunction(() => window.Lab && !document.getElementById('loading'));
  const stages = (process.argv[3] || '1,2,3,4,5,6').split(',').map(Number);
  for (const s of stages) {
    await p.evaluate(s => { Lab.selectStage(s - 1); Lab.C.x = 0; Lab.C.z = 0; Lab.sim(3); }, s);
    const el = await p.$('#view'); await el.screenshot({ path: `${OUT}/s${s}.png` });
  }
  console.log('errors:', errs.length ? errs.join('\n---\n') : 'none');
  await b.close();
})();
