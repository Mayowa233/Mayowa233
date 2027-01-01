/** Our checks of items and videos, large items, the 12% and the terms, over HTTP. A pretend matching program answers. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const fs = require('node:fs'), path = require('node:path');
const { jpeg, matcher } = require('./matcher.cjs');
const { mp4, person, serve } = require('./serve.cjs');

let s, match, seller, boss, driver, items = {};
const pw = 'plenty good words', frames = [];
const join = async (name, email, phone) => {
  const p = person(s.site), n = s.mail().length;
  await p.post('signup', { name, email, phone, password: pw, agree: true });
  assert.equal((await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') })).who.user.email, email);
  return p;
};
const draft = async (more = {}) => ({ name: 'Canvas backpack', kind: 'Bags', about: 'Strong canvas with a padded back and two pockets.', used: false, sealed: false, large: false, price: 10000, was: 0, photos: [(await seller.photo()).url], stock: [{ label: '', left: 5 }], ...more });
const state = async (p = seller) => (await p.get(p === seller ? 'seller/state' : p === boss ? 'team/state' : 'driver/state')).state;
const order = async (item, way = 'delivery') => (await boss.post('team/test-order', { item, way })).state.orders[0];
const real = (id) => s.sql(`UPDATE orders SET test=0, buyer_id=(SELECT id FROM users WHERE email='bisi@example.com') WHERE id=${id.replace(/\D/g, '')}`);
/** What has come back to the buyer's wallet for an order. */
const back = async (id) => Number(s.sql(`SELECT COALESCE(SUM(sum),0) n FROM wallet WHERE order_id=${id.slice(3)}`)[0].n);
const record = async (id, more = {}) => seller.post('seller/order/film', { id, video: (await seller.video()).url, frames, ...more });
/** The seller records it, and accepts it. */
const film = async (id) => { const r = await record(id); return r.error ? r : seller.post('seller/order/accept', { id }); };
const approve = async () => { for (const q of (await state(boss)).items) await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' }); };

before(async () => {
  match = await matcher();
  s = await serve(path.join(__dirname, '../public'), 8194, match.url);
  frames.push(jpeg(), `data:image/jpeg;base64,${jpeg()}`);
  boss = person(s.site);
  await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: pw });
  seller = await join('Fola Ade', 'fola@example.com', '08030000010');
  await seller.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate' });
  driver = await join('Ada Rider', 'ada@example.com', '08030000040');
});
after(() => { s?.stop(); match?.stop(); });

test('nobody sells or delivers before agreeing to the terms', async () => {
  s.sql("UPDATE users SET terms=0 WHERE email IN ('fola@example.com','ada@example.com')");
  assert.equal((await seller.get('me')).who.agreed, false);
  assert.equal((await seller.post('seller/item', await draft())).status, 409);
  assert.equal((await driver.post('driver/apply', {})).status, 422);
  for (const p of [seller, driver]) assert.equal((await p.post('agree')).who.agreed, true);
  assert.equal((await driver.post('driver/apply', {})).status, 422);
});

test('a name can say that something is large', async () => {
  const r = await seller.post('seller/item', await draft());
  assert.equal(r.how, 'checking');
  items.bag = r.state.items[0].id;
  const fridge = await draft({ name: 'LG double door fridge', kind: 'Home', about: 'It cools very well and has a freezer.', used: true, price: 180000 });
  assert.deepEqual((await seller.post('seller/item', fridge)).ask, { about: 'large', list: [] });
  for (const [name, big] of [['Fridge magnets', false], ['Bedsheet and pillow cases', false], ['Six-spring mattress', true], ['Mattress cover', false], ['43 inch Samsung TV', false], ['55 inch Samsung TV', true], ['Gas cooker', true], ['Generator', true], ['Bed lamp', false], ['Reading table', true], ['Wardrobe', true], ['Leather belt', false]])
    assert.equal((await seller.post('seller/item', { ...fridge, name })).ask?.about === 'large', big, name);
  const kept = await seller.post('seller/item', { ...fridge, sureSize: true });
  assert.equal(kept.how, 'checking', 'the seller can carry on');
  assert.equal(kept.state.items[0].large, false);
  assert.match((await state(boss)).items.find((i) => i.name === fridge.name).noticed.join(), /seller says a bike can carry it/);
  const big = await seller.post('seller/item', { ...fridge, name: 'Thermocool fridge', large: true });
  assert.equal(big.state.items[0].large, true);
  items.fridge = big.state.items[0].id;
});

