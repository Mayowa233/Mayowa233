/** The managers' side over HTTP: kitchens, shop pictures, the sums, people, emails to many people, and paying drivers. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { person, png, serve } = require('./serve.cjs');

let s, boss, helper, shop, kitchen, ada, buyer, bag, rice;
const pw = 'plenty good words', now = Date.now(), DAY = 864e5;
const join = async (name, email, phone) => {
  const p = person(s.site), n = s.mail().length;
  await p.post('signup', { name, email, phone, password: pw, agree: true });
  await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') });
  return p;
};
const state = async (p) => (await p.get(p === boss || p === helper ? 'team/state' : p === ada ? 'driver/state' : 'seller/state')).state;
const sums = async (days = 30) => (await boss.get(`team/sums?days=${days}`)).sums;
const mail = async () => (await boss.get('team/mail')).mail;
/** A finished order, or whatever else is said, straight into the database. */
const order = (o) => {
  const bits = JSON.stringify([{ item: o.item ?? bag, name: o.name ?? 'Canvas backpack', photo: '', option: '', label: '', price: o.price ?? 11200, gets: o.gets ?? 10000, qty: 1 }]);
  const row = { shop_id: 1, bits: `'${bits}'`, code: "'1234'", test: 0, buyer: "'Zainab Musa'", buyer_phone: "'08030000077'", way: "'delivery'", place: "'Hostel B'", fee: 1200, paid: 1, stage: 3, done: now - 4 * DAY, created: now - 5 * DAY, pay: 400, driver_id: 1, ...o };
  for (const k of ['item', 'name', 'price', 'gets']) delete row[k];
  s.sql(`INSERT INTO orders (${Object.keys(row).join(',')}) VALUES (${Object.values(row).join(',')})`);
};
const tick = () => boss.get('me');
/** The checks that run every minute, now. */
const sweep = async () => { s.sql(`DELETE FROM limits WHERE until<=${Date.now() + 61000}`); await tick(); };
const until = async (what, say) => { for (let i = 0; i < 80; i += 1) { if (await what()) return; await tick(); await new Promise((r) => setTimeout(r, 60)); } assert.fail(say); };

before(async () => {
  s = await serve(path.join(__dirname, '../public'), 8197);
  boss = person(s.site);
  await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: pw });
  shop = await join('Fola Ade', 'fola@example.com', '08030000010');
  kitchen = await join('Mama Bisi', 'bisi@example.com', '08030000011');
  ada = await join('Ada Rider', 'ada@example.com', '08030000040');
  buyer = await join('Zainab Musa', 'zainab@example.com', '08030000077');
});
after(() => s?.stop());

