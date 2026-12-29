const { chromium } = require('playwright'); const path = require('path');
(async () => { const b = await chromium.launch();
  const page = await b.newPage({ viewport: { width: 1900, height: 1100 }, deviceScaleFactor: 2 });
  page.on('pageerror', e => console.log('PAGE ERROR', e.message));
  await page.goto('file://' + path.join(__dirname, 'mock_prep.html'));
  await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(800);
  const out = f => path.join(__dirname, 'out', f);
  await page.locator('#main').screenshot({ path: out('prep_overview.png') });
  const n = await page.locator('.frame').count();
  for (let i = 1; i <= n; i++) await page.locator('#s' + i).screenshot({ path: out(`prep_${i}.png`) });
  // shareable images: exact 540x675 CSS -> 1080x1350 px
  const shot = async (sel, file) => { const bb = await page.locator(sel).evaluate(e => { const b = e.getBoundingClientRect(); return { x: b.left + scrollX, y: b.top + scrollY }; });
    await page.screenshot({ path: out(file), fullPage: true, clip: { x: Math.round(bb.x), y: Math.round(bb.y), width: 540, height: 675 } }); };
  await shot('#shareImsak', 'prep_imsakiya_share.png');
  for (let i = 1; i <= 3; i++) await shot(`#card${i} > .share`, `prep_card_${i}.png`);
  await b.close(); })();
