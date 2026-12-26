const { chromium } = require('playwright'); const path = require('path');
(async () => { const b = await chromium.launch();
  const page = await b.newPage({ viewport: { width: 1900, height: 1100 }, deviceScaleFactor: 2 });
  await page.goto('file://' + path.join(__dirname, 'mock_premium.html'));
  await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(800);
  await page.screenshot({ path: path.join(__dirname, 'out', 'premium_overview.png'), fullPage: true });
  const n = await page.locator('.frame').count();
  for (let i = 1; i <= n; i++) await page.locator('#s' + i).screenshot({ path: path.join(__dirname, 'out', `premium_${i}.png`) });
  await b.close(); })();
