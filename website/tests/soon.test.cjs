/** Before launch day: the coming soon page, the early access list, and launching. Run "npm run build" first. SHOTS=folder saves pictures. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const { as, button, errors, open, shot, start, stop, tidy, wide } = require('./browser.cjs');
const { person } = require('./serve.cjs');

let s, boss, helper, vendor, play, there = 404;
const app = { 'User-Agent': 'Mozilla/5.0 (Linux; Android 13) Chrome/120 Mobile Safari/537.36 MaleteApp/2' };
const look = (at, headers = {}) => fetch(s.site + at, { redirect: 'manual', headers });
const early = async (q = '') => (await boss.get(`team/early${q}`)).early;
const add = (email, more = {}) => person(s.site).post('early', { email, ...more });
const to = (email) => s.mail().filter((m) => m.to === email);
const wait = (ms) => new Promise((r) => setTimeout(r, ms));
/** Asks until the emails have gone. */
const until = async (what, say) => { for (let i = 0; i < 60; i += 1) { if (await what()) return; await boss.get('me'); await wait(60); } assert.fail(say); };

before(async () => {
  play = http.createServer((q, r) => { r.statusCode = there; r.end(); });
  await new Promise((r) => play.listen(8191, r));
  s = await start(8190, '', { open: false, play: 'http://localhost:8191/store/apps/details?id=x' });
  boss = person(s.site);
  await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: 'plenty good words' });
  helper = person(s.site);
  await helper.post('team/join', { key: (await boss.post('team/invite', { email: 'help@example.com', helper: true })).link.split('key=')[1], name: 'Kemi Help', email: 'help@example.com', phone: '08030000021', password: 'plenty good words' });
});
after(async () => { play.close(); await stop(); });

test('until launch day there is one page, and the few that are always needed', async () => {
  const front = await look('/');
  assert.equal(front.status, 200); assert.match(await front.text(), /Coming soon/); assert.match(front.headers.get('content-security-policy'), /default-src 'self'/);
  for (const at of ['/index.html', '/soon.html', '/?from=whatsapp']) assert.match(await (await look(at)).text(), /Coming soon/, at);
  for (const at of ['/signup', '/signup?side=food', '/seller.html', '/drive.html', '/nowhere', '/privacyx', '/items/new/<b>']) {
    const r = await look(at); assert.equal(r.status, 302, at); assert.equal(r.headers.get('location'), '/', at);
  }
  // Our emails lead to these. The first page offers to open them in the app.
  for (const at of ['/login', '/today', '/items/new?side=market', '/items/5?side=food', '/settings', '/drive', '/drive/done', '/orders/MM-20001?side=market']) {
    const r = await look(at); assert.equal(r.status, 302, at); assert.equal(r.headers.get('location'), `/?to=${encodeURIComponent(at)}`, at);
  }
  assert.equal((await look('/orders/MM-1?side=x&to=//bad.example')).headers.get('location'), '/?to=%2Forders%2FMM-1');
  const p = await open(), a = p.getByRole('link', { name: 'Open Malete' });
  await p.goto(`${s.site}/orders/MM-20001?side=food`); await p.getByText('Go to your shop').waitFor(); assert.equal(await a.count(), 0); assert.equal(await p.getByRole('link', { name: 'Continue' }).getAttribute('href'), '/vendors?to=%2Forders%2FMM-20001%3Fside%3Dfood'); await shot(p, 'soon-to-computer', false);
  await p.goto(`${s.site}/drive/done`); await p.getByText('Go to your deliveries').waitFor(); assert.equal(await p.getByRole('link', { name: 'Continue' }).getAttribute('href'), '/bikers?to=%2Fdrive%2Fdone');
  const c = await p.context().browser().newContext({ userAgent: 'Mozilla/5.0 (Linux; Android 14) Chrome/140 Mobile', viewport: { width: 360, height: 700 } }), q = await c.newPage();
  await q.goto(`${s.site}/items/5?side=food`); assert.equal(await a.count(), 0); await q.getByRole('link', { name: 'Open Malete' }).waitFor(); assert.equal(await q.getByRole('link', { name: 'Open Malete' }).getAttribute('href'), 'malete://items/5?side=food'); await tidy(q); await shot(q, 'soon-to', false);
  await q.goto(`${s.site}/?to=javascript:alert(1)`); assert.equal(await q.locator('#app').isVisible(), false); await q.goto(s.site); assert.equal(await q.locator('#app').isVisible(), false); await c.close();
  for (const [at, words] of [['/privacy', 'What we keep about you'], ['/terms', 'What we all agree to'], ['/biker-terms', 'Terms for bikers'], ['/biker-terms.html', 'Terms for bikers'], ['/delete-account', 'Delete your Malete Marketplace account'], ['/privacy.html', 'What we keep']]) {
    const r = await look(at), t = await r.text(); assert.equal(r.status, 200, at); assert.match(t, new RegExp(words));
    assert.doesNotMatch(t, /href="\/(login|signup|drive)"/, `${at} leads to a closed page`); assert.doesNotMatch(t, />Sell</, at); assert.match(t, /class="brand" href="\/"/);
  }
  assert.match(await (await look('/vis-ghf1')).text(), /id="app"/); assert.equal((await look('/vis-ghf1/early')).status, 200);
});

