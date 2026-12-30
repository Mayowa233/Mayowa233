/** One account with a shop in the Marketplace and a kitchen in Food. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { person, serve } = require('./serve.cjs');

const pw = 'plenty good words', DAY = 864e5;
let s, boss, fola, zee, shop, kitchen;
const join = async (name, email, phone, buyer = false) => {
  const p = person(s.site), n = s.mail().length;
  await p.post('signup', { name, email, phone, password: pw, agree: true, buyer });
  await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') });
  return p;
};
/** The same person, working on the other side. */
const on = (side) => { fola.side = side; return fola; };
const state = async (side) => on(side).get('seller/state');
const add = async (side, name, price) => {
  const food = side === 'food', r = await on(side).post('seller/item', { name, kind: food ? 'Rice' : 'Bags', about: 'Fresh and good, ready the same day.', used: false, sealed: false, large: false, price, was: 0, photos: [(await fola.photo()).url], stock: [{ label: '', left: 40 }], sure: true });
  assert.equal(r.status, 200, r.error);
  for (const q of (await boss.get('team/state')).state.items) await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  return (await state(side)).state.items.find((i) => i.name === name).id;
};
const buy = async (where, what, total) => {
  s.sql(`INSERT INTO wallet (user_id,sum,why,created) VALUES ((SELECT id FROM users WHERE email='zee@example.com'),${total},'For the test',${Date.now()})`);
  const r = await zee.post('buy', { name: 'Zainab Musa', phone: '0803 000 0077', place: 'Room 12, Unity Hostel', parts: [{ shop: where, way: 'delivery', lines: [{ item: what, label: '', qty: 1 }] }], total, wallet: true });
  assert.equal(r.status, 200, r.error); return r.mine.orders[0].id;
};

before(async () => {
  s = await serve(path.join(__dirname, '../public'), 8231);
  boss = person(s.site); await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000001', password: pw });
  fola = await join('Fola Ade', 'fola@example.com', '08030000010'); zee = await join('Zainab Musa', 'zee@example.com', '', true);
});
after(() => s?.stop());

test('a shop opens only with a yes to the terms', async () => {
  const r = await fola.post('seller/shop', { name: 'Fola Wears', side: 'market', kind: 'Bags', area: 'Near the school gate' });
  assert.deepEqual([r.status, Object.keys(r.fields)], [422, ['agree']]); assert.equal((await fola.get('me')).who.shop, false);
});

test('the same account opens one on each side', async () => {
  let r = await fola.post('seller/shop', { agree: true, name: 'Fola Wears', side: 'market', kind: 'Bags', area: 'Near the school gate' });
  assert.equal(r.status, 200, r.error); assert.deepEqual([r.state.shop.name, r.also, r.who.shops], ['Fola Wears', null, ['market']]);
  await fola.post('account', { name: 'Fola Ade', email: 'fola@example.com', phone: '08030000010', for: 'seller', bank: 'GTBank', number: '0123456789', holder: 'Fola Ade' });
  assert.equal((await state('food')).state.shop.side, 'market', 'the one there is');
  assert.equal((await on('food').post('seller/hours', { on: [1], opens: '9 am', closes: '6 pm' })).status, 409, 'nothing is done to the other shop by mistake');
  const mails = s.mail().length;
  r = await fola.post('seller/shop', { agree: true, name: 'Fola’s Pot', side: 'food', kind: 'Rice', area: 'Oke-Odo' });
  assert.equal(r.status, 200, r.error); assert.deepEqual([r.state.shop.name, r.state.shop.side, r.also.shop.name, r.who.shops], ['Fola’s Pot', 'food', 'Fola Wears', ['market', 'food']]);
  assert.match((await s.mailTo('fola@example.com', 'Fola’s Pot is open', mails)).words, /\/items\/new\?side=food/);
  assert.equal(r.state.bank.number, '0123456789', 'paid into the same account');
  assert.equal(Number(s.sql('SELECT COUNT(*) n FROM shops')[0].n), 2);
  // Sending it again changes the kitchen, and never makes a third.
  r = await fola.post('seller/shop', { name: 'Fola’s Pot', side: 'food', kind: 'Rice', area: 'Oke-Odo', on: [1, 2, 3, 4, 5, 6, 7], opens: '7 am', closes: '10 pm' });
  assert.equal(r.status, 200, r.error); assert.equal(Number(s.sql('SELECT COUNT(*) n FROM shops')[0].n), 2);
  assert.deepEqual((await state('')).state.shop.name, 'Fola Wears', 'an older app sees the first one');
  assert.deepEqual([(await state('market')).also.shop.name, (await state('food')).also.shop.name], ['Fola’s Pot', 'Fola Wears']);
});