test('a shop is for the Marketplace or for Food, and each has its own kinds', async () => {
  assert.equal((await shop.post('seller/shop', { name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate' })).state.shop.side, 'market', 'a shop unless they say so');
  const k = await kitchen.post('seller/shop', { name: 'Mama Bisi Kitchen', side: 'food', kind: 'Bags', area: 'Oke-Odo' });
  assert.deepEqual([k.state.shop.side, k.state.shop.kind, k.state.most], ['food', 'Rice', 7], 'bags aren’t food');
  assert.match((await s.mailTo('bisi@example.com', 'kitchen')).words, /Add a dish/);
  assert.equal((await kitchen.post('seller/shop', { name: 'Mama Bisi Kitchen', side: 'market', kind: 'Bags', area: 'Oke-Odo' })).state.shop.side, 'market', 'can change while it’s empty');
  assert.equal((await kitchen.post('seller/shop', { name: 'Mama Bisi Kitchen', side: 'food', kind: 'Swallow', area: 'Oke-Odo' })).state.shop.kind, 'Swallow');
});

test('a dish needs no size, and nobody asks if it’s used or fits a bike', async () => {
  const dish = { name: 'Jollof rice and chicken', kind: 'Rice', about: 'Smoky jollof with one piece of fried chicken.', used: true, sealed: true, large: true, price: 2500, was: 0, photos: [(await kitchen.photo('photo', png(300, 300))).url], stock: [{ label: '', left: 20 }] };
  assert.equal((await kitchen.post('seller/item', { ...dish, kind: 'Shoes' })).fields.kind, 'Choose where buyers will find it');
  const r = await kitchen.post('seller/item', { ...dish, used: null });
  assert.equal(r.how, 'checking');
  assert.deepEqual([r.state.items[0].used, r.state.items[0].sealed, r.state.items[0].large], [false, false, false]);
  assert.equal((await kitchen.post('seller/shop', { name: 'Mama Bisi Kitchen', side: 'market', kind: 'Rice', area: 'Oke-Odo' })).state.shop.side, 'food', 'it stays a kitchen once something is listed');
  const b = await shop.post('seller/item', { name: 'Canvas backpack', kind: 'Bags', about: 'Strong canvas with a padded back.', used: false, sealed: false, large: false, price: 10000, was: 0, photos: [(await shop.photo('photo', png(300, 300))).url], stock: [{ label: '', left: 20 }] });
  bag = b.state.items[0].id; rice = r.state.items[0].id;
  for (const q of (await state(boss)).items) { assert.equal(q.side, q.id === rice ? 'food' : 'market'); await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' }); }
});

test('food is never filmed: the kitchen accepts it, and a biker comes', async () => {
  const n = s.mail().length;
  await boss.post('team/test-order', { item: rice });
  assert.match((await s.mailTo('bisi@example.com', 'New food order', n)).words, /Accept it within 1 hour/);
  let o = (await state(kitchen)).orders[0];
  assert.ok(Math.abs(o.answerBy - Date.now() - 36e5) < 60000);
  assert.equal((await kitchen.post('seller/order/days', { id: o.id, days: 2 })).status, 400, 'food can’t wait for days');
  assert.equal((await kitchen.post('seller/order/film', { id: o.id })).status, 400);
  o = (await kitchen.post('seller/order/accept', { id: o.id })).state.orders[0];
  assert.deepEqual([o.stage, o.accepted > 0, o.video], [1, true, '']);
  assert.equal((await kitchen.post('seller/order/accept', { id: o.id })).status, 409, 'only once');
  // Someone who comes for it is told when it's ready.
  await boss.post('team/test-order', { item: rice, way: 'pickup' });
  o = (await state(kitchen)).orders[0];
  assert.equal((await kitchen.post('seller/order/ready', { id: o.id })).status, 409, 'accepted first');
  assert.equal((await kitchen.post('seller/order/accept', { id: o.id })).state.orders[0].stage, 0);
  assert.equal((await kitchen.post('seller/order/ready', { id: o.id })).state.orders[0].stage, 2);
  s.sql("UPDATE orders SET cancelled='Only a test' WHERE test=1");
});

test('sellers choose their shop’s picture, or have ours back', async () => {
  assert.equal((await state(shop)).shop.photo, '');
  const mine = (await shop.photo('photo', png(600, 400))).url, theirs = (await kitchen.photo('photo', png(600, 400))).url;
  assert.equal((await shop.post('seller/photo', { photo: theirs })).status, 400, 'only their own photo');
  assert.equal((await shop.post('seller/photo', { photo: mine })).state.shop.photo, mine);
  assert.equal((await state(boss)).shops.find((x) => x.shop === 'Fola Wears').photo, mine);
  assert.equal((await person(s.site).call('GET', mine.slice(1))).status, 200);
  assert.equal((await boss.post('team/shop-picture', { id: 1, note: '' })).status, 422, 'the team has to say why');
  await boss.post('team/shop-picture', { id: 1, note: 'It shows someone else’s shop.' });
  assert.equal((await state(shop)).shop.photo, '');
  assert.match((await s.mailTo('fola@example.com', 'We took down the picture')).words, /someone else’s shop/);
  await shop.post('seller/photo', { photo: mine });
  assert.equal((await shop.post('seller/photo', { photo: '' })).state.shop.photo, '');
});

test('every naira is accounted for', async () => {
  const f = async (k) => (await ada.photo(k, png(300, 300))).url;
  await ada.post('driver/apply', { vehicle: 'Motorbike', plate: 'abc 123', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: await f('photo'), paper: await f('private'), licence: await f('private'), ride: await f('private') });
  await boss.post('team/driver', { id: 1, do: 'approve' });
  order({ buyer_id: 5 });                                                                             // 11,200 + 1,200. Seller 10,000, driver 400: we keep 2,000.
  order({ shop_id: 2, item: rice, name: 'Jollof rice', price: 2800, gets: 2500, buyer_id: 5 });       // 2,800 + 1,200. Seller 2,500, driver 400: we keep 1,100.
  order({ way: "'pickup'", fee: 0, driver_id: 'NULL', pay: 0 });                                      // 11,200. We keep 1,200.
  order({ stage: 0, done: 0, driver_id: 'NULL', pay: 0, cancelled: "'Not filmed'" });                // All of it goes back.
  order({ stage: 2, done: 0, cancelled: "'The buyer changed their mind.'", back: "'They changed their mind'" }); // They get 11,200 back, and their 1,200 pays for the trip: 800.
  order({ stage: 2, done: 0, cancelled: "'The buyer said it was damaged.'", back: "'It’s damaged'" }); // All of it goes back, and the seller pays the biker: 0.
  order({ created: now - 40 * DAY, done: now - 39 * DAY });
  order({ test: 1 });
  order({ paid: 0 });
  const t = await sums(30), n = t.now;
  assert.deepEqual([n.orders, n.done, n.going, n.cancelled], [6, 3, 0, 3]);
  assert.equal(n.paid, 12400 + 4000 + 11200 + 12400 + 12400 + 12400);
  assert.equal(n.back, 12400 + 11200 + 12400);
  assert.equal(n.sellers, 22500);
  assert.equal(n.drivers, 1600);
  assert.equal(n.trips, 400);
  assert.equal(n.kept, 2000 + 1100 + 1200 + 800);
  assert.equal(n.fee + n.delivery - n.drivers + n.trips, n.kept, 'our fee and the deliveries, less the bikers');
  assert.equal(n.sales, 11200 + 2800 + 11200, 'what was bought, without the deliveries');
  assert.deepEqual([n.market, n.food], [22400, 2800]);
  assert.equal(t.by, 'day'); assert.equal(t.bars.length, 30);
  assert.equal(t.bars.reduce((a, b) => a + b.sales, 0), n.sales);
  assert.equal(t.bars.reduce((a, b) => a + b.kept, 0), n.kept);
  assert.ok(t.bars.every((b) => b.sales === b.market + b.food));
  assert.deepEqual([t.before.orders, t.before.sales], [1, 11200], 'the 30 days before');
  assert.deepEqual(t.topShops.map((x) => [x.name, x.sum, x.count]), [['Fola Wears', 22400, 2], ['Mama Bisi Kitchen', 2800, 1]]);
  assert.equal(t.topItems[0].name, 'Canvas backpack');
  assert.equal((await sums(7)).now.sales, n.sales); assert.equal((await sums(1)).now.orders, 0);
  for (const [d, by] of [[90, 'week'], [365, 'month'], [0, 'week']]) { const x = await sums(d); assert.deepEqual([x.by, x.now.orders], [by, 7], `${d} days`); assert.equal(x.bars.reduce((a, b) => a + b.sales, 0), x.now.sales); }
  assert.equal((await sums(0)).before, null);
  assert.deepEqual([n.people, t.all.kitchens, t.all.drivers], [5, 1, 1]);
  const page = (await boss.get('team/shop?id=1')).shop;
  assert.deepEqual([page.orders, page.cancelled, page.gets, page.items.length], [3, 3, 30000, 1]);
});

test('the orders open in a spreadsheet, and nothing in it runs', async () => {
  order({ buyer: "'=HYPERLINK(1)'", way: "'pickup'", fee: 0, driver_id: 'NULL', pay: 0, created: now });
  const r = await boss.call('GET', 'api/team/orders.csv?days=30'), text = await r.text(), lines = text.trim().split('\n');
  assert.match(r.headers.get('content-type'), /csv/);
  assert.equal(lines.length, 8);
  assert.match(lines[0], /Order,Date,Shop/);
  assert.match(text, /'=HYPERLINK\(1\)/);
  assert.doesNotMatch(text, /,=HYPERLINK/);
  s.sql("DELETE FROM orders WHERE buyer LIKE '=%'");
});

test('older orders can be found', async () => {
  const find = async (q) => (await boss.get(`team/orders?q=${encodeURIComponent(q)}`)).orders;
  const [{ id }] = s.sql('SELECT MIN(id) id FROM orders WHERE test=0');
  assert.equal((await find(`MM-${id}`))[0].id, `MM-${id}`);
  assert.equal((await find(`${id + 1}`))[0].shop, 'Mama Bisi Kitchen');
  assert.equal((await find('jollof rice')).length, 3);
  assert.equal((await find('0803 000 0077')).length, 8);
  assert.deepEqual([(await find('%')).length, (await find('')).length], [0, 0]);
  assert.equal((await find(`mm${id}`))[0].by.name, 'Ada Rider');
});

test('drivers are paid once, for real trips', async () => {
  const { drivers } = (await state(boss)).money;
  assert.deepEqual(drivers.map((d) => [d.name, d.sum, d.count]), [['Ada Rider', 2000, 5]]);
  assert.equal((await boss.post('team/driver-paid', { driver: 1, sum: 1 })).status, 409);
  const n = s.mail().length;
  assert.deepEqual((await boss.post('team/driver-paid', { driver: 1, sum: 2000 })).state.money.drivers, []);
  await s.mailTo('ada@example.com', 'We sent you ₦2,000', n);
  assert.equal((await boss.post('team/driver-paid', { driver: 1, sum: 2000 })).status, 409);
});

test('who shares the profit has to add up', async () => {
  assert.deepEqual((await state(boss)).shares, []);
  assert.match((await boss.post('team/shares', { list: [{ name: 'One', part: 60 }, { name: 'Two', part: 50 }] })).fields.shares, /more than 100%/);
  assert.match((await boss.post('team/shares', { list: [{ name: '', part: 60 }] })).fields.shares, /name/);
  assert.match((await boss.post('team/shares', { list: [{ name: 'One', part: 0 }] })).fields.shares, /how much One gets/);
  assert.deepEqual((await boss.post('team/shares', { list: [{ name: 'One', part: 60 }, { name: 'Two', part: 12.5 }, { name: '', part: 0 }] })).state.shares, [{ name: 'One', part: 60 }, { name: 'Two', part: 12.5 }]);
});

test('helpers check things, and only managers see the money and email everyone', async () => {
  const r = await boss.post('team/invite', { email: 'help@example.com', helper: true });
  assert.match(r.link, /\/vis-ghf1\/join\?key=/);
  assert.match((await s.mailTo('help@example.com', 'Join the Malete')).words, /\/vis-ghf1\/join/);
  helper = person(s.site);
  await helper.post('team/join', { key: r.link.split('key=')[1], name: 'Kemi Help', email: 'help@example.com', phone: '08030000021', password: pw });
  assert.deepEqual([(await helper.get('me')).who.team, (await helper.get('me')).who.manager], [true, false]);
  const st = await state(helper);
  assert.equal(st.me.manager, false);
  for (const k of ['money', 'team', 'log', 'ai', 'shares', 'pay']) assert.equal(k in st, false, k);
  for (const at of ['team/sums', 'team/people', 'team/person?id=1', 'team/mail', 'team/orders.csv']) assert.equal((await helper.get(at)).status, 403, at);
  for (const at of ['person', 'driver-paid', 'shares', 'mail-look', 'mail', 'mail-stop', 'mail-day', 'role', 'paid', 'refunded', 'pay', 'ai', 'invite', 'remove']) assert.equal((await helper.post(`team/${at}`, { id: 1, shop: 1 })).status, 403, at);
  for (const at of ['team/sums', 'team/people', 'team/mail', 'team/shop?id=1', 'team/orders?q=a']) { assert.equal((await shop.get(at)).status, 403, at); assert.equal((await person(s.site).get(at)).status, 401, at); }
  assert.equal((await helper.get('team/orders?q=Jollof')).orders.length, 3);
  const id = (await state(boss)).team.find((x) => x.name === 'Kemi Help').id;
  assert.equal((await boss.post('team/role', { id, manager: true })).state.team.find((x) => x.id === id).manager, true);
  assert.equal((await helper.get('team/sums')).status, 200);
  assert.equal((await boss.post('team/role', { id: 1, manager: false })).status, 400, 'not their own');
  await boss.post('team/role', { id, manager: false });
  assert.equal((await helper.get('team/sums')).status, 403);
});

test('people can be found and paused', async () => {
  const list = async (q) => (await boss.get(`team/people?${q}`));
  assert.equal((await list('')).count, 6);
  assert.deepEqual((await list('who=customers')).people.map((p) => [p.name, p.orders, p.spent]), [['Zainab Musa', 2, 16400]]);
  assert.deepEqual([(await list('who=shops')).count, (await list('who=food')).count, (await list('who=drivers')).count], [2, 1, 1]);
  for (const q of ['Zainab', 'zainab@example.com', '0803 000 0077']) assert.equal((await list(`q=${encodeURIComponent(q)}`)).people[0].name, 'Zainab Musa', q);
  assert.equal((await list('q=Kitchen')).people[0].shop, 'Mama Bisi Kitchen');
  assert.equal((await list('q=%25')).count, 0);
  const id = (await list('q=Zainab')).people[0].id;
  assert.equal((await boss.get(`team/person?id=${id}`)).person.bought.length, 2);
  assert.equal((await boss.post('team/person', { id, blocked: true })).status, 422, 'says why');
  assert.equal((await boss.post('team/person', { id, blocked: true, note: 'Many false reports.' })).person.blocked, true);
  assert.equal((await buyer.get('seller/state')).status, 401, 'logged out everywhere');
  assert.match((await buyer.post('login', { login: 'zainab@example.com', password: pw })).error, /paused/);
  await s.mailTo('zainab@example.com', 'Your account is paused');
  assert.equal((await list('who=paused')).count, 1);
  assert.equal((await boss.post('team/person', { id, blocked: false })).person.blocked, false);
  assert.equal((await boss.post('team/person', { id: 1, blocked: true, note: 'Oops oops' })).status, 400, 'not themselves');
});

const news = { who: 'shops', subject: 'New this week', words: 'Hello {name},\n\nBuyers can now see your shop picture.' };
test('an email goes to a whole group, with each name in it and a way to stop', async () => {
  const m = await mail();
  assert.deepEqual([m.groups.everyone.every, m.groups.customers.every, m.groups.shops.every, m.groups.market.every, m.groups.food.every, m.groups.drivers.every], [5, 1, 2, 1, 1, 1], 'the first person came with a link, so their address was never checked');
  assert.deepEqual([m.day, m.most], [100, 50]);
  assert.deepEqual(Object.keys((await boss.post('team/mail', { who: 'shops', button: 'Open', link: 'not a link' })).fields).sort(), ['link', 'subject', 'words']);
  assert.equal((await boss.post('team/mail', { ...news, who: 'aliens' })).fields.who, 'Choose who gets it');
  const look = (await boss.post('team/mail-look', { ...news, words: `${news.words} <b>`, button: 'Open your shop', link: '/shop' })).html;
  assert.match(look, /Hello Team,/); assert.match(look, /&lt;b&gt;/); assert.match(look, /href="http:\/\/localhost:8197\/shop"/); assert.match(look, /Stop these emails/);
  let n = s.mail().length;
  assert.equal((await boss.post('team/mail', { ...news, test: true })).tested, 'team@example.com');
  assert.match((await s.mailTo('team@example.com', 'Test: New this week', n)).words, /Hello Team,/);
  n = s.mail().length;
  assert.equal((await boss.post('team/mail', { ...news, button: 'See it', link: 'maletemarketplace.tech/shop' })).mail.sends[0].people, 2);
  assert.equal((await boss.post('team/mail', { ...news, button: 'See it', link: 'maletemarketplace.tech/shop' })).status, 409, 'not twice by accident');
  await until(async () => (await mail()).sends[0].sent === 2, 'both sent');
  const got = s.mail().slice(n);
  assert.deepEqual(got.map((x) => x.to).sort(), ['bisi@example.com', 'fola@example.com']);
  assert.match(got.find((x) => x.to === 'bisi@example.com').words, /Hello Mama,[\s\S]*See it \| https:\/\/maletemarketplace\.tech\/shop/);
  const stop = new URL(got.find((x) => x.to === 'bisi@example.com').stop);
  const at = stop.pathname.slice(1) + stop.search, out = person(s.site);
  assert.match(await (await out.call('GET', at)).text(), /Yes, stop them/);
  assert.equal((await mail()).groups.shops.news, 2, 'opening the page changes nothing');
  assert.equal((await out.call('GET', at.replace(/k=../, 'k=zz'))).status, 404);
  assert.match(await (await fetch(stop, { method: 'POST', body: 'List-Unsubscribe=One-Click', headers: { 'Content-Type': 'application/x-www-form-urlencoded' } })).text(), /We’ve stopped them/);
  assert.equal((await mail()).groups.shops.news, 1);
  n = s.mail().length;
  await boss.post('team/mail', { ...news, subject: 'More news' });
  await until(async () => (await mail()).sends[0].left === 0, 'sent');
  assert.deepEqual(s.mail().slice(n).map((x) => x.to), ['fola@example.com']);
  n = s.mail().length;
  await boss.post('team/mail', { ...news, subject: 'Our rules have changed', must: true });
  await until(async () => (await mail()).sends[0].left === 0, 'sent');
  const must = s.mail().slice(n);
  assert.equal(must.length, 2, 'everyone gets what they must know'); assert.equal('stop' in must[0], false);
  const id = (await boss.get('team/people?q=Zainab')).people[0].id;
  assert.equal((await boss.post('team/mail', { ...news, user: id, subject: 'Your order' })).mail.sends[0].who, 'person');
  await s.mailTo('zainab@example.com', 'Your order');
});

test('emails to many people leave room for codes and orders, and can be stopped', async () => {
  for (let i = 0; i < 70; i += 1) s.sql(`INSERT INTO users (name,email,phone,pass,email_ok,terms,created) VALUES ('Extra ${i}','x${i}@example.com','0810000${String(1000 + i)}','x',1,1,${now})`);
  s.sql('DELETE FROM mail_sent');
  const n = s.mail().length;
  assert.equal((await boss.post('team/mail', { ...news, who: 'everyone', subject: 'To everyone' })).mail.sends[0].people, 74);
  await until(async () => (await mail()).sends[0].sent === 50, 'half of the 100');
  for (let i = 0; i < 4; i += 1) await tick();
  const m = await mail();
  assert.deepEqual([m.sends[0].sent, m.sends[0].left, m.room, m.today], [50, 24, 0, 50]);
  await buyer.post('login/send', { email: 'zainab@example.com' });
  await s.mailTo('zainab@example.com', 'is your Malete', n);
  assert.equal((await mail()).today, 51, 'a code still goes out');
  assert.equal((await boss.post('team/mail-stop', { id: m.sends[0].id })).mail.sends[0].left, 0);
  assert.equal((await boss.post('team/mail-stop', { id: m.sends[0].id })).status, 409);
  assert.equal((await boss.post('team/mail-day', { day: 5 })).status, 422);
  assert.deepEqual([(await boss.post('team/mail-day', { day: 1000 })).mail.day, (await mail()).most], [1000, 800]);
  assert.equal(new Set(s.mail().slice(n).filter((x) => x.subject === 'To everyone').map((x) => x.to)).size, 50, 'nobody got it twice');
});

test('the old address says nothing about the new one', async () => {
  for (const at of ['team', 'team/items', 'team.html', 'team.webmanifest']) assert.doesNotMatch(await (await person(s.site).call('GET', at)).text(), /vis-ghf1/i, at);
});
