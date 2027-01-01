/** The app's side: buying, waiting for a shop, cancelling, the wallet, logging in with Google, and alerts. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const crypto = require('node:crypto');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const { person, png, serve } = require('./serve.cjs');

const pw = 'plenty good words', APP = { 'User-Agent': 'MaleteApp/1.0' }, HOUR = 36e5, DAY = 24 * HOUR;
let s, seller, kitchen, boss, ada, zee, bag, fridge, rice, shop, food, keys, certs;
const num = (id) => Number(String(id).replace(/\D/g, ''));
const codeIn = async (to, n = 0) => (await s.mailTo(to, 'is your Malete', n)).subject.replace(/\D/g, '');
const join = async (name, email, phone, app = false) => {
  const p = person(s.site, app ? APP : {}), n = s.mail().length;
  assert.equal((await p.post('signup', { name, email, phone, password: pw, agree: true, buyer: app })).sent, true);
  assert.equal((await p.post('signup/code', { email, code: await codeIn(email, n) })).who.user.email, email);
  return p;
};
const sweep = async () => { s.sql(`DELETE FROM limits WHERE until<=${Date.now() + 61000}`); await person(s.site).get('me'); await new Promise((r) => setTimeout(r, 150)); };
const mine = async (p = zee) => (await p.get('buyer/state')).mine;
const orderOf = async (id, p = zee) => (await mine(p)).orders.find((o) => o.id === id);
const sells = async (id, p = seller) => (await p.get('seller/state')).state.orders.find((o) => o.id === id);
const to = { name: 'Zainab Musa', phone: '0803 000 0077', place: 'Room 12, Unity Hostel' };
const part = (shop, item, more = {}) => ({ shop, way: 'delivery', lines: [{ item, label: '', qty: 1 }], ...more });
const give = (user, sum) => s.sql(`INSERT INTO wallet (user_id,sum,why,created) VALUES ((SELECT id FROM users WHERE email='${user}'),${sum},'For the test',${Date.now()})`);
/** Pays from the wallet, so the shop has it at once. */
const bought = async (item = bag, where = shop, way = 'delivery', total = way === 'delivery' ? 12400 : 11200) => {
  give('zee@example.com', total);
  const r = await zee.post('buy', { ...to, parts: [part(where, item, { way })], total, wallet: true });
  assert.equal(r.status, 200, r.error); return r.mine.orders[0].id;
};
const rings = async (p, after = 0) => p.get(`ring?after=${after}`);
/** The seller records it, and accepts it. */
const record = async (id) => seller.post('seller/order/film', { id, video: (await seller.video()).url });
const film = async (id) => { const r = await record(id); return r.error ? r : seller.post('seller/order/accept', { id }); };

