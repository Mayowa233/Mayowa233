const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { mp4, person, png, serve } = require('./serve.cjs');

let s, seller, item, boss, ada, bayo, zee;
const pw = 'plenty good words';
before(async () => { s = await serve(path.join(__dirname, '../public'), 8191); });
after(() => s?.stop());

const codeIn = async (to, n = 0) => (await s.mailTo(to, 'is your Malete', n)).subject.replace(/\D/g, '');
const join = async (name, email, phone) => {
  const p = person(s.site), n = s.mail().length;
  assert.deepEqual(await p.post('signup', { name, email, phone, password: pw, agree: true }), { status: 200, sent: true });
  const r = await p.post('signup/code', { email, code: await codeIn(email, n) });
  assert.equal(r.who.user.email, email);
  return p;
};
const newItem = async (p, more = {}) => ({ name: 'Canvas backpack', kind: 'Bags', about: 'Strong canvas with a padded back and two pockets.', used: false, sealed: false, price: 9500, was: 0, photos: [(await p.photo()).url], stock: [{ label: '', left: 5 }], ...more });
/** The latest order, after someone on the team makes a test one. */
const order = async (way = 'delivery') => { await boss.post('team/test-order', { item: item.id, way }); return (await boss.get('team/state')).state.orders[0]; };
/** The seller records it, and accepts it. */
const film = async (id) => { const r = await seller.post('seller/order/film', { id, video: (await seller.video()).url }); return r.error ? r : seller.post('seller/order/accept', { id }); };
const num = (id) => Number(id.replace(/\D/g, ''));
const find = async (id, p = seller) => (await p.get(p === boss ? 'team/state' : 'seller/state')).state.orders.find((o) => o.id === id);
/** Runs the once-a-minute check now. */
const sweep = async () => { s.sql("DELETE FROM limits WHERE until<=" + (Date.now() + 61000)); await person(s.site).get('me'); };
const files = (p, url) => p.call('GET', url.slice(1)).then((x) => x.status);
const papers = async (p) => ({ agree: true, vehicle: 'Motorbike', plate: 'abc 123 xy', area: 'Malete and the campus', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: (await p.photo()).url, paper: (await p.photo('private')).url, licence: (await p.photo('private')).url, ride: (await p.photo('private')).url });

test('an answer that was cut halfway is said again, to the same person only', async () => {
  const p = person(s.site), once = { 'X-Once': 'a1'.repeat(16) }, say = (who, at, body) => who.call('POST', `api/${at}`, JSON.stringify(body), { 'Content-Type': 'application/json', ...once }).then(async (r) => ({ status: r.status, ...(await r.json()) }));
  await p.post('signup', { name: 'Cut Off', email: 'cut@example.com', phone: '08030000077', password: pw, agree: true });
  const code = { email: 'cut@example.com', code: await codeIn('cut@example.com') };
  const first = await say(p, 'signup/code', code); assert.equal(first.status, 200);
  // Their pass arrived and the rest didn't, so the same is asked again by someone who is in.
  assert.deepEqual((await say(p, 'signup/code', code)).who, first.who);
  const other = person(s.site); await other.post('signup', { name: 'Other One', email: 'other1@example.com', phone: '08030000078', password: pw, agree: true });
  await other.post('signup/code', { email: 'other1@example.com', code: await codeIn('other1@example.com') });
  assert.equal((await say(other, 'signup/code', code)).status, 400);
  // The page was closed while they read the email, so the code is asked for with only the email.
  const q = person(s.site); assert.equal((await q.post('signup/again', { email: 'nobody@example.com' })).status, 410);
  await q.post('signup', { name: 'Page Closed', email: 'closed@example.com', phone: '08030000079', password: pw, agree: true });
  const n = s.mail().length; assert.equal((await q.post('signup/again', { email: 'Closed@example.com' })).sent, true);
  assert.equal((await q.post('signup/code', { email: 'closed@example.com', code: (await s.mailTo('closed@example.com', 'is your Malete', n)).subject.replace(/\D/g, '') })).who.user.name, 'Page Closed');
  assert.equal((await person(s.site).post('login', { login: 'closed@example.com', password: pw })).status, 200);
});

