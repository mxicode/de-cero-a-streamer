// photo.js <page.html> <out.png> W : photographs the whole page, as high as it is
const { chromium } = require('playwright'); const [,, page, out, W] = process.argv;
(async () => { const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: +W, height: 1000 } }); p.on('pageerror', e => console.log('page error', e.message));
  await p.goto('file://' + page); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(200); await p.screenshot({ path: out, fullPage: true });
  console.log(await p.evaluate(() => document.body.scrollHeight)); await b.close(); })();
