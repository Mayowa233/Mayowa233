/** Points for sellers, and spending them to be seen more. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { jpeg, matcher } = require('./matcher.cjs');
const { person, serve } = require('./serve.cjs');

const pw = 'plenty good words', HOUR = 36e5, DAY = 24 * HOUR, item = {};
let s, match, seller, kitchen, boss, rider, zee, shop, food;
const join = async (name, email, phone, buyer = false) => {
  const p = person(s.site), n = s.mail().length;
  await p.post('signup', { name, email, phone, password: pw, agree: true, buyer });
  await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') });
  return p;
};
const state = async (p = seller) => (await p.get('seller/state')).state;
const points = async (p = seller) => (await state(p)).points;
const sum = async (p = seller) => (await points(p)).sum;
const done = async (p = seller) => (await points(p)).once.filter((t) => t.done).map((t) => t.id);
const front = async (id) => (await person(s.site).get('front')).items.find((i) => i.id === Number(id));
const approve = async () => { for (const q of (await boss.get('team/state')).state.items) await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' }); };
const add = async (p, more) => (await p.post('seller/item', { kind: 'Bags', about: 'Strong canvas with a padded back.', used: false, sealed: false, large: false, price: 10000, was: 0, photos: [(await p.photo()).url], stock: [{ label: '', left: 40 }], sure: true, sureSize: true, ...more })).state.items[0].id;
const hours = { on: [1, 2, 3, 4, 5, 6, 7], opens: '5 am', closes: '11 pm' };
/** Paid from the wallet, so the shop has it at once. */
const buy = async (where, what, total) => {
  s.sql(`INSERT INTO wallet (user_id,sum,why,created) VALUES ((SELECT id FROM users WHERE email='zee@example.com'),${total},'For the test',${Date.now()})`);
  const r = await zee.post('buy', { name: 'Zainab Musa', phone: '0803 000 0077', place: 'Room 12, Unity Hostel', parts: [{ shop: where, way: 'delivery', lines: [{ item: what, label: '', qty: 1 }] }], total, wallet: true });
  assert.equal(r.status, 200, r.error); return r.mine.orders[0].id;
};
const record = async (id, score) => { match.says = { score }; await seller.post('seller/order/film', { id, video: (await seller.video()).url, frames: [jpeg(), jpeg()] }); return (await seller.post('seller/order/accept', { id })).state.points.sum; };
const deliver = async (id) => { for (const at of ['take', 'here', 'collect']) await rider.post(`driver/${at}`, { id }); return rider.post('driver/done', { id, code: (await zee.get('buyer/state')).mine.orders.find((o) => o.id === id).code }); };
/** So that an answer isn't a fast one. */
const late = (id) => s.sql(`UPDATE payments SET done=done-${HOUR / 2} WHERE id=(SELECT payment_id FROM orders WHERE id=${id.slice(3)})`) && s.sql(`UPDATE orders SET created=created-${HOUR / 2} WHERE id=${id.slice(3)}`);

