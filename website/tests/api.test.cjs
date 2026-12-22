const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { mp4, person, png, serve } = require('./serve.cjs');

let s, seller, item, boss, ada, bayo;
const pw = 'plenty good words';
before(async () => { s = await serve(path.join(__dirname, '../public'), 8191); });
after(() => s?.stop());

const codeIn = async (to, n = 0) => (await s.mailTo(to, 'is your Malete', n)).subject.replace(/\D/g, '');
const join = async (name, email, phone) => {
  const p = person(s.site), n = s.mail().length;
  assert.deepEqual(await p.post('signup', { name, email, phone, password: pw }), { status: 200, sent: true });
  const r = await p.post('signup/code', { email, code: await codeIn(email, n) });
  assert.equal(r.who.user.email, email);
  return p;
};
const newItem = async (p, more = {}) => {
  const c = await p.get('seller/video-code');
  return { name: 'Canvas backpack', kind: 'Bags', about: 'Strong canvas with a padded back and two pockets.', used: false, sealed: false, price: 9500, was: 0, photos: [(await p.photo()).url], video: (await p.video()).url, videoCode: c.code, videoProof: c.proof, stock: [{ label: '', left: 5 }], ...more };
};
const papers = async (p) => ({ vehicle: 'Motorbike', plate: 'abc 123 xy', area: 'Malete and the campus', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: (await p.photo()).url, paper: (await p.photo('private')).url, licence: (await p.photo('private')).url, ride: (await p.photo('private')).url });

test('signing up needs real details and the emailed code', async () => {
  const p = person(s.site);
  const bad = await p.post('signup', { name: 'A', email: 'nope', phone: '123', password: '11111111' });
  assert.equal(bad.status, 422);
  assert.deepEqual(Object.keys(bad.fields), ['name', 'email', 'phone', 'pw']);
  await p.post('signup', { name: 'Fola Ade', email: 'Fola@Example.com', phone: '+234 803 000 0010', password: pw });
  const right = await codeIn('fola@example.com');
  assert.equal((await p.post('signup/code', { email: 'fola@example.com', code: right === '111111' ? '222222' : '111111' })).status, 422);
  assert.equal((await p.get('me')).who, null);
  const ok = await p.post('signup/code', { email: 'fola@example.com', code: right });
  assert.deepEqual(ok.who, { user: { name: 'Fola Ade', email: 'fola@example.com', phone: '0803 000 0010' }, team: false, shop: false, driver: null });
  assert.equal((await p.post('signup/code', { email: 'fola@example.com', code: right })).status, 400, 'a code works once');
  const again = await person(s.site).post('signup', { name: 'Someone', email: 'fola@example.com', phone: '08030000010', password: pw });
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
  assert.equal((await seller.get('team/state')).status, 403);
  assert.equal((await seller.post('team/pay', { pay: 1 })).status, 403);
  assert.equal((await seller.post('team/join', { key: 'guess' })).status, 400);
  assert.equal((await fetch(`${s.site}/api/lib.php`)).status, 404);
});

