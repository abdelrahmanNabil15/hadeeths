// Usage: node render.js stills 0.5,2,9,... | node render.js video
const { chromium } = require('playwright');
const path = require('path'); const fs = require('fs'); const { spawn } = require('child_process');
const FPS = 30;
(async () => {
  const mode = process.argv[2], arg = process.argv[3];
  const out = process.env.OUT || path.join(__dirname, 'out');
  fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1080, height: 1920 }, deviceScaleFactor: 1 });
  await page.goto('file://' + path.join(__dirname, 'reel.html'));
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(500);
  if (mode === 'stills') {
    for (const t of arg.split(',').map(Number)) {
      await page.evaluate(t => window.seek(t), t);
      await page.waitForTimeout(60);
      await page.screenshot({ path: path.join(out, `still_${String(t).replace('.', '_')}.png`) });
    }
  } else {
    const dur = await page.evaluate(() => window.DURATION);
    const n = Math.round(dur * FPS);
    const ff = spawn('ffmpeg', ['-y','-f','image2pipe','-framerate',String(FPS),'-c:v','mjpeg','-i','-',
      '-c:v','libx264','-pix_fmt','yuv420p','-crf','16','-preset','medium','-movflags','+faststart', path.join(out,'ramadan_bag_silent.mp4')],
      { stdio: ['pipe','inherit','inherit'] });
    for (let i = 0; i < n; i++) {
      await page.evaluate(t => window.seek(t), i / FPS);
      const buf = await page.screenshot({ type: 'jpeg', quality: 95 });
      if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r));
      if (i % 90 === 0) console.log('frame', i, '/', n);
    }
    ff.stdin.end(); await new Promise(r => ff.on('close', r));
  }
  await browser.close();
})();
