const { chromium } = require('playwright');
const path = require('path'); const fs = require('fs');
(async () => {
  const out = path.join(__dirname, 'out'); fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  const page = await b.newPage({ viewport: { width: 1900, height: 1100 }, deviceScaleFactor: 2 });
  await page.goto('file://' + path.join(__dirname, 'mock_home.html'));
  await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(500);
  for (let i = 0; i <= 3; i++) { const el = await page.$('#p' + i); await el.screenshot({ path: path.join(out, `home_${i}.png`) }); }
  await page.screenshot({ path: path.join(out, 'home_overview.png'), fullPage: true });
  await b.close();
})();