before(async () => {
  keys = crypto.generateKeyPairSync('rsa', { modulusLength: 2048, publicKeyEncoding: { type: 'spki', format: 'pem' }, privateKeyEncoding: { type: 'pkcs8', format: 'pem' } });
  certs = http.createServer((q, r) => r.end(JSON.stringify({ k1: keys.publicKey }))); await new Promise((r) => certs.listen(8202, r));
  process.env.MALETE_GOOGLE = 'http://127.0.0.1:8202';
  s = await serve(path.join(__dirname, '../public'), 8201);
  boss = person(s.site); await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000001', password: pw });
  seller = await join('Fola Ade', 'fola@example.com', '08030000010', false); kitchen = await join('Bisi Ojo', 'bisi@example.com', '08030000020');

  await seller.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate', days: 'Every day', opens: '5 am', closes: '11 pm' });
  await kitchen.post('seller/shop', { agree: true, name: 'Mama Bisi', side: 'food', kind: 'Rice', area: 'Oke-Odo', days: 'Every day', opens: '5 am', closes: '11 pm' });
  await seller.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate', days: 'Every day', opens: '5 am', closes: '11 pm', pickup: true });
  await kitchen.post('seller/shop', { agree: true, name: 'Mama Bisi', side: 'food', kind: 'Rice', area: 'Oke-Odo', days: 'Every day', opens: '5 am', closes: '11 pm', pickup: true });
  const add = async (p, more) => { await p.post('seller/item', { kind: 'Bags', about: 'Strong canvas with a padded back.', used: false, sealed: false, large: false, price: 10000, was: 0, photos: [(await p.photo('photo', png(300, 300))).url], stock: [{ label: '', left: 40 }], sure: true, sureSize: true, ...more }); };
  await add(seller, { name: 'Canvas backpack' }); await add(seller, { name: 'Double-door fridge', kind: 'Home', large: true, price: 180000 });
  await add(kitchen, { name: 'Jollof rice', kind: 'Rice', price: 2500 });
  for (const q of (await boss.get('team/state')).state.items) await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  const f = await person(s.site).get('front');
  [bag, fridge, rice] = ['Canvas backpack', 'Double-door fridge', 'Jollof rice'].map((n) => f.items.find((i) => i.name === n).id);
  [shop, food] = ['Fola Wears', 'Mama Bisi'].map((n) => f.shops.find((x) => x.name === n).id);
  ada = await join('Ada Rider', 'ada@example.com', '08030000040');
  const pic = async (k) => (await ada.photo(k, png(300, 300))).url;
  await ada.post('driver/apply', { agree: true, vehicle: 'Motorbike', plate: 'abc 123', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: await pic('photo'), paper: await pic('private'), licence: await pic('private'), ride: await pic('private') });
  await boss.post('team/driver', { id: 1, do: 'approve' }); await boss.post('team/pay', { pay: 500 });
  // These three have the app too.
  s.sql('UPDATE sessions SET app=1');
});
after(() => { s?.stop(); certs?.close(); });

test('a buyer joins in the app with no phone number', async () => {
  zee = await join('Zainab Musa', 'zee@example.com', '', true);
  const m = await mine();
  assert.deepEqual([m.user.phone, m.wallet.sum, m.orders.length, m.agreed], ['', 0, 0, true]);
  assert.equal(Number(s.sql("SELECT app FROM sessions WHERE user_id=(SELECT id FROM users WHERE email='zee@example.com')")[0].app), 1);
  assert.equal((await person(s.site).get('buyer/state')).status, 401);
  // To sell or deliver, they need one.
  assert.ok((await zee.post('seller/shop', { agree: true, name: 'Zee Bags', kind: 'Bags', area: 'Oke-Odo' })).fields.phone);
});

test('anyone sees what’s on sale, with our part in the price', async () => {
  const p = person(s.site), r = await p.call('GET', 'api/front'), f = await r.json(), b = f.items.find((i) => i.id === bag);
  assert.deepEqual([b.price, b.large, b.shop, f.delivery, f.transfer, f.google], [11200, false, shop, 1200, false, null]);
  assert.deepEqual(f.shops.map((x) => x.side).sort(), ['food', 'market']);
  assert.ok(f.shops.every((x) => x.open)); assert.ok(!JSON.stringify(f).includes('08030000010'), 'no phone numbers');
  assert.equal((await p.call('GET', 'api/front', undefined, { 'If-None-Match': r.headers.get('etag') })).status, 304);
  await seller.post('seller/open', { open: false });
  assert.equal((await p.get('front')).shops.find((x) => x.id === shop).open, false);
  assert.match((await zee.post('buy', { ...to, parts: [part(shop, bag)], total: 12400 })).error, /^Fola Wears is closed for now\.$/);
  await seller.post('seller/open', { open: true });
});

