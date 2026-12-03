// Dumps the PROCEDURAL stage I (close-up, native buffer) as a PNG for the comparison:  node tools/proc_stage1.js out.png
const { chromium } = require('playwright'); const path = require('path'), fs = require('fs');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 } });
  await p.goto('file://' + path.resolve(__dirname, '..') + '/index.html?manual=1&renderer=procedural'); await p.waitForFunction(() => window.Lab && !document.getElementById('loading'));
  const url = await p.evaluate(() => { Lab.selectStage(0); Lab.setView('close'); Lab.setRenderer('procedural'); Lab.C.x = 0; Lab.C.z = 0; Lab.C.resetFeet(); Lab.sim(3, { mx: 0, mz: 0 });
    const t = document.createElement('canvas'); t.width = Lab.R.w; t.height = Lab.R.h; t.getContext('2d').putImageData(Lab.R.img, 0, 0); return t.toDataURL(); });
  fs.writeFileSync(process.argv[2], Buffer.from(url.split(',')[1], 'base64')); await b.close();
})();
