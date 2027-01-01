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
/** The orders so far are from another day. */
const nextDay = () => s.sql(`UPDATE orders SET created=created-${2 * DAY}`);
const give = (sum, where = shop) => s.sql(`INSERT INTO points (shop_id,what,sum,created) VALUES (${where},'test${Math.random()}',${sum},0)`);
const boost = (id, power, days = 1, p = seller) => p.post('seller/boost', { id, power, days });
/** Paid from the wallet, so the shop has it at once. */
const buy = async (where, what, total, { who = zee, phone = '0803 000 0077', email = 'zee@example.com', sameDay = false } = {}) => {
  if (!sameDay) nextDay();
  s.sql(`INSERT INTO wallet (user_id,sum,why,created) VALUES ((SELECT id FROM users WHERE email='${email}'),${total},'For the test',${Date.now()})`);
  const r = await who.post('buy', { name: 'Zainab Musa', phone, place: 'Room 12, Unity Hostel', parts: [{ shop: where, way: 'delivery', lines: [{ item: what, label: '', qty: 1 }] }], total, wallet: true });
  assert.equal(r.status, 200, r.error); return r.mine.orders[0].id;
};
const record = async (id, score) => { match.says = { score }; await seller.post('seller/order/film', { id, video: (await seller.video()).url, frames: [jpeg(), jpeg()] }); return (await seller.post('seller/order/accept', { id })).state.points.sum; };
const deliver = async (id, who = zee) => { for (const at of ['take', 'here', 'collect']) await rider.post(`driver/${at}`, { id }); return rider.post('driver/done', { id, code: (await who.get('buyer/state')).mine.orders.find((o) => o.id === id).code }); };
/** So that an answer isn't a fast one. */
const late = (id) => s.sql(`UPDATE payments SET done=done-${HOUR / 2} WHERE id=(SELECT payment_id FROM orders WHERE id=${id.slice(3)})`) && s.sql(`UPDATE orders SET created=created-${HOUR / 2} WHERE id=${id.slice(3)}`);

before(async () => {
  match = await matcher();
  s = await serve(path.join(__dirname, '../public'), 8206, match.url);
  boss = person(s.site); await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000001', password: pw });
  seller = await join('Fola Ade', 'fola@example.com', '08030000010'); kitchen = await join('Bisi Ojo', 'bisi@example.com', '08030000020');
  zee = await join('Zainab Musa', 'zee@example.com', '', true); rider = await join('Ada Rider', 'ada@example.com', '08030000040');
  await seller.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate' });
  await kitchen.post('seller/shop', { agree: true, name: 'Mama Bisi', side: 'food', kind: 'Rice', area: 'Oke-Odo' });
  const pic = async (k) => (await rider.photo(k)).url;
  await rider.post('driver/apply', { agree: true, vehicle: 'Motorbike', plate: 'abc 123', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: await pic('photo'), paper: await pic('private'), licence: await pic('private'), ride: await pic('private') });
  await boss.post('team/driver', { id: 1, do: 'approve' }); await boss.post('team/pay', { pay: 500 }); await rider.post('driver/duty', { on: true });
});
after(() => { s?.stop(); match?.stop(); });

