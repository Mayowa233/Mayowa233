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
  assert.deepEqual(bad, [], p.url());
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
const paper = async (p, label, name) => { await p.locator('.paper', { hasText: label }).locator('input').setInputFiles(img(name)); await p.locator('.paper', { hasText: label }).locator('.hole img').waitFor(); };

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
module.exports = { errors, toured, open, shot, wide, tidy, button, pill, join, paper, start, stop, as, sign, img, pw };