test('paying by transfer: the shop hears about it once the team has the money', async () => {
  const buy = (more = {}) => zee.post('buy', { ...to, parts: [part(shop, bag), part(food, rice, { note: 'No pepper' })], total: 12400 + 3800, ...more });
  assert.match((await buy()).error, /can’t take transfers yet/);
  assert.equal((await boss.post('team/pay-bank', { bank: 'Zenith Bank', number: '123', holder: 'Malete' })).status, 422);
  await boss.post('team/pay-bank', { bank: 'Zenith Bank', number: '1234567890', holder: 'Malete Marketplace' });
  assert.deepEqual(Object.keys((await buy({ name: '', phone: '12', place: '' })).fields), ['name', 'phone', 'place']);
  assert.equal((await buy({ total: 1 })).status, 409, 'the price they saw');
  assert.match((await zee.post('buy', { ...to, parts: [part(shop, bag, { lines: [{ item: bag, label: '', qty: 41 }] })], total: 1 })).error, /sold out/);
  const n = s.mail().length, r = await buy();
  assert.deepEqual([r.payment.sum, r.payment.status, r.mine.orders.length, r.mine.bank.number, r.mine.user.phone], [16200, 'waiting', 2, '1234567890', '0803 000 0077']);
  assert.deepEqual(r.mine.orders.map((o) => [o.paid, o.code, o.canCancel]), [[false, '', false], [false, '', false]]);
  assert.equal((await seller.get('seller/state')).state.orders.length, 0, 'the shop sees nothing yet');
  assert.equal((await seller.get('seller/state')).state.items.find((i) => i.id === String(bag)).stock[0].left, 39, 'but it’s kept for them');
  assert.ok((await zee.post('buy/sent', { payment: r.payment.id, sender: '' })).fields.sender);
  await zee.post('buy/sent', { payment: r.payment.id, sender: 'Zainab A Musa' });
  await s.mailTo('team@example.com', '₦16,200', n);
  const w = (await boss.get('team/state')).state.money.pays[0];
  assert.deepEqual([w.sum, w.sender, w.status, w.ref], [16200, 'Zainab A Musa', 'said', r.payment.ref]);
  assert.equal((await seller.post('team/payment', { id: w.id, do: 'here' })).status, 401);
  await boss.post('team/payment', { id: w.id, do: 'here' });
  assert.equal((await boss.post('team/payment', { id: w.id, do: 'here' })).status, 409, 'only once');
  const o = (await seller.get('seller/state')).state.orders[0];
  assert.deepEqual([o.paid, o.stage, o.accepted, o.buyer], [true, 0, 0, 'Zainab Musa']);
  assert.ok(Math.abs(o.answerBy - Date.now() - HOUR) < 60000);
  assert.equal((await kitchen.get('seller/state')).state.orders[0].note, 'No pepper');
  assert.equal((await mine()).orders[0].code.length, 4);
});

test('a transfer that never comes gives everything back', async () => {
  give('zee@example.com', 2000);
  const r = await zee.post('buy', { ...to, parts: [part(shop, bag)], total: 12400, wallet: true });
  assert.deepEqual([r.payment.sum, r.payment.wallet, r.mine.wallet.sum], [10400, 2000, 0], 'the wallet first, then a transfer for the rest');
  s.sql(`UPDATE payments SET created=${Date.now() - 2 * HOUR} WHERE id=${r.payment.id}`);
  await sweep();
  let m = await mine();
  assert.deepEqual([m.wallet.sum, m.payments.length, m.orders.some((o) => o.id === r.payment.ref)], [2000, 0, false]);
  assert.equal((await zee.post('buy/sent', { payment: r.payment.id, sender: 'Zainab' })).status, 409);
  // It came after all. The order is gone, so the money goes to the wallet.
  await boss.post('team/payment', { id: r.payment.id, do: 'here' });
  assert.equal((await boss.post('team/payment', { id: r.payment.id, do: 'here' })).status, 409);
  assert.equal((await mine()).wallet.sum, 12400);
  // They changed their mind before paying.
  const b = await zee.post('buy', { ...to, parts: [part(shop, bag, { lines: [{ item: bag, label: '', qty: 2 }] })], total: 23600, wallet: true });
  assert.equal(b.mine.wallet.sum, 0);
  m = (await zee.post('buy/off', { payment: b.payment.id })).mine;
  assert.deepEqual([m.wallet.sum, m.payments.length], [12400, 0]);
  s.sql('DELETE FROM wallet');
});

