/** Before launch day, inside the app: every page a new vendor can get to, by following every link. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { chromium } = require('playwright');
const { serve, person, png } = require('./serve.cjs');
const { overlaps, toured } = require('./browser.cjs');

let s, b;
before(async () => { s = await serve(path.join(__dirname, '../dist'), 8241, '', { open: false }); b = await chromium.launch(); });
after(async () => { await b?.close(); s?.stop(); });

const sign = async (name, email, phone) => {
  const p = person(s.site), n = s.mail().length, more = { name, email, phone, password: 'plenty good words', agree: true };
  await p.post('signup', more); await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') }); return p;
};
const shop = (p, side) => p.post('seller/shop', { agree: true, name: side === 'food' ? 'Iya Tola Kitchen' : 'Tola Bags', side, kind: side === 'food' ? 'Rice' : 'Bags', area: 'Beside the school gate' });

/** Follows every link from there, and says which lead nowhere. */
async function walk(who, from) {
  const c = await b.newContext({ userAgent: 'Mozilla/5.0 (Linux; Android 12; wv) Chrome/120 Mobile Safari/537.36 MaleteApp/2', viewport: { width: 360, height: 640 }, isMobile: true, hasTouch: true, reducedMotion: 'reduce' }); await toured(c);
  if (who) { const i = who.cookie.indexOf('='); await c.addCookies([{ name: who.cookie.slice(0, i), value: who.cookie.slice(i + 1), url: s.site }]); }
  const p = await c.newPage(), bad = [], errors = [], seen = new Map(), to = from.map((at) => [at, 'the app']); p.setDefaultTimeout(8000);
  p.on('pageerror', (e) => errors.push(`${p.url()} ${e.message}`)); p.on('response', (r) => { if (r.status() >= 400 && r.status() !== 401) errors.push(`${r.status()} ${r.url()} on ${p.url()}`); });
  while (to.length) {
    const [at, was] = to.shift(), key = at.replace(/#.*/, ''); if (seen.has(key)) continue;
    await p.goto(s.site + key); await p.locator('h1').first().waitFor({ timeout: 6000 }).catch(() => bad.push(`${key}, from ${was}, shows nothing`));
    await p.waitForTimeout(120); const h1 = await p.locator('h1').first().innerText().catch(() => ''), now = new URL(p.url()); seen.set(key, `${now.pathname}${now.search} ${h1}`);
    if (/not found|not here|nothing here|couldn’t|can’t find/i.test(h1) || (now.pathname === '/' && key !== '/')) bad.push(`${key}, from ${was}, leads to “${h1}” at ${now.pathname}`);
    bad.push(...(await overlaps(p)).map((t) => `${key}: ${t}`));
    for (const h of await p.locator('a[href]').evaluateAll((l) => l.map((a) => a.getAttribute('href')))) {
      if (/^\//.test(h) && !/^\/(api|media|private)\//.test(h)) to.push([h, key]); else if (!/^(malete:\/\/|tel:|mailto:|#|https:\/\/|\/)/.test(h)) bad.push(`${key} has a link to ${h}`);
    }
  }
  await c.close(); if (process.env.SAY) console.log([...seen].map(([k, v]) => `${k} → ${v}`).join('\n')); assert.deepEqual([bad, errors], [[], []]); return seen;
}

test('someone who isn’t logged in', async () => { assert.ok((await walk(null, ['/signup', '/signup?side=food', '/signup?side=market', '/login', '/terms', '/privacy', '/drive/join', '/delete-account', '/today'])).size > 8); });
let seller;
test('someone with an account and no shop yet', async () => { seller = await sign('Tola Bello', 'tola@example.com', '08030000061'); await walk(seller, ['/signup', '/today', '/items', '/settings']); });
test('a shop that has just opened', async () => { assert.equal((await shop(seller, 'market')).status, 200); assert.ok((await walk(seller, ['/items', '/settings', '/verify', '/shop', '/signup?side=food', '/terms'])).size > 12); });
test('with items, and a kitchen on the same account', async () => {
  const photos = [(await seller.photo('photo', png(300, 500))).url];
  for (const name of ['Canvas backpack', 'Leather handbag']) await seller.post('seller/item', { name, kind: 'Bags', about: 'A strong bag with two pockets.', used: false, large: false, sealed: false, price: 10000, was: 0, photos, stock: [{ label: '', left: 5 }] });
  assert.equal((await shop(seller, 'food')).status, 200);
  assert.ok((await walk(seller, ['/items?side=market', '/items?side=food', '/settings', '/shop?side=food'])).size > 14);
});
test('someone who wants to deliver', async () => { await walk(await sign('Musa Ade', 'musa@example.com', '08030000062'), ['/drive', '/drive/apply', '/drive/me']); });
