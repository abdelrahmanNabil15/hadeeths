const { chromium } = require('playwright'); const path = require('path');
(async () => { const b = await chromium.launch();
  const page = await b.newPage({ viewport: { width: 1800, height: 1100 }, deviceScaleFactor: 2 });
  await page.goto('file://' + path.join(__dirname, 'mock_simple.html'));
  await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(500);
  await page.screenshot({ path: path.join(__dirname, 'out', 'simple_overview.png'), fullPage: true });
  await b.close(); })();