test('a shop opens straight away', async () => {
  assert.equal((await seller.get('seller/state')).status, 409);
  assert.deepEqual(Object.keys((await seller.post('seller/shop', { name: '', area: '' })).fields), ['name', 'area']);
  const r = await seller.post('seller/shop', { name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate' });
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
  assert.match((await piece(40000, b.subarray(40000))).url, /^\/private\//);
});

test('an item needs a fresh video with our code', async () => {
  const good = await newItem(seller);
  const empty = await seller.post('seller/item', { name: 'x' });
  assert.deepEqual(Object.keys(empty.fields), ['photos', 'name', 'kind', 'about', 'price', 'video']);
  assert.ok((await seller.post('seller/item', { ...good, videoCode: good.videoCode === '1234' ? '4321' : '1234' })).fields.video);
  const other = await join('Other Seller', 'other@example.com', '08030000030');
  await other.post('seller/shop', { name: 'Other Shop', kind: 'Bags', area: 'Main road' });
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
  assert.equal(q.videoCode, item.videoCode);
  assert.equal((await boss.post('team/item', { id: q.id, sent: q.sent, do: 'fix' })).status, 422, 'a reason is needed');
  await boss.post('team/item', { id: q.id, sent: q.sent, do: 'fix', note: 'We can’t see the code in the video.' });
  await s.mailTo('fola@example.com', 'can’t see the code');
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
  assert.ok((await seller.post('seller/item', { ...i, photos: [...i.photos, (await seller.photo()).url] })).fields.video, 'new photos need a new video');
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

test('an order goes from the shop to the buyer, and every code matters', async () => {
  await boss.post('team/pay', { pay: 400 });
  await boss.post('team/test-order', { item: item.id });
  let o = (await seller.get('seller/state')).state.orders[0];
  assert.ok(o.test);
  assert.equal(o.code, undefined, 'the seller never sees the buyer’s code');
  assert.ok((await seller.post('seller/order/pack', { id: o.id })).fields.photo, 'a packing photo is needed');
  assert.equal((await ada.get('driver/state')).state.free.length, 0);
  o = (await seller.post('seller/order/pack', { id: o.id, photo: (await seller.photo()).url })).state.orders[0];
  assert.equal(o.stage, 1);
  await s.mailTo('ada@example.com', 'Fola Wears to Test address');
  await s.mailTo('bayo@example.com', 'Fola Wears to Test address');
  const free = (await ada.get('driver/state')).state.free[0];
  assert.equal(free.pay, 400);
  assert.equal(free.buyerPhone, undefined, 'the buyer’s number waits until it is accepted');
  // Both press Accept at the same moment.
  const both = await Promise.all([ada.post('driver/take', { id: o.id }), bayo.post('driver/take', { id: o.id })]);
  assert.deepEqual(both.map((r) => r.status).sort(), [200, 409]);
  const [won, lost] = both[0].status === 200 ? [ada, bayo] : [bayo, ada];
  const job = (await won.get('driver/state')).state.mine[0];
  assert.match(job.handCode, /^\d{4}$/);
  assert.ok(job.photo);
  assert.equal((await lost.post('driver/drop', { id: o.id })).status, 409);
  const no = (c) => (c === '0000' ? '0001' : '0000');
  assert.equal((await won.post('driver/done', { id: o.id, code: '1111' })).status, 409, 'not before it was collected');
  assert.ok((await seller.post('seller/order/hand', { id: o.id, code: no(job.handCode) })).fields.code);
  assert.equal((await seller.post('seller/order/hand', { id: o.id, code: job.handCode })).state.orders[0].stage, 2);
  assert.equal((await seller.post('seller/order/cancel', { id: o.id, why: 'It’s sold out' })).status, 400, 'too late to cancel');
  const { code } = (await boss.get('team/state')).state.orders[0];
  assert.ok((await won.post('driver/done', { id: o.id, code: no(code) })).fields.code);
  const end = (await won.post('driver/done', { id: o.id, code })).state;
  assert.equal(end.mine.length, 0);
  assert.equal(end.past[0].id, o.id);
  const st = (await seller.get('seller/state')).state;
  assert.equal(st.orders[0].stage, 3);
  assert.deepEqual([st.days[6], st.items[0].stock[0].left], [0, 5], 'a test order changes no sales or stock');
});

test('a driver can give a delivery back, and codes can’t be guessed', async () => {
  await boss.post('team/test-order', { item: item.id });
  const id = (await seller.get('seller/state')).state.orders[0].id;
  await seller.post('seller/order/pack', { id, photo: (await seller.photo()).url });
  await ada.post('driver/take', { id });
  const first = (await ada.get('driver/state')).state.mine[0].handCode;
  assert.equal((await ada.post('driver/drop', { id })).state.mine.length, 0);
  await bayo.post('driver/take', { id });
  let r;
  for (let i = 0; i < 9; i += 1) r = await seller.post('seller/order/hand', { id, code: String(i) });
  assert.equal(r.status, 429);
  assert.ok(first);
  const o = (await boss.post('team/order', { id, do: 'cancel', note: 'Only a test' })).state.orders[0];
  assert.match(o.cancelled, /Only a test/);
});

test('collecting from the shop uses the buyer’s code', async () => {
  await boss.post('team/test-order', { item: item.id, way: 'pickup' });
  const o = (await boss.get('team/state')).state.orders[0];
  await seller.post('seller/order/pack', { id: o.id, photo: (await seller.photo()).url });
  assert.equal((await seller.post('seller/order/hand', { id: o.id, code: o.code })).state.orders[0].stage, 3);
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
  r = await seller.post('seller/shop', { name: 'New Name', kind: 'Bags', area: 'Near the school gate', days: 'Every day', opens: '9 am', closes: '7 pm', pickup: true });
  assert.equal(r.state.check.stage, 0);
  assert.equal((await seller.post('seller/shop', { name: 'New Name', area: 'Near the gate', opens: '9 am', closes: '8 am' })).status, 422);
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
  assert.equal((await ada.post('team/join', { key: link.split('key=')[1] })).who.team, true);
  assert.equal((await ada.get('team/state')).status, 200);
  const them = (await boss.get('team/state')).state.team.find((x) => x.email === 'ada@example.com');
  assert.equal((await boss.post('team/remove', { id: st.me.id })).status, 400);
  await boss.post('team/remove', { id: them.id });
  assert.equal((await ada.get('team/state')).status, 403);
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