test('the app keeps the pages it opens itself', async () => {
  for (const [at, file] of [['/signup', 'seller'], ['/settings', 'seller'], ['/drive/join', 'drive'], ['/drive/apply', 'drive'], ['/drive/me', 'drive']]) {
    const r = await look(at, app); assert.equal(r.status, 200, at); assert.match(await r.text(), new RegExp(`assets/${file}-`), at); assert.match(r.headers.get('vary'), /User-Agent/);
  }
  assert.equal((await (await look('/api/me', app)).json()).who, null); assert.equal((await look('/api/me')).status, 200);
});

test('people join with an email, once', async () => {
  for (const bad of ['', 'ada', 'ada@', 'ada@nowhere', '@example.com', 'a b@example.com', 'x'.repeat(200) + '@example.com']) assert.equal((await add(bad)).status, 422, bad);
  assert.equal((await add('')).fields.email, 'Enter your email'); assert.equal((await add(['a'])).status, 422);
  assert.deepEqual(await add('Ada@Example.com '), { status: 200, in: true });
  assert.deepEqual(await add('ada@example.com'), { status: 200, in: true }, 'nobody hears who is on the list already');
  assert.deepEqual(await add('robot@example.com', { note: 'Best SEO' }), { status: 200, in: true });
  assert.equal((await fetch(`${s.site}/api/early`, { method: 'POST', body: '{"email":"other@example.com"}' })).status, 403, 'other websites can’t add people');
  await Promise.all(Array.from({ length: 6 }, () => add('tola@example.com')));
  const e = await early(); assert.deepEqual(e.list.map((x) => x.email), ['tola@example.com', 'ada@example.com']); assert.deepEqual([e.people, e.today, e.open], [2, 2, 0]);
  await until(() => to('ada@example.com').length && to('tola@example.com').length, 'no welcome');
  await boss.get('me'); await wait(150);
  assert.equal(to('ada@example.com').length, 1); assert.equal(to('ada@example.com')[0].subject, 'You’re on the list'); assert.match(to('ada@example.com')[0].stop, /\/api\/news\?e=\d+&k=\w{24}$/);
  assert.equal(to('robot@example.com').length, 0);
});

test('someone can stop the emails, from the email or their mail program', async () => {
  const link = to('tola@example.com')[0].stop, ada = to('ada@example.com')[0].stop;
  assert.match(await (await fetch(link)).text(), /Yes, stop them/); assert.equal((await early()).stopped, 0, 'opening it changes nothing');
  assert.equal((await fetch(link.replace(/k=.*/, `k=${ada.split('k=')[1]}`), { method: 'POST' })).status, 404); assert.equal((await fetch(link.replace('e=', 'u='), { method: 'POST' })).status, 404);
  assert.match(await (await fetch(link, { method: 'POST', body: 'List-Unsubscribe=One-Click' })).text(), /We’ve stopped them/); assert.equal((await early()).stopped, 1);
});

