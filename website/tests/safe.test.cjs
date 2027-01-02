/** Trying to break in, asking twice on a weak network, deleting accounts, writing to the team, and what people keep. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs'), http = require('node:http'), path = require('node:path');
const { person, png, serve } = require('./serve.cjs');

const pw = 'plenty good words', APP = { 'User-Agent': 'MaleteApp/1.0' }, HOUR = 36e5, DAY = 24 * HOUR, api = path.join(__dirname, '../public/api');
let s, boss, helper, fola, bisi, zee, ada, musa, tunde, pages; const shop = {}, item = {};
const num = (id) => Number(String(id).replace(/\D/g, ''));
const codeIn = async (to, n = 0) => (await s.mailTo(to, 'is your Malete', n)).subject.replace(/\D/g, '');
const join = async (name, email, phone, app = false) => {
  const p = person(s.site, app ? APP : {}), n = s.mail().length;
  assert.equal((await p.post('signup', { name, email, phone, password: pw, agree: true, buyer: app })).sent, true);
  assert.equal((await p.post('signup/code', { email, code: await codeIn(email, n) })).who.user.email, email);
  return p;
};
const sweep = async () => { s.sql(`DELETE FROM limits WHERE until<=${Date.now() + 61000}`); await person(s.site).get('me'); await new Promise((r) => setTimeout(r, 200)); };
const id = (email) => s.sql(`SELECT id FROM users WHERE email='${email}'`)[0].id;
const give = (user, sum) => s.sql(`INSERT INTO wallet (user_id,sum,why,created) VALUES (${id(user)},${sum},'For the test',${Date.now()})`);
const to = { name: 'Zainab Musa', phone: '0803 000 0077', place: 'Room 12, Unity Hostel' };
const order = (what, more = {}) => ({ ...to, parts: [{ shop: shop[what], way: 'pickup', lines: [{ item: item[what], label: '', qty: 1 }] }], total: 11200, wallet: true, ...more });
const hers = (what, more = {}) => order(what, { name: 'Ada Obi', phone: '0803 000 0066', place: 'Block 4, Main road', ...more });
const buyIt = async (what, more = {}) => { give('zee@example.com', more.total ?? 11200); const r = await zee.post('buy', order(what, more)); assert.equal(r.status, 200, r.error); return r.mine.orders[0].id; };
const once = (p, at, body, key) => p.call('POST', `api/${at}`, JSON.stringify(body), { 'Content-Type': 'application/json', 'X-Once': key }).then(async (r) => ({ status: r.status, ...(await r.json()) }));
const key = (n) => `try-${n}-`.padEnd(32, 'x');
/** Everything in the database that belongs to someone, to see that nothing changed. */
const tables = ['shops', 'items', 'orders', 'chats', 'messages', 'payments', 'wallet', 'cashouts', 'drivers', 'reviews', 'saves', 'helps', 'files', 'points', 'boosts'];
const all = () => JSON.stringify(tables.map((t) => s.sql(`SELECT * FROM ${t} ORDER BY 1`)));
const papers = async (p, plate) => ({ agree: true, vehicle: 'Motorbike', plate, area: 'Malete and the campus', idKind: 'National ID (NIN)', backer: 'Sola Backer', backerPhone: '08030000099', face: (await p.photo()).url, paper: (await p.photo('private')).url, licence: (await p.photo('private')).url, ride: (await p.photo('private')).url });

