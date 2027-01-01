/** Sellers and kitchens that take an order to the buyer themselves, and what everyone sees and gets paid. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { person, png, serve } = require('./serve.cjs');

const pw = 'plenty good words', HOUR = 36e5, DAY = 24 * HOUR;
let s, seller, kitchen, boss, ada, zee, bag, fridge, rice, shop, food;
const join = async (name, email, phone) => {
  const p = person(s.site), n = s.mail().length;
  await p.post('signup', { name, email, phone, password: pw, agree: true });
  assert.equal((await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') })).who.user.email, email);
  return p;
};
const sweep = async () => { s.sql(`DELETE FROM limits WHERE until<=${Date.now() + 61000}`); await person(s.site).get('me'); await new Promise((r) => setTimeout(r, 200)); };
const orderOf = async (id) => (await zee.get('buyer/state')).mine.orders.find((o) => o.id === id);
const sells = async (id, p = seller) => (await p.get('seller/state')).state.orders.find((o) => o.id === id);
const jobs = async () => (await ada.get('driver/state')).state;
const news = async (p) => (await p.get('ring?after=0')).bells?.map((b) => b.title) ?? [];
const give = (sum) => s.sql(`INSERT INTO wallet (user_id,sum,why,created) VALUES ((SELECT id FROM users WHERE email='zee@example.com'),${sum},'For the test',${Date.now()})`);
const wallet = async () => (await zee.get('buyer/state')).mine.wallet.sum;
const pay = (item, where, total, way = 'delivery') => zee.post('buy', { name: 'Zainab Musa', phone: '0803 000 0077', place: 'Room 12, Unity Hostel', parts: [{ shop: where, way, lines: [{ item, label: '', qty: 1 }] }], total, wallet: true });
const bought = async (item, where, total) => { give(total); const r = await pay(item, where, total); assert.equal(r.status, 200, r.error); return r.mine.orders[0].id; };
const film = async (id) => seller.post('seller/order/film', { id, video: (await seller.video()).url });
const cell = (id, what) => Number(s.sql(`SELECT ${what} v FROM orders WHERE id=${id.replace(/\D/g, '')}`)[0].v);

before(async () => {
  s = await serve(path.join(__dirname, '../public'), 8207);
  boss = person(s.site); await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000001', password: pw });
  seller = await join('Fola Ade', 'fola@example.com', '08030000010'); kitchen = await join('Bisi Ojo', 'bisi@example.com', '08030000020'); zee = await join('Zainab Musa', 'zee@example.com', '08030000077');
  const all = { days: 'Every day', opens: '5 am', closes: '11 pm' };
  await seller.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate', ...all });
  await kitchen.post('seller/shop', { agree: true, name: 'Mama Bisi', side: 'food', kind: 'Rice', area: 'Oke-Odo', ...all });
  s.sql("UPDATE shops SET opens='12 am', closes='11:59 pm', pickup=1");
  const add = async (p, more) => { const r = await p.post('seller/item', { kind: 'Bags', about: 'Strong canvas with a padded back.', used: false, sealed: false, large: false, price: 10000, was: 0, photos: [(await p.photo('photo', png(300, 300))).url], stock: [{ label: '', left: 40 }], sure: true, sureSize: true, ...more }); assert.equal(r.status, 200, r.error); };
  await add(seller, { name: 'Canvas backpack' }); await add(seller, { name: 'Double-door fridge', kind: 'Home', large: true, price: 180000 });
  await add(kitchen, { name: 'Jollof rice', kind: 'Rice', price: 2500 });
  for (const i of (await boss.get('team/state')).state.items) await boss.post('team/item', { id: i.id, sent: i.sent, do: 'approve' });
  const f = await person(s.site).get('front');
  [bag, fridge, rice] = ['Canvas backpack', 'Double-door fridge', 'Jollof rice'].map((n) => f.items.find((i) => i.name === n).id);
  [shop, food] = ['Fola Wears', 'Mama Bisi'].map((n) => f.shops.find((x) => x.name === n).id);
  ada = await join('Ada Rider', 'ada@example.com', '08030000040');
  const pic = async (k) => (await ada.photo(k, png(300, 300))).url;
  await ada.post('driver/apply', { agree: true, vehicle: 'Motorbike', plate: 'abc 123', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: await pic('photo'), paper: await pic('private'), licence: await pic('private'), ride: await pic('private') });
  await boss.post('team/driver', { id: 1, do: 'approve' }); await boss.post('team/pay', { pay: 500 }); await ada.post('driver/duty', { on: true });
  s.sql('UPDATE sessions SET app=1');
});
after(() => s?.stop());

test('food costs ₦1,000 to deliver and the Marketplace ₦1,200', async () => {
  const f = await person(s.site).get('front');
  assert.deepEqual([f.delivery, f.foodDelivery], [1200, 1000]);
  assert.equal(cell(await bought(rice, food, 2800 + 1000), 'fee'), 1000);
  assert.equal(cell(await bought(bag, shop, 11200 + 1200), 'fee'), 1200);
  // An app from before still adds 1,200 for food. It works, and nobody pays the extra.
  const had = await wallet(); give(4000);
  const old = await pay(rice, food, 2800 + 1200); assert.equal(old.status, 200, old.error);
  assert.equal(await wallet(), had + 200); assert.equal(cell(old.mine.orders[0].id, 'fee'), 1000);
  give(20000);
  assert.equal((await pay(bag, shop, 11200 + 1000)).status, 409);
  assert.equal((await pay(rice, food, 2800 + 1400)).status, 409);
});

test('a seller accepts an order, takes it there and gets the delivery fee', async () => {
  const id = await bought(bag, shop, 12400);
  assert.equal((await seller.post('seller/order/accept', { id, self: true })).status, 400, 'the video still comes first');
  await film(id);
  const was = (await jobs()).free.length; const rung = (await news(ada)).length;
  const r = await seller.post('seller/order/accept', { id, self: true }); assert.equal(r.status, 200, r.error);
  let o = await sells(id); assert.deepEqual([o.stage, o.self, o.trip, o.phone, o.driver, o.pay], [1, true, 1200, '0803 000 0077', null, 0]);
  assert.equal((await jobs()).free.length, was, 'no biker sees it'); assert.equal((await news(ada)).length, rung, 'and none is called');
  assert.match((await ada.post('driver/take', { id })).error, /shop is taking/);
  let b = await orderOf(id); assert.deepEqual([b.way, b.self, b.driver.name.replace(/\u00a0/g, ' '), b.driver.phone, b.shopPhone], ['delivery', true, 'Fola Wears', '0803 000 0010', '0803 000 0010']);
  // Not before they've left.
  assert.equal((await seller.post('seller/order/hand', { id, code: b.code })).status, 400);
  assert.equal((await seller.post('seller/order/leave', { id })).status, 200); assert.equal((await seller.post('seller/order/leave', { id })).status, 200, 'pressed twice');
  b = await orderOf(id); assert.equal(b.stage, 2); assert.ok(b.collected);
  assert.ok((await seller.post('seller/order/hand', { id, code: b.code === '1111' ? '2222' : '1111' })).fields.code);
  assert.equal((await seller.post('seller/order/hand', { id, code: b.code })).status, 200);
  o = await sells(id); assert.deepEqual([o.stage, o.phone], [3, null]);
  // Days later, they're paid for both.
  s.sql(`UPDATE orders SET done=${Date.now() - 3 * DAY} WHERE id=${id.replace(/\D/g, '')}`);
  const st = (await boss.get('team/state')).state;
  assert.equal(st.money.pay.find((p) => p.id === shop).sum, 10000 + 1200); assert.equal(st.money.drivers.length, 0);
  const k = await boss.get('team/numbers?days=0'), n = k.now ?? k.numbers?.now;
  if (n) assert.equal(n.kept, n.paid - n.back - n.sellers - n.drivers + n.trips);
  assert.equal((await seller.get('seller/state')).state.days.reduce((a, x) => a + x, 0) >= 11200, true);
});

test('a kitchen cooks, then takes it there', async () => {
  const id = await bought(rice, food, 3800);
  assert.equal((await kitchen.post('seller/order/accept', { id, self: true })).status, 200);
  assert.equal((await sells(id, kitchen)).stage, 1); assert.ok((await news(zee)).includes('Mama Bisi accepted your order'));
  await kitchen.post('seller/order/leave', { id }); assert.ok((await news(zee)).includes('It’s on its way'));
  const r = await kitchen.post('seller/order/hand', { id, code: (await orderOf(id)).code }); assert.equal(r.status, 200, r.error);
});

test('taking over while nobody has come, and going back to a biker', async () => {
  const id = await bought(bag, shop, 12400); await film(id); await seller.post('seller/order/accept', { id });
  assert.equal((await jobs()).free.filter((j) => j.id === id).length, 1);
  assert.equal((await seller.post('seller/order/bring', { id })).status, 200); assert.equal((await seller.post('seller/order/bring', { id })).status, 200);
  assert.equal((await jobs()).free.filter((j) => j.id === id).length, 0); assert.equal(cell(id, 'pay'), 0);
  assert.equal((await seller.post('seller/order/biker', { id })).status, 200); assert.equal((await seller.post('seller/order/biker', { id })).status, 409);
  assert.equal((await jobs()).free.filter((j) => j.id === id).length, 1); assert.equal(cell(id, 'pay'), 500);
  assert.equal((await ada.post('driver/take', { id })).status, 200);
  // Now it's hers.
  assert.match((await seller.post('seller/order/bring', { id })).error, /already coming/); assert.equal((await seller.post('seller/order/leave', { id })).status, 409);
  await ada.post('driver/collect', { id }); assert.equal((await seller.post('seller/order/hand', { id, code: (await orderOf(id)).code })).status, 400, 'the code is for her');
  await ada.post('driver/done', { id, code: (await orderOf(id)).code });
  assert.deepEqual([cell(id, 'by_seller'), cell(id, 'stage')], [0, 3]);
});

test('a seller and a biker press at the same moment, and only one of them has it', async () => {
  for (let i = 0; i < 6; i++) {
    const id = await bought(bag, shop, 12400); await film(id); await seller.post('seller/order/accept', { id });
    const [a, b] = await Promise.all([seller.post('seller/order/bring', { id }), ada.post('driver/take', { id })]);
    assert.equal([a, b].filter((r) => r.status === 200).length, 1); assert.equal(cell(id, 'by_seller') + (cell(id, 'COALESCE(driver_id,0)') ? 1 : 0), 1);
    if (b.status === 200) { await ada.post('driver/collect', { id }); await ada.post('driver/done', { id, code: (await orderOf(id)).code }); }
  }
});

test('when the buyer doesn’t take it, everything goes back to them', async () => {
  for (const why of ['Nobody answered', 'They changed their mind']) {
    const id = await bought(bag, shop, 12400), had = await wallet(); await film(id); await seller.post('seller/order/accept', { id, self: true });
    await seller.post('seller/order/leave', { id });
    assert.equal((await seller.post('seller/order/untaken', { id, why: 'They never came for it' })).status, 400);
    assert.equal((await seller.post('seller/order/untaken', { id, why })).status, 200);
    assert.equal(await wallet(), had + 12400); assert.ok((await orderOf(id)).cancelled);
  }
  // They can still say no before leaving.
  const id = await bought(bag, shop, 12400), had = await wallet(); await film(id); await seller.post('seller/order/accept', { id, self: true });
  assert.equal((await seller.post('seller/order/cancel', { id, why: 'It’s damaged' })).status, 200); assert.equal(await wallet(), had + 12400);
});

test('a new video starts the choice again, and large items and pickups have nothing to choose', async () => {
  const id = await bought(bag, shop, 12400); await film(id); await seller.post('seller/order/accept', { id, self: true });
  assert.equal((await boss.post('team/order', { id, do: 'refilm', note: 'It isn’t the item they bought.' })).status, 200);
  assert.deepEqual([cell(id, 'stage'), cell(id, 'by_seller')], [0, 0]);
  await film(id); await seller.post('seller/order/accept', { id }); assert.equal((await jobs()).free.filter((j) => j.id === id).length, 1);
  give(201600); const big = (await pay(fridge, shop, 201600)).mine.orders[0].id; await film(big); await seller.post('seller/order/accept', { id: big, self: true });
  assert.deepEqual([cell(big, 'by_seller'), cell(big, 'stage')], [0, 2]);
  give(11200); const own = (await pay(bag, shop, 11200, 'pickup')).mine.orders[0].id; await film(own); await seller.post('seller/order/accept', { id: own, self: true });
  assert.deepEqual([cell(own, 'by_seller'), cell(own, 'stage')], [0, 2]);
  assert.equal((await seller.post('seller/order/bring', { id: own })).status, 409);
});

test('a shop that forgets is reminded, and then we hear about it', async () => {
  const id = await bought(rice, food, 3800); await kitchen.post('seller/order/accept', { id, self: true });
  const count = async (p, t) => (await news(p)).filter((x) => x === t).length, wait = 'Zainab Musa is still waiting';
  await sweep(); assert.equal(await count(kitchen, wait), 0);
  s.sql(`UPDATE orders SET packed=${Date.now() - 1.2 * HOUR} WHERE id=${id.replace(/\D/g, '')}`); await sweep(); await sweep(); assert.equal(await count(kitchen, wait), 1);
  await kitchen.post('seller/order/leave', { id }); await sweep(); assert.equal(await count(kitchen, wait), 1);
  s.sql(`UPDATE orders SET collected=${Date.now() - 2.5 * HOUR} WHERE id=${id.replace(/\D/g, '')}`); await sweep(); assert.equal(await count(kitchen, wait), 2);
});

test('another shop or a buyer can’t move it', async () => {
  const id = await bought(bag, shop, 12400); await film(id); await seller.post('seller/order/accept', { id, self: true });
  for (const p of [kitchen, zee, ada, person(s.site)]) for (const what of ['bring', 'biker', 'leave']) assert.ok((await p.post(`seller/order/${what}`, { id })).status >= 400);
  assert.deepEqual([cell(id, 'stage'), cell(id, 'by_seller')], [1, 1]);
});