test('nobody can spend the same money twice', async () => {
  give('zee@example.com', 12400);
  const buy = () => zee.post('buy', { ...to, parts: [part(shop, bag)], total: 12400, wallet: true });
  const both = await Promise.all([buy(), buy(), buy()]);
  assert.deepEqual(both.map((r) => r.payment.status).sort(), ['paid', 'waiting', 'waiting']);
  assert.equal((await mine()).wallet.sum, 0);
  for (const r of both.filter((x) => x.payment.status === 'waiting')) await zee.post('buy/off', { payment: r.payment.id });
  assert.equal((await mine()).wallet.sum, 0);
});

test('a shop that doesn’t answer in an hour loses the order, and the money is in the wallet', async () => {
  for (const [item, where, total, p] of [[bag, shop, 12400, seller], [rice, food, 3800, kitchen]]) {
    s.sql('DELETE FROM wallet');
    const id = await bought(item, where, 'delivery', total), last = (await rings(zee)).last;
    s.sql(`UPDATE orders SET answer_by=${Date.now() + 10 * 6e4} WHERE id=${num(id)}`);
    await sweep(); await sweep();
    const hurry = (await rings(p, 1)).bells.filter((b) => b.kind === 'hurry' && b.order === num(id));
    assert.equal(hurry.length, 1, 'told once that time is running out');
    s.sql(`UPDATE orders SET answer_by=1 WHERE id=${num(id)}`);
    assert.equal((await p.post('seller/order/accept', { id })).status, 409, 'too late');
    const o = await orderOf(id), m = await mine();
    assert.match(o.cancelled, /didn’t answer in time/);
    assert.deepEqual([o.back, m.wallet.sum], [total, total]);
    const b = (await rings(zee, last)).bells.at(-1);
    assert.deepEqual([b.kind, b.title], ['problem', 'Your order was cancelled']); assert.match(b.body, /is in your wallet/);
    assert.match((await s.mailTo('zee@example.com', id)).words, /in your wallet/);
  }
  const id = await bought(); s.sql(`UPDATE orders SET answer_by=1 WHERE id=${num(id)}`); await sweep();
  assert.ok((await orderOf(id)).cancelled, 'the clock does it without anyone asking');
});

test('a seller can say how many days it takes, and the buyer waits or cancels', async () => {
  s.sql("UPDATE orders SET cancelled='Before' WHERE stage<3 AND cancelled=''"); assert.equal((await rings(zee)).duty, 'none');
  const id = await bought(), last = (await rings(zee)).last;
  assert.deepEqual([(await rings(zee)).duty, (await rings(seller)).duty], ['buyer', 'seller'], 'their phones listen with the app closed');
  for (const days of [0, 8]) assert.equal((await seller.post('seller/order/days', { id, days })).status, 400);
  await seller.post('seller/order/days', { id, days: 3 });
  let o = await orderOf(id);
  const day = new Date(Date.now() + 3 * DAY).toLocaleDateString('en-GB', { timeZone: 'Africa/Lagos', day: 'numeric' });
  assert.equal(new Date(o.waitDay).toLocaleDateString('en-GB', { timeZone: 'Africa/Lagos', day: 'numeric' }), day);
  assert.deepEqual([o.waitOk, o.canCancel, o.answerBy - o.waitDay], [false, true, DAY]);
  assert.equal((await rings(zee)).duty, 'none', 'nothing happens for days');
  assert.equal((await rings(zee, last)).bells.at(-1).title, 'Your order will be ready in 3 days');
  assert.equal((await zee.post('buy/wait', { id })).mine.orders[0].waitOk, true);
  assert.equal((await rings(seller, 1)).bells.at(-1).title, 'Zainab Musa will wait');
  // An hour later nothing has happened to it.
  await sweep(); assert.equal((await orderOf(id)).cancelled, null);
  // The day comes. They need longer, so the buyer is asked again.
  s.sql(`UPDATE orders SET wait_day=${Date.now() - 9 * HOUR}, answer_by=${Date.now() + 15 * HOUR} WHERE id=${num(id)}`);
  await sweep(); await sweep();
  assert.equal((await rings(seller, 1)).bells.filter((b) => b.title === `Do you have ${id} now?`).length, 1);
  await seller.post('seller/order/days', { id, days: 1 });
  o = await orderOf(id); assert.deepEqual([o.waitOk, o.canCancel], [false, true]);
  // The seller has it early.
  await film(id);
  o = await orderOf(id); assert.deepEqual([o.accepted > 0, o.canCancel], [true, false]); assert.equal((await rings(zee)).duty, 'buyer');
  // A day that passes without an answer ends it too.
  const b = await bought(); await seller.post('seller/order/days', { id: b, days: 1 });
  s.sql(`UPDATE orders SET answer_by=1 WHERE id=${num(b)}`); await sweep();
  assert.match((await orderOf(b)).cancelled, /on the day they said/);
});