test('signing up needs real details and the emailed code', async () => {
  const p = person(s.site);
  const bad = await p.post('signup', { name: 'A', email: 'nope', phone: '123', password: '11111111' });
  assert.equal(bad.status, 422);
  assert.deepEqual(Object.keys(bad.fields), ['name', 'email', 'phone', 'pw', 'agree']);
  await p.post('signup', { name: 'Fola Ade', email: 'Fola@Example.com', phone: '+234 803 000 0010', password: pw, agree: true });
  const right = await codeIn('fola@example.com');
  assert.equal((await p.post('signup/code', { email: 'fola@example.com', code: right === '111111' ? '222222' : '111111' })).status, 422);
  assert.equal((await p.get('me')).who, null);
  const ok = await p.post('signup/code', { email: 'fola@example.com', code: right });
  assert.deepEqual(ok.who, { user: { name: 'Fola Ade', email: 'fola@example.com', phone: '0803 000 0010' }, shop: false, shops: [], paused: [], driver: null, agreed: true, news: true, password: true, closing: 0, help: 0 });
  assert.equal((await p.post('signup/code', { email: 'fola@example.com', code: right })).status, 400, 'a code works once');
  const again = await person(s.site).post('signup', { name: 'Someone', email: 'fola@example.com', phone: '08030000010', password: pw, agree: true });
  assert.deepEqual(Object.keys(again.fields), ['email', 'phone']);
  seller = p;
});

test('logging in works with email, number or a code, and stops guessing', async () => {
  for (const login of ['fola@example.com', '0803 000 0010']) assert.equal((await person(s.site).post('login', { login, password: pw })).who.user.name, 'Fola Ade');
  const p = person(s.site), n = s.mail().length;
  assert.equal((await p.post('login/send', { email: 'fola@example.com' })).sent, true);
  assert.equal((await p.post('login/code', { email: 'fola@example.com', code: await codeIn('fola@example.com', n) })).who.user.name, 'Fola Ade');
  assert.equal((await p.post('login/send', { email: 'nobody@example.com' })).sent, true, 'does not say who has an account');
  let last;
  for (let i = 0; i < 11; i += 1) last = await person(s.site).post('login', { login: 'guess@example.com', password: `wrong${i}` });
  assert.equal(last.status, 429);
  // Six wrong codes, and even the right one stops working.
  const m = s.mail().length;
  await p.post('login/send', { email: 'fola@example.com' });
  const right = await codeIn('fola@example.com', m);
  for (let i = 0; i < 6; i += 1) await p.post('login/code', { email: 'fola@example.com', code: right === '000000' ? '000001' : '000000' });
  assert.equal((await p.post('login/code', { email: 'fola@example.com', code: right })).status, 400);
});

test('other websites and strangers can’t act for a seller', async () => {
  assert.equal((await fetch(`${s.site}/api/logout`, { method: 'POST', headers: { cookie: seller.cookie } })).status, 403);
  const p = person(s.site);
  for (const at of ['seller/state', 'driver/state', 'team/state']) assert.equal((await p.get(at)).status, 401);
  assert.equal((await seller.get('team/state')).status, 401);
  assert.equal((await seller.post('team/pay', { pay: 1 })).status, 401);
  assert.equal((await seller.post('team/join', { key: 'guess' })).status, 400);
  assert.equal((await fetch(`${s.site}/api/lib.php`)).status, 404);
});

test('a shop opens straight away', async () => {
  assert.equal((await seller.get('seller/state')).status, 409);
  assert.deepEqual(Object.keys((await seller.post('seller/shop', { agree: true, name: '', area: '' })).fields), ['name', 'area']);
  const r = await seller.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate' });
  assert.equal(r.state.shop.name, 'Fola Wears');
  await s.mailTo('fola@example.com', 'Fola Wears is open');
});

