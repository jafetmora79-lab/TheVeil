// Contact sheet of animation frames for one stage: node tools/sheet.js <stage 1-6> <anim> <outfile> [frames=8] [dt=0.07] [view]
const { chromium } = require('playwright'); const path = require('path'), fs = require('fs');
const ROOT = path.resolve(__dirname, '..');
(async () => {
  const [stage, anim, out, nf = '8', dts = '0.07', view = 'close'] = process.argv.slice(2);
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 } });
  const errs = []; p.on('pageerror', e => errs.push(e.message + '\n' + (e.stack || '').split('\n').slice(0, 4).join('\n')));
  await p.goto('file://' + ROOT + '/index.html?manual=1'); await p.waitForFunction(() => window.Lab && !document.getElementById('loading'));
  const url = await p.evaluate(async ([stage, anim, nf, dt, view]) => {
    const L = Lab; L.selectStage(stage - 1); L.setView(view); L.C.x = 0; L.C.z = 0; L.sim(2.5, { mx: 0, mz: 0 });
    L.S.anim = anim; L.S.cd = 0; if (anim === 'attack') L.World.dummy.spawn = 0;
    const cols = Math.min(nf, 4), rows = Math.ceil(nf / cols), W = 320, H = 200, sc = 2;
    const sh = document.createElement('canvas'); sh.width = cols * W * sc; sh.height = rows * H * sc; const g = sh.getContext('2d'); g.imageSmoothingEnabled = false;
    const tmp = document.createElement('canvas'); tmp.width = W; tmp.height = H;
    if (anim === 'attack') L.triggerAttack(); if (anim === 'jump') L.triggerJump();
    for (let i = 0; i < nf; i++) { L.sim(dt); tmp.getContext('2d').putImageData(L.R.img, 0, 0); g.drawImage(tmp, (i % cols) * W * sc, Math.floor(i / cols) * H * sc, W * sc, H * sc); }
    return sh.toDataURL('image/png');
  }, [+stage, anim, +nf, +dts, view]);
  fs.writeFileSync(out, Buffer.from(url.split(',')[1], 'base64')); console.log('errors:', errs.length ? errs.join('\n') : 'none'); await b.close();
})();