test('a buyer can cancel until the shop accepts, and never after', async () => {
  for (const wait of [false, true]) {
    s.sql('DELETE FROM wallet'); const id = await bought(); if (wait) await seller.post('seller/order/days', { id, days: 2 });
    const m = (await zee.post('buy/cancel', { id })).mine, o = m.orders.find((x) => x.id === id);
    assert.deepEqual([o.cancelled, o.back, m.wallet.sum], ['The buyer cancelled it.', 12400, 12400]);
    assert.equal((await rings(seller, 1)).bells.at(-1).kind, 'problem');
    assert.equal((await zee.post('buy/cancel', { id })).status, 409); assert.equal((await mine()).wallet.sum, 12400, 'paid back once');
    assert.equal((await seller.post('seller/order/accept', { id })).status, 409);
  }
  for (const [item, where, p, total] of [[bag, shop, seller, 12400], [rice, food, kitchen, 4000]]) {
    const id = await bought(item, where, 'delivery', total); if (item === bag) await record(id); await p.post('seller/order/accept', { id });
    assert.equal((await orderOf(id)).canCancel, false);
    const r = await zee.post('buy/cancel', { id }); assert.equal(r.status, 409); assert.match(r.error, /accepted/);
  }
  // Both at the same moment: one of them wins, and the money is right either way.
  for (let i = 0; i < 5; i += 1) {
    s.sql('DELETE FROM wallet'); const id = await bought(); await record(id);
    const [c, a] = await Promise.all([zee.post('buy/cancel', { id }), seller.post('seller/order/accept', { id })]), o = await orderOf(id);
    assert.deepEqual([c.status, a.status].sort(), [200, 409]);
    assert.equal(Boolean(o.cancelled), c.status === 200); assert.equal((await mine()).wallet.sum, c.status === 200 ? 12400 : 0);
  }
});