test('each has its own things, and its own hours', async () => {
  const hours = { on: [1, 2, 3, 4, 5, 6, 7], opens: '5 am', closes: '11 pm' };
  await on('market').post('seller/hours', hours); await on('food').post('seller/hours', { ...hours, opens: '10 am' });
  assert.deepEqual([(await state('market')).state.shop.hours.opens, (await state('food')).state.shop.hours.opens], ['5 am', '10 am']);
  await add('market', 'Canvas bag', 10000); await add('food', 'Jollof rice', 2500);
  const a = await state('market'); assert.deepEqual([a.state.items.map((i) => i.name), a.also.items.map((i) => i.name)], [['Canvas bag'], ['Jollof rice']]);
  assert.equal((await on('food').post('seller/item', { name: 'Sofa', kind: 'Bags', about: 'Fresh and good.', price: 5000, photos: [], stock: [{ label: '', left: 1 }] })).status, 422, 'a kitchen can’t list a bag');
  // A dish is changed as a dish, whatever side the page says.
  const dish = a.also.items[0], r = await on('market').post('seller/item', { id: dish.id, name: 'Jollof rice', kind: 'Rice', about: 'Smoky, with plantain.', price: 2600, was: 0, photos: dish.photos, stock: [{ label: '', left: 40 }] });
  assert.equal(r.status, 200, r.error); assert.deepEqual([r.state.shop.side, r.also.items[0].price], ['market', 2600]);
  for (const q of (await boss.get('team/state')).state.items) await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  const front = await zee.get('front'); shop = front.shops.find((x) => x.name === 'Fola Wears').id; kitchen = front.shops.find((x) => x.name === 'Fola’s Pot').id;
  assert.deepEqual([front.shops.find((x) => x.id === shop).side, front.shops.find((x) => x.id === kitchen).side], ['market', 'food']);
});

test('an order on either side rings, and can be answered from either', async () => {
  const both = await state('market'), bag = both.state.items[0], dish = both.also.items[0];
  const [a, b] = [await buy(shop, bag.id, 12400), await buy(kitchen, dish.id, 2912 + 1000)];
  const ring = await fola.get('ring'); assert.deepEqual([...ring.ringing].sort(), [Number(a.slice(3)), Number(b.slice(3))].sort());
  const r = await on('market').post('seller/order/accept', { id: b }); assert.equal(r.status, 200, r.error);
  assert.deepEqual([r.state.orders.map((o) => o.id), r.also.orders.map((o) => o.id), r.also.orders[0].accepted > 0], [[a], [b], true]);
  // The same for a chat with the kitchen.
  const chat = (await zee.post('buyer/chat', { shop: kitchen })).chat; await zee.post('buyer/chat/send', { id: chat, text: 'Is there plantain?' });
  assert.equal((await state('market')).also.chats[0].unread, 1);
  assert.equal((await on('market').post('seller/chat/send', { id: chat, text: 'Yes, plenty.' })).status, 200);
  assert.equal((await zee.get('buyer/state')).mine.chats.find((c) => c.id === chat).messages.at(-1).text, 'Yes, plenty.');
  // Nobody else can.
  assert.equal((await zee.post('seller/order/accept', { id: a })).status, 409); s.sql("UPDATE users SET phone='08030000077' WHERE email='zee@example.com'");
  await zee.post('seller/shop', { agree: true, name: 'Zee Bags', kind: 'Bags', area: 'Oke-Odo' });
  assert.equal((await zee.post('seller/order/accept', { id: a })).status, 404); assert.equal((await zee.post('seller/chat/send', { id: chat, text: 'Hi' })).status, 404);
});