test('what a seller writes is checked for what can’t be sold, and for ways round the app', async () => {
  const says = async (more) => (await seller.post('seller/item', await draft(more))).ask?.list ?? [];
  for (const [name, has] of [['Tramadol 225mg', /medicines/], ['Pack of cigarettes', /Cigarettes/], ['Shisha pot', /Cigarettes/], ['Ladies nude heels', null], ['Water gun toy', null], ['Hot glue gun', null], ['Bottle of vodka', /Alcohol/], ['Wine red gown', null], ['WAEC expo', /exam papers/], ['Certificate frame', null], ['WAEC past questions', null], ['Netflix account', /Accounts/], ['SIM card holder', null], ['German shepherd puppies', /Animals/], ['Nike Air Max 1:1', /Copies/], ['Football boots', null], ['Baby walker', null], ['Pistol', /Weapons/]]) {
    const list = await says({ name });
    if (has) assert.match(list.join(), has, name); else assert.deepEqual(list, [], name);
  }
  for (const [about, has] of [['Strong bag. Call me on 0803 123 4567 before you buy.', /phone number/], ['Strong bag. WhatsApp me on +234 803 123 4567.', /phone number/], ['Pay to my Opay account 8031234567 and I send it.', /number/], ['See more of my bags on www.folabags.com today.', /link/], ['Follow my page @folabags for more bags like it.', /link/], ['Size 42, 300 grams, bought in 2024 for my shop.', null], ['It has 1000 pages. The code on it is 978 0 14.', null], ['It fits a phone, a book and a bottle.', null]]) {
    const list = await says({ about });
    if (has) assert.match(list.join(), has, about); else assert.deepEqual(list, [], about);
  }
});

test('a price that looks like a typing mistake is asked about once', async () => {
  const says = async (more) => (await seller.post('seller/item', await draft(more))).ask?.list ?? [];
  assert.match((await says({ price: 1500, about: 'A strong canvas bag. It goes for ₦15,000 only.' })).join(), /You wrote ₦15,000/);
  assert.match((await says({ price: 1500, about: 'A strong canvas bag. It goes for 15k only.' })).join(), /You wrote ₦15,000/);
  assert.deepEqual(await says({ price: 15000, about: 'A strong canvas bag. It goes for 15k only.' }), []);
  assert.match((await says({ price: 1500, was: 18000 })).join(), /missing zero/);
  assert.deepEqual(await says({ price: 15000, was: 18000 }), []);
});

test('photos that are dark, small, or another shop’s are noticed', async () => {
  const other = await join('Bisi Ade', 'bisi@example.com', '08030000060');
  await other.post('seller/shop', { agree: true, name: 'Bisi Bags', kind: 'Bags', area: 'Under G' });
  const scene = (light, w = 600) => Buffer.from(execFileSync('php', ['-r', `mt_srand(4);$i=imagecreatetruecolor(${w},${w});for($n=0;$n<40;$n++){$v=fn()=>(int)(mt_rand(40,255)*${light});imagefilledrectangle($i,$x=mt_rand(0,${w}),$y=mt_rand(0,${w}),$x+mt_rand(20,${w}/2),$y+mt_rand(20,${w}/2),imagecolorallocate($i,$v(),$v(),$v()));}imagejpeg($i,null,92);`]));
  const put = async (who, bytes, more = {}) => who.post('seller/item', await draft({ photos: [(await who.photo('photo', bytes)).url], ...more }));
  assert.match((await put(seller, scene(0.12))).ask.list.join(), /too dark/);
  const tiny = await put(seller, scene(1, 200)); assert.match(JSON.stringify(tiny.ask ?? tiny.fields ?? tiny.error), /too small/);
  assert.equal((await put(seller, scene(1))).how, 'checking');
  const r = await put(other, scene(1), { name: 'Travel bag' });
  assert.match(r.ask.list.join(), /Another shop uses the same photo/);
  assert.equal((await put(seller, scene(1), { name: 'Travel bag' })).how, 'checking', 'their own photo is fine');
});