test('the first person on the team uses the setup link, once', async () => {
  boss = person(s.site);
  const r = await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: pw });
  assert.equal(r.who.team, true);
  assert.equal((await person(s.site).post('team/join', { key: 'first-key', name: 'Late Comer', email: 'late@example.com', phone: '08030000021', password: pw })).status, 400);
  assert.equal((await boss.get('team/state')).status, 200);
});

test('files are checked, and private ones stay private', async () => {
  assert.equal((await seller.photo('photo', Buffer.from('<?php echo 1;'))).status, 400);
  assert.equal((await seller.video(Buffer.alloc(5000, 65))).status, 400);
  assert.equal((await seller.post('upload/video', { size: 999999999 })).status, 400);
  const pub = await seller.photo(), id = await seller.photo('private'), v = await seller.video();
  const r = await fetch(s.site + pub.url);
  assert.equal(r.headers.get('content-type'), 'image/jpeg');
  assert.match(r.headers.get('cache-control'), /immutable/);
  assert.equal((await fetch(s.site + pub.url.replace('.jpg', '-s.jpg'))).status, 200);
  for (const u of [id.url, v.url]) {
    assert.equal((await fetch(s.site + u)).status, 404);
    assert.equal((await seller.call('GET', u.slice(1))).status, 200);
    assert.equal((await boss.call('GET', u.slice(1))).status, 200);
  }
  const part = await seller.call('GET', v.url.slice(1), undefined, { Range: 'bytes=0-99' });
  assert.equal(part.status, 206);
  assert.equal(part.headers.get('content-range'), 'bytes 0-99/100000');
  assert.equal((await part.arrayBuffer()).byteLength, 100);
});

