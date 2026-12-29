const { chromium } = require('playwright'); const path = require('path');
(async () => { const b = await chromium.launch();
  const page = await b.newPage({ viewport: { width: 1900, height: 1100 }, deviceScaleFactor: 2 });
  await page.goto('file://' + path.join(__dirname, 'mock_khatma.html'));
  await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(500);
  for (let i = 1; i <= 4; i++) { const el = await page.$('#k' + i); await el.screenshot({ path: path.join(__dirname, 'out', `khatma_${i}.png`) }); }
  await page.screenshot({ path: path.join(__dirname, 'out', 'khatma_overview.png'), fullPage: true });
  await b.close(); })();
