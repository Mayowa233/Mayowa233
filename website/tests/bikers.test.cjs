/** A biker with an iPhone, before launch day: the link, the application, a day of deliveries and the pay. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { chromium } = require('playwright');
const path = require('node:path');
const { as, button, errors, overlaps, paper, pill, shot, sign, start, stop, tidy, toured, wide } = require('./browser.cjs');
const { mp4, person, png } = require('./serve.cjs');

const iPhone = 'Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1', pw = 'plenty good words';
let s, b, boss, team, shop, p, c, ada, item, dish;
const bar = (id) => s.sql(`SELECT code FROM orders WHERE id=${id.replace(/\D/g, '')}`)[0].code;
before(async () => {
  s = await start(8249, '', { open: false }); b = await chromium.launch();
  boss = person(s.site); await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: pw }); await boss.post('team/pay', { pay: 700 });
  shop = await sign('Fola Ade', 'fola@example.com', '08030000010');
  await shop.post('seller/shop', { agree: true, name: 'Fola Gadgets', kind: 'Gadgets', area: 'Beside the school gate' }); await shop.post('seller/shop', { agree: true, name: 'Fola Kitchen', side: 'food', kind: 'Rice', area: 'Oke-Odo' });
  const add = async (side, i) => { shop.side = side; const photos = [(await shop.photo('photo', png(300, 400))).url], r = await shop.post('seller/item', { used: false, large: false, was: 0, photos, ...i }); assert.equal(r.how, 'checking', JSON.stringify(r)); const at = (await shop.get('seller/state')).state.items[0].id; shop.side = ''; return at; };
  item = await add('market', { name: 'Wireless headphones', kind: 'Gadgets', about: 'Sealed over-ear headphones with a cable.', sealed: true, price: 24000, stock: [{ label: 'Black', left: 9 }] });
  dish = await add('food', { name: 'Jollof rice', kind: 'Rice', about: 'Smoky jollof with one piece of chicken.', sealed: false, price: 2500, stock: [{ label: '', left: 20 }] });
  for (const q of (await boss.get('team/state')).state.items) await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  c = await b.newContext({ userAgent: iPhone, viewport: { width: 375, height: 667 }, isMobile: true, hasTouch: true, reducedMotion: 'reduce', deviceScaleFactor: process.env.SHOTS ? 2 : 1 }); await toured(c);
  p = await c.newPage(); p.setDefaultTimeout(8000); p.on('pageerror', (e) => errors.push(`${p.url()} ${e.message}`));
  team = await as(boss);
});
after(async () => { await b?.close(); await stop(); });

/** A paid order that's ready for a biker. */
async function ready(food = false) {
  await boss.post('team/test-order', { item: food ? dish : item }); shop.side = food ? 'food' : 'market';
  const { id } = (await shop.get('seller/state')).state.orders[0];
  if (!food) await shop.post('seller/order/film', { id, video: (await shop.video(mp4())).url });
  assert.equal((await shop.post('seller/order/accept', { id })).status, 200); shop.side = '';
  s.sql(`UPDATE orders SET test=0 WHERE id=${id.replace('MM-', '')}`); return id;
}
const h1 = (name) => p.getByRole('heading', { level: 1, name }).waitFor();