test('every biker’s phone rings, and stops when one of them takes it', async () => {
  await ada.post('driver/duty', { on: true }); assert.equal((await rings(ada)).duty, 'biker');
  s.sql("UPDATE orders SET cancelled='Before' WHERE stage<3 AND cancelled=''");
  const id = await bought(), order = num(id);
  const r = await rings(seller, 1), b = r.bells.at(-1);
  assert.deepEqual([b.kind, b.title, b.order, r.ringing], ['market', 'New order', order, [order]]);
  assert.deepEqual((await rings(ada)).ringing, [], 'nothing to collect yet');
  assert.deepEqual((await film(id)).state.orders[0].stage, 1);
  assert.deepEqual((await rings(seller, 1)).ringing, []);
  const p = await rings(ada, 1);
  assert.deepEqual([p.bells.at(-1).kind, p.bells.at(-1).title, p.ringing, p.every], ['pickup', 'New order for pickup', [order], 8]);
  await ada.post('driver/take', { id });
  assert.deepEqual((await rings(ada, 1)).ringing, []);
  assert.equal((await orderOf(id)).driver.name, 'Ada Rider');
  await ada.post('driver/here', { id }); await ada.post('driver/here', { id });
  assert.equal((await rings(seller, 1)).bells.filter((x) => x.kind === 'door').length, 1, 'said once');
  await ada.post('driver/collect', { id });
  assert.equal((await ada.post('driver/here', { id, door: true })).state.mine[0].here, true);
  const door = (await rings(zee, 1)).bells.at(-1); assert.deepEqual([door.kind, door.title], ['door', 'Ada is at your door']);
  const done = await ada.post('driver/done', { id, code: (await orderOf(id)).code });
  assert.equal(done.state.past[0].id, id);
  const o = await orderOf(id); assert.deepEqual([o.stage, o.canCancel], [3, false]);
  // Then they can rate it, or say what's wrong.
  assert.equal((await zee.post('buy/rate', { id, stars: 6 })).status, 422);
  assert.equal((await zee.post('buy/rate', { id, stars: 4, words: 'Strong bag. Pay me on 0123456789 12' })).mine.orders.find((x) => x.id === id).stars, 4);
  const f = await person(s.site).get('front'); assert.deepEqual([f.items.find((i) => i.id === bag).rating, f.shops.find((x) => x.id === shop).count], [4, 1]);
  const seen = (await person(s.site).get(`reviews?item=${bag}`)).reviews[0]; assert.equal(seen.name, 'Zainab'); assert.ok(!/0123/.test(seen.words));
  assert.equal((await zee.post('buy/report', { id, what: 'The zip is broken' })).mine.orders.find((x) => x.id === id).report, 'The zip is broken');
  await zee.post('bells/read', { last: 1e9 }); assert.ok((await mine()).bells.every((x) => x.seen));
});

test('buyers and shops talk, and account numbers stay hidden', async () => {
  const c = (await zee.post('buyer/chat', { shop, item: bag })).chat;
  assert.equal((await zee.post('buyer/chat', { shop })).chat, c, 'one conversation with a shop');
  const sent = await zee.post('buyer/chat/send', { id: c, text: 'Is it waterproof? 0123456789' });
  assert.equal(sent.hid, true);
  const b = (await rings(seller, 1)).bells.at(-1); assert.deepEqual([b.kind, b.title, b.url], ['message', 'Zainab', `/chats/${c}`]);
  assert.equal((await seller.get('seller/state')).state.chats.find((x) => x.id === c).unread, 1);
  await seller.post('seller/chat/send', { id: c, text: 'Yes, it is.' });
  let chat = (await mine()).chats.find((x) => x.id === c);
  assert.deepEqual([chat.unread, chat.messages.at(-1).me, chat.messages.at(-1).text], [1, false, 'Yes, it is.']);
  chat = (await zee.post('buyer/chat/read', { id: c })).mine.chats.find((x) => x.id === c); assert.equal(chat.unread, 0);
  assert.equal((await kitchen.post('buyer/chat/send', { id: c, text: 'Hello' })).status, 404);
});

test('money in the wallet can go to a bank', async () => {
  s.sql('DELETE FROM wallet'); give('zee@example.com', 5000);
  const ask = (more = {}) => zee.post('wallet/cashout', { sum: 3000, bank: 'GTBank', number: '0123456789', holder: 'Zainab Musa', ...more });
  assert.ok((await ask({ sum: 6000 })).fields.sum); assert.ok((await ask({ number: '12' })).fields.number); assert.ok((await zee.post('wallet/cashout', { sum: 3000 })).fields.bank);
  assert.equal((await ask()).mine.wallet.sum, 2000); assert.ok((await ask()).fields.sum);
  const q = (await boss.get('team/state')).state.money; assert.deepEqual([q.cashouts[0].sum, q.wallets], [3000, 2000]);
  assert.equal((await boss.post('team/cashout', { id: q.cashouts[0].id, do: 'back', note: '' })).status, 422);
  await boss.post('team/cashout', { id: q.cashouts[0].id, do: 'back', note: 'The bank said the name is different.' });
  assert.equal((await mine()).wallet.sum, 5000);
  const id = (await ask({ sum: 5000 })).mine.wallet.cashouts[0].id;
  await boss.post('team/cashout', { id, do: 'sent' }); assert.equal((await boss.post('team/cashout', { id, do: 'back', note: 'Again, please' })).status, 409);
  const w = (await mine()).wallet; assert.deepEqual([w.sum, w.cashouts[0].status], [0, 'sent']);
});