test('the matching program says when a photo shows something else, once, and the team sees it if they carry on', async () => {
  match.asked = []; match.says = { looks: 'a shoe' };
  const d = await draft({ name: 'Leather bag' });
  assert.deepEqual((await seller.post('seller/item', d)).ask, { about: 'problems', list: ['The photo looks like a shoe. Check that it shows Leather bag.'] });
  const [q] = match.asked;
  assert.deepEqual([q.at, q.key, q.name, q.kind, q.photos.length], ['look', 'only-for-tests', 'Leather bag', 'Bags', 1]);
  assert.ok(!/Fola|0803|example\.com|school gate/.test(JSON.stringify(q)), 'nothing about the seller is sent');
  const r = await seller.post('seller/item', { ...d, sure: true });
  assert.equal(r.how, 'checking');
  assert.equal((await state(boss)).items.find((i) => i.name === 'Leather bag').noticed.length, 1);
  match.says = null; match.asked = [];
  assert.equal((await seller.post('seller/item', { ...r.state.items[0], used: undefined })).fields.used, 'Say if it’s new or used');
  await approve();
  assert.equal((await seller.post('seller/item', { ...(await state()).items.find((i) => i.name === 'Leather bag'), price: 12000 })).how, 'saved');
  assert.equal(match.asked.length, 0, 'a new price isn’t looked at');
  assert.match((await seller.post('seller/item', { ...(await state()).items.find((i) => i.name === 'Leather bag'), name: 'Leather hand bag', price: 1000 })).ask.list.join(), /It was ₦12,000 before/);
  match.says = { status: 500 };
  assert.equal((await seller.post('seller/item', await draft({ name: 'Tote' }))).how, 'checking', 'nothing stops when it’s broken');
  match.says = null;
});

test('there’s no key to set any more, and an old one is deleted', async () => {
  assert.equal((await boss.post('team/ai', { key: 'hello' })).status, 404);
  assert.equal((await state(boss)).ai, undefined);
});

test('a buyer pays 12% more and ₦1,200 for delivery, and the seller gets their price', async () => {
  await approve();
  const o = await order(items.bag), mine = (await state()).orders[0];
  assert.deepEqual([o.lines[0].price, o.lines[0].gets, o.fee], [11200, 10000, 1200]);
  assert.equal(mine.lines[0].gets, 10000);
  assert.deepEqual([(await state()).fee, (await state(boss)).fee], [12, 12]);
  assert.equal((await order(items.bag, 'pickup')).fee, 0);
  await boss.post('team/order', { id: (await state(boss)).orders[0].id, do: 'cancel', note: 'Only a test' });
  await boss.post('team/order', { id: o.id, do: 'cancel', note: 'Only a test' });
});

