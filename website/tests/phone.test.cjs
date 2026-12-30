/** Every page on small and large phones, upright and on its side: does it fit, can it be tapped,
    can the words be read on the light and the dark pages, and will older phones open it? Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs'), path = require('node:path');
const { chromium } = require('playwright');
const { overlaps, toured } = require('./browser.cjs');
const { world } = require('./world.cjs');

const root = path.join(__dirname, '../dist');
const phones = [['small', 320, 568], ['android', 360, 640], ['large', 412, 915], ['sideways', 740, 360], ['computer', 1280, 800]];
let s, b, seller;
const pages = [];

before(async () => {
  const w = await world(8196);
  ({ s, seller } = w); pages.push(...w.pages);
  b = await chromium.launch();
});
after(async () => { await b?.close(); s?.stop(); });

/** What someone holding this phone would have trouble with. */
const troubles = () => {
  const out = new Set(), w = document.documentElement.clientWidth, name = (e) => `${e.tagName.toLowerCase()}${e.className && typeof e.className === 'string' ? `.${e.className.trim().split(/\s+/).join('.')}` : ''} “${(e.innerText || e.placeholder || '').trim().slice(0, 28)}”`;
  if (document.documentElement.scrollWidth > w + 1) out.add(`the page is ${document.documentElement.scrollWidth} wide on a ${w} screen`);
  const seen = (e) => { const r = e.getBoundingClientRect(), c = getComputedStyle(e); return r.width > 1 && r.height > 1 && c.visibility !== 'hidden' && c.opacity !== '0' && !e.closest('[aria-hidden=true], .sr'); };
  const slides = (e) => { for (let a = e.parentElement; a; a = a.parentElement) if (/auto|scroll/.test(getComputedStyle(a).overflowX)) return true; return false; };
  // How far the words stand out from what's behind them. Large words may be a little softer.
  const rgb = (t) => { const m = t.match(/[\d.]+/g)?.map(Number) ?? [0, 0, 0, 0]; return m.length === 3 ? [...m, 1] : m; };
  const over = (a, b) => [0, 1, 2].map((i) => a[i] * a[3] + b[i] * (1 - a[3])).concat(1);
  const light = (x) => { const [r, g, l] = x.map((v) => (v /= 255) <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4); return .2126 * r + .7152 * g + .0722 * l; };
  const contrast = (e, c) => {
    if (c.fontSize === '0px') return 0;
    const layers = []; let faded = 1;
    for (let a = e; a; a = a.parentElement) { const s = getComputedStyle(a), b = rgb(s.backgroundColor); faded *= +s.opacity; if (b[3]) layers.push(b); if (b[3] === 1) break; if (s.backgroundImage !== 'none') return 0; }
    const back = layers.reverse().reduce((under, b) => over(b, under), [255, 251, 248, 1]), front = rgb(c.color); front[3] *= faded;
    const [x, y] = [light(over(front, back)), light(back)].sort((p, q) => q - p), n = (x + .05) / (y + .05), big = parseFloat(c.fontSize) >= 24 || (parseFloat(c.fontSize) >= 18.6 && +c.fontWeight >= 700);
    return n < (big ? 3 : 4.5) ? n.toFixed(1) : 0;
  };
  for (const e of document.querySelectorAll('body *')) { const r = e.getBoundingClientRect(), b = rgb(getComputedStyle(e).backgroundColor); if (b[3] === 1 && r.width * r.height > 2500 && light(b) > .8 && seen(e) && document.documentElement.dataset.side === 'food' && !e.closest('.sign')) out.add(`glaring: ${name(e)}`); }
  const words = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  while (words.nextNode()) {
    const t = words.currentNode, e = t.parentElement; if (!t.data.trim() || !e || !seen(e) || e.closest('script, style, option')) continue;
    const g = document.createRange(); g.selectNodeContents(t);
    if (!slides(e)) for (const r of g.getClientRects()) if (r.width && (r.right > w + 1 || r.left < -1)) out.add(`off the side: ${name(e)}`);
    const c = getComputedStyle(e); if (parseFloat(c.fontSize) < 13 && c.fontSize !== '0px') out.add(`tiny words (${c.fontSize}): ${name(e)}`);
    const faint = contrast(e, c); if (faint) out.add(`hard to read (${faint}): ${name(e)}`);
    for (let a = e; a && a !== document.body; a = a.parentElement) { const s = getComputedStyle(a); if (s.overflowX === 'hidden' && s.textOverflow !== 'ellipsis' && a.scrollWidth > a.clientWidth + 2 && !a.querySelector('.soft-back') && !a.closest('.scene, .facade, .hero, .opening, .front, .tablebox')) out.add(`cut off: ${name(a)}`); }
  }
  for (const e of document.querySelectorAll('a[href], button, select, summary, input:not([type=file], [type=radio], [type=checkbox]), textarea')) {
    if (!seen(e)) continue; const r = e.getBoundingClientRect(), c = getComputedStyle(e);
    if (c.display === 'inline' && e.closest('p, li, dd, small')) continue;
    if (r.height < 40) out.add(`hard to tap (${Math.round(r.width)}×${Math.round(r.height)}): ${name(e)}`);
    if (/INPUT|SELECT|TEXTAREA/.test(e.tagName) && parseFloat(c.fontSize) < 16) out.add(`iPhones zoom in on it (${c.fontSize}): ${name(e)}`);
  }
  if (document.querySelectorAll('h1').length !== 1) out.add(`${document.querySelectorAll('h1').length} main headings`);
  return [...out];
};

