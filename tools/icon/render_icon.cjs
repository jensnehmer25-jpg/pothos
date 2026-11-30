// Renders the SVG icon(s) to 1024×1024 PNGs with the pre-installed Chromium.
// Usage: node render_icon.cjs <in.svg> <out.png>
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const [, , input, output] = process.argv;
  const svg = fs.readFileSync(input, 'utf8');
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1024, height: 1024 }, deviceScaleFactor: 1 });
  await page.setContent(`<html><body style="margin:0;background:#000">${svg}</body></html>`);
  await page.screenshot({ path: output, clip: { x: 0, y: 0, width: 1024, height: 1024 }, omitBackground: false });
  await browser.close();
})();
