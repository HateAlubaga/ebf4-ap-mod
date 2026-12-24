// Minimal Playwright runner for local Ruffle pages.
// Usage: node run_ruffle.js <page-url> <out.png> [waitMs] [actionsJson]
// Environment:
//   PLAYWRIGHT_PATH - path to a Playwright package (default: "playwright" from node_modules)
//   CHROMIUM_PATH   - path to a Chromium/Chrome executable (optional)
const path = require('path');
const fs = require('fs');
const pwPath = process.env.PLAYWRIGHT_PATH || 'playwright';
const { chromium } = require(pwPath);

(async () => {
  const url = process.argv[2];
  const out = process.argv[3] || 'shot.png';
  const waitMs = parseInt(process.argv[4] || '6000', 10);
  const actions = process.argv[5] ? JSON.parse(fs.readFileSync(process.argv[5], 'utf8')) : [];
  const launch = { headless: true };
  if (process.env.CHROMIUM_PATH) launch.executablePath = process.env.CHROMIUM_PATH;
  const browser = await chromium.launch(launch);
  const page = await browser.newPage({ viewport: { width: 900, height: 520 } });
  const logs = [];
  page.on('console', m => logs.push(m.type() + ': ' + m.text()));
  page.on('pageerror', e => logs.push('PAGEERROR: ' + e.message));
  await page.goto(url);
  await page.waitForTimeout(waitMs);
  for (const a of actions) {
    if (a.type === 'click') {
      await page.mouse.click(a.x, a.y);
    } else if (a.type === 'move') {
      await page.mouse.move(a.x, a.y);
    } else if (a.type === 'dblclick') {
      await page.mouse.dblclick(a.x, a.y);
    } else if (a.type === 'key') {
      await page.keyboard.press(a.key);
    } else if (a.type === 'type') {
      await page.keyboard.type(a.text);
    } else if (a.type === 'wheel') {
      await page.mouse.wheel(a.dx || 0, a.dy || 0);
    } else if (a.type === 'wait') {
      await page.waitForTimeout(a.ms);
    } else if (a.type === 'reload') {
      await page.reload();
    } else if (a.type === 'eval') {
      try { logs.push('EVAL: ' + JSON.stringify(await page.evaluate(a.js))); } catch (e) { logs.push('EVALERR: ' + e.message); }
    }
    if (a.shot) {
      await page.screenshot({ path: a.shot });
    }
  }
  await page.screenshot({ path: out });
  console.log(logs.join('\n'));
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
