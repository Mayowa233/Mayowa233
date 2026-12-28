/** People who press anything, on a network that breaks, on the pages for sellers, kitchens, bikers and the team.
    Whatever they do, the page never breaks, goes blank or shows our own program's words. The same number does the same things:
    FROM=7 MONKEYS=1 TELL=1 node --test tests/monkey.test.cjs. Run "npm run build" first. */
const { after, before, describe, test } = require('node:test');
const assert = require('node:assert/strict');
const { chromium } = require('playwright');
const { img, toured } = require('./browser.cjs');
const { world } = require('./world.cjs');

const from = Number(process.env.FROM ?? 1), count = Number(process.env.MONKEYS ?? 12), steps = Number(process.env.STEPS ?? 60);
const words = ['', ' ', '0', '5000', '99999999999', '-4', 'Mama Bisi’s “best” <b>rice</b>', '😀😀', 'ọ̀rẹ́ mi', '08031234567', 'a'.repeat(700), 'someone@example.com', "Robert'); DROP TABLE orders;--"];
let w, b;
before(async () => { w = await world(8213); b = await chromium.launch(); });
after(async () => { await b?.close(); w?.s.stop(); });

describe('people pressing anything', { concurrency: 4 }, () => { for (let n = from; n < from + count; n += 1) test(`person ${n}`, { timeout: 150000 }, () => visit(n)); });

async function visit(n) {
  let x = n * 7919 + 13; const dice = (k) => { x = (x * 1103515245 + 12345) % 2147483648; return Math.floor((x / 2147483648) * k); }, one = (l) => l[dice(l.length)];
  const [who, pages] = w.pages[n % w.pages.length], size = one([[320, 568], [360, 740], [412, 915], [1280, 800]]), did = [], wrong = [];
  const c = await b.newContext({ viewport: { width: size[0], height: size[1] }, reducedMotion: 'reduce', hasTouch: size[0] < 500 });
  if (dice(3)) await toured(c);
  if (who) { const [name, value] = who.cookie.split('='); await c.addCookies([{ name, value, url: w.s.site }]); }
  const p = await c.newPage(); let bad = 0;
  p.setDefaultTimeout(1500);
  p.on('pageerror', (e) => wrong.push(`${e.message}\n${(e.stack ?? '').split('\n').slice(1, 4).join('\n')}`));
  p.on('response', (r) => { if (r.status() === 500) wrong.push(`The server broke at ${r.url()}`); });
  p.on('dialog', (d) => d.accept().catch(() => {}));
  c.on('page', (q) => { if (q !== p) q.close().catch(() => {}); });
  await c.route(/.*/, (r) => (r.request().url().startsWith(w.s.site) ? r.fallback() : r.abort()));
  await c.route('**/api/**', async (r) => {
    try {
      // These would end the visit, or the account everyone else is using.
      if (/\/api\/(logout|me\/delete|password)$/.test(r.request().url())) return await r.abort();
      const how = dice(100) < bad ? one(['drop', 'lost', 'page', 'slow']) : '';
      if (how === 'drop') return await r.abort('connectionreset');
      if (how === 'lost') { await r.fetch(); return await r.abort('connectionreset'); }
      if (how === 'page') return await r.fulfill({ status: 200, contentType: 'text/html', body: '<title>Wi-Fi</title>' });
      if (how === 'slow') await new Promise((ok) => setTimeout(ok, 800));
      await r.continue();
    } catch { /* The page moved on. */ }
  });
  const look = async () => {
    // The browser's own page, when there was no network while a page opened.
    if (!p.url().startsWith(w.s.site)) return void await p.goto(w.s.site + one(pages)).catch(() => {});
    const at = p.url(), text = await p.evaluate(() => document.body?.innerText ?? '').catch(() => null);
    if (text === null) return;
    const slip = /\b(undefined|NaN|null|Infinity)\b|\[object|SQLSTATE|Fatal error|Stack trace/.exec(text.replace(/<b>.*?<\/b>/g, ''));
    if (slip) wrong.push(`It says “${slip[0]}” at ${at}`);
    if (!text.trim() && !(await p.locator('.wait, [aria-busy=true], #app *').count())) { await p.waitForTimeout(1500); if (!(await p.locator('#app *').count())) wrong.push(`Nothing at ${at}`); }
    const over = await p.evaluate(() => document.documentElement.scrollWidth - innerWidth).catch(() => 0);
    if (over > 1) wrong.push(`${over} too wide at ${at}`);
  };
  const tap = async (twice) => {
    const list = p.locator('a[href]:visible, button:visible:enabled, label:visible, summary:visible, [role=button]:visible'), k = await list.count(); if (!k) return p.goto(w.s.site + one(pages)).catch(() => {});
    const el = list.nth(dice(k)), name = ((await el.innerText().catch(() => '')) || (await el.getAttribute('aria-label').catch(() => '')) || '').replace(/\s+/g, ' ').slice(0, 50);
    if (/Log out|Delete my account/.test(name)) return;
    did.push(`taps ${twice ? 'twice ' : ''}“${name}” at ${new URL(p.url()).pathname}`);
    await el[twice ? 'dblclick' : 'click']({ noWaitAfter: true, timeout: 700 }).catch(() => {});
  };
  const type = async () => {
    const list = p.locator('input:visible:enabled:not([type=file]):not([type=radio]):not([type=checkbox]), textarea:visible:enabled'), k = await list.count(); if (!k) return tap();
    const t = one(words), el = list.nth(dice(k)); did.push(`types “${t.slice(0, 20)}” at ${new URL(p.url()).pathname}`); await el.fill(t, { timeout: 700 }).catch(() => {});
    if (dice(3) === 0) await el.press('Enter', { timeout: 700 }).catch(() => {});
  };
  await p.goto(w.s.site + one(pages));
  for (let i = 0; i < steps && !wrong.length; i += 1) {
    const d = dice(100);
    if (d < 52) await tap(); else if (d < 58) await tap(true); else if (d < 72) await type();
    else if (d < 78) { did.push('back'); await p.goBack({ waitUntil: 'commit', timeout: 1500 }).catch(() => {}); if (!p.url().startsWith(w.s.site)) await p.goto(w.s.site + one(pages)).catch(() => {}); }
    else if (d < 81) { did.push('the phone closes the page and opens it again'); await p.reload({ waitUntil: 'commit' }).catch(() => {}); }
    else if (d < 88) { bad = one([0, 0, 25, 60, 100]); did.push(`${bad}% goes wrong`); }
    else if (d < 91) { did.push('no network for a moment'); await c.setOffline(true); await p.waitForTimeout(200); await tap(); await c.setOffline(false); }
    else if (d < 94) { const f = p.locator('input[type=file]'); if (await f.count()) { did.push('picks a photo'); await f.first().setInputFiles(img(one(['mug', 'hood-o', 'runner'])), { timeout: 700 }).catch(() => {}); } }
    else { const to = one(pages); did.push(`opens ${to}`); await p.goto(w.s.site + to, { waitUntil: 'commit' }).catch(() => {}); }
    await p.waitForTimeout(60 + dice(150));
    await look();
  }
  // The network is good again, and every page opens.
  bad = 0;
  if (!wrong.length) { const to = one(pages); await p.goto(w.s.site + to); await p.locator('h1').first().waitFor({ timeout: 8000 }).catch(() => wrong.push(`No page at ${to}`)); await look(); }
  await c.close();
  if (process.env.TELL) console.log(did.join('\n'));
  assert.deepEqual(wrong, [], did.slice(-25).join('\n'));
}