test('a video that stops halfway carries on from where it was', async () => {
  const b = mp4(90000), u = await seller.post('upload/video', { size: b.length });
  const piece = async (at, bytes) => (await seller.call('POST', `api/upload/piece?id=${u.id}&at=${at}`, bytes)).json();
  assert.equal((await piece(0, b.subarray(0, 40000))).has, 40000);
  assert.equal((await piece(0, b.subarray(0, 40000))).has, 40000, 'the same piece twice is not added twice');
  const last = await piece(40000, b.subarray(40000));
  assert.match(last.url, /^\/private\//);
  assert.deepEqual(await piece(40000, b.subarray(40000)), last, 'the answer to the last piece got lost, so it’s said again');
  const other = person(s.site);
  assert.equal((await (await other.call('POST', `api/upload/piece?id=${u.id}&at=0`, b)).json()).url, undefined);
});

test('an item needs a photo, a name, a price and a few words', async () => {
  const good = await newItem(seller);
  const empty = await seller.post('seller/item', { name: 'x' });
  assert.deepEqual(Object.keys(empty.fields), ['photos', 'name', 'kind', 'about', 'used', 'price']);
  const other = await join('Other Seller', 'other@example.com', '08030000030');
  await other.post('seller/shop', { agree: true, name: 'Other Shop', kind: 'Bags', area: 'Main road' });
  assert.ok((await other.post('seller/item', { ...good })).fields.photos, 'someone else’s photos are refused');
  const r = await seller.post('seller/item', good);
  assert.equal(r.how, 'checking');
  item = r.state.items[0];
  assert.equal(item.status, 'checking');
  assert.equal((await other.post('seller/item', { ...good, id: item.id })).status, 404);
  assert.equal((await seller.post('seller/item/show', { id: item.id, show: true })).status, 400, 'can’t put itself on sale');
  await s.mailTo('team@example.com', 'Canvas backpack');
});

test('the team sends an item back, then approves it', async () => {
  let q = (await boss.get('team/state')).state.items[0];
  assert.equal((await boss.post('team/item', { id: q.id, sent: q.sent, do: 'fix' })).status, 422, 'a reason is needed');
  await boss.post('team/item', { id: q.id, sent: q.sent, do: 'fix', note: 'The photos are too dark.' });
  await s.mailTo('fola@example.com', 'too dark');
  let i = (await seller.get('seller/state')).state.items[0];
  assert.equal(i.status, 'fix');
  const again = await newItem(seller, { id: i.id });
  await seller.post('seller/item', again);
  assert.equal((await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' })).status, 409, 'an old page can’t approve something new');
  q = (await boss.get('team/state')).state.items[0];
  await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  await s.mailTo('fola@example.com', 'Canvas backpack is live');
  i = (await seller.get('seller/state')).state.items[0];
  assert.equal(i.status, 'live');
  assert.equal((await seller.post('seller/item', { ...i, price: 9000 })).how, 'saved', 'a new price needs no check');
  assert.ok((await seller.post('seller/item', { ...i, photos: [...i.photos, (await seller.photo()).url] })).how === 'checking', 'new photos are checked');
  await seller.post('seller/item', i);
  assert.equal((await seller.post('seller/item', { ...i, about: 'Something else entirely, longer than before.' })).how, 'checking');
  q = (await boss.get('team/state')).state.items[0];
  await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
});

test('drivers send their papers, and only approved ones see deliveries', async () => {
  ada = await join('Ada Rider', 'ada@example.com', '08030000040');
  bayo = await join('Bayo Rider', 'bayo@example.com', '08030000050');
  assert.equal((await ada.get('driver/state')).state.driver, null);
  const none = await ada.post('driver/apply', { vehicle: 'Motorbike' });
  assert.deepEqual(Object.keys(none.fields), ['plate', 'area', 'face', 'idKind', 'paper', 'licence', 'ride', 'backer', 'backerPhone']);
  // Everything filled in, but no yes to the biker's terms.
  const quiet = await ada.post('driver/apply', { ...await papers(ada), agree: undefined });
  assert.equal(quiet.status, 422); assert.deepEqual(Object.keys(quiet.fields), ['agree']); assert.equal((await ada.get('driver/state')).state.driver, null);
  for (const p of [ada, bayo]) assert.equal((await p.post('driver/apply', await papers(p))).state.driver.status, 'waiting');
  assert.equal((await ada.post('driver/duty', { on: true })).status, 403);
  const d = (await boss.get('team/state')).state.drivers;
  assert.equal(d[0].plate, 'ABC 123 XY');
  await boss.post('team/driver', { id: d[0].id, do: 'fix', note: 'Your ID is blurred.' });
  await s.mailTo('ada@example.com', 'blurred');
  await ada.post('driver/apply', await papers(ada));
  for (const x of d) await boss.post('team/driver', { id: x.id, do: 'approve' });
  await s.mailTo('bayo@example.com', 'You can start delivering');
  assert.equal((await ada.post('driver/duty', { on: true })).state.driver.duty, true);
  await bayo.post('driver/duty', { on: true });
});

test('a paid order is recorded, accepted, collected, checked by the buyer and delivered', async () => {
  await boss.post('team/pay', { pay: 400 });
  const o = await order(), n = s.mail().length;
  assert.ok(o.test);
  assert.match((await s.mailTo('fola@example.com', 'New order')).words, /Record it and accept within 1 hour/);
  assert.equal((await find(o.id)).accepted, 0);
  assert.match((await seller.post('seller/order/accept', { id: o.id })).error, /Record the item first/);
  assert.equal((await find(o.id)).code, undefined, 'the seller never sees the buyer’s code');
  assert.ok((await seller.post('seller/order/film', { id: o.id })).fields.video, 'a video is needed');
  const early = (await seller.video()).url;
  s.sql(`UPDATE files SET created=1 WHERE id='${early.split('/').at(-1)}'`);
  assert.ok((await seller.post('seller/order/film', { id: o.id, video: early })).fields.video, 'an old video can’t be used');
  assert.equal((await ada.get('driver/state')).state.free.length, 0);
  const first = (await seller.video()).url, video = (await seller.video()).url;
  await seller.post('seller/order/film', { id: o.id, video: first });
  let mine = (await seller.post('seller/order/film', { id: o.id, video })).state.orders[0];
  assert.deepEqual([mine.stage, mine.accepted, mine.video, mine.checking, mine.score], [0, 0, video, false, null], 'recorded again, and nobody is told yet');
  assert.deepEqual([(await ada.get('driver/state')).state.free.length, await files(ada, video), s.mail().slice(n).filter((m) => m.to === 'ada@example.com').length], [0, 404, 0]);
  const sent = (await seller.post('seller/order/accept', { id: o.id })).state.orders[0];
  assert.equal(sent.stage, 1);
  assert.equal((await seller.post('seller/order/accept', { id: o.id })).status, 409, 'once');
  assert.ok((await seller.post('seller/order/film', { id: o.id, video: sent.video })).status >= 400, 'only once');
  await s.mailTo('ada@example.com', 'Fola Wears to Test address', n);
  await s.mailTo('bayo@example.com', 'Fola Wears to Test address', n);
  const free = (await ada.get('driver/state')).state.free[0];
  assert.equal(free.pay, 400);
  for (const k of ['buyer', 'buyerPhone', 'shopPhone', 'note']) assert.equal(free[k], undefined, `${k} waits until it is accepted`);
  assert.deepEqual([free.video, free.score, free.lines.length], [video, null, 1]);
  assert.equal(await files(ada, video), 200, 'a biker watches it before accepting');
  assert.equal(await files(ada, first), 404, 'only the one that was sent');
  await bayo.post('driver/duty', { on: false }); assert.equal(await files(bayo, video), 404, 'not while they’re off'); await bayo.post('driver/duty', { on: true });
  assert.equal(await files(person(s.site), video), 404);
  // Both press Accept at the same moment.
  const both = await Promise.all([ada.post('driver/take', { id: o.id }), bayo.post('driver/take', { id: o.id })]);
  assert.deepEqual(both.map((r) => r.status).sort(), [200, 409]);
  const [won, lost] = both[0].status === 200 ? [ada, bayo] : [bayo, ada];
  assert.equal((await won.get('driver/state')).state.mine[0].video, sent.video);
  assert.deepEqual([await files(won, sent.video), await files(lost, sent.video)], [200, 404], 'only the biker collecting it can watch');
  assert.equal((await lost.post('driver/collect', { id: o.id })).status, 409);
  assert.equal((await won.post('driver/done', { id: o.id, code: o.code })).status, 409, 'not before it was collected');
  assert.equal((await won.post('driver/collect', { id: o.id })).state.mine[0].stage, 2);
  assert.equal((await seller.post('seller/order/hand', { id: o.id, code: o.code })).status, 400, 'only the biker can finish a delivery');
  assert.equal((await seller.post('seller/order/cancel', { id: o.id, why: 'It’s sold out' })).status, 400, 'too late to cancel');
  assert.ok((await won.post('driver/done', { id: o.id, code: o.code === '0000' ? '0001' : '0000' })).fields.code);
  const end = (await won.post('driver/done', { id: o.id, code: o.code })).state;
  assert.equal(end.mine.length, 0);
  assert.equal(end.past[0].id, o.id);
  assert.equal(await files(won, sent.video), 404, 'the video closes when the job is done');
  const st = (await seller.get('seller/state')).state;
  assert.equal(st.orders[0].stage, 3);
  assert.deepEqual([st.days[6], st.items[0].stock[0].left], [0, 5], 'a test order changes no sales or stock');
});

test('an item that doesn’t match its video is recorded again', async () => {
  const { id } = await order();
  await film(id);
  await ada.post('driver/take', { id });
  assert.equal((await ada.post('driver/mismatch', { id })).state.mine.length, 0);
  await s.mailTo('fola@example.com', 'doesn’t match your video');
  const o = await find(id);
  assert.deepEqual([o.stage, o.driver, o.video], [0, null, '']);
  assert.match(o.problem, /doesn’t match/);
  assert.ok(o.filmBy > Date.now() + 23 * 36e5);
  assert.match((await seller.post('seller/order/accept', { id })).error, /Record the item first/);
  const again = (await film(id)).state.orders[0];
  assert.deepEqual([again.stage, again.problem, again.filmBy], [1, null, 0]);
  // Another biker can also give it back and someone else takes it.
  await ada.post('driver/take', { id });
  assert.equal((await ada.post('driver/drop', { id })).state.mine.length, 0);
  assert.equal((await bayo.post('driver/take', { id })).state.mine[0].id, id);
  const off = (await boss.post('team/order', { id, do: 'cancel', note: 'Only a test' })).state.orders[0];
  assert.match(off.cancelled, /Only a test/);
});

test('an order nobody records again in 24 hours is cancelled and refunded', async () => {
  const { id } = await order();
  // A real one from here on, so stock and money count.
  await film(id); await ada.post('driver/take', { id }); await ada.post('driver/mismatch', { id });
  s.sql(`UPDATE orders SET test=0, buyer_id=NULL, film_by=${Date.now() + 36e5} WHERE id=${num(id)}`);
  s.sql(`UPDATE items SET stock='[{"label":"","left":4}]' WHERE id=${item.id}`);
  const n = s.mail().length;
  await sweep(); await sweep();
  await s.mailTo('fola@example.com', 'is still waiting', n);
  assert.equal(s.mail().slice(n).filter((m) => /still waiting/.test(m.subject)).length, 1, 'reminded once');
  assert.equal((await find(id)).stage, 0);
  s.sql(`UPDATE orders SET film_by=1 WHERE id=${num(id)}`);
  await sweep();
  assert.match((await find(id)).cancelled, /24 hours/);
  assert.equal((await seller.get('seller/state')).state.items[0].stock[0].left, 5, 'back in stock');
  assert.ok((await film(id)).status >= 400);
  // Orders without an account behind them are still sent back by hand.
  const { refund } = (await boss.get('team/state')).state.money;
  assert.deepEqual(refund.map((r) => [r.id, r.sum]), [[id, 11840]], 'the price with our 12%, and the delivery');
  assert.equal((await seller.post('team/refunded', { id })).status, 401);
  assert.equal((await boss.post('team/refunded', { id, sum: 1 })).status, 409, 'not a different amount');
  assert.equal((await boss.post('team/refunded', { id, sum: 11840 })).state.money.refund.length, 0);
  assert.equal((await boss.post('team/refunded', { id, sum: 11840 })).status, 409);
});

test('a buyer can refuse it at the door, and it goes back to the shop', async () => {
  zee = await join('Zainab Musa', 'zee@example.com', '08030000088');
  for (const [why, sum] of [['It’s the wrong item', 11840], ['They changed their mind', 10640]]) {
    const o = await order();
    s.sql(`UPDATE orders SET test=0, buyer_id=(SELECT id FROM users WHERE email='zee@example.com') WHERE id=${num(o.id)}`);
    await film(o.id);
    await ada.post('driver/take', { id: o.id });
    assert.equal((await ada.post('driver/back', { id: o.id, why })).status, 409, 'not before it was collected');
    await ada.post('driver/collect', { id: o.id });
    assert.equal((await ada.post('driver/back', { id: o.id, why: 'Something' })).status, 400);
    assert.equal((await seller.post('seller/order/returned', { id: o.id })).status, 400);
    assert.equal((await ada.post('driver/back', { id: o.id, why })).state.mine[0].back, why);
    assert.equal((await ada.post('driver/done', { id: o.id, code: o.code })).status, 400);
    assert.ok((await seller.post('seller/order/returned', { id: o.id })).state.orders[0].cancelled);
    const past = (await ada.get('driver/state')).state;
    assert.deepEqual([past.mine.length, past.past[0].id, past.past[0].pay], [0, o.id, 400], 'the driver is still paid');
    assert.equal((await zee.get('buyer/state')).mine.wallet.lines[0].sum, sum, 'in the wallet at once');
  }
});

test('the money waits a day, and a report holds it', async () => {
  const done = async () => {
    const o = await order();
    s.sql(`UPDATE orders SET test=0, buyer_id=(SELECT id FROM users WHERE email='zee@example.com') WHERE id=${num(o.id)}`);
    await film(o.id); await ada.post('driver/take', { id: o.id }); await ada.post('driver/collect', { id: o.id });
    assert.equal((await ada.post('driver/done', { id: o.id, code: o.code })).status, 200);
    return o.id;
  };
  const a = await done(), b = await done(), money = async () => (await boss.get('team/state')).state.money, old = Date.now() - 25 * 36e5;
  let m = await money();
  assert.deepEqual([m.pay.length, m.held, m.heldCount], [0, 19000, 2]);
  assert.ok(Math.abs((await find(a)).dueAt - Date.now() - 24 * 36e5) < 6e4);
  await boss.post('team/order', { id: b, do: 'report', note: 'It stopped working.' });
  await s.mailTo('fola@example.com', 'A buyer reported a problem');
  s.sql(`UPDATE orders SET done=${old} WHERE id IN (${num(a)},${num(b)})`);
  m = await money();
  assert.deepEqual(m.pay.map((p) => [p.sum, p.less, p.count]), [[9100, 400, 1]], 'less the trip for the wrong item');
  assert.equal(m.held, 9500);
  assert.equal((await boss.post('team/order', { id: a, do: 'report', note: 'Too late to say this.' })).status, 400, 'the day is over');
  assert.equal((await boss.post('team/paid', { shop: m.pay[0].id, sum: 1 })).status, 409);
  assert.equal((await boss.post('team/paid', { shop: m.pay[0].id, sum: 9100 })).state.money.pay.length, 0);
  await s.mailTo('fola@example.com', 'We sent you ₦9,100');
  assert.ok((await find(a)).settledAt);
  assert.equal((await boss.post('team/order', { id: a, do: 'refund', note: 'No' })).status, 409, 'already paid out');
  // The team decides for the seller, then changes its mind before paying.
  m = (await boss.post('team/order', { id: b, do: 'keep' })).state.money;
  assert.equal(m.pay[0].sum, 9500, 'a trip is only taken off once');
  m = (await boss.post('team/order', { id: b, do: 'refund', note: 'The item didn’t work.' })).state.money;
  assert.equal(m.pay.length, 0);
  assert.deepEqual((({ sum, why }) => [sum, why])((await zee.get('buyer/state')).mine.wallet.lines[0]), [11840, `Returned for ${b}`]);
});

test('collecting from the shop uses the buyer’s code, which can’t be guessed', async () => {
  const o = await order('pickup');
  assert.equal((await seller.post('seller/order/hand', { id: o.id, code: o.code })).status, 400, 'recorded first');
  assert.equal((await film(o.id)).state.orders[0].stage, 2);
  assert.equal((await seller.post('seller/order/hand', { id: o.id, code: o.code })).state.orders[0].stage, 3);
  const p = await order('pickup');
  await film(p.id);
  let r;
  for (let i = 0; i < 9; i += 1) r = await seller.post('seller/order/hand', { id: p.id, code: String(i) });
  assert.equal(r.status, 429);
});

test('the badge goes from request to visit to verified, and a new name ends it', async () => {
  const f = async () => (await seller.photo('private')).url;
  assert.equal((await seller.post('seller/badge', {})).status, 422);
  let r = await seller.post('seller/badge', { id: 'National ID (NIN)', front: await f(), inside: await f(), paper: await f(), address: 'Near the school gate', day: 'Monday 28 December', time: 'Morning' });
  assert.equal(r.state.check.stage, 1);
  const shop = (await boss.get('team/state')).state.shops.find((x) => x.shop === 'Fola Wears');
  assert.equal((await boss.post('team/badge', { id: shop.id, do: 'verify' })).status, 409, 'the visit can’t be skipped');
  await boss.post('team/badge', { id: shop.id, do: 'book' });
  await boss.post('team/badge', { id: shop.id, do: 'verify' });
  await s.mailTo('fola@example.com', 'is verified');
  assert.equal((await seller.get('seller/state')).state.check.stage, 3);
  r = await seller.post('seller/shop', { agree: true, name: 'New Name', kind: 'Bags', area: 'Near the school gate', days: 'Every day', opens: '9 am', closes: '7 pm', pickup: true });
  assert.equal(r.state.check.stage, 0);
  assert.equal((await seller.post('seller/shop', { agree: true, name: 'New Name', area: 'Near the gate', opens: '9 am', closes: '8 am' })).status, 422);
});

test('messages hide account numbers but keep phone numbers', async () => {
  const id = (await seller.get('seller/state')).state.orders[0].id;
  const { chat } = await seller.post('seller/chat/start', { id });
  const r = await seller.post('seller/chat/send', { id: chat, text: 'Pay 0123456789 or call 0803 000 0010' });
  assert.equal(r.hid, true);
  const t = r.state.chats[0].messages[0].text;
  assert.ok(!t.includes('0123456789') && t.includes('0803 000 0010'), t);
});

test('the team can pause a shop, invite and remove people', async () => {
  const st = (await boss.get('team/state')).state, shop = st.shops.find((x) => x.shop === 'New Name');
  await boss.post('team/shop', { id: shop.id, blocked: true, note: 'Two buyers got the wrong item.' });
  assert.equal((await seller.get('seller/state')).status, 403);
  await boss.post('team/shop', { id: shop.id, blocked: false });
  assert.equal((await seller.get('seller/state')).status, 200);
  const { link } = await boss.post('team/invite', { email: 'ada@example.com' });
  assert.equal((await ada.post('team/join', { key: link.split('key=')[1], name: 'Ada Obi', email: 'ada@example.com', phone: '08030000011', password: pw })).who.team, true);
  assert.equal((await ada.get('team/state')).status, 200);
  const them = (await boss.get('team/state')).state.team.find((x) => x.email === 'ada@example.com');
  assert.equal((await boss.post('team/remove', { id: st.me.id })).status, 400);
  await boss.post('team/remove', { id: them.id });
  assert.equal((await ada.get('team/state')).status, 401);
  assert.equal((await ada.get('me')).who.user.email, 'ada@example.com', 'her own account is untouched');
});

test('settings, a new password and logging out', async () => {
  assert.ok((await seller.post('account', { name: 'Fola Ade', phone: '08030000010', bank: 'Some Bank', number: '123', holder: '' })).fields.number);
  await seller.post('account', { name: 'Fola A', phone: '08030000010', bank: 'Some Bank', number: '0123456789', holder: 'Fola Ade' });
  assert.equal((await seller.get('seller/state')).state.bank.number, '0123456789');
  const other = person(s.site);
  await other.post('login', { login: 'fola@example.com', password: pw });
  assert.equal((await other.post('password', { old: 'wrong', password: 'another good one' })).status, 422);
  await other.post('password', { old: pw, password: 'another good one' });
  assert.equal((await seller.get('seller/state')).status, 401, 'a new password logs other phones out');
  await other.post('logout');
  assert.equal((await other.get('me')).who, null);
});

test('alerts only go to real alert services', async () => {
  assert.match((await ada.get('push/key')).key, /^[\w-]{87}$/);
  assert.equal((await ada.post('push/on', { endpoint: 'https://127.0.0.1/steal' })).status, 400);
  assert.equal((await ada.post('push/on', { endpoint: 'https://fcm.googleapis.com.evil.example/x' })).status, 400);
  assert.equal((await ada.get('push/latest')).notice, null);
});
