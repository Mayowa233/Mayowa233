/** Before launch day, inside the app and with the vendors' link: every page a new vendor can get to, by following every link. Run "npm run build" first. */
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

const inApp = 'Mozilla/5.0 (Linux; Android 12; wv) Chrome/120 Mobile Safari/537.36 MaleteApp/2', iPhone = 'Mozilla/5.0 (iPhone; CPU iPhone OS 15_8 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.6 Mobile/15E148 Safari/604.1';
/** Follows every link from there, and says which lead nowhere. On the website the biker's pages and the front page stay as they are. */
async function walk(who, from, userAgent = inApp) {
  const web = userAgent !== inApp, c = await b.newContext({ userAgent, viewport: { width: 360, height: 640 }, isMobile: true, hasTouch: true, reducedMotion: 'reduce' }); await toured(c);
  if (who) { const i = who.cookie.indexOf('='); await c.addCookies([{ name: who.cookie.slice(0, i), value: who.cookie.slice(i + 1), url: s.site }]); }
  if (web) await c.request.get(`${s.site}/vendors`);
  const p = await c.newPage(), bad = [], errors = [], seen = new Map(), to = from.map((at) => [at, 'the app']); p.setDefaultTimeout(8000);
  p.on('pageerror', (e) => errors.push(`${p.url()} ${e.message}`)); p.on('response', (r) => { if (r.status() >= 400 && r.status() !== 401) errors.push(`${r.status()} ${r.url()} on ${p.url()}`); });
  while (to.length) {
    const [at, was] = to.shift(), key = at.replace(/#.*/, ''); if (seen.has(key)) continue;
    await p.goto(s.site + key); await p.locator('h1').first().waitFor({ timeout: 6000 }).catch(() => bad.push(`${key}, from ${was}, shows nothing`));
    await p.waitForTimeout(120); const h1 = await p.locator('h1').first().innerText().catch(() => ''), now = new URL(p.url()); seen.set(key, `${now.pathname}${now.search} ${h1}`);
    if (/not found|not here|nothing here|couldn’t|can’t find/i.test(h1) || (now.pathname === '/' && key !== '/' && !(web && /^\/drive/.test(key)))) bad.push(`${key}, from ${was}, leads to “${h1}” at ${now.pathname}`);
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
test('someone who wants to deliver', async () => { await walk(await sign('Musa Ade', 'musa@example.com', '08030000062'), ['/drive', '/drive/apply', '/drive/me', '/biker-terms']); });

test('the vendors’ link, on an iPhone: from nothing to a shop with an item, and back the next day', async () => {
  const c = await b.newContext({ userAgent: iPhone, viewport: { width: 375, height: 667 }, isMobile: true, hasTouch: true, reducedMotion: 'reduce' }); await toured(c);
  const p = await c.newPage(), errors = [], email = 'ngozi@example.com', button = (name) => p.getByRole('button', { name, exact: true }); p.setDefaultTimeout(8000); p.on('pageerror', (e) => errors.push(e.message));
  const shot = async (name) => { if (process.env.SHOTS) { await p.waitForTimeout(350); await p.screenshot({ path: path.join(process.env.SHOTS, `vendors-${name}.png`) }); } };
  await p.goto(`${s.site}/signup`); assert.equal(new URL(p.url()).pathname, '/', 'closed without the link');
  await p.goto(`${s.site}/vendors`); await p.getByRole('heading', { name: 'What are you opening?' }).waitFor(); await shot('1');
  await p.getByRole('link', { name: /^Marketplace/ }).click(); await p.getByLabel('Full name').waitFor(); await shot('2');
  await p.getByLabel('Full name').fill('Ngozi Obi'); await p.getByLabel('Email').fill(email); await p.getByLabel('Phone number').fill('08030000066'); await p.getByLabel(/password/i).first().fill('plenty good words');
  for (const box of await p.locator('input[type=checkbox]').all()) await box.check();
  const n = s.mail().length; await button('Continue').click(); const code = (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '');
  await p.locator('input[autocomplete="one-time-code"]').first().fill(code); if (await button('Continue').isVisible().catch(() => false)) await button('Continue').click().catch(() => {});
  await p.getByRole('heading', { name: 'Set up your shop' }).waitFor(); await p.getByLabel('Shop name').fill('Ngozi Shoes'); await p.locator('label.pill', { hasText: 'Shoes' }).first().click(); await p.getByLabel('Where is your shop?').fill('Main market road, by the pharmacy'); await shot('3');
  await button('Open my shop').click(); await p.getByRole('heading', { name: 'Selling on Malete' }).waitFor(); await shot('4'); await button('I agree').click();
  await p.waitForURL('**/today'); await p.locator('h1').first().waitFor(); await shot('5');
  await p.goto(`${s.site}/items/new`); await p.locator('input[type=file]').first().setInputFiles({ name: 'IMG_0021.JPG', mimeType: 'image/jpeg', buffer: png(900, 1200) }); await p.locator('img[src*="/media/"]').first().waitFor(); await shot('6');
  // The next day, with only the cookies left.
  const kept = await c.storageState(), d = await b.newContext({ userAgent: iPhone, storageState: { cookies: kept.cookies, origins: [] }, viewport: { width: 375, height: 667 } }), q = await d.newPage(); await toured(d);
  assert.ok(kept.cookies.find((x) => x.name === 'malete_vendor').expires > Date.now() / 1000 + 300 * 86400);
  await q.goto(`${s.site}/vendors`); await q.waitForURL('**/today'); await q.getByText('Ngozi Shoes').first().waitFor({ state: 'attached' }); await d.close();
  // From an email, in a browser that never had the link.
  const e = await b.newContext({ userAgent: iPhone, viewport: { width: 375, height: 667 } }), r = await e.newPage(); await toured(e);
  await r.goto(`${s.site}/items?side=market`); await r.getByText('Go to your shop').waitFor(); if (process.env.SHOTS) await r.screenshot({ path: path.join(process.env.SHOTS, 'vendors-7.png') });
  assert.deepEqual(await overlaps(r), []); await r.getByRole('link', { name: 'Continue' }).click(); await r.getByRole('heading', { name: 'Log in to your shop' }).waitFor(); await e.close();
  await c.close(); assert.deepEqual(errors, []);
});
test('the vendors’ link: every page from there, on the website', async () => {
  assert.ok((await walk(null, ['/vendors', '/vendors?side=food', '/signup?side=market', '/login', '/terms', '/today'], iPhone)).size > 8);
  assert.ok((await walk(seller, ['/vendors', '/vendors?to=/points', '/items?side=market', '/items?side=food', '/settings', '/shop?side=food', '/verify'], iPhone)).size > 14);
});
test('the vendors’ link opens a shop’s pages and nothing else', async () => {
  const look = (at, cookie = '') => fetch(s.site + at, { redirect: 'manual', headers: { Cookie: cookie } }), to = async (at, cookie) => (await look(at, cookie)).headers.get('location'), has = 'malete_vendor=1';
  for (const [at, go] of [['/vendors', '/signup'], ['/vendors/', '/signup'], ['/Vendors', '/signup'], ['/vendor', '/signup'], ['/vendors?side=food', '/signup?side=food'], ['/vendors?fbclid=x&side=market', '/signup?side=market'], ['/vendors?to=%2Forders%2FMM-20001%3Fside%3Dfood', '/orders/MM-20001?side=food'],
    ['/vendors?to=/points', '/today'], ['/vendors?to=/drive', '/signup'], ['/vendors?to=//bad.example', '/signup'], ['/vendors?to=https://bad.example/today', '/signup'], ['/vendors?to=/today%0d%0aX-Bad:1', '/signup'], ['/vendors?to[]=/today', '/signup'], ['/vendors?side=x', '/signup']]) assert.equal(await to(at), go, at);
  assert.match((await look('/vendors')).headers.get('set-cookie'), /malete_vendor=1;.*HttpOnly/i); assert.equal((await look('/vendors')).headers.get('x-robots-tag'), 'noindex');
  assert.equal((await look('/signup', has)).status, 200); assert.equal((await look('/orders/MM-1', has)).status, 200); assert.equal((await look('/signup')).status, 302);
  assert.match(await (await look('/', has)).text(), /Coming soon/, 'the front page stays closed'); assert.equal(await to('/drive', has), '/?to=%2Fdrive');
  for (const agent of ['WhatsApp/2.24.20 A', 'facebookexternalhit/1.1']) { const r = await fetch(`${s.site}/vendors`, { redirect: 'manual', headers: { 'User-Agent': agent } }); assert.equal(r.status, 200); assert.match(await r.text(), /og:title" content="Open your shop on Malete"/); assert.equal(r.headers.get('set-cookie'), null); }
  for (const at of ['/', '/privacy', '/terms', '/biker-terms', '/delete-account']) assert.doesNotMatch(await (await look(at)).text(), /vendors/, `${at} gives the link away`);
});
