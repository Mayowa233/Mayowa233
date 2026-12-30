/** What the browser tests share. */
const assert = require('node:assert/strict');
const fs = require('node:fs'), path = require('node:path');
const { chromium } = require('playwright');
const { serve, person } = require('./serve.cjs');

const root = path.join(__dirname, '../dist'), img = (n) => path.join(root, 'img', `${n}.webp`), pw = 'plenty good words', phone = { width: 390, height: 844 };
let s, b;
const errors = [];
/** Nobody sees the tour, unless a test is about it. */
const toured = (c) => c.addInitScript(() => { if (/^http/.test(location.protocol) && !localStorage.getItem('malete-tours')) localStorage.setItem('malete-tours', JSON.stringify({ 'shop-form': -1, shop: -1, 'bike-form': -1, bike: -1 })); });
const open = async (size = phone, { tour = false, touch = false } = {}) => {
  const c = await b.newContext({ viewport: size, reducedMotion: 'reduce', deviceScaleFactor: process.env.SHOTS ? 2 : 1, hasTouch: touch, isMobile: touch }); if (!tour) await toured(c); const p = await c.newPage();
  p.on('pageerror', (e) => errors.push(`${p.url()} ${e.message}`));
  p.on('console', (m) => { if (m.type() === 'error' && !/status of (4\d\d)/.test(m.text())) errors.push(`${p.url()} ${m.text()}`); });
  if (process.env.LOG) p.on('response', async (r) => { if (/api\//.test(r.url()) && r.request().method() === 'POST') fs.appendFileSync(process.env.LOG, `${r.status()} ${r.url()} ${r.ok() ? '' : await r.text().catch(() => '')}\n`); });
  p.setDefaultTimeout(8000);
  return p;
};
const shot = async (p, name, full = true) => { if (process.env.SHOTS) { await p.waitForTimeout(350); await p.screenshot({ path: path.join(process.env.SHOTS, `${name}.png`), fullPage: full }); await p.evaluate(() => scrollTo(0, 0)); await p.waitForTimeout(150); } };
const wide = async (p, name) => { if (!process.env.SHOTS) return; await p.setViewportSize({ width: 1280, height: 800 }); await shot(p, `${name}-w`); await p.setViewportSize(phone); };
/** No words on top of other words, on narrow phones too. */
const overlaps = (p) => p.evaluate(() => {
  const root = document.documentElement, was = root.style.width, seen = new Set();
  for (const w of innerWidth < 500 ? [0, 360, 320] : [0]) {
    root.style.width = w ? `${w}px` : was; const words = [], walk = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    for (let n = walk.nextNode(); n; n = walk.nextNode()) {
      const e = n.parentElement; if (!n.data.trim() || e.closest('.sr, script, style, svg, option, [hidden], [inert]') || !e.checkVisibility({ opacityProperty: true, visibilityProperty: true })) continue;
      let over = false; for (let x = e; x && x !== document.body; x = x.parentElement) { const c = getComputedStyle(x); if (/fixed|sticky/.test(c.position) || (c.clipPath !== 'none') || x.matches('.sign, .front, .shutdoor')) { over = true; break; } } if (over) continue;
      const r = document.createRange(); r.selectNodeContents(n); for (const q of r.getClientRects()) {
        // Only what can be seen of it.
        const c = { left: q.left, right: q.right, top: q.top, bottom: q.bottom }; for (let x = e; x && x !== document.body; x = x.parentElement) if (getComputedStyle(x).overflow !== 'visible') { const o = x.getBoundingClientRect(); c.left = Math.max(c.left, o.left); c.right = Math.min(c.right, o.right); c.top = Math.max(c.top, o.top); c.bottom = Math.min(c.bottom, o.bottom); }
        if (c.right - c.left > 1 && c.bottom - c.top > 1) words.push([c, n.data.trim().slice(0, 40), n]);
      }
    }
    words.sort((a, b) => a[0].top - b[0].top);
    for (let i = 0; i < words.length; i++) for (let j = i + 1; j < words.length && words[j][0].top < words[i][0].bottom - 5; j++) {
      const [a, t, m] = words[i], [c, u, n] = words[j]; if (m !== n && Math.min(a.right, c.right) - Math.max(a.left, c.left) > 3 && Math.min(a.bottom, c.bottom) - Math.max(a.top, c.top) > 7) seen.add(`“${t}” and “${u}” are on top of each other${w ? ` at ${w} wide` : ''}`);
    }
  }
  root.style.width = was; return [...seen];
});
/** Nothing sticks out of the page, and everything to tap is big enough. */
const tidy = async (p) => {
  await p.locator('h1').first().waitFor();
  const bad = await p.evaluate(() => {
    const out = [];
    if (document.documentElement.scrollWidth > innerWidth + 1) out.push(`page is ${document.documentElement.scrollWidth} wide`);
    for (const e of document.querySelectorAll('button, .btn, .pill, input:not([type=file], [type=radio], [type=checkbox])')) { const r = e.getBoundingClientRect(); if (r.width && r.height < 32) out.push(`${e.className || e.tagName} is ${Math.round(r.height)} tall`); }
    // The steps of an order stay on one line, on the narrowest phone too.
    for (const l of document.querySelectorAll('.stages, .where')) for (const w of [0, 280]) {
      const was = l.style.width; if (w) l.style.width = `${w}px`;
      const li = [...l.children], tops = new Set(li.map((x) => Math.round(x.getBoundingClientRect().top))), high = Math.max(...li.map((x) => x.getBoundingClientRect().height));
      if (tops.size > 1 || high > 40 || li.some((x) => x.scrollWidth > x.clientWidth + 1) || l.scrollWidth > l.clientWidth + 1) out.push(`the steps “${l.innerText.replace(/\n+/g, ', ')}” don’t fit on one line${w ? ` when it’s ${w} wide` : ''}`);
      l.style.width = was;
    }
    if (document.querySelectorAll('h1').length !== 1) out.push(`${document.querySelectorAll('h1').length} h1`);
    return out;
  });
  assert.deepEqual([...bad, ...await overlaps(p)], [], p.url());
};
const button = (p, name) => p.getByRole('button', { name, exact: true });
const pill = (p, name) => p.locator('.pill', { hasText: new RegExp(`^${name}$`) }).click();
const join = async (p, name, email, number, { code = true } = {}) => {
  const n = s.mail().length;
  await p.getByLabel('Full name').fill(name);
  await p.getByLabel('Email').fill(email);
  await p.getByLabel('Phone number').fill(number);
  await p.getByLabel('Choose a password').fill(pw);
  await p.getByLabel(/I agree to the terms/).check();
  await button(p, 'Continue').click();
  await p.getByRole('heading', { name: 'Enter the code' }).waitFor();
  if (code) await p.locator('#code').fill((await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, ''));
};
const paper = async (p, label, name) => { await p.locator('.paper', { hasText: label }).locator('input').setInputFiles(img(name)); await p.locator('.paper', { hasText: label }).locator('.hole .full').waitFor(); };

const start = async (port, match, how) => {
  s = await serve(root, port, match, how);
  b = await chromium.launch();
  if (process.env.SHOTS) fs.mkdirSync(process.env.SHOTS, { recursive: true });
  return s;
};
const stop = async () => { await b?.close(); s?.stop(); };
/** Opens a page already logged in as someone made without a browser. */
const as = async (who, ...how) => { const p = await open(...how); await p.context().addCookies(who.cookie.split('; ').map((c) => { const [name, value] = c.split('='); return { name, value, url: s.site }; })); return p; };
const sign = async (name, email, number) => {
  const u = person(s.site), n = s.mail().length;
  await u.post('signup', { name, email, phone: number, password: pw, agree: true });
  await u.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') });
  return u;
};
module.exports = { errors, overlaps, toured, open, shot, wide, tidy, button, pill, join, paper, start, stop, as, sign, img, pw };