test('Google logs people in, and only Google can say who they are', async () => {
  const jwt = (say, key = keys.privateKey) => {
    const e = (o) => Buffer.from(JSON.stringify(o)).toString('base64url'), body = `${e({ alg: 'RS256', kid: 'k1' })}.${e({ iss: 'https://accounts.google.com', aud: 'our.apps.googleusercontent.com', exp: Date.now() / 1000 + 900, email_verified: true, ...say })}`;
    return `${body}.${crypto.sign('RSA-SHA256', Buffer.from(body), key).toString('base64url')}`;
  };
  const p = person(s.site, APP), g = (say, key) => p.post('google', { token: jwt(say, key) }), kemi = { sub: '111', email: 'Kemi@example.com', name: 'Kemi Bello' };
  assert.match((await g(kemi)).error, /isn’t set up/);
  assert.equal((await boss.post('team/google', { client: 'wrong' })).status, 422);
  await boss.post('team/google', { client: 'our.apps.googleusercontent.com' });
  assert.equal((await person(s.site).get('front')).google, 'our.apps.googleusercontent.com');
  const other = crypto.generateKeyPairSync('rsa', { modulusLength: 2048, publicKeyEncoding: { type: 'spki', format: 'pem' }, privateKeyEncoding: { type: 'pkcs8', format: 'pem' } });
  for (const [say, key] of [[kemi, other.privateKey], [{ ...kemi, aud: 'theirs' }], [{ ...kemi, exp: 1 }], [{ ...kemi, iss: 'https://evil.example' }], [{ ...kemi, email_verified: false }]]) assert.equal((await g(say, key)).status, 400);
  const first = await g(kemi); assert.deepEqual([first.new, first.who.user.name, first.who.user.phone, first.who.agreed], [true, 'Kemi Bello', '', true]);
  assert.equal((await g(kemi)).new, false);
  // The same person who joined with a password keeps their account.
  assert.equal((await g({ sub: '222', email: 'zee@example.com', name: 'Z' })).who.user.name, 'Zainab Musa');
  assert.equal((await zee.get('me')).who.user.name, 'Zainab Musa');
  // Someone typed Tunde's address before Tunde came. Their password stops working.
  s.sql(`INSERT INTO users (name,email,pass,created) VALUES ('Not Tunde','tunde@example.com','${execFileSync('php', ['-r', `echo password_hash('${pw}', PASSWORD_DEFAULT);`])}',1)`);
  await g({ sub: '333', email: 'tunde@example.com', name: 'Tunde' });
  assert.equal((await person(s.site).post('login', { login: 'tunde@example.com', password: pw })).status, 422);
});

test('someone can change their details, and close their account', async () => {
  assert.ok((await zee.post('me/edit', { name: 'Zee', phone: '08030000010' })).fields.phone, 'that’s Fola’s number');
  assert.equal((await zee.post('me/edit', { name: 'Zee Musa', phone: '08030000078' })).who.user.phone, '0803 000 0078');
  s.sql("UPDATE sessions SET by_code=0"); s.sql('DELETE FROM wallet'); s.sql("DELETE FROM cashouts");
  give('zee@example.com', 100); s.sql("UPDATE orders SET report='' WHERE stage=3");
  s.sql("UPDATE orders SET cancelled='Before' WHERE stage<3 AND cancelled=''");
  assert.match((await zee.post('me/delete', { password: pw })).error, /₦100 in your wallet/); s.sql('DELETE FROM wallet');
  assert.ok((await zee.post('me/delete')).fields.pw); assert.ok((await zee.post('me/delete', { password: 'something else' })).fields.pw);
  assert.equal((await zee.post('me/delete', { password: pw })).gone, true);
  assert.equal((await zee.get('buyer/state')).status, 401);
  assert.equal(s.sql("SELECT COUNT(*) n FROM users WHERE email='zee@example.com' OR phone='08030000078'")[0].n, 0);
});