test('a video is scored, the seller accepts, and the biker and the team see the score', async () => {
  const f = async (k) => (await driver.photo(k)).url;
  await driver.post('driver/apply', { agree: true, vehicle: 'Motorbike', plate: 'abc 123', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: await f('photo'), paper: await f('private'), licence: await f('private'), ride: await f('private') });
  await boss.post('team/driver', { id: (await state(boss)).drivers[0].id, do: 'approve' });
  await driver.post('driver/duty', { on: true });
  const { id } = await order(items.bag);
  match.asked = []; match.says = { score: 23, notes: ['dark'] };
  const video = (await seller.video()).url;
  let o = (await seller.post('seller/order/film', { id, video, frames: [...frames, 'bm90IGEgcGhvdG8=', 5] })).state.orders[0];
  assert.deepEqual([o.stage, o.accepted, o.score, o.checking, o.look], [0, 0, 23, false, ['This doesn’t look like Canvas backpack.', 'The video is dark.']]);
  assert.equal((await state(driver)).free.length, 0, 'no biker is called yet');
  const [q] = match.asked;
  assert.deepEqual([q.at, q.id, q.frames.length, q.items.length, q.items[0].name, q.items[0].photos.length], ['match', video.split('/').at(-1), 2, 1, 'Canvas backpack', 1]);
  assert.ok(!/Test address|Test buyer/.test(JSON.stringify(q)), 'nothing about the buyer is sent');
  await seller.post('seller/order/film', { id, video }); await seller.post('seller/order/score', { id });
  assert.equal(match.asked.length, 1, 'one video is worked out once');
  // Recorded again, and still low: the seller decides.
  match.says = { score: 31 };
  o = (await record(id)).state.orders[0];
  assert.deepEqual([o.score, o.look], [31, ['This doesn’t look like Canvas backpack.']]);
  assert.equal((await seller.post('seller/order/accept', { id })).state.orders[0].stage, 1);
  await s.mailTo('team@example.com', '31% match');
  const free = (await state(driver)).free[0];
  assert.deepEqual([free.score, free.look, free.video], [31, ['This doesn’t look like Canvas backpack.'], o.video]);
  const job = (await driver.post('driver/take', { id })).state.mine[0];
  assert.deepEqual([job.score, job.look], [31, free.look]);
  o = (await state(boss)).orders[0];
  assert.deepEqual([o.score, o.noticed], [31, free.look]);
  // The team can ask for another video, which frees the biker.
  assert.equal((await boss.post('team/order', { id, do: 'refilm' })).status, 422);
  await boss.post('team/order', { id, do: 'refilm', note: 'It isn’t the item they bought.' });
  o = (await state()).orders[0];
  assert.deepEqual([o.stage, o.driver, o.video, o.score], [0, null, '', null]);
  assert.match(o.problem, /isn’t the item/);
  assert.equal((await state(driver)).mine.length, 0);
  match.says = null;
  o = (await film(id)).state.orders[0];
  assert.deepEqual([o.stage, o.score, o.look], [1, 88, []]);
  assert.deepEqual((await state(boss)).orders[0].noticed, []);
  await boss.post('team/order', { id, do: 'cancel', note: 'Only a test' });
});

test('when many videos are being checked, a seller waits for their turn, and never for long', async () => {
  const { id } = await order(items.bag), n = id.slice(3), kept = () => fs.readdirSync(path.join(s.dir, 'files'), { recursive: true }).filter((f) => f.endsWith('-f')).length;
  match.says = { wait: true };
  let o = (await record(id)).state.orders[0];
  assert.deepEqual([o.checking, o.score], [true, null]); assert.equal(kept(), 1);
  match.says = { score: 90 };
  o = (await seller.post('seller/order/score', { id })).state.orders[0];
  assert.deepEqual([o.checking, o.score], [false, 90]); assert.equal(kept(), 0, 'the pictures are gone once there’s a score');
  // A turn that never comes, and a program that isn't there.
  match.says = { wait: true }; await record(id);
  s.sql(`UPDATE orders SET ai=JSON_SET(ai,'$.since',${Date.now() - 155000}) WHERE id=${n}`);
  o = (await seller.post('seller/order/score', { id })).state.orders[0];
  assert.deepEqual([o.checking, o.score, o.look], [false, null, []]); assert.equal(kept(), 0);
  match.says = { status: 500 };
  o = (await record(id)).state.orders[0];
  assert.deepEqual([o.checking, o.score], [false, null]);
  match.says = null; match.asked = [];
  o = (await record(id, { frames: [] })).state.orders[0];
  assert.deepEqual([o.checking, o.score, match.asked.length], [false, null, 0], 'a phone that sent no pictures');
  assert.equal((await seller.post('seller/order/accept', { id })).state.orders[0].stage, 1, 'the order goes on without a score');
  await boss.post('team/order', { id, do: 'cancel', note: 'Only a test' });
});