test('only managers see the list or launch', async () => {
  for (const who of [person(s.site), helper]) {
    for (const at of ['team/early', 'team/early.csv']) assert.ok([401, 403].includes((await who.call('GET', `api/${at}`)).status), at);
    for (const at of ['team/launch', 'team/launch-undo', 'team/early-mail', 'team/early-off', 'team/early-look', 'team/early-test']) assert.ok([401, 403].includes((await who.post(at, { mail: false, id: 1, subject: 'Hello all', words: 'Something long enough' })).status), at);
  }
  assert.equal((await early()).open, 0); assert.equal((await helper.get('team/state')).state.early, undefined);
  const csv = await (await boss.call('GET', 'api/team/early.csv')).text(); assert.match(csv, /ada@example\.com,"?\d{4}-/); assert.match(csv, /tola@example\.com.*No/);
});

test('people on the list who open a shop are marked, and get early points to use from launch day', async () => {
  const sign = async (name, email, phone) => {
    const p = person(s.site), n = s.mail().length, more = { name, email, phone, password: 'plenty good words', agree: true };
    await p.post('signup', more); await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') }); return p;
  };
  await add('vendor@example.com'); await add('shy@example.com');
  vendor = await sign('Vera Vendor', 'vendor@example.com', '08030000050'); const other = await sign('Obi New', 'obi@example.com', '08030000051');
  await sign('Shy Buyer', 'shy@example.com', '08030000052');
  for (const [p, side] of [[vendor, 'food'], [other, 'market']]) {
    const r = await p.post('seller/shop', { agree: true, name: `${side} place`, side, kind: 'Rice', area: 'Oke-Odo' }); assert.equal(r.status, 200, r.error);
    assert.deepEqual([r.state.points.sum, r.state.points.locked, r.state.points.once[0].id, r.state.points.once[0].done, r.state.points.lines[0].name], [50, true, 'early', true, 'Joined early'], 'before the launch, everyone is early');
  }
  const e = await early(); assert.deepEqual([e.people, e.made, e.sellers], [4, 2, 1]);
  const v = e.list.find((x) => x.email === 'vendor@example.com').person; assert.deepEqual([v.name, v.shops.map((x) => [x.name, x.side]), v.biker], ['Vera Vendor', [['food place', 'food']], false]);
  assert.equal(e.list.find((x) => x.email === 'ada@example.com').person, null);
  assert.deepEqual([(await early('?show=in')).list.map((x) => x.email), (await early('?show=out')).count, (await early('?show=in&q=shy')).count], [['shy@example.com', 'vendor@example.com'], 2, 1]);
  assert.match(await (await boss.call('GET', 'api/team/early.csv')).text(), /vendor@example\.com,.*food place/);
  assert.ok((await boss.get(`team/person?id=${v.id}`)).person.early > 0);
  // Nobody can order yet, and the app knows before they try.
  const front = await vendor.get('front'); assert.deepEqual([front.early, front.transfer], [true, false]);
  // The points can't be spent yet.
  await vendor.post('seller/item', { name: 'Jollof rice', kind: 'Rice', about: '', price: 2000, was: 0, photos: [(await vendor.photo()).url], stock: [{ label: '', left: 5 }] });
  for (const q of (await boss.get('team/state')).state.items) await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  const id = (await vendor.get('seller/state')).state.items[0].id, r = await vendor.post('seller/boost', { id, power: 20, days: 1 }); assert.deepEqual([r.status, r.error], [409, 'You can use your points from launch day.']);
});

test('the launch email can be changed, looked at and tried', async () => {
  assert.equal((await boss.post('team/early-mail', { subject: '', words: 'x' })).status, 422);
  const r = await boss.post('team/early-mail', { subject: 'Malete Marketplace is out', words: 'Hello,\n\nIt’s <b>here</b>.' });
  assert.equal(r.early.mail.subject, 'Malete Marketplace is out');
  const { html } = await boss.post('team/early-look', r.early.mail); assert.match(html, /play\.google\.com\/store\/apps\/details\?id=com\.maletemarketplace\.malete_marketplace/); assert.match(html, /&lt;b&gt;here/); assert.match(html, /asked for early access/);
  await boss.post('team/early-test', r.early.mail); await s.mailTo('team@example.com', 'Test: Malete Marketplace is out');
});

test('a page on a phone and on a computer', async () => {
  for (const [name, size] of [['phone', { width: 390, height: 844 }], ['small', { width: 320, height: 600 }], ['computer', { width: 1366, height: 768 }]]) {
    const p = await open(size); await p.goto(`${s.site}/today`); await p.getByRole('heading', { name: 'All of Malete, in one app' }).waitFor(); assert.equal(new URL(p.url()).pathname, '/');
    await tidy(p); await shot(p, `soon-${name}`);
    assert.deepEqual(await p.locator('.dawn-stores li').evaluateAll((l) => l.map((i) => [i.textContent.trim(), i.scrollWidth <= i.clientWidth])), [['Google Play', true], ['App Store', true]]);
    assert.equal(await p.locator('.dawn-phone img').evaluateAll((l) => l.every((i) => i.complete && i.naturalWidth > 0)), true);
    if (name !== 'small') assert.ok((await p.locator('#send').boundingBox()).y < size.height - 58, 'the button shows without scrolling');
    const lines = await p.locator('#send').evaluate((b) => { const r = document.createRange(); r.selectNodeContents(b); return new Set([...r.getClientRects()].map((x) => Math.round(x.top))).size; }); assert.equal(lines, 1);
    assert.match(await p.getByRole('link', { name: 'Join the group' }).getAttribute('href'), /^https:\/\/chat\.whatsapp\.com\/KCaqNtard6sCisoZ7QGYmR/);
    await button(p, 'Get early access').click(); await p.getByText('Enter your email').waitFor();
    await p.getByLabel(/Join early/).fill(`${name}@gmial.com`); await p.keyboard.press('Enter'); await p.getByText('Did you mean').waitFor(); await shot(p, `soon-${name}-typo`, false);
    await button(p, `${name}@gmail.com`).click(); await p.getByText('You’re on the list').waitFor(); await tidy(p); await shot(p, `soon-${name}-done`, false);
    await p.reload(); await p.getByText('You’re on the list').waitFor(); await button(p, 'Add another email').click();
    await p.route('**/api/early', (r) => r.abort()); await p.getByLabel(/Join early/).fill(`${name}2@example.com`); await button(p, 'Get early access').click(); await p.getByText('Check your connection').waitFor();
    await p.unroute('**/api/early'); await button(p, 'Get early access').click(); await p.getByText('You’re on the list').waitFor();
    await p.context().close();
  }
  assert.equal((await early()).people, 10); assert.equal((await early('?q=gmail')).count, 3); assert.equal((await early('?q=_')).count, 0);
  // Pressed before the page's own file arrived.
  const p = await open(); await p.goto(`${s.site}/?email=slow%40example.com`); await p.getByText('You’re on the list').waitFor(); assert.equal(p.url(), `${s.site}/`); await p.context().close();
});

test('launching opens the website, and emails everyone who still wants it', async () => {
  // A small plan: 20 a day, 10 of them kept for codes and orders.
  s.sql("INSERT INTO settings (k,v) VALUES ('mail_day','20') ON DUPLICATE KEY UPDATE v='20'"); s.sql('DELETE FROM mail_sent');
  for (let i = 0; i < 12; i += 1) await add(`more${i}@example.com`);
  s.sql('DELETE FROM mail_sent'); s.sql('UPDATE early SET hello=1');
  const p = await as(boss); await p.goto(`${s.site}/vis-ghf1`); await p.getByText('waiting for launch').click();
  await p.getByRole('heading', { name: 'Early access', level: 1 }).waitFor(); await p.getByRole('row', { name: /ada@example/ }).waitFor(); await tidy(p); await shot(p, 'early'); await wide(p, 'early');
  // Who from the list has an account, and what they opened.
  const has = p.locator('.pill', { hasText: 'Has an account' }); await has.click(); await p.getByRole('row', { name: /ada@example/ }).waitFor({ state: 'detached' });
  assert.equal(await p.locator('tbody tr').count(), 2); await p.getByRole('row', { name: /vendor@example/ }).getByRole('link', { name: /food place/i }).first().waitFor(); await tidy(p); await shot(p, 'early-in'); await wide(p, 'early-in');
  await p.getByRole('row', { name: /vendor@example/ }).locator('.account:visible').click(); await p.getByText('On the early list').waitFor(); await tidy(p); await shot(p, 'early-person'); await p.goBack();
  await p.locator('.pill', { hasText: 'Not yet' }).click(); await p.getByRole('row', { name: /vendor@example/ }).waitFor({ state: 'detached' }); await p.locator('.pill', { hasText: 'Everyone' }).click(); await p.getByRole('row', { name: /ada@example/ }).waitFor();
  await button(p, 'See how it looks').click(); await p.locator('.lookmail').waitFor(); await shot(p, 'early-look', false); await p.keyboard.press('Escape');
  // Not in the Play Store yet: nothing happens until someone decides.
  await button(p, 'Launch').click(); const box = p.getByRole('dialog'); await box.getByText(/The full website opens, and 22 people get your email/).waitFor(); await shot(p, 'early-sure', false);
  await box.getByRole('button', { name: 'Launch' }).click(); await p.getByText('It’s not on Google Play yet').waitFor(); await shot(p, 'early-missing', false);
  assert.equal((await early()).open, 0); assert.equal((await look('/login')).status, 302);
  await button(p, 'Open the website').click(); await p.getByText('Website open since').waitFor(); await shot(p, 'early-open', false);
  assert.equal((await look('/login')).status, 200); assert.match(await (await look('/')).text(), /Open your shop in Malete/); assert.match(await (await look('/privacy')).text(), /href="\/login"/); assert.match(await (await look('/soon.html')).text(), /Open your shop/);
  assert.equal((await early()).go, 0); assert.equal(s.mail().filter((m) => m.subject === 'Malete Marketplace is out').length, 0);
  // It's there now.
  there = 200; await button(p, 'Email everyone').click(); await button(p, 'Send it').click(); await p.getByText(/launch emails sent/).waitFor();
  const out = () => s.mail().filter((m) => m.subject === 'Malete Marketplace is out');
  await until(() => out().length >= 10, 'no launch emails'); for (let i = 0; i < 4; i += 1) { await boss.get('me'); await wait(60); }
  assert.equal(out().length, 10, 'the rest wait for tomorrow'); assert.match(out()[0].words, /Get the app \| https:\/\/play\.google\.com/); assert.ok(out().every((m) => m.stop.includes('?e=')));
  await p.reload(); await p.getByText('of 22 launch emails sent').waitFor(); await tidy(p); await shot(p, 'early-going'); await wide(p, 'early-going');
  // Closed again halfway, then launched for real.
  await button(p, 'Go back to coming soon').click(); await button(p, 'Close it').click(); await button(p, 'Launch').waitFor(); assert.equal((await look('/login')).status, 302);
  s.sql(`UPDATE mail_sent SET created=created-${25 * 36e5}`); for (let i = 0; i < 3; i += 1) { await boss.get('me'); await wait(60); } assert.equal(out().length, 10, 'closed, so the rest wait');
  assert.equal((await boss.post('team/launch', { mail: true })).early.waiting <= 12, true); await until(() => out().length >= 20, 'the rest never went'); s.sql('DELETE FROM mail_sent'); await until(() => out().length >= 22, 'the last ones never went'); await boss.get('me'); await wait(100);
  assert.equal(new Set(out().map((m) => m.to)).size, 22); assert.equal(out().length, 22, 'nobody gets it twice'); assert.doesNotMatch(out().find((m) => m.to === 'vendor@example.com').words, /Get the app/); assert.equal(to('tola@example.com').length, 1, 'they stopped them');
  assert.equal((await boss.post('team/launch', { mail: true })).status, 200); await boss.get('me'); await wait(80); assert.equal(out().length, 22);
  const id = (await vendor.get('seller/state')).state.items[0].id; assert.equal((await vendor.post('seller/boost', { id, power: 20, days: 1 })).status, 200, 'and now the points work');
  await p.goto(`${s.site}/vis-ghf1`); await p.getByRole('heading', { name: 'Overview' }).waitFor(); assert.equal(await p.getByText('waiting for launch').count(), 0);
  await p.goto(s.site); await p.getByRole('heading', { name: 'Open your shop in Malete' }).waitFor();
});

test('the website stays open when the database is away', async () => {
  s.sql('RENAME TABLE settings TO away'); try { assert.equal((await look('/')).status, 200); assert.match(await (await look('/')).text(), /Open your shop/); } finally { s.sql('RENAME TABLE away TO settings'); }
});

test('an email can be taken off the list', async () => {
  const x = (await early('?q=ada')).list[0]; assert.equal((await boss.post('team/early-off', { id: x.id })).status, 200); assert.equal((await early('?q=ada')).count, 0); assert.equal((await boss.post('team/early-off', { id: x.id })).status, 404);
  // Three of them had no connection on purpose.
  assert.deepEqual(errors.filter((e) => !/ERR_FAILED/.test(e)), []);
});