test('setting up a shop gives points, once for each thing', async () => {
  let p = await points();
  assert.deepEqual([p.sum, p.lines, p.once.some((t) => t.done)], [0, [], false]);
  assert.deepEqual([p.least, p.from, p.board], [20, 1000, {}]);
  await seller.post('seller/hours', hours); await kitchen.post('seller/hours', hours);
  assert.deepEqual([await sum(), await done()], [10, ['hours']]);
  await seller.post('seller/photo', { photo: (await seller.photo()).url });
  await seller.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate', about: 'Bags that last through all your years here.', ...hours });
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

test('nobody can make points without really selling', async () => {
  const before = await sum();
  // The same buyer again on the same day. The first one counts, whichever is delivered first.
  const a = await buy(shop, item.bag, 12400), b = await buy(shop, item.bag, 12400, { sameDay: true });
  assert.equal(await record(b, 99), before); await deliver(b); await zee.post('buy/rate', { id: b, stars: 5 }); assert.equal(await sum(), before);
  assert.equal(await record(a, 99), before + 7); await deliver(a); assert.equal(await sum(), before + 12);
  // If the first one is cancelled, the second is the one that counts.
  const c = await buy(shop, item.bag, 12400), d = await buy(shop, item.bag, 12400, { sameDay: true }); await record(c, 99);
  await seller.post('seller/order/cancel', { id: c, why: 'It’s damaged' }); assert.equal(await sum(), before + 12);
  assert.equal(await record(d, 99), before + 19); await seller.post('seller/order/cancel', { id: d, why: 'It’s damaged' }); assert.equal(await sum(), before + 12);
  // Another person on the same day is fine.
  const eve = await join('Eve Bello', 'eve@example.com', '', true), e = await buy(shop, item.bag, 12400, { who: eve, email: 'eve@example.com', phone: '0803 000 0088', sameDay: true });
  assert.equal(await record(e, 99), before + 19);
  // Another account with the same phone number isn't, and neither is the seller's own number.
  const f = await buy(shop, item.bag, 12400, { who: await join('Eve Two', 'eve2@example.com', '', true), email: 'eve2@example.com', phone: '0803 000 0088', sameDay: true });
  assert.equal(await record(f, 99), before + 19);
  const g = await buy(shop, item.bag, 12400, { who: await join('Fola Two', 'fola2@example.com', '', true), email: 'fola2@example.com', phone: '0803 000 0010' });
  assert.equal(await record(g, 99), before + 19);
  // Something that costs almost nothing.
  const pin = await add(seller, { name: 'Safety pin', price: 100 }); await approve();
  assert.equal(await record(await buy(shop, pin, 1312), 99), before + 19);
});

test('points a day decide how strong a boost is, and boosts add up', async () => {
  give(1000); const has = await sum();
  assert.equal((await front(item.bag)).boost, undefined);
  let r = await boost(item.bag, 40, 3), i = r.state.items.find((x) => x.id === item.bag);
  assert.equal(r.state.points.sum, has - 120); assert.equal(i.boost.power, 40); assert.ok(Math.abs(i.boost.until - Date.now() - 3 * DAY) < 60000); assert.equal(i.boost.then, 0);
  const line = r.state.points.lines[0]; assert.deepEqual([line.name, line.about, line.sum], ['Boosted Canvas backpack', '40 a day for 3 days', -120]);
  assert.equal((await front(item.bag)).boost, 40); assert.equal((await front(item['Travel bag'])).boost, undefined);
  await boost(item['Travel bag'], 100); assert.equal((await front(item['Travel bag'])).boost, 100);
  // More on top of what's running.
  r = await boost(item.bag, 70); i = r.state.items.find((x) => x.id === item.bag);
  assert.equal(i.boost.power, 110); assert.ok(Math.abs(i.boost.until - Date.now() - DAY) < 60000); assert.equal(i.boost.then, 40);
  assert.equal((await front(item.bag)).boost, 110);
  assert.deepEqual(r.state.points.board, { Bags: [110, 100] }, 'the strongest first, without saying whose');
  assert.deepEqual((await points(kitchen)).board, {}, 'food has its own'); assert.deepEqual([r.state.points.shops, (await points(kitchen)).shops], [1, 1]);
  // The one day is over, and the rest goes on.
  s.sql(`UPDATE boosts SET ends=${Date.now() - 1000} WHERE power=70`);
  assert.equal((await front(item.bag)).boost, 40); assert.equal((await state()).items.find((x) => x.id === item.bag).boost.power, 40);
  s.sql(`UPDATE boosts SET ends=${Date.now() - 1000}`);
  assert.equal((await front(item.bag)).boost, undefined); assert.equal((await state()).items.find((x) => x.id === item.bag).boost, null); assert.deepEqual((await points()).board, {});
});

test('a boost can’t be got for less, or twice for the same points', async () => {
  s.sql(`DELETE FROM points WHERE shop_id=${shop} AND what NOT IN ('hours','photo','about','item','five')`); give(75); assert.equal(await sum(), 130);
  for (const [power, days, what] of [[19, 1, /at least 20/], [0, 1, /at least 20/], [-50, 1, /at least 20/], ['lots', 1, /at least 20/], [20, 0, /how long/], [20, 8, /how long/], [20, -1, /how long/]]) { const r = await boost(item.bag, power, days); assert.equal(r.status, 422, `${power} ${days}`); assert.match(r.error, what); }
  let r = await boost(item.bag, 50, 3); assert.deepEqual([r.status, r.error], [409, 'You don’t have enough points for that yet.']);
  assert.equal((await boost(item.bag, 99999999, 7)).status, 409); assert.equal((await seller.post('seller/boost', { id: item.bag, days: 1 })).status, 422);
  assert.equal(await sum(), 130);
  r = await Promise.all([1, 2, 3, 4, 5].map((n) => boost(n % 2 ? item.bag : item['Travel bag'], 50)));
  assert.equal(r.filter((x) => x.status === 200).length, 2, 'nobody spends the same points twice'); assert.equal(await sum(), 30);
  // An order that goes wrong after its points are spent takes them back anyway, and there's no boosting until they're earned again.
  give(-25); const a = await buy(shop, item.bag, 12400); assert.equal(await record(a, 95), 12); await deliver(a); await boss.post('team/points', { shop, sum: 3, note: 'For the test' }); assert.equal(await sum(), 20);
  assert.equal((await boost(item.bag, 20)).status, 200); assert.equal(await sum(), 0);
  await boss.post('team/order', { id: a, do: 'refund', note: 'It was the wrong bag' }); assert.equal(await sum(), -12);
  assert.equal((await boost(item.bag, 20)).status, 409);
});

test('only for your own things that buyers can see', async () => {
  give(500); assert.equal((await boost(item.rice, 20)).status, 404);
  await seller.post('seller/item/show', { id: item.bag, show: false });
  assert.match((await boost(item.bag, 20)).error, /can’t see/);
  await seller.post('seller/item/show', { id: item.bag, show: true });
  assert.equal((await boost(item.bag, 20, 1, person(s.site))).status, 401);
  assert.equal((await boost(item.bag, 20, 1, zee)).status, 409);
});

test('time spent waiting for a check isn’t taken off a boost', async () => {
  s.sql(`UPDATE boosts SET ends=0`); await boost(item.bag, 30, 2);
  const until = async () => (await state()).items.find((x) => x.id === item.bag).boost?.until, first = await until();
  const old = (await state()).items.find((x) => x.id === item.bag);
  await seller.post('seller/item', { id: item.bag, name: 'Canvas school bag', kind: 'Bags', about: old.about, used: false, sealed: false, large: false, price: old.price, was: 0, photos: old.photos, stock: old.stock, sure: true, sureSize: true });
  assert.equal(await front(item.bag), undefined, 'buyers don’t see it now'); assert.equal((await points()).board.Bags, undefined);
  s.sql(`UPDATE items SET sent=sent-${5 * HOUR} WHERE id=${item.bag}`); await approve();
  assert.equal((await front(item.bag)).boost, 30); assert.ok(Math.abs(await until() - first - 5 * HOUR) < 60000);
});

test('the seller hears when a boost is over, once', async () => {
  const sweep = async () => { s.sql(`DELETE FROM limits WHERE until<=${Date.now() + 61000}`); await person(s.site).get('me'); await new Promise((r) => setTimeout(r, 200)); };
  s.sql("UPDATE sessions SET app=1 WHERE user_id=(SELECT id FROM users WHERE email='fola@example.com')");
  const said = () => s.sql("SELECT id FROM bells WHERE title='The boost of Laptop sleeve has ended' AND url='/points?side=market' AND kind='points'").length;
  await give(200); const before = said(), id = item['Laptop sleeve'];
  await boost(id, 20); await boost(id, 20, 3); await sweep(); assert.equal(said(), before, 'not while it runs');
  s.sql(`UPDATE boosts SET ends=${Date.now() - 1000} WHERE item_id=${id} ORDER BY id LIMIT 1`); await sweep(); assert.equal(said(), before, 'not while some of it is left');
  s.sql(`UPDATE boosts SET ends=${Date.now() - 500} WHERE item_id=${id}`); await sweep(); await sweep(); assert.equal(said(), before + 1);
  assert.equal((await front(id)).boost ?? 0, 0);
  await boost(id, 30); s.sql(`UPDATE boosts SET ends=${Date.now() - 200} WHERE item_id=${id} AND ends>${Date.now()}`); await sweep(); assert.equal(said(), before + 2, 'the next one too');
});

test('boosted things are always sent to the app, however many others there are', async () => {
  s.sql(`UPDATE boosts SET ends=0`); await boost(item.bag, 25);
  s.sql(`INSERT INTO items (shop_id,name,kind,about,used,sealed,price,photos,stock,status,sent,created) SELECT i.shop_id,'Lots','Bags',i.about,0,0,i.price,i.photos,i.stock,'live',i.sent,i.created FROM items i JOIN seq_1_to_1600 WHERE i.id=${item.bag}`);
  const all = (await person(s.site).get('front')).items; assert.equal(all.length, 1500);
  assert.ok(all.some((x) => x.id === Number(item.bag) && x.boost === 25)); assert.ok(!all.some((x) => x.id === Number(item['Travel bag'])));
  assert.deepEqual(all.map((x) => x.id), all.map((x) => x.id).sort((a, b) => b - a));
  s.sql("DELETE FROM items WHERE name='Lots'");
  // A shop that's paused shows nothing, boosted or not.
  s.sql(`UPDATE shops SET blocked=1 WHERE id=${shop}`); assert.equal((await boss.get('team/points')).points.on.length, 0); s.sql(`UPDATE shops SET blocked=0 WHERE id=${shop}`);
});

test('the team sees every boost and where points went, and can put things right', async () => {
  s.sql('UPDATE boosts SET ends=0'); give(500); await boost(item.bag, 60, 2); await boost(item['Travel bag'], 90); await boost(item['Laptop sleeve'], 60);
  let p = (await boss.get('team/points')).points;
  assert.deepEqual(p.on.map((b) => [b.name, b.shop, b.power, b.place]), [['Travel bag', 'Fola Wears', 90, 1], ['Laptop sleeve', 'Fola Wears', 60, 2], ['Canvas school bag', 'Fola Wears', 60, 2]]);
  const mine = p.shops.find((x) => x.id === shop); assert.equal(mine.has, await sum()); assert.ok(mine.spent >= 270 && mine.earned > 0);
  assert.deepEqual([p.lines[0].name, p.lines[0].shop, p.lines[0].sum, p.lines[0].about], ['Boosted Laptop sleeve', 'Fola Wears', -60, '60 a day for 1 day']);
  // Giving and taking, with a reason.
  const has = await sum(); assert.equal((await boss.post('team/points', { shop, sum: 50, note: '' })).status, 422); assert.equal((await boss.post('team/points', { shop, sum: 0, note: 'Nothing' })).status, 422);
  await boss.post('team/points', { shop, sum: 50, note: 'You helped a new seller' }); assert.equal(await sum(), has + 50);
  const l = (await points()).lines[0]; assert.deepEqual([l.name, l.about, l.sum], ['From the Malete team', 'You helped a new seller', 50]);
  assert.match((await boss.post('team/points', { shop, sum: 99999, take: true, note: 'Too many' })).error, /has \d+ points/);
  await boss.post('team/points', { shop, sum: 50, take: true, note: 'That was a mistake' }); assert.equal(await sum(), has);
  // Ending a boost gives back the points for the time it had left.
  s.sql(`UPDATE boosts SET ends=ends-${DAY / 2} WHERE item_id=${item.bag}`);
  p = (await boss.post('team/boost-stop', { id: Number(item.bag), note: 'The photo isn’t yours' })).points;
  assert.deepEqual(p.on.map((b) => b.name), ['Travel bag', 'Laptop sleeve']); assert.ok(Math.abs(await sum() - has - 90) <= 1);
  assert.equal((await points()).lines[0].name, 'Boost of Canvas school bag ended'); assert.equal((await front(item.bag)).boost, undefined);
  assert.equal((await boss.post('team/boost-stop', { id: Number(item.bag), note: 'Again' })).status, 409);
  assert.equal(p.shops.find((x) => x.id === shop).earned, mine.earned + 50, 'points that come back aren’t earned again');
});

test('managers choose what gives points', async () => {
  const rules = (await boss.get('team/points')).points.rules; assert.equal(rules.done, 5);
  assert.equal((await boss.post('team/points-rules', { rules: { ...rules, least: 0 } })).status, 422); assert.equal((await boss.post('team/points-rules', { rules: { ...rules, done: -1 } })).status, 422); assert.equal((await boss.post('team/points-rules', { rules: { done: 5 } })).status, 422);
  await boss.post('team/points-rules', { rules: { ...rules, done: 12, quick: 0, least: 40, from: 5000 } });
  const p = await points(); assert.deepEqual([p.least, p.from, p.each.map((t) => [t.id, t.sum])], [40, 5000, [['match', 5], ['done', 12], ['stars', 5]]]);
  const has = await sum(), a = await buy(shop, item.bag, 12400); assert.equal(await record(a, 99), has + 5); await deliver(a); assert.equal(await sum(), has + 17);
  assert.match((await boost(item.bag, 30)).error, /at least 40/);
  assert.equal(await sum(), has + 17, 'what they had stays');
  await boss.post('team/points-rules', { rules });
});

test('a rude review can be hidden, and what it did goes with it', async () => {
  const has = await sum(), a = await buy(shop, item.bag, 12400); await record(a, 50); await deliver(a); await zee.post('buy/rate', { id: a, stars: 5, words: 'Lovely bag' });
  const now = await sum(); let r = await boss.get('team/reviews'); const one = r.reviews[0];
  assert.deepEqual([one.order, one.shop, one.stars, one.words, one.hidden], [a, 'Fola Wears', 5, 'Lovely bag', false]); assert.match(one.what, /Canvas school bag/);
  const stars = async () => { const i = await front(item.bag); return [i.count, i.rating]; }, before = await stars(), by = r.by[0];
  assert.deepEqual((await boss.post('team/review', { id: one.id, hidden: true })).hidden, true);
  assert.equal(await sum(), now - 5); assert.equal((await stars())[0], before[0] - 1); assert.equal((await boss.get('team/reviews')).by[0], by - 1);
  assert.ok(!(await person(s.site).get(`reviews?item=${item.bag}`)).reviews.some((x) => x.words === 'Lovely bag'));
  await zee.post('buy/rate', { id: a, stars: 5, words: 'Lovely bag again' }); assert.equal(await sum(), now - 5, 'writing it again changes nothing');
  assert.equal((await boss.get('team/reviews?show=hidden')).count, 1); assert.equal((await boss.get('team/reviews?show=words')).count, 1);
  assert.equal((await boss.get('team/reviews?q=lovely')).count, 1); assert.equal((await boss.get('team/reviews?q=100%25')).count, 0); assert.equal((await boss.get('team/reviews?show=low')).count, 1);
  await boss.post('team/review', { id: one.id, hidden: false }); assert.equal(await sum(), now); assert.deepEqual(await stars(), before);
  assert.equal((await boss.post('team/review', { id: 9999, hidden: true })).status, 404);
});

test('helpers look after reviews, but only managers touch points', async () => {
  const p = person(s.site), { link } = await boss.post('team/invite', { email: 'help@example.com', helper: true });
  await p.post('team/join', { key: link.split('key=')[1], name: 'Kemi Help', email: 'help@example.com', phone: '08030000021', password: pw });
  assert.equal((await p.get('team/points')).status, 200); assert.equal((await p.get('team/reviews')).status, 200);
  for (const [to, what] of [['team/points', { shop, sum: 5, note: 'Hello' }], ['team/boost-stop', { id: Number(item['Travel bag']), note: 'Hello' }], ['team/points-rules', { rules: {} }]]) assert.equal((await p.post(to, what)).status, 403, to);
  for (const who of [seller, zee, person(s.site)]) for (const to of ['team/points', 'team/reviews']) assert.equal((await who.get(to)).status, 401);
});