before(async () => {
  match = await matcher();
  s = await serve(path.join(__dirname, '../public'), 8206, match.url);
  boss = person(s.site); await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000001', password: pw });
  seller = await join('Fola Ade', 'fola@example.com', '08030000010'); kitchen = await join('Bisi Ojo', 'bisi@example.com', '08030000020');
  zee = await join('Zainab Musa', 'zee@example.com', '', true); rider = await join('Ada Rider', 'ada@example.com', '08030000040');
  await seller.post('seller/shop', { name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate' });
  await kitchen.post('seller/shop', { name: 'Mama Bisi', side: 'food', kind: 'Rice', area: 'Oke-Odo' });
  const pic = async (k) => (await rider.photo(k)).url;
  await rider.post('driver/apply', { vehicle: 'Motorbike', plate: 'abc 123', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: await pic('photo'), paper: await pic('private'), licence: await pic('private'), ride: await pic('private') });
  await boss.post('team/driver', { id: 1, do: 'approve' }); await boss.post('team/pay', { pay: 500 }); await rider.post('driver/duty', { on: true });
});
after(() => { s?.stop(); match?.stop(); });

test('setting up a shop gives points, once for each thing', async () => {
  let p = await points();
  assert.deepEqual([p.sum, p.lines, p.once.some((t) => t.done)], [0, [], false]);
  assert.deepEqual(p.boosts, [{ days: 1, cost: 20 }, { days: 3, cost: 50 }, { days: 7, cost: 100 }]);
  await seller.post('seller/hours', hours); await kitchen.post('seller/hours', hours);
  assert.deepEqual([await sum(), await done()], [10, ['hours']]);
  await seller.post('seller/photo', { photo: (await seller.photo()).url });
  await seller.post('seller/shop', { name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate', about: 'Bags that last through all your years here.', ...hours });
  assert.deepEqual([await sum(), await done()], [25, ['hours', 'photo', 'about']]);
  // Taking it down and doing it again gives nothing more.
  await seller.post('seller/photo', { photo: '' }); await seller.post('seller/photo', { photo: (await seller.photo()).url }); await seller.post('seller/hours', { ...hours, closes: '10 pm' }); await seller.post('seller/hours', hours);
  assert.equal(await sum(), 25);
  item.bag = await add(seller, { name: 'Canvas backpack' });
  assert.equal(await sum(), 25, 'not before the team has said yes');
  await approve(); assert.equal(await sum(), 35);
  for (const n of ['Leather handbag', 'Travel bag', 'Laptop sleeve', 'School satchel']) item[n] = await add(seller, { name: n });
  await approve(); p = await points();
  assert.deepEqual([p.sum, p.once.filter((t) => !t.done).map((t) => t.id)], [55, ['bank', 'badge']]);
  assert.deepEqual([p.lines[0].name, p.lines[0].sum, p.lines[0].about], ['Five items on sale', 20, '']);
  item.rice = await add(kitchen, { name: 'Jollof rice', kind: 'Rice', price: 2500 }); await approve();
  p = await points(kitchen);
  assert.deepEqual([p.sum, p.lines[0].name], [20, 'Your first dish on sale']);
  assert.deepEqual([p.each.map((t) => t.id), (await points()).each.map((t) => t.id)], [['quick', 'done', 'stars'], ['match', 'quick', 'done', 'stars']], 'food has no video');
  const f = await person(s.site).get('front'); [shop, food] = ['Fola Wears', 'Mama Bisi'].map((n) => f.shops.find((x) => x.name === n).id);
  assert.ok(!JSON.stringify(f).includes('points'), 'buyers don’t see any of it');
});

test('a good video, a fast answer, a delivery and 5 stars give points for each order', async () => {
  const a = await buy(shop, item.bag, 12400);
  assert.equal(await record(a, 93), 55 + 5 + 2);
  assert.equal(await sum(), 62, 'looking again gives nothing');
  assert.equal((await deliver(a)).status, 200); assert.equal(await sum(), 67);
  const l = (await points()).lines; assert.deepEqual([l[0].name, l[0].about, l[0].sum], ['Order delivered', a, 5]);
  await zee.post('buy/rate', { id: a, stars: 4 }); assert.equal(await sum(), 67);
  await zee.post('buy/rate', { id: a, stars: 5 }); await zee.post('buy/rate', { id: a, stars: 5 }); assert.equal(await sum(), 72);
  await zee.post('buy/rate', { id: a, stars: 2 }); assert.equal(await sum(), 67, 'they changed their mind');
  const b = await buy(shop, item.bag, 12400); late(b);
  assert.equal(await record(b, 89), 67, 'not good enough, and not fast');
  const c = await buy(food, item.rice, 4000);
  assert.equal((await kitchen.post('seller/order/accept', { id: c })).state.points.sum, 22, 'a kitchen that answers fast');
  // Practice orders are only for practice.
  const t = (await boss.post('team/test-order', { item: item.bag, way: 'delivery' })).state.orders[0].id;
  assert.equal(await record(t, 99), 67);
});

test('points for an order that didn’t work out are taken back', async () => {
  const before = await sum(), a = await buy(shop, item.bag, 12400);
  assert.equal(await record(a, 95), before + 7);
  await rider.post('driver/take', { id: a }); await rider.post('driver/mismatch', { id: a });
  assert.equal(await sum(), before + 2, 'the biker says it’s something else');
  assert.equal(await record(a, 96), before + 7, 'recorded again, and right this time');
  await seller.post('seller/order/cancel', { id: a, why: 'It’s damaged' });
  assert.equal(await sum(), before);
  const b = await buy(shop, item.bag, 12400); await record(b, 95); await deliver(b);
  assert.equal(await sum(), before + 12);
  await boss.post('team/order', { id: b, do: 'refund', note: 'It was the wrong bag' });
  assert.equal(await sum(), before);
});

test('points make an item show up more, for as long as they last', async () => {
  const has = await sum();
  assert.equal((await front(item.bag)).boost, undefined);
  let r = await seller.post('seller/boost', { id: item.bag, days: 3 });
  let i = r.state.items.find((x) => x.id === item.bag);
  assert.equal(r.state.points.sum, has - 50); assert.ok(Math.abs(i.boost - Date.now() - 3 * DAY) < 60000);
  assert.deepEqual([r.state.points.lines[0].name, r.state.points.lines[0].sum], ['Boosted Canvas backpack', -50]);
  assert.equal((await front(item.bag)).boost, true); assert.equal((await front(item['Travel bag'])).boost, undefined);
  // Still there when there are more new things than the app is sent, and the newest are still first.
  s.sql(`INSERT INTO items (shop_id,name,kind,about,used,sealed,price,photos,stock,status,sent,created) SELECT i.shop_id,'Lots','Bags',i.about,0,0,i.price,i.photos,i.stock,'live',i.sent,i.created FROM items i JOIN seq_1_to_1600 WHERE i.id=${item.bag}`);
  const all = (await person(s.site).get('front')).items; assert.equal(all.length, 1500);
  assert.ok(all.some((x) => x.id === Number(item.bag) && x.boost)); assert.ok(!all.some((x) => x.id === Number(item['Travel bag'])));
  assert.deepEqual(all.map((x) => x.id), all.map((x) => x.id).sort((a, b) => b - a));
  s.sql("DELETE FROM items WHERE name='Lots'");
  r = await seller.post('seller/boost', { id: item.bag, days: 3 });
  assert.deepEqual([r.status, r.error], [409, 'You don’t have enough points for that yet.']);
  assert.equal(await sum(), has - 50);
  // More days come after the ones it still has.
  s.sql(`INSERT INTO points (shop_id,what,sum,created) VALUES (${shop},'test',20,0)`);
  const less = await sum();
  r = await Promise.all([1, 2, 3].map(() => seller.post('seller/boost', { id: item.bag, days: 1 })));
  assert.equal(r.filter((x) => x.status === 200).length, Math.floor(less / 20), 'nobody spends the same points twice');
  assert.equal(await sum(), less % 20);
  i = (await state()).items.find((x) => x.id === item.bag); assert.ok(i.boost > Date.now() + 3.9 * DAY);
  s.sql(`UPDATE items SET boost=${Date.now() - 1000} WHERE id=${item.bag}`);
  assert.equal((await front(item.bag)).boost, undefined, 'it’s over'); assert.equal((await state()).items.find((x) => x.id === item.bag).boost, 0);
});

test('only for your own things that buyers can see', async () => {
  s.sql(`INSERT INTO points (shop_id,what,sum,created) VALUES (${shop},'more',500,0)`);
  assert.equal((await seller.post('seller/boost', { id: item.rice, days: 1 })).status, 404);
  assert.match((await seller.post('seller/boost', { id: item.bag, days: 2 })).error, /how long/);
  await seller.post('seller/item/show', { id: item.bag, show: false });
  assert.match((await seller.post('seller/boost', { id: item.bag, days: 1 })).error, /can’t see/);
  assert.equal((await person(s.site).post('seller/boost', { id: item.bag, days: 1 })).status, 401);
  assert.equal((await zee.post('seller/boost', { id: item.bag, days: 1 })).status, 409);
});