test('recording at the last minute leaves time to look at the score', async () => {
  const { id } = await order(items.bag), n = id.slice(3), left = async () => ((await state()).orders[0].answerBy - Date.now()) / 60000;
  s.sql(`UPDATE orders SET answer_by=${Date.now() + 60000} WHERE id=${n}`);
  await record(id); assert.ok(await left() > 9 && await left() < 11);
  s.sql(`UPDATE orders SET answer_by=${Date.now() + 60000} WHERE id=${n}`);
  await record(id); assert.ok(await left() < 2, 'only once');
  await boss.post('team/order', { id, do: 'cancel', note: 'Only a test' });
});

test('a video can’t be used for two orders', async () => {
  const a = await order(items.bag), b = await order(items.bag), video = (await seller.video()).url;
  await seller.post('seller/order/film', { id: a.id, video, frames });
  assert.match((await seller.post('seller/order/film', { id: b.id, video, frames })).fields.video, /older video/);
  for (const { id } of [a, b]) await boss.post('team/order', { id, do: 'cancel', note: 'Only a test' });
});

test('old videos are deleted, and the ones still needed are kept', async () => {
  const a = await order(items.bag), b = await order(items.bag), day = 864e5, at = (id) => `id='${id.split('/').at(-1)}'`;
  const [va, vb] = [(await record(a.id)).state, (await record(b.id)).state].map((st, i) => st.orders.find((o) => o.id === [a, b][i].id).video), loose = (await seller.video()).url, fresh = (await seller.video()).url;
  await boss.post('team/order', { id: a.id, do: 'cancel', note: 'Only a test' });
  s.sql(`UPDATE files SET created=${Date.now() - 40 * day} WHERE ${at(va)} OR ${at(vb)} OR ${at(loose)}`);
  s.sql(`UPDATE orders SET created=${Date.now() - 40 * day} WHERE id=${a.id.slice(3)}`);
  s.sql('DELETE FROM limits WHERE until<=' + (Date.now() + 61000)); await person(s.site).get('me');
  const left = s.sql("SELECT id FROM files WHERE kind='video'").map((f) => f.id), has = (v) => left.includes(v.split('/').at(-1));
  assert.deepEqual([has(va), has(vb), has(loose), has(fresh)], [false, true, false, true]);
  assert.equal((await state()).orders.find((o) => o.id === a.id).video, '');
  await boss.post('team/order', { id: b.id, do: 'cancel', note: 'Only a test' });
});

test('the team can say a video is fine', async () => {
  const { id } = await order(items.bag);
  match.says = { score: 40 };
  await film(id); match.says = null;
  assert.equal((await state(boss)).orders[0].noticed.length, 1);
  assert.deepEqual((await boss.post('team/order', { id, do: 'looked' })).state.orders[0].noticed, []);
  await boss.post('team/order', { id, do: 'cancel', note: 'Only a test' });
});