for (const [size, width, height] of phones) test(`${size}, ${width} by ${height}`, async () => {
  const found = {}, errors = [];
  await Promise.all(pages.map(async ([who, all], k) => {
    const c = await b.newContext({ viewport: { width, height }, isMobile: size !== 'computer', hasTouch: size !== 'computer', deviceScaleFactor: process.env.SHOTS ? 2 : 1, reducedMotion: 'reduce' }); await toured(c);
    if (who) { const [name, value] = who.cookie.split('='); await c.addCookies([{ name, value, url: s.site }]); }
    const p = await c.newPage(); p.on('pageerror', (e) => errors.push(`${p.url()} ${e.message}`));
    p.on('response', (r) => { if (r.status() >= 400 && !/\/api\//.test(r.url())) errors.push(`${r.status()} ${r.url()} on ${p.url()}`); });
    for (const at of all) {
      await p.goto(s.site + at); await p.locator('h1').first().waitFor({ timeout: 8000 }); await p.waitForTimeout(120);
      const bad = [...await p.evaluate(troubles), ...await overlaps(p)]; if (bad.length) found[at] = bad;
      if (process.env.SHOTS) await p.screenshot({ path: path.join(process.env.SHOTS, `m-${size}-${k}${at.replace(/\W+/g, '-')}.png`), fullPage: true });
    }
    await c.close();
  }));
  assert.deepEqual(errors, []);
  assert.deepEqual(found, {});
});

test('a long shop name stays on the sign from the first moment', { timeout: 40000 }, async () => {
  for (const [, width, height] of phones) {
    const c = await b.newContext({ viewport: { width, height } }), [name, value] = seller.cookie.split('='); await toured(c);
    await c.addCookies([{ name, value, url: s.site }]);
    const p = await c.newPage();
    await p.route('**/*.woff2', async (r) => { await new Promise((ok) => setTimeout(ok, 400)); await r.continue(); });
    await p.addInitScript(() => {
      window.seen = [];
      const look = () => {
        const text = document.querySelector('.front .sign > span');
        if (text) { const [a, b] = [text, text.parentElement].map((e) => e.getBoundingClientRect()); window.seen.push(Math.round(Math.max(b.left - a.left, a.right - b.right))); }
        setTimeout(() => requestAnimationFrame(look));
      };
      requestAnimationFrame(look);
    });
    await p.goto(`${s.site}/shop`); await p.locator('main h1, h1').first().waitFor({ timeout: 8000 }); await p.waitForTimeout(900);
    const seen = await p.evaluate(() => window.seen);
    // Where there's no room for the shop it isn't drawn, and everything measures 0.
    assert.ok(seen.length > 5 && Math.max(...seen) <= 0, `${width} wide: ${seen.slice(0, 20)}`);
    await c.close();
  }
});

test('older phones can open it', () => {
  const files = fs.readdirSync(path.join(root, 'assets'));
  for (const f of files.filter((x) => x.endsWith('.js'))) {
    const code = fs.readFileSync(path.join(root, 'assets', f), 'utf8');
    // Chrome before 2020 stops at the first of these, and the page stays empty.
    assert.doesNotMatch(code, /\?\?=?[\w$("'`[{]|[\w$)\]]\?\.[a-zA-Z_$[(]|\|\|=|&&=/, `${f} has grammar that older phones can't read`);
  }
  // Without the plain "vh" first, a phone that doesn't know "dvh" ignores the height.
  for (const f of files.filter((x) => x.endsWith('.css'))) {
    const css = fs.readFileSync(path.join(root, 'assets', f), 'utf8');
    for (const rule of css.match(/\{[^{}]*dvh[^{}]*\}/g) ?? []) assert.match(rule, /\dvh/, f);
    assert.doesNotMatch(css, /[;{]inset:/, f);
  }
});