before(async () => {
  pages = http.createServer((q, r) => { if (q.url === '/ips') return r.end(JSON.stringify({ success: true, result: { ipv4_cidrs: ['10.1.0.0/16', '10.2.0.0/16', '10.3.0.0/20', '127.0.0.0/9'], ipv6_cidrs: ['fd00:1::/32', 'fd00:2::/29'] } })); r.writeHead(302, { Location: 'https://github.com/someone/app/releases/tag/build-31' }); r.end(); }); await new Promise((r) => pages.listen(8211, r));
  process.env.MALETE_APP = 'http://127.0.0.1:8211/latest'; process.env.MALETE_CLOUD = 'http://127.0.0.1:8211/ips';
  s = await serve(path.join(__dirname, '../public'), 8210);
  boss = person(s.site); await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000001', password: pw });
  const link = (await boss.post('team/invite', { email: 'helper@example.com', helper: true })).link;
  helper = person(s.site); assert.ok((await helper.post('team/join', { key: new URL(link).searchParams.get('key'), name: 'Hana Helper', email: 'helper@example.com', phone: '08030000002', password: pw })).who.team);
  await boss.post('team/pay-bank', { bank: 'Test Bank', number: '0123456789', holder: 'Malete Marketplace' }); await boss.post('team/pay', { pay: 700 });
  [fola, bisi, zee, ada, musa, tunde] = [await join('Fola Adeyemi', 'fola@example.com', '08030000010'), await join('Bisi Ojo', 'bisi@example.com', '08030000020'), await join('Zainab Musa', 'zee@example.com', '', true), await join('Ada Obi', 'ada@example.com', '', true), await join('Musa Bello', 'musa@example.com', '08030000040'), await join('Tunde Alao', 'tunde@example.com', '08030000050')];
  for (const [n, p, name, side, kind] of [['bag', fola, 'Fola Footwear', 'market', 'Shoes'], ['mug', bisi, 'Bisi Home', 'market', 'Home']]) {
    await p.post('seller/shop', { agree: true, name, side, kind, area: 'Near the gate', on: [1, 2, 3, 4, 5, 6, 7], opens: '5 am', closes: '11 pm' }); await p.post('seller/shop', { agree: true, name, side, kind, area: 'Near the gate', on: [1, 2, 3, 4, 5, 6, 7], opens: '5 am', closes: '11 pm', pickup: true });
    const r = await p.post('seller/item', { name: `A good ${n}`, kind, about: 'It’s in good shape, and it works well.', used: false, sealed: false, large: false, price: 10000, was: 0, photos: [(await p.photo('photo', png(300, 300))).url], stock: [{ label: '', left: 60 }], sure: true, sureSize: true });
    item[n] = num(r.state.items[0].id);
  }
  for (const i of (await boss.get('team/state')).state.items) await boss.post('team/item', { id: num(i.id), sent: i.sent, do: 'approve' });
  for (const x of (await zee.get('front')).items) shop[x.id === item.bag ? 'bag' : 'mug'] = x.shop;
  for (const [p, plate] of [[musa, 'MUS 123 AA'], [tunde, 'TUN 456 BB']]) { await p.post('driver/apply', await papers(p, plate)); }
  for (const d of (await boss.get('team/state')).state.drivers) await boss.post('team/driver', { id: d.id, do: 'approve' });
});
after(() => { s?.stop(); pages?.close(); });