test('a large item starts a chat, costs nothing to deliver, and never calls a biker', async () => {
  const n = s.mail().length, o = await order(items.fridge);
  assert.deepEqual([o.way, o.fee, o.lines[0].price], ['seller', 0, 201600]);
  real(o.id);
  let st = await state();
  const chat = st.chats[0];
  assert.equal(chat.unread, 1);
  assert.ok(chat.messages[0].auto);
  assert.match(chat.messages[0].text, /Can you deliver it to Test address/);
  assert.equal((await seller.post('seller/chat/start', { id: o.id })).chat, chat.id, 'the same chat');
  st = (await film(o.id)).state;
  assert.equal(st.orders[0].stage, 2);
  assert.ok(st.orders[0].phone, 'the seller needs the number to deliver it');
  assert.equal((await state(driver)).free.length, 0);
  assert.ok(!s.mail().slice(n).some((m) => m.to === 'ada@example.com'));
  assert.ok((await seller.post('seller/order/hand', { id: o.id, code: o.code === '0000' ? '0001' : '0000' })).fields.code);
  assert.equal((await seller.post('seller/order/hand', { id: o.id, code: o.code })).state.orders[0].stage, 3);
  // They couldn't agree.
  const b = await order(items.fridge); real(b.id);
  assert.equal((await seller.post('seller/order/untaken', { id: b.id, why: 'We couldn’t agree on delivery' })).status, 400, 'before recording it’s a normal cancel');
  await film(b.id);
  assert.match((await seller.post('seller/order/untaken', { id: b.id, why: 'We couldn’t agree on delivery' })).state.orders[0].cancelled, /agree/);
  assert.equal(await back(b.id), 201600);
});

test('a driver who finds it too big leaves it with the seller, and the buyer gets the delivery fee back', async () => {
  const o = await order(items.bag); real(o.id);
  await film(o.id);
  assert.equal((await driver.post('driver/too-big', { id: o.id })).status, 409, 'only the biker who accepted it');
  await driver.post('driver/take', { id: o.id });
  assert.equal((await driver.post('driver/too-big', { id: o.id })).state.mine.length, 0);
  const st = await state(), now = st.orders[0];
  assert.deepEqual([now.way, now.stage, now.driver], ['seller', 2, null]);
  assert.ok(st.items.find((i) => i.id === items.bag).large, 'the next one is large from the start');
  assert.ok(st.chats.some((c) => c.messages.some((m) => m.auto && /Can you deliver/.test(m.text))));
  await s.mailTo('fola@example.com', 'too big for a bike');
  assert.equal(await back(o.id), 1200, 'the delivery fee is back in the wallet');
  assert.equal((await seller.post('seller/order/hand', { id: o.id, code: o.code })).state.orders[0].stage, 3, 'the order still finishes');
  // If it's cancelled after that, the buyer has all of it back, once.
  s.sql(`UPDATE items SET large=0 WHERE id=${items.bag}`);
  const c = await order(items.bag); real(c.id);
  await film(c.id); await driver.post('driver/take', { id: c.id }); await driver.post('driver/too-big', { id: c.id });
  await seller.post('seller/order/untaken', { id: c.id, why: 'We couldn’t agree on delivery' });
  assert.equal(await back(c.id), 12400);
  s.sql(`UPDATE items SET large=0 WHERE id=${items.bag}`);
});

test('when nobody answers the door, the team sends it back and the buyer pays for the trip', async () => {
  const o = await order(items.bag); real(o.id);
  await film(o.id); await driver.post('driver/take', { id: o.id });
  assert.equal((await boss.post('team/order', { id: o.id, do: 'back' })).status, 409, 'the biker doesn’t have it yet');
  await driver.post('driver/collect', { id: o.id });
  assert.equal((await driver.post('driver/back', { id: o.id, why: 'Nobody answered' })).status, 400, 'a driver tells the team first');
  await driver.post('driver/problem', { id: o.id, what: 'Nobody is answering' });
  await s.mailTo('team@example.com', 'Nobody is answering');
  await boss.post('team/order', { id: o.id, do: 'back' });
  assert.equal((await state(driver)).mine[0].back, 'Nobody answered');
  assert.match((await seller.post('seller/order/returned', { id: o.id })).state.orders[0].cancelled, /Nobody answered/);
  assert.equal(await back(o.id), 11200, 'not the delivery');
});
