/** Working days and hours: when buyers can order, what happens to a late order, and staying logged in. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { person, png, serve } = require('./serve.cjs');

const pw = 'plenty good words', APP = { 'User-Agent': 'MaleteApp/1.0' }, MIN = 6e4, HOUR = 60 * MIN, DAY = 24 * HOUR;
let s, seller, kitchen, boss, zee, bag, rice, shop, food;
const join = async (name, email, phone, app = false) => {
  const p = person(s.site, app ? APP : {}), n = s.mail().length;
  await p.post('signup', { name, email, phone, password: pw, agree: true, buyer: app });
  await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') });
  return p;
};
const at = async (time, zone = '+01:00') => { s.clock(time); return new Date(`${time}:00${zone}`).getTime(); };
const seen = async (id) => (await person(s.site).get('front')).shops.find((x) => x.id === id);
const to = { name: 'Zainab Musa', phone: '0803 000 0077', place: 'Room 12, Unity Hostel' };
const part = (where, item) => ({ shop: where, way: 'delivery', lines: [{ item, label: '', qty: 1 }] });
const pay = async (parts, total) => { s.sql(`INSERT INTO wallet (user_id,sum,why,created) VALUES ((SELECT id FROM users WHERE email='zee@example.com'),${total},'For the test',${Date.now()})`); return zee.post('buy', { ...to, parts, total, wallet: true }); };
const sweep = async () => { s.sql(`DELETE FROM limits WHERE until<=${Date.now() + 61000}`); await person(s.site).get('me'); await new Promise((r) => setTimeout(r, 200)); };

before(async () => {
  s = await serve(path.join(__dirname, '../public'), 8204);
  boss = person(s.site); await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000001', password: pw });
  [seller, kitchen, zee] = await Promise.all([join('Fola Ade', 'fola@example.com', '08030000010'), join('Bisi Ojo', 'bisi@example.com', '08030000020'), join('Zainab Musa', 'zee@example.com', '', true)]);
  await seller.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate' });
  await kitchen.post('seller/shop', { agree: true, name: 'Mama Bisi', side: 'food', kind: 'Rice', area: 'Oke-Odo', on: [1, 2, 3, 4, 5, 6, 7], opens: '8 am', closes: '9 pm' });
  const add = async (p, more) => p.post('seller/item', { about: 'Strong canvas with a padded back.', used: false, sealed: false, large: false, was: 0, photos: [(await p.photo('photo', png(300, 300))).url], stock: [{ label: '', left: 40 }], sure: true, sureSize: true, ...more });
  await add(seller, { name: 'Canvas backpack', kind: 'Bags', price: 10000 }); await add(kitchen, { name: 'Jollof rice', kind: 'Rice', price: 2500 });
  for (const q of (await boss.get('team/state')).state.items) await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  const f = await person(s.site).get('front');
  [bag, rice] = ['Canvas backpack', 'Jollof rice'].map((n) => f.items.find((i) => i.name === n).id); [shop, food] = ['Fola Wears', 'Mama Bisi'].map((n) => f.shops.find((x) => x.name === n).id);
});
after(() => s?.stop());

test('a seller chooses any days and times', async () => {
  let { shop: x } = (await seller.get('seller/state')).state;
  assert.deepEqual(x.hours, { days: 'Monday to Saturday', on: [1, 2, 3, 4, 5, 6], opens: '9 am', closes: '6 pm', set: false }, 'until they choose');
  for (const [on, say] of [[[1, 2, 3, 4, 5, 6, 7], 'Every day'], [[7, 6], 'Saturday and Sunday'], [[1, 2, 3, 5, 6], 'Monday to Wednesday, Friday and Saturday'], [[4], 'Thursday'], [[1, 3, 5, 5], 'Monday, Wednesday and Friday']]) {
    x = (await seller.post('seller/hours', { on, opens: '9 am', closes: '6 pm' })).state.shop; assert.deepEqual([x.hours.days, x.hours.set], [say, true]);
  }
  assert.ok((await seller.post('seller/hours', { on: [], opens: '9 am', closes: '6 pm' })).fields.days);
  assert.ok((await seller.post('seller/hours', { on: [0, 8], opens: '9 am', closes: '6 pm' })).fields.days);
  assert.match((await seller.post('seller/hours', { on: [1], opens: '9 am', closes: '6 am' })).fields.hours, /after opening time/, 'shops don’t open overnight');
  assert.ok((await kitchen.post('seller/hours', { on: [1], opens: '9 am', closes: '9 am' })).fields.hours);
  x = (await seller.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate', on: [1, 2, 3, 4, 5, 6], opens: '9 am', closes: '6 pm', pickup: true })).state.shop;
  assert.equal(x.hours.days, 'Monday to Saturday');
});

test('buyers see when a shop is open, and when it opens again', async () => {
  const noon = await at('2026-12-23T12:00');
  let x = await seen(shop); assert.deepEqual([x.open, x.opensAt, x.closesAt], [true, 0, noon + 6 * HOUR]);
  assert.equal((await seller.get('seller/state')).state.shop.now.open, true);
  await at('2026-12-23T08:59'); x = await seen(shop); assert.deepEqual([x.open, x.opensAt, x.closesAt], [false, noon - 3 * HOUR, 0]);
  await at('2026-12-23T09:00'); assert.equal((await seen(shop)).open, true);
  await at('2026-12-23T18:00'); x = await seen(shop); assert.deepEqual([x.open, x.opensAt], [false, noon + 21 * HOUR], 'tomorrow');
  await at('2026-12-26T19:00'); x = await seen(shop); assert.deepEqual([x.open, x.opensAt], [false, new Date('2026-12-28T09:00:00+01:00').getTime()], 'nobody is there on Sunday');
  await at('2026-12-23T12:00'); await seller.post('seller/open', { open: false });
  x = await seen(shop); assert.deepEqual([x.open, x.opensAt], [false, 0], 'they closed it themselves');
  await seller.post('seller/open', { open: true }); assert.equal((await seen(shop)).open, true);
});

test('a kitchen can cook past midnight', async () => {
  await kitchen.post('seller/hours', { on: [5], opens: '6 pm', closes: '2 am' });
  for (const [when, open] of [['2026-12-25T17:59', false], ['2026-12-25T18:00', true], ['2026-12-25T23:59', true], ['2026-12-26T01:59', true], ['2026-12-26T02:00', false], ['2026-12-26T19:00', false]]) { await at(when); assert.equal((await seen(food)).open, open, when); }
  await kitchen.post('seller/hours', { on: [1, 2, 3, 4, 5, 6, 7], opens: '8 am', closes: '9 pm' });
});

test('nobody can order from a closed shop, and nothing is taken from them', async () => {
  await at('2026-12-23T19:00');
  let r = await pay([part(shop, bag)], 12400); assert.equal(r.status, 409); assert.equal(r.error, 'Fola Wears is closed. It opens tomorrow at 9 am.');
  r = await pay([part(food, rice), part(shop, bag)], 16400); assert.equal(r.error, 'Fola Wears is closed. It opens tomorrow at 9 am.');
  assert.equal((await zee.get('buyer/state')).mine.orders.length, 0, 'no half orders');
  r = await pay([part(food, rice)], 4000); assert.equal(r.status, 200, 'the open one can be paid for');
  await at('2026-12-26T19:00'); assert.match((await pay([part(shop, bag)], 12400)).error, /opens on Monday at 9 am/);
  await at('2026-12-23T07:00'); assert.match((await pay([part(shop, bag)], 12400)).error, /opens at 9 am/);
});

test('each shop brings its own delivery', async () => {
  await at('2026-12-23T12:00');
  assert.equal((await pay([part(shop, bag), part(food, rice)], 11200 + 2800 + 1000)).status, 409);
  const r = await pay([part(shop, bag), part(food, rice)], 11200 + 2800 + 2200); assert.deepEqual(r.mine.orders.slice(0, 2).map((o) => o.fee).sort(), [1000, 1200]);
  const two = { ...part(food, rice), lines: [{ item: rice, label: '', qty: 3 }] }; assert.equal((await pay([two], 8400 + 1000)).status, 200, 'one trip for everything from one place');
});

test('the hour to answer only runs while the shop is open', async () => {
  const left = async (p) => { const o = (await p.get('seller/state')).state.orders[0]; return o.answerBy - Date.now(); }, near = (a, b, say) => assert.ok(Math.abs(a - b) < MIN, `${say}: ${a / MIN} minutes`);
  await at('2026-12-23T12:00'); await pay([part(shop, bag)], 12400); near(await left(seller), HOUR, 'at noon');
  const n = s.mail().length;
  await at('2026-12-23T17:50'); await pay([part(shop, bag)], 12400); near(await left(seller), 10 * MIN + 15 * HOUR + 50 * MIN, 'ten minutes today, the rest in the morning');
  assert.match((await s.mailTo('fola@example.com', 'New order', n)).words, /Record it and accept before \d+:\d\d [ap]m( tomorrow)?, or choose/);
  await at('2026-12-26T17:30'); await pay([part(shop, bag)], 12400); near(await left(seller), 1.5 * DAY + 3.5 * HOUR + 30 * MIN, 'over a Sunday');
  await at('2026-12-23T20:50'); await pay([part(food, rice)], 4000); near(await left(kitchen), HOUR, 'food can’t wait for the morning');
});

test('someone is told when a shop opens, once', async () => {
  await at('2026-12-23T20:00');
  assert.deepEqual((await zee.post('buyer/remind', { shop, on: true })).mine.reminds, [String(shop)]); await zee.post('buyer/remind', { shop, on: true });
  const told = async () => (await zee.get('buyer/state')).mine.bells.filter((b) => b.title === 'Fola Wears is open');
  await sweep(); assert.equal((await told()).length, 0);
  await at('2026-12-24T09:00'); await sweep(); await sweep();
  const b = await told(); assert.deepEqual([b.length, b[0].url], [1, '/cart']); assert.deepEqual((await zee.get('buyer/state')).mine.reminds, []);
  await at('2026-12-24T20:00'); await zee.post('buyer/remind', { shop, on: true }); assert.deepEqual((await zee.post('buyer/remind', { shop, on: false })).mine.reminds, []);
  await zee.post('buyer/remind', { shop, on: true }); await at('2026-12-25T10:00'); await pay([part(shop, bag)], 12400); assert.deepEqual((await zee.get('buyer/state')).mine.reminds, [], 'they were quicker');
  assert.equal((await zee.post('buyer/remind', { shop: 999, on: true })).status, 404); assert.equal((await person(s.site).post('buyer/remind', { shop, on: true })).status, 401);
});

test('the app stays logged in until someone logs out', async () => {
  s.sql(`UPDATE sessions SET seen=${Date.now() - 700 * DAY}`);
  assert.equal((await seller.get('me')).who, null, 'a browser nobody used for months');
  assert.equal((await zee.get('me')).who.user.email, 'zee@example.com');
  await person(s.site, APP).post('login', { login: 'fola@example.com', password: pw });
  s.sql(`UPDATE sessions SET seen=${Date.now() - 700 * DAY}`); assert.equal((await zee.get('me')).who.user.name, 'Zainab Musa', 'other people logging in changes nothing');
  await zee.post('logout'); assert.equal((await zee.get('me')).who, null);
});