test('every address asks who you are first', async () => {
  // Some are written once for both doors: the customers' and the team's.
  const routes = fs.readdirSync(api).flatMap((f) => [...fs.readFileSync(path.join(api, f), 'utf8').matchAll(/^ {8}['"](GET|POST) (\{\$at\})?([\w./-]+)['"] => /gm)].flatMap((m) => (m[2] ? ['', 'team/'] : ['']).map((at) => [m[1], at + m[3]])));
  for (const at of ['login', 'team/login', 'team/password', 'team/push/on']) assert.ok(routes.some((r) => r[1] === at), at);
  assert.ok(routes.length > 95, `${routes.length} routes`);
  // These are for people who aren't in yet, or for everyone.
  const open = ['me', 'signup', 'signup/code', 'signup/again', 'login', 'login/send', 'login/code', 'logout', 'google', 'front', 'reviews', 'push/key', 'slip', 'team/join', 'early', 'team/me', 'team/login', 'team/login/send', 'team/login/code', 'team/logout'], before = all();
  const stranger = person(s.site), wrong = [];
  for (const [method, at] of routes.filter(([, a]) => !open.includes(a))) {
    const r = await stranger.call(method, `api/${at}`, method === 'POST' ? '{}' : undefined); if (r.status !== 401) wrong.push(`${method} ${at} ${r.status} for a stranger`);
    if (at === 'me/delete') continue; // She just proved herself with a code from her email, so this would really do it.
    const buyer = await zee.call(method, `api/${at}`, method === 'POST' && at.startsWith('team/') ? '{"id":1}' : undefined);
    if (at.startsWith('team/') && buyer.status !== 401) wrong.push(`${method} ${at} ${buyer.status} for a buyer`);
    if (/^(seller|driver)\//.test(at) && method === 'GET' && at === 'seller/state' && buyer.status !== 409) wrong.push(`${at} ${buyer.status} for a buyer`);
  }
  assert.deepEqual(wrong, []); assert.equal(all(), before);
  // A helper on the team doesn't see the money or anyone's account.
  const boss_only = ['GET team/sums', 'GET team/people', 'GET team/person', 'GET team/mail', 'GET team/orders.csv', 'POST team/person', 'POST team/erase', 'POST team/paid', 'POST team/payment', 'POST team/cashout', 'POST team/payout', 'POST team/pay-bank', 'POST team/pay', 'POST team/google', 'POST team/refunded', 'POST team/invite', 'POST team/remove', 'POST team/role', 'POST team/shares', 'POST team/mail', 'POST team/mail-day', 'POST team/driver-paid', 'POST team/points', 'POST team/points-rules', 'POST team/push', 'POST team/app'];
  for (const r of boss_only) { const [method, at] = r.split(' '), a = await helper.call(method, `api/${at}`, method === 'POST' ? '{"id":1,"user":1}' : undefined); assert.equal(a.status, 403, `${r} for a helper`); }
  const st = (await helper.get('team/state')).state; for (const k of ['money', 'team', 'log', 'payBank', 'shares', 'slips']) assert.equal(st[k], undefined, k);
});

test('nobody can read or change what belongs to someone else', async () => {
  const mine = await buyIt('bag'), chat = (await zee.post('buyer/chat', { order: mine })).chat, private_ = (await fola.photo('private')).url, video = (await fola.video()).url;
  await zee.post('buyer/chat/send', { id: Number(chat), text: 'Is it ready?' });
  const pay = (await ada.post('buy', { ...hers('mug'), wallet: false })).payment.id; await bisi.get('seller/state'); await fola.get('seller/state'); const before = all(), n = num(mine), bad = [];
  const tries = [
    // Another seller, on Fola's shop.
    ...['accept', 'days', 'film', 'score', 'ready', 'returned', 'hand', 'untaken', 'cancel'].map((x) => [bisi, `seller/order/${x}`, { id: mine, days: 2, code: '0000', why: 'It’s sold out', video }]),
    [bisi, 'seller/item', { id: item.bag, name: 'Mine now', kind: 'Shoes', about: 'Taken from someone else.', used: false, price: 900, photos: [], sure: true, sureSize: true }], [bisi, 'seller/item/show', { id: item.bag, show: false }], [bisi, 'seller/item/stock', { id: item.bag, stock: [] }], [bisi, 'seller/item/remove', { id: item.bag }], [bisi, 'seller/boost', { id: item.bag, power: 10, days: 1 }],
    [bisi, 'seller/chat/start', { id: mine }], [bisi, 'seller/chat/send', { id: Number(chat), text: 'Hello' }], [bisi, 'seller/chat/read', { id: Number(chat) }], [bisi, 'seller/photo', { photo: private_ }],
    // Another buyer, on Zainab's order and Ada's payment.
    ...['cancel', 'wait', 'report', 'rate'].map((x) => [ada, `buy/${x}`, { id: mine, what: 'It’s broken', stars: 1 }]), [ada, 'buyer/chat', { order: mine }], [ada, 'buyer/chat/send', { id: Number(chat), text: 'Hello' }], [ada, 'buyer/chat/read', { id: Number(chat) }],
    [zee, 'buy/sent', { payment: pay, sender: 'Zainab' }], [zee, 'buy/off', { payment: pay }],
    // Money nobody has.
    [ada, 'wallet/cashout', { sum: 5000, bank: 'Test Bank', number: '0123456789', holder: 'Ada Obi' }], [ada, 'wallet/cashout', { sum: -5000, bank: 'Test Bank', number: '0123456789', holder: 'Ada Obi' }],
    // A biker who doesn't have it.
    ...['drop', 'here', 'collect', 'mismatch', 'too-big', 'back', 'done', 'problem'].map((x) => [musa, `driver/${x}`, { id: mine, code: '0000', why: 'It’s damaged' }]), [musa, 'driver/take', { id: mine }],
    // Free things, and prices of their own.
    [ada, 'buy', hers('mug', { total: 1 })], [ada, 'buy', hers('mug', { parts: [{ shop: shop.mug, way: 'pickup', lines: [{ item: item.bag, label: '', qty: 1 }] }] })], [ada, 'buy', hers('mug', { parts: [{ shop: shop.mug, way: 'pickup', lines: [{ item: item.mug, label: '', qty: -3 }] }], total: -33600 })],
  ];
  for (const [p, at, body] of tries) { const r = await p.post(at, body); if (r.status < 400 && !/chat\/read$/.test(at)) bad.push(`${at} ${r.status}`); }
  assert.deepEqual(bad, []); const later = all(); if (later !== before) for (const [i, t] of tables.entries()) assert.deepEqual(JSON.parse(later)[i], JSON.parse(before)[i], `${t} changed`);
  // Papers and videos, by their address.
  for (const [who, p] of Object.entries({ stranger: person(s.site), ada, bisi, musa })) for (const u of [private_, video]) assert.equal((await p.call('GET', u.slice(1))).status, 404, `${who} ${u}`);
  // What each one sees never has the other in it.
  for (const p of [ada, bisi, musa]) { const t = JSON.stringify([await p.get('buyer/state'), p === bisi ? await p.get('seller/state') : 0, await p.get('driver/state')]); assert.ok(!/Zainab|Unity Hostel|Is it ready/.test(t)); }
  assert.ok(!/08030000010|0803 000 0010|fola@|Fola Ade/.test(JSON.stringify(await zee.get('front'))), 'nobody sees a seller’s number or email in the shop');
  // Clever text does nothing.
  for (const t of ["' OR 1=1 --", '"; DROP TABLE users; --', '1 UNION SELECT pass FROM users']) { assert.ok((await person(s.site).post('login', { login: t, password: t })).status >= 400); assert.ok((await ada.post('buy/cancel', { id: t })).status >= 400); assert.deepEqual((await ada.get(`reviews?item=${encodeURIComponent(t)}`)).reviews, []); }
  await ada.post('buy/off', { payment: pay }); await zee.post('buy/cancel', { id: mine });
  // Another website can't act for someone.
  assert.equal((await zee.call('POST', 'api/me/edit', '{"name":"Hacked"}', { 'X-Malete': '' })).status, 403);
  assert.ok(n > 0);
});

test('a lost answer never orders, pays or writes twice', async () => {
  s.sql('DELETE FROM wallet'); give('zee@example.com', 50000);
  const count = () => Number(s.sql('SELECT COUNT(*) n FROM orders')[0].n), was = count(), body = order('bag');
  const a = await once(zee, 'buy', body, key(1)), b = await once(zee, 'buy', body, key(1));
  assert.equal(a.status, 200, a.error); assert.equal(b.status, 200); assert.equal(a.payment.id, b.payment.id); assert.equal(count(), was + 1);
  // Three at the same moment: a double tap on a slow phone.
  const three = await Promise.all([1, 2, 3].map(() => once(zee, 'buy', body, key(2)))); assert.deepEqual(three.map((r) => r.payment.id), Array(3).fill(three[0].payment.id)); assert.equal(count(), was + 2);
  // It's a new order when they mean to buy it again.
  assert.notEqual((await once(zee, 'buy', body, key(3))).payment.id, three[0].payment.id); assert.equal(count(), was + 3);
  // Somebody else using the same id gets nothing of hers.
  give('ada@example.com', 20000); const other = await once(ada, 'buy', hers('bag'), key(1)); assert.notEqual(other.payment.id, a.payment.id); assert.ok(!JSON.stringify(other).includes('Zainab')); assert.equal(count(), was + 4);
  // Cancelled, so the same again is a new one.
  await zee.post('buy/cancel', { id: a.mine.orders[0].id }); assert.notEqual((await once(zee, 'buy', body, key(1))).payment.id, a.payment.id);
  // A no isn't kept: they can put it right and send it again.
  const no = await once(zee, 'buy', order('bag', { total: 5 }), key(4)); assert.equal(no.status, 409); assert.equal((await once(zee, 'buy', body, key(4))).status, 200);
  const cash = { sum: 500, bank: 'Test Bank', number: '0123456789', holder: 'Ada Obi' }; await Promise.all([1, 2, 3, 4].map(() => once(ada, 'wallet/cashout', cash, key(5)))); assert.equal(s.sql(`SELECT COUNT(*) n FROM cashouts WHERE user_id=${id('ada@example.com')}`)[0].n * 1, 1);
  const chat = Number((await zee.post('buyer/chat', { shop: shop.bag })).chat); for (let i = 0; i < 3; i += 1) await once(zee, 'buyer/chat/send', { id: chat, text: 'Only once' }, key(6)); assert.equal(s.sql("SELECT COUNT(*) n FROM messages WHERE words='Only once'")[0].n * 1, 1);
  // Joining: the account was made, but the phone never got its pass.
  const p = person(s.site, APP), n = s.mail().length; await p.post('signup', { name: 'Lola Late', email: 'lola@example.com', password: pw, agree: true, buyer: true }); const code = { email: 'lola@example.com', code: await codeIn('lola@example.com', n) };
  await once(p, 'signup/code', code, key(7)); p.cookie = ''; const again = await once(p, 'signup/code', code, key(7)); assert.equal(again.status, 200, again.error); assert.equal((await p.get('me')).who.user.name, 'Lola Late');
  // A stranger who guesses the wrong id is still nobody.
  const q = person(s.site); assert.ok((await once(q, 'signup/code', code, key(8))).status >= 400); assert.equal((await q.get('me')).who, null);
  s.sql(`UPDATE answers SET created=${Date.now() - 2 * HOUR}`); await sweep(); assert.equal(s.sql('SELECT COUNT(*) n FROM answers')[0].n * 1, 0, 'they aren’t kept for long');
});

test('a biker who took it already isn’t told that someone else did', async () => {
  const o = await buyIt('bag', { total: 12400, parts: [{ shop: shop.bag, way: 'delivery', lines: [{ item: item.bag, label: '', qty: 1 }] }] });
  await fola.post('seller/order/film', { id: o, video: (await fola.video()).url }); assert.ok(!(await fola.post('seller/order/accept', { id: o })).error);
  await musa.post('driver/duty', { on: true }); await tunde.post('driver/duty', { on: true });
  assert.equal((await musa.post('driver/take', { id: o })).status, 200); const r = await musa.post('driver/take', { id: o }); assert.equal(r.status, 200, r.error); assert.equal(r.state.mine.length, 1);
  assert.equal((await tunde.post('driver/take', { id: o })).status, 409);
  await musa.post('driver/collect', { id: o }); const code = s.sql(`SELECT code FROM orders WHERE id=${num(o)}`)[0].code; const d = await musa.post('driver/done', { id: o, code }); assert.equal(d.status, 200, d.error);
});

test('what someone saves, follows and lives at comes back on another phone', async () => {
  const r = await zee.post('me/saved', { items: [item.bag, item.mug, 99999, 'x'], shops: [shop.mug], places: [{ label: 'Home', address: 'Room 12', landmark: 'By the well', who: '', phone: '', main: true }, { address: '' }, 'x'] });
  assert.deepEqual([r.kept.items, r.kept.shops, r.kept.places.length], [[item.bag, item.mug], [shop.mug], 1]);
  const phone2 = person(s.site, APP); await phone2.post('login', { login: 'zee@example.com', password: pw }); const kept = (await phone2.get('buyer/state')).mine.kept; assert.deepEqual(kept, r.kept);
  assert.deepEqual((await zee.post('me/saved', { items: [item.mug], shops: [shop.mug], places: [] })).kept, { items: [item.mug], shops: [shop.mug], places: [] });
  assert.equal((await ada.get('buyer/state')).mine.kept.items.length, 0); assert.equal((await bisi.get('seller/state')).state.followers, 1);
  // Something new in a shop she follows, once a day.
  const last = (await zee.get('ring')).last;
  for (const name of ['Blue mug', 'Green mug']) { await bisi.post('seller/item', { name, kind: 'Home', about: 'It’s in good shape, and it works well.', used: false, sealed: false, large: false, price: 3000, was: 0, photos: [(await bisi.photo('photo', png(300, 300))).url], stock: [{ label: '', left: 5 }], sure: true, sureSize: true }); const i = (await boss.get('team/state')).state.items[0]; await boss.post('team/item', { id: num(i.id), sent: i.sent, do: 'approve' }); }
  assert.deepEqual((await zee.get(`ring?after=${last}`)).bells.map((b) => [b.title, b.body]), [['New from Bisi Home', 'Blue mug']]);
  assert.equal((await zee.post('me/news', { on: false })).who.news, false); assert.equal((await zee.post('me/news', { on: true })).who.news, true);
});

test('writing to the team, and hearing back', async () => {
  assert.equal((await zee.post('help/send', { text: '' })).status, 400);
  const r = await zee.post('help/send', { about: 'MM-1', text: 'My transfer isn’t showing' }); assert.deepEqual(r.help.map((h) => [h.me, h.text]), [[true, 'My transfer isn’t showing']]); await zee.post('help/send', { text: 'I sent it an hour ago' });
  assert.equal((await helper.get('team/state')).state.help, 1); const a = (await helper.get('team/help')).asks[0]; assert.deepEqual([a.name, a.text, a.ours], ['Zainab Musa', 'I sent it an hour ago', false]);
  const one = await helper.post('team/help', { id: a.id, text: 'We’ve found it. Your order is confirmed.' }); assert.deepEqual(one.lines.map((l) => l.me), [false, false, true]); assert.equal((await helper.get('team/help')).asks.length, 0); assert.equal((await helper.get('team/help?show=all')).asks.length, 1);
  assert.equal((await zee.get('me')).who.help, 1); await s.mailTo('zee@example.com', 'We’ve found it'); assert.equal((await zee.post('help/read')).who.help, 0);
  assert.deepEqual((await ada.get('help')).help, []); assert.equal((await zee.get('team/help')).status, 401);
});

test('a changed password or bank account sends an email, because it could be a thief', async () => {
  await fola.post('account', { name: 'Fola Adeyemi', phone: '08030000010', bank: 'Test Bank', number: '1111111111', holder: 'Fola Adeyemi' }); const n = s.mail().length;
  await fola.post('account', { name: 'Fola Adeyemi', phone: '08030000010', bank: 'Other Bank', number: '2222222222', holder: 'Fola Adeyemi' }); assert.match((await s.mailTo('fola@example.com', 'bank account was changed', n)).words, /Other Bank.*2222/);
  await fola.post('password', { old: pw, password: 'another good one' }); await s.mailTo('fola@example.com', 'password was changed', n); await fola.post('password', { old: 'another good one', password: pw });
});

/** Looks for some words in every table. */
const traces = (words) => { const out = []; for (const t of s.sql('SHOW TABLES').map((r) => Object.values(r)[0]).filter((t) => t !== 'team_log')) for (const row of s.sql(`SELECT * FROM ${t}`)) for (const w of words) if (JSON.stringify(row).toLowerCase().includes(w.toLowerCase())) out.push(`${t}: ${w}`); return [...new Set(out)]; };
const onDisk = () => fs.readdirSync(path.join(s.dir, 'files'), { recursive: true }).filter((f) => /[a-f0-9]{32}/.test(f)).map(String);

test('a buyer’s account can be deleted, and nothing about them is left', async () => {
  s.sql('UPDATE sessions SET by_code=0');
  const left = await zee.get('me/delete'); assert.ok(left.unfinished.length, 'orders are still going'); assert.equal((await zee.post('me/delete', { password: pw })).status, 409);
  for (const o of (await zee.get('buyer/state')).mine.orders.filter((x) => x.stage < 3 && !x.cancelled && x.paid)) assert.equal((await zee.post('buy/cancel', { id: o.id })).status, 200);
  for (const x of s.sql(`SELECT id FROM payments WHERE user_id=${id('zee@example.com')} AND status='waiting'`)) await zee.post('buy/off', { payment: x.id });
  const w = (await zee.get('me/delete')).wallet; assert.ok(w > 0); assert.match((await zee.post('me/delete', { password: pw })).error, /wallet/); assert.ok((await zee.post('me/delete', { leave: true, password: 'not this' })).fields.pw);
  const user = id('zee@example.com'); assert.equal((await zee.post('me/delete', { password: pw, leave: true })).gone, true);
  assert.equal((await zee.get('buyer/state')).status, 401); assert.ok((await person(s.site).post('login', { login: 'zee@example.com', password: pw })).status >= 400);
  await s.mailTo('zee@example.com', 'account is gone'); await sweep(); assert.deepEqual(traces(['zee@example.com', 'Zainab', '08030000077', 'Unity Hostel', 'Is it ready', 'transfer isn’t']), []);
  assert.ok(s.sql(`SELECT COUNT(*) n FROM orders WHERE buyer_id=${user}`)[0].n * 1 > 0, 'the records of orders stay');
  assert.ok(!(await fola.get('seller/state')).error); assert.ok(!(await boss.get('team/state')).error); assert.ok(!(await boss.get('team/people')).people.some((p) => p.id === user * 1));
  // The same email can join again.
  await join('Zainab Again', 'zee@example.com', '', true);
});

test('a biker’s account can be deleted, once they’ve been paid', async () => {
  const face = JSON.parse(s.sql(`SELECT papers FROM drivers WHERE user_id=${id('musa@example.com')}`)[0].papers), files = Object.values(face); assert.ok(files.every((f) => onDisk().some((d) => d.includes(f))));
  assert.match((await musa.post('me/delete', { password: pw })).error, /bank account first/); await musa.post('account', { name: 'Musa Bello', phone: '08030000040', bank: 'Test Bank', number: '3333333333', holder: 'Musa Bello', for: 'driver' });
  const r = await musa.post('me/delete', { password: pw }); assert.deepEqual([r.gone, r.owed], [false, 700]); assert.ok(r.who.closing > 0); assert.equal((await musa.get('driver/state')).state.driver.duty, false);
  // They can change their mind.
  assert.equal((await musa.post('me/keep')).who.closing, 0); await musa.post('me/delete', { password: pw });
  await sweep(); assert.equal((await musa.get('me')).who.user.name, 'Musa Bello', 'not before the money is sent');
  const m = (await boss.get('team/state')).state.money, d = m.payouts[0]; assert.deepEqual([m.payouts.length, m.drivers.length, d.sum, d.bank.number], [1, 0, 700, '3333333333']); assert.equal((await boss.post('team/payout', { id: d.id, do: 'sent' })).status, 200); await sweep();
  assert.equal((await musa.get('me')).who, null); assert.deepEqual(traces(['musa@example.com', 'Musa Bello', '08030000040', 'MUS 123', 'Sola Backer']).filter((t) => t !== 'drivers: Sola Backer'), []); assert.ok(!onDisk().some((x) => files.some((f) => x.includes(f))), 'their papers are gone');
  assert.ok(!(await boss.get('team/state')).state.drivers.some((x) => x.name === 'Deleted account'));
});

test('a seller’s account can be deleted: the shop closes at once, and goes when the money is sent', async () => {
  const going = await (async () => { give('ada@example.com', 11200); return (await ada.post('buy', hers('bag'))).mine.orders[0].id; })(); assert.match((await fola.post('me/delete', { password: pw })).error, new RegExp(going));
  for (const o of (await fola.get('seller/state')).state.orders.filter((x) => x.stage < 3 && !x.cancelled)) await fola.post('seller/order/cancel', { id: o.id, why: 'It’s sold out' });
  const r = await fola.post('me/delete', { password: pw }); assert.equal(r.gone, false, r.error); assert.equal(r.owed, 10000);
  assert.ok(!(await ada.get('front')).shops.some((x) => x.name === 'Fola Footwear'), 'buyers stop seeing it'); assert.equal((await ada.post('buy', hers('bag'))).status, 400); assert.match((await fola.get('seller/state')).error, /keep your account/);
  assert.equal((await fola.post('me/keep')).who.closing, 0); assert.ok((await ada.get('front')).shops.some((x) => x.name === 'Fola Footwear')); await fola.post('me/delete', { password: pw });
  assert.equal((await boss.post('team/shop', { id: shop.bag, blocked: false })).status, 409, 'the team doesn’t open it again by mistake');
  s.sql(`UPDATE orders SET done=done-${3 * DAY} WHERE done>0`); const due = (await boss.get('team/state')).state.money.pay.find((x) => x.shop === 'Fola Footwear'); assert.equal(due.sum, 10000); const paid = await boss.post('team/paid', { shop: due.id, id: due.id, sum: due.sum }); assert.equal(paid.status, 200, paid.error); await sweep();
  assert.equal((await fola.get('me')).who, null); assert.deepEqual(traces(['fola@example.com', 'Fola Footwear', 'Fola Adeyemi', '2222222222']), []);
  assert.ok((await ada.get('buyer/state')).mine.orders.some((o) => o.shopName === 'Closed shop'), 'the buyer still has the order'); assert.ok(!(await boss.get('team/state')).state.shops.some((x) => x.shop === 'Closed shop'));
  assert.equal(s.sql("SELECT COUNT(*) n FROM files WHERE user_id NOT IN (SELECT id FROM users WHERE gone=0)")[0].n * 1, 0);
});

test('the team can delete an account for someone who asked by email', async () => {
  const u = (await boss.get('team/people?q=lola')).people[0]; assert.equal((await boss.post('team/erase', { id: u.id })).status, 200); assert.equal((await boss.get('team/people?q=lola')).people.length, 0); assert.equal((await boss.get('team/state')).state.team.length, 2, 'the team is somewhere else');
});

test('behind Cloudflare one busy person doesn’t lock out the others, and nobody can pretend to come from there', async () => {
  const tries = async (from, n) => { const p = person(s.site, { 'CF-Connecting-IP': from }); let last; for (let i = 0; i < n; i += 1) last = (await p.post('slip', { what: `Test ${from}`, spot: 'x', build: 30, phone: 'x' })).status; return last; };
  await sweep(); assert.equal(JSON.parse(s.sql("SELECT v FROM settings WHERE k='cloud'")[0].v).length, 6);
  assert.equal(await tries('41.58.1.1', 21), 429); assert.equal(await tries('41.58.1.2', 1), 200); assert.equal(await tries('2c0f:2a80::7', 1), 200); assert.equal(await tries('41.58.1.1', 1), 429);
  // From anywhere else, what it says counts for nothing.
  for (const list of ['["10.1.0.0/16","127.128.0.0/9","fd00:1::/32"]', '[]', '["127.0.0.1","x/8","0.0.0.0/0"]']) { s.sql(`UPDATE settings SET v='${list}' WHERE k='cloud'`); s.sql(`DELETE FROM limits WHERE k='${require('node:crypto').createHash('sha256').update('slip|127.0.0.1').digest('hex')}'`); assert.equal(await tries('41.58.2.1', 21), 429); assert.equal(await tries('41.58.2.2', 1), 429, list); }
  s.sql('DELETE FROM limits'); s.sql('DELETE FROM slips');
});

test('a phone that has the shops only hears that nothing changed, also when it was packed on the way', async () => {
  const p = person(s.site), tag = (await p.call('GET', 'api/front')).headers.get('etag');
  for (const [t, status] of [[tag, 304], [`W/${tag}`, 304], ['"old"', 200]]) assert.equal((await p.call('GET', 'api/front', undefined, { 'If-None-Match': t })).status, status, t);
});

test('the app hears about a newer one, and we hear when it stops working', async () => {
  // It's out, and only the team knows. Everyone else hears when it's pushed, and the download is always the newest.
  const at = (n) => `https://github.com/someone/app/releases/download/build-${n}/malete-marketplace.apk`, told = async () => (await ada.get('front')).app, ours = async () => (await boss.get('team/state')).state.app;
  await sweep(); assert.equal(await told(), null); let a = await ours(); assert.deepEqual([a.build, a.pushed, a.at, a.url], [31, 0, 0, at(31)]);
  assert.equal((await helper.post('team/push', {})).status, 403); assert.equal((await ada.post('team/push', {})).status, 401); assert.equal(await told(), null);
  assert.equal((await boss.post('team/push', {})).status, 200); assert.deepEqual(await told(), { build: 31, least: 0, url: at(31) }); a = await ours(); assert.equal(a.pushed, 31); assert.ok(a.at > 0);
  assert.equal((await boss.post('team/push', {})).status, 409);
  // The next one comes out. Nobody with 31 hears of it, and whoever is older gets the newest.
  s.sql(`UPDATE settings SET v=JSON_SET(v,'$.build',32,'$.url','${at(32)}') WHERE k='app'`); assert.deepEqual(await told(), { build: 31, least: 0, url: at(32) }); assert.equal((await ours()).build, 32);
  await boss.post('team/push', {}); assert.equal((await told()).build, 32);
  // Making old ones update tells them too, pushed or not.
  s.sql(`UPDATE settings SET v=JSON_REMOVE(v,'$.pushed') WHERE k='app'`); assert.equal(await told(), null);
  assert.equal((await boss.post('team/app', { least: 99 })).status, 422); await boss.post('team/app', { least: 30 }); assert.deepEqual(await told(), { build: 30, least: 30, url: at(32) });
  await boss.post('team/app', { least: 0 }); assert.equal(await told(), null);
  for (let i = 0; i < 3; i += 1) await person(s.site).post('slip', { what: 'RangeError', spot: 'cart.dart 40', build: 30, phone: 'Android 11, TECNO KE5' }); const x = (await boss.get('team/state')).state.slips; assert.deepEqual([x.length, x[0].n, x[0].phone], [1, 3, 'Android 11, TECNO KE5']);
});