test('the link opens the pages for bikers and nothing else', async () => {
  const look = (at, cookie = '', agent = iPhone) => fetch(s.site + at, { redirect: 'manual', headers: { Cookie: cookie, 'User-Agent': agent } }), to = async (at, cookie) => (await look(at, cookie)).headers.get('location'), has = 'malete_biker=1';
  for (const [at, go] of [['/bikers', '/drive'], ['/bikers/', '/drive'], ['/Bikers', '/drive'], ['/biker', '/drive'], ['/riders', '/drive'], ['/rider', '/drive'], ['/bikers?fbclid=x', '/drive'], ['/bikers?to=/drive/done', '/drive/done'], ['/bikers?to=%2Fdrive', '/drive'],
    ['/bikers?to=/today', '/drive'], ['/bikers?to=//bad.example', '/drive'], ['/bikers?to=https://bad.example/drive', '/drive'], ['/bikers?to=/drive%0d%0aX-Bad:1', '/drive'], ['/bikers?to[]=/drive/me', '/drive'], ['/vendors', '/signup']]) assert.equal(await to(at), go, at);
  const first = await look('/bikers'); assert.match(first.headers.get('set-cookie'), /malete_biker=1;.*HttpOnly/i); assert.equal(first.headers.get('x-robots-tag'), 'noindex');
  for (const at of ['/drive', '/drive/join', '/drive/job/MM-20001']) { assert.equal((await look(at, has)).status, 200, at); assert.equal((await look(at)).status, 302, at); }
  assert.match(await (await look('/', has)).text(), /Coming soon/); assert.equal(await to('/signup', has), '/'); assert.equal(await to('/drive', 'malete_vendor=1'), '/?to=%2Fdrive');
  const r = await look('/bikers', '', 'WhatsApp/2.24.20 A'); assert.match(await r.text(), /og:title" content="Deliver with Malete"/); assert.equal(r.headers.get('set-cookie'), null);
  for (const at of ['/', '/privacy', '/terms', '/biker-terms', '/delete-account']) assert.doesNotMatch(await (await look(at)).text(), /\/(bikers|vendors)\b/, `${at} gives the link away`);
});

test('from the link to an application, and the choice of daily, weekly or monthly', async () => {
  await p.goto(`${s.site}/drive/join`); assert.equal(new URL(p.url()).pathname, '/', 'closed without the link');
  await p.goto(`${s.site}/bikers`); await h1('Deliver for shops in Malete'); await tidy(p); await shot(p, 'bikers-1');
  await p.getByRole('link', { name: 'Apply to deliver' }).first().click(); await p.getByLabel('Full name').fill('Ada Musa'); await p.getByLabel('Email').fill('ada@example.com'); await p.getByLabel('Phone number').fill('08030000040'); await p.getByLabel('Choose a password').fill(pw); await p.getByLabel(/I agree to the terms/).check();
  const n = s.mail().length; await button(p, 'Continue').click(); await p.getByRole('heading', { name: 'Enter the code' }).waitFor(); await p.locator('#code').fill((await s.mailTo('ada@example.com', 'is your Malete', n)).subject.replace(/\D/g, ''));
  await h1('Tell us how you’ll deliver'); await pill(p, 'Motorbike'); await p.getByLabel('Plate number').fill('kwl 123 xa');
  await paper(p, 'Your motorbike', 'case'); await paper(p, 'Your licence', 'mat'); await p.getByLabel('Where will you be working?').fill('Malete town'); await paper(p, 'Your face', 'polo-w'); await pill(p, 'National ID \\(NIN\\)'); await paper(p, 'Your ID', 'wine');
  await p.getByLabel('Their full name').fill('Sola Bello'); await p.getByLabel('Their phone number').fill('08030000099');
  await button(p, 'Send my application').click(); await p.getByText('Choose daily, weekly or monthly').waitFor();
  for (const t of ['Daily', 'Weekly', 'Monthly']) assert.equal(await p.locator('.pill', { hasText: new RegExp(`^${t}$`) }).count(), 1);
  await pill(p, 'Daily'); await tidy(p); await shot(p, 'bikers-2'); await button(p, 'Send my application').click(); await button(p, 'I agree').click(); await h1('We’re checking your application');
  ada = person(s.site); const k = (await c.cookies()).find((x) => x.name === 'malete'); ada.cookie = `malete=${k.value}`;
  assert.equal((await ada.get('driver/state')).state.driver.status, 'waiting');
  await boss.post('team/driver', { id: 1, do: 'approve' }); assert.equal(s.sql('SELECT pay_every FROM drivers')[0].pay_every, 'day');
  // The email leads back here, in any browser.
  const q = await c.newPage(); await q.goto(`${s.site}/drive`); await q.getByRole('heading', { level: 1, name: 'You’re off work' }).waitFor(); await q.close();
  const other = await b.newContext({ userAgent: iPhone }), o = await other.newPage(); await o.goto(`${s.site}/drive/done`); await o.getByText('Go to your deliveries').waitFor(); await o.getByRole('link', { name: 'Continue' }).click(); await o.waitForURL('**/drive**'); await o.getByRole('heading', { level: 1, name: 'Deliver for shops in Malete' }).waitFor(); await other.close();
});

test('a delivery from start to end, on the website', async () => {
  await p.reload(); await h1('You’re off work'); await tidy(p); await shot(p, 'bikers-3'); await wide(p, 'bikers-3'); await p.setViewportSize({ width: 375, height: 667 });
  await button(p, 'Start working').click(); await h1('You’re working'); await p.getByText('Nothing nearby yet.').waitFor(); await tidy(p); await shot(p, 'bikers-4');
  const id = await ready(); await p.reload(); await p.getByText('Ready for pickup').waitFor(); await p.locator('.jobs video').waitFor(); await tidy(p); await shot(p, 'bikers-5'); await wide(p, 'bikers-5'); await p.setViewportSize({ width: 375, height: 667 });
  assert.match(await p.locator('.jobs').innerText(), /₦700/); assert.doesNotMatch(await p.locator('.jobs').innerText(), /Test buyer|0803/, 'not before they accept');
  const r = await p.request.get(s.site + await p.locator('.jobs video').getAttribute('src')); assert.equal(r.status(), 200);
  await button(p, 'Accept').click(); await h1('Go to Fola Gadgets'); await tidy(p); await shot(p, 'bikers-6'); await wide(p, 'bikers-6'); await p.setViewportSize({ width: 375, height: 667 });
  assert.equal(await p.getByRole('link', { name: 'Call' }).getAttribute('href'), 'tel:08030000010'); assert.match(await p.getByRole('link', { name: 'Map' }).getAttribute('href'), /Fola%20Gadgets%2C%20Beside/);
  await button(p, 'I’m at the shop').click(); await h1('Check it'); await p.locator('video').waitFor(); await tidy(p); await shot(p, 'bikers-7');
  await button(p, 'It’s different').click(); await p.getByText('Is it the wrong item?').waitFor(); await tidy(p); await shot(p, 'bikers-7b', false); await button(p, 'Go back').click();
  await button(p, 'It’s the same, I have it').click(); await h1(/^Take it to /); await tidy(p); await shot(p, 'bikers-8');
  await button(p, 'I can’t deliver this').click(); await button(p, 'Send').click(); await p.getByText('Tell us what happened').waitFor(); await button(p, 'Nobody answers').click(); await tidy(p); await shot(p, 'bikers-8b', false); await button(p, 'Send').click(); await p.getByText('We’re looking into it').waitFor();
  // Closing the page on the way changes nothing.
  await p.goto(`${s.site}/drive`); await p.getByText('You have this one').waitFor(); await tidy(p); await shot(p, 'bikers-9'); await p.locator('.jobs-on a').click();
  await button(p, 'I’m at the door').click(); await h1('Hand it over'); await tidy(p); await shot(p, 'bikers-10');
  await button(p, 'Delivered').click(); await p.getByText('Enter the 4 digits').waitFor(); const code = bar(id);
  await p.locator('.codebox').fill(code === '0000' ? '0001' : '0000'); await button(p, 'Delivered').click(); await p.getByText('That’s not the code').waitFor(); await tidy(p);
  await p.locator('.codebox').fill(code); await button(p, 'Delivered').click(); await p.locator('.toast', { hasText: 'You earned ₦700' }).waitFor(); await h1('You’re working');
  await p.goto(`${s.site}/drive/job/${id}`); await h1('Delivery'); await p.getByText('This delivery has moved on').waitFor(); await tidy(p); assert.equal(new URL(p.url()).pathname, `/drive/job/${id}`);
});

test('food, one that comes back to the shop, one that’s different and one given to someone else', async () => {
  const f = await ready(true); await p.goto(`${s.site}/drive`); await button(p, 'Accept').click(); await h1('Go to Fola Kitchen'); await button(p, 'I’m at the shop').click(); await p.getByText('packed and closed').waitFor(); assert.equal(await p.locator('video').count(), 0); await tidy(p); await shot(p, 'bikers-food');
  await button(p, 'I have it').click(); await button(p, 'I’m at the door').click(); await p.getByText(/Give .* the food/).waitFor(); await p.locator('.codebox').fill(bar(f)); await button(p, 'Delivered').click(); await h1('You’re working');
  const back = await ready(); await p.goto(`${s.site}/drive`); await button(p, 'Accept').click(); await button(p, 'I’m at the shop').click(); await button(p, 'It’s the same, I have it').click(); await button(p, 'I’m at the door').click();
  await button(p, 'They don’t want it').click(); await p.getByText('They changed their mind').click(); await button(p, 'Take it back').click(); await h1('Take it back to Fola Gadgets'); await p.getByText('This closes when Fola Gadgets says').waitFor(); await tidy(p); await shot(p, 'bikers-back');
  assert.equal(s.sql('SELECT COUNT(*) n FROM orders WHERE driver_id=1 AND trip>0')[0].n * 1, 2, 'nothing for this one yet'); await shop.post('seller/order/returned', { id: back });
  const wrong = await ready(); await p.goto(`${s.site}/drive`); await button(p, 'Accept').click(); await button(p, 'I’m at the shop').click(); await button(p, 'It’s different').click(); await button(p, 'Yes, leave it').click(); await p.locator('.toast', { hasText: 'Leave it at the shop' }).waitFor(); await h1('You’re working');
  assert.equal(s.sql(`SELECT stage FROM orders WHERE id=${wrong.slice(3)}`)[0].stage * 1, 0);
  const given = await ready(); await p.reload(); await button(p, 'Accept').click(); await button(p, 'I can’t do this one').click(); await h1('You’re working'); assert.equal(s.sql(`SELECT driver_id FROM orders WHERE id=${given.slice(3)}`)[0].driver_id, null);
  await ada.post('driver/take', { id: given }); await boss.post('team/order', { id: given, do: 'cancel', note: 'The shop closed.' });
});

test('the button opens at midnight, and the money is asked for, sent and shown', async () => {
  await p.goto(`${s.site}/drive/done`); await h1('Earnings'); const purse = p.locator('.purse'), says = async () => (await purse.innerText()).replace(/\s+/g, ' ');
  assert.equal(await says(), 'Coming ₦2,100 Opens at midnight'); assert.equal(await button(p, 'Opens at midnight').isDisabled(), true); assert.deepEqual((await p.locator('.earns').innerText()).match(/₦[\d,]+/g), ['₦2,100', '₦2,100', '₦2,100']);
  await tidy(p); await shot(p, 'bikers-earn-1'); await wide(p, 'bikers-earn-1'); await p.setViewportSize({ width: 375, height: 667 });
  for (const [t, opens] of [['Weekly', 'Opens on Monday'], ['Monthly', 'Opens on 1 January'], ['Daily', 'Opens at midnight']]) { await pill(p, t); await button(p, opens).waitFor(); }
  s.clock('2026-12-23T23:59'); await p.reload(); await button(p, 'Opens at midnight').waitFor();
  s.clock('2026-12-24T00:00'); await p.reload(); await p.getByText('Add your bank account').waitFor(); assert.equal(await says(), 'Ready ₦2,100 Add your bank account'); await p.getByRole('link', { name: 'Add your bank account' }).click();
  await p.getByLabel('Bank', { exact: true }).fill('Some Bank'); await p.getByLabel('Account number').fill('0123456789'); await p.getByLabel('Name on the account').fill('Ada Musa'); await tidy(p); await shot(p, 'bikers-me'); await button(p, 'Save changes').click(); await p.locator('.toast', { hasText: 'Details saved' }).waitFor();
  await p.getByRole('link', { name: 'Earnings' }).click(); await tidy(p); await shot(p, 'bikers-earn-2'); await button(p, 'Request payout').click(); await button(p, 'Requested').waitFor(); assert.equal(await says(), 'Your payout ₦2,100 Requested'); await tidy(p); await shot(p, 'bikers-earn-3');
  const t = team; await t.goto(`${s.site}/vis-ghf1/money`); await t.getByText('₦2,100 to Ada Musa').waitFor(); await t.getByText('3 deliveries, requested').waitFor(); await tidy(t); await shot(t, 'admin-payout'); await wide(t, 'admin-payout');
  await button(t, 'I can’t send it').click(); await t.locator('.sheet .pill').first().click(); await button(t, 'Send it back').click(); await t.getByText('₦2,100, Ada Musa').waitFor(); await tidy(t); await shot(t, 'admin-payout-2');
  await p.reload(); await p.getByText('We couldn’t send ₦2,100').waitFor(); await tidy(p); await shot(p, 'bikers-earn-4'); await button(p, 'Request payout').click(); await button(p, 'Requested').waitFor();
  await t.goto(`${s.site}/vis-ghf1/drivers/1`); await t.getByText('Still to pay').waitFor(); assert.match(await t.locator('.facts').innerText(), /Paid\s+Daily\s+Still to pay\s+₦2,100/); await tidy(t); await shot(t, 'admin-biker');
  await t.goto(`${s.site}/vis-ghf1/money`); await t.locator('.row', { hasText: 'to Ada Musa' }).getByRole('button', { name: 'I’ve sent it' }).click(); await button(t, 'Yes, I’ve sent it').click(); await t.getByText('Payouts to bikers').waitFor({ state: 'detached' });
  await p.reload(); await p.locator('.paidout .state.sent').waitFor(); assert.equal(await says(), 'Coming ₦0 Opens at midnight'); assert.equal(await p.locator('.past .yes', { hasText: 'Paid' }).count(), 3); await tidy(p); await shot(p, 'bikers-earn-5');
});

test('before they choose, and while their account is paused', async () => {
  s.sql("UPDATE drivers SET pay_every=''"); await p.reload(); await p.getByText('How often do you want your pay?').waitFor(); assert.equal(await button(p, 'Request payout').isDisabled(), true); await tidy(p); await shot(p, 'bikers-earn-6'); await pill(p, 'Weekly'); await button(p, 'Opens on Monday').waitFor(); await p.getByText('Get paid').waitFor();
  await boss.post('team/driver', { id: 1, do: 'pause', note: 'We couldn’t reach you.' }); await p.goto(`${s.site}/drive`); await h1('Your biker account is paused'); await tidy(p); await p.getByRole('link', { name: 'Your earnings' }).click(); await h1('Earnings'); await tidy(p); await shot(p, 'bikers-paused'); await p.getByRole('link', { name: 'Back' }).first().click(); await h1('Your biker account is paused');
  assert.deepEqual(await overlaps(p), []);
});

test('nothing broke on the way', () => assert.deepEqual(errors, []));