test('money, points and badges stay with their own shop', async () => {
  const p = async (side) => (await state(side)).state.points.sum, was = [await p('market'), await p('food')]; assert.ok(was[0] > 0 && was[1] > 0);
  await on('food').post('seller/photo', { photo: (await fola.photo()).url }); assert.deepEqual([await p('market'), await p('food')], [was[0], was[1] + 10]);
  s.sql(`UPDATE orders SET stage=3, test=0, done=${Date.now() - 2 * DAY}`);
  const m = (await boss.get('team/state')).state.money; assert.deepEqual(m.pay.map((x) => x.shop).sort(), ['Fola Wears', 'Fola’s Pot']);
  await boss.post('team/paid', { shop: m.pay.find((x) => x.shop === 'Fola’s Pot').id, sum: m.pay.find((x) => x.shop === 'Fola’s Pot').sum });
  assert.match((await s.mailTo('fola@example.com', 'We sent you')).words, /\/sales\?side=food/);
  assert.equal((await boss.get('team/state')).state.money.pay.length, 1);
});

test('when one is paused, the other goes on', async () => {
  await boss.post('team/shop', { id: kitchen, blocked: true, note: 'Two people reported the food.' });
  const r = await state('food'); assert.deepEqual([r.status, r.state.shop.name, r.also], [200, 'Fola Wears', null]); assert.deepEqual((await fola.get('me')).who.paused, ['food']);
  assert.equal((await on('food').post('seller/open', { open: false })).status, 403);
  const dish = s.sql(`SELECT id FROM items WHERE shop_id=${kitchen}`)[0].id; assert.equal((await on('market').post('seller/item/show', { id: dish, show: false })).status, 403);
  await boss.post('team/shop', { id: shop, blocked: true, note: 'We need to talk.' }); assert.equal((await state('market')).status, 403);
  await boss.post('team/shop', { id: shop, blocked: false }); await boss.post('team/shop', { id: kitchen, blocked: false }); assert.equal((await state('food')).state.shop.name, 'Fola’s Pot');
});

test('the team sees one person with two shops', async () => {
  const all = (await boss.get('team/people')).people; assert.equal(all.filter((x) => x.email === 'fola@example.com').length, 1);
  assert.deepEqual(all.find((x) => x.email === 'fola@example.com').shops.map((x) => [x.name, x.side]), [['Fola Wears', 'market'], ['Fola’s Pot', 'food']]);
  await fola.post('help/send', { text: 'When am I paid?' }); const asks = (await boss.get('team/help')).asks; assert.deepEqual([asks.length, asks[0].shop], [1, 'Fola Wears and Fola’s Pot']);
});

test('deleting the account closes both', async () => {
  const ask = await fola.get('me/delete'); assert.equal(ask.status, 200); assert.match(JSON.stringify(ask), /Fola Wears and Fola’s Pot/);
  let r = await fola.post('me/delete', { password: pw }); assert.equal(r.status, 200, r.error); assert.equal(r.gone, false, 'the shop is still owed');
  assert.equal((await zee.get('front')).shops.length, 0);
  await fola.post('me/keep'); assert.equal((await zee.get('front')).shops.length, 2);
  const m = (await boss.get('team/state')).state.money.pay[0]; await boss.post('team/paid', { shop: m.id, sum: m.sum });
  r = await fola.post('me/delete', { password: pw }); assert.equal(r.gone, true, JSON.stringify(r));
  assert.equal((await zee.get('front')).shops.length, 0); assert.equal(Number(s.sql(`SELECT COUNT(*) n FROM shops WHERE bank IS NOT NULL OR name IN ('Fola Wears','Fola’s Pot')`)[0].n), 0);
});
