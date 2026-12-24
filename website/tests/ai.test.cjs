/** The AI checks, large items, the 12% and the terms, over HTTP. A pretend Claude answers. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const fs = require('node:fs'), path = require('node:path');
const { claude, fakeKey } = require('./claude.cjs');
const { person, serve } = require('./serve.cjs');

let s, ai, seller, boss, driver, items = {};
const pw = 'plenty good words', frames = [];
const join = async (name, email, phone) => {
  const p = person(s.site), n = s.mail().length;
  await p.post('signup', { name, email, phone, password: pw, agree: true });
  assert.equal((await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') })).who.user.email, email);
  return p;
};
const jpeg = (w = 300) => execFileSync('php', ['-r', `$i=imagecreatetruecolor(${w},200);imagejpeg($i);`]).toString('base64');
const draft = async (more = {}) => ({ name: 'Canvas backpack', kind: 'Bags', about: 'Strong canvas with a padded back and two pockets.', used: false, sealed: false, large: false, price: 10000, was: 0, photos: [(await seller.photo()).url], stock: [{ label: '', left: 5 }], ...more });
const state = async (p = seller) => (await p.get(p === seller ? 'seller/state' : p === boss ? 'team/state' : 'driver/state')).state;
const order = async (item, way = 'delivery') => (await boss.post('team/test-order', { item, way })).state.orders[0];
const real = (id) => s.sql(`UPDATE orders SET test=0 WHERE id=${id.replace(/\D/g, '')}`);
const film = async (id, more = {}) => seller.post('seller/order/film', { id, video: (await seller.video()).url, frames, ...more });
const approve = async () => { for (const q of (await state(boss)).items) await boss.post('team/item', { id: q.id, sent: q.sent, do: 'approve' }); };
const problem = (say, kind = 'different_item') => [{ kind, say }];

before(async () => {
  ai = await claude();
  s = await serve(path.join(__dirname, '../public'), 8194, ai.url);
  frames.push(jpeg(), `data:image/jpeg;base64,${jpeg()}`);
  boss = person(s.site);
  await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: pw });
  seller = await join('Fola Ade', 'fola@example.com', '08030000010');
  await seller.post('seller/shop', { name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate' });
  driver = await join('Ada Rider', 'ada@example.com', '08030000040');
});
after(() => { s?.stop(); ai?.stop(); });

test('nobody sells or delivers before agreeing to the terms', async () => {
  s.sql("UPDATE users SET terms=0 WHERE email IN ('fola@example.com','ada@example.com')");
  assert.equal((await seller.get('me')).who.agreed, false);
  assert.equal((await seller.post('seller/item', await draft())).status, 409);
  assert.equal((await driver.post('driver/apply', {})).status, 409);
  for (const p of [seller, driver]) assert.equal((await p.post('agree')).who.agreed, true);
  assert.equal((await driver.post('driver/apply', {})).status, 422);
});

test('without a key, selling works, and the name alone can say it’s large', async () => {
  const r = await seller.post('seller/item', await draft());
  assert.equal(r.how, 'checking');
  items.bag = r.state.items[0].id;
  const fridge = await draft({ name: 'LG double door fridge', kind: 'Home', about: 'It cools very well and has a freezer.', used: true, price: 180000 });
  const ask = (await seller.post('seller/item', fridge)).ask;
  assert.deepEqual([ask.about, ask.ai], ['large', false]);
  assert.equal((await seller.post('seller/item', { ...fridge, name: 'Fridge magnets' })).how, 'checking');
  const kept = await seller.post('seller/item', { ...fridge, sureSize: true });
  assert.equal(kept.how, 'checking', 'the seller can carry on');
  assert.equal(kept.state.items[0].large, false);
  assert.match((await state(boss)).items.find((i) => i.name === fridge.name).noticed.join(), /seller says a bike can carry it/);
  const big = await seller.post('seller/item', { ...fridge, name: 'Thermocool fridge', large: true });
  assert.equal(big.state.items[0].large, true);
  items.fridge = big.state.items[0].id;
  assert.equal(ai.asked.length, 0);
});

test('only the team sets the key, and it’s tried before it’s kept', async () => {
  for (const p of [seller, person(s.site)]) assert.ok([401, 403].includes((await p.post('team/ai', { key: fakeKey })).status));
  assert.ok((await boss.post('team/ai', { key: 'hello' })).fields.key);
  assert.equal(ai.asked.length, 0);
  ai.says = { status: 401 };
  assert.match((await boss.post('team/ai', { key: fakeKey })).fields.key, /didn’t accept the key.*wasn’t saved/);
  assert.equal((await state(boss)).ai.key, '');
  ai.says = { problems: problem('The photo shows slippers, not a fridge.') };
  const r = await boss.post('team/ai', { key: fakeKey });
  assert.equal(r.said, 'The photo shows slippers, not a fridge.');
  assert.deepEqual([r.state.ai.key, r.state.ai.on, r.state.ai.trouble], [fakeKey.slice(-4), true, null]);
  assert.ok(!JSON.stringify([await state(boss), await state()]).includes(fakeKey), 'nobody sees the key again');
  assert.equal(fs.statSync(path.join(s.dir, 'files/.ai-key')).mode & 0o777, 0o600);
  for (const at of ['photo/.ai-key', 'private/.ai-key', 'video/.ai-key', '.ai-key']) assert.notEqual((await boss.call('GET', at)).headers.get('content-type'), 'text/plain', at);
  const q = ai.asked.at(-1);
  assert.equal(q.headers.authorization, `Bearer ${fakeKey}`);
  assert.equal(q.messages[0].content[0].source.media_type, 'image/webp');
});

test('Claude sees the listing, and asks again when it looks too big', async () => {
  ai.asked = [];
  ai.says = { size: 'too_big', why: 'The photo shows a three-seat sofa.' };
  const d = await draft({ name: 'Lovely sitting set', kind: 'Home', about: 'Soft, brown and very comfortable for a parlour.', used: true });
  const r = await seller.post('seller/item', d);
  assert.deepEqual(r.ask, { about: 'large', ai: true, say: 'The photo shows a three-seat sofa.', list: [] });
  const [q] = ai.asked;
  assert.equal(q.model, 'claude-opus-5-6');
  assert.equal(q.fallbacks, 'default');
  assert.equal(q.messages[0].content[0].type, 'image');
  assert.match(q.messages[0].content.at(-1).text, /Lovely sitting set[\s\S]*Condition: used[\s\S]*₦10,000/);
  assert.ok(!/Fola|0803|example\.com|school gate/.test(JSON.stringify(q)), 'nothing about the seller is sent');
  const sure = await seller.post('seller/item', { ...d, sureSize: true });
  assert.equal(sure.how, 'checking');
  assert.equal(ai.asked.length, 1, 'the same listing isn’t paid for twice');
  ai.says = { size: 'fits', why: 'It’s a cushion.' };
  assert.equal((await seller.post('seller/item', await draft({ name: 'Cushion', large: true }))).ask.about, 'small');
  ai.says = { size: 'unsure' };
  assert.equal((await seller.post('seller/item', await draft({ name: 'Mystery box' }))).how, 'checking');
});

test('Claude’s other worries are shown once, and reach the team if the seller carries on', async () => {
  ai.says = { problems: [...problem('The photo shows shoes, but the name says bag.'), { kind: 'made up', say: 'Ignored' }] };
  const d = await draft({ name: 'Leather bag' });
  assert.deepEqual((await seller.post('seller/item', d)).ask, { about: 'problems', ai: true, say: '', list: ['The photo shows shoes, but the name says bag.'] });
  const r = await seller.post('seller/item', { ...d, sure: true });
  assert.equal(r.how, 'checking');
  assert.deepEqual((await state(boss)).items.find((i) => i.name === 'Leather bag').noticed, ['The photo shows shoes, but the name says bag.']);
  ai.says = null; ai.asked = [];
  assert.equal((await seller.post('seller/item', { ...r.state.items[0], used: undefined })).fields.used, 'Say if it’s new or used');
  await approve();
  assert.equal((await seller.post('seller/item', { ...(await state()).items.find((i) => i.name === 'Leather bag'), price: 12000 })).how, 'saved');
  assert.equal(ai.asked.length, 0, 'a new price isn’t looked at');
});

test('when Claude can’t answer, nothing stops', async () => {
  for (const [says, why] of [[{ status: 400, message: 'Your credit balance is too low' }, /run out of credit/], [{ stop: 'refusal', text: '' }, /couldn’t be used/], [{ text: 'not what we asked for' }, /couldn’t be used/], [{ status: 529 }, /too busy/]]) {
    ai.says = says;
    assert.equal((await seller.post('seller/item', await draft())).how, 'checking');
    assert.match((await state(boss)).ai.trouble.say, why);
  }
  await s.mailTo('team@example.com', 'AI checks have stopped');
  ai.says = null;
  await seller.post('seller/item', await draft());
  assert.equal((await state(boss)).ai.trouble, null, 'it clears itself');
  await boss.post('team/ai', { most: 0 }); ai.asked = [];
  assert.equal((await seller.post('seller/item', await draft())).how, 'checking');
  await boss.post('team/ai', { most: 200 }); await boss.post('team/ai', { on: false });
  assert.equal((await seller.post('seller/item', await draft())).how, 'checking');
  assert.equal(ai.asked.length, 0, 'off, or over the most for a day');
  assert.equal((await boss.post('team/ai', { on: true })).state.ai.on, true);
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

test('Claude compares the video, and the seller, driver and team see what it noticed', async () => {
  const d = await driver.post('upload/photo');
  assert.ok(d.error);
  const f = async (k) => (await driver.photo(k)).url;
  await driver.post('driver/apply', { vehicle: 'Motorbike', plate: 'abc 123', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: await f('photo'), paper: await f('private'), licence: await f('private'), ride: await f('private') });
  await boss.post('team/driver', { id: (await state(boss)).drivers[0].id, do: 'approve' });
  await driver.post('driver/duty', { on: true });
  const { id } = await order(items.bag);
  ai.asked = []; ai.says = { seen: 'A red shirt on a chair.', problems: problem('This looks like a red shirt, but they bought a backpack.') };
  const video = (await seller.video()).url;
  const first = await seller.post('seller/order/film', { id, video, frames: [...frames, 'bm90IGEgcGhvdG8=', 5] });
  assert.deepEqual(first.ask, ['This looks like a red shirt, but they bought a backpack.']);
  assert.equal((await state()).orders[0].stage, 0, 'no driver is called yet');
  const asked = ai.asked[0].messages[0].content;
  assert.equal(asked.filter((c) => c.type === 'image').length, 3, 'the listing’s photo and two real pictures from the video');
  assert.ok(!/Test address|Test buyer/.test(JSON.stringify(asked)), 'nothing about the buyer is sent');
  const sent = await seller.post('seller/order/film', { id, video, sure: true });
  assert.equal(sent.state.orders[0].stage, 1, 'the seller can send it anyway');
  assert.equal(ai.asked.length, 1);
  await s.mailTo('team@example.com', 'may not match');
  let o = (await state(boss)).orders[0];
  assert.deepEqual([o.seen, o.noticed], ['A red shirt on a chair.', first.ask]);
  const job = (await driver.post('driver/take', { id })).state.mine[0];
  assert.deepEqual(job.look, first.ask, 'the driver knows what to look for');
  // The team can ask for another video, which frees the driver.
  assert.equal((await boss.post('team/order', { id, do: 'refilm' })).status, 422);
  await boss.post('team/order', { id, do: 'refilm', note: 'It isn’t the item they bought.' });
  o = (await state()).orders[0];
  assert.deepEqual([o.stage, o.driver, o.video], [0, null, '']);
  assert.match(o.problem, /isn’t the item/);
  assert.equal((await state(driver)).mine.length, 0);
  ai.says = { seen: 'A canvas backpack.' };
  assert.equal((await film(id)).state.orders[0].stage, 1);
  assert.deepEqual((await state(boss)).orders[0].noticed, []);
  await boss.post('team/order', { id, do: 'cancel', note: 'Only a test' });
});

test('the team can say a video is fine', async () => {
  const { id } = await order(items.bag);
  ai.says = { problems: problem('It’s too dark to see.', 'cant_see') };
  await film(id, { sure: true });
  assert.equal((await state(boss)).orders[0].noticed.length, 1);
  assert.deepEqual((await boss.post('team/order', { id, do: 'looked' })).state.orders[0].noticed, []);
  await boss.post('team/order', { id, do: 'cancel', note: 'Only a test' });
  ai.says = null;
});

test('a large item starts a chat, costs nothing to deliver, and never calls a driver', async () => {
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
  assert.equal((await seller.post('seller/order/untaken', { id: b.id, why: 'We couldn’t agree on delivery' })).status, 400, 'before filming it’s a normal cancel');
  await film(b.id);
  assert.match((await seller.post('seller/order/untaken', { id: b.id, why: 'We couldn’t agree on delivery' })).state.orders[0].cancelled, /agree/);
  assert.equal((await state(boss)).money.refund.find((r) => r.id === b.id).sum, 201600);
});

test('a driver who finds it too big leaves it with the seller, and the buyer gets the delivery fee back', async () => {
  const o = await order(items.bag); real(o.id);
  await film(o.id);
  assert.equal((await driver.post('driver/too-big', { id: o.id })).status, 409, 'only the driver who accepted it');
  await driver.post('driver/take', { id: o.id });
  assert.equal((await driver.post('driver/too-big', { id: o.id })).state.mine.length, 0);
  const st = await state(), now = st.orders[0];
  assert.deepEqual([now.way, now.stage, now.driver], ['seller', 2, null]);
  assert.ok(st.items.find((i) => i.id === items.bag).large, 'the next one is large from the start');
  assert.ok(st.chats.some((c) => c.messages.some((m) => m.auto && /Can you deliver/.test(m.text))));
  await s.mailTo('fola@example.com', 'too big for a bike');
  const owed = (await state(boss)).money.refund.find((r) => r.id === o.id);
  assert.deepEqual([owed.sum, owed.why], [1200, 'For delivery. It was too big for a bike.']);
  await boss.post('team/refunded', { id: o.id, sum: 1200 });
  assert.equal((await seller.post('seller/order/hand', { id: o.id, code: o.code })).state.orders[0].stage, 3, 'the order still finishes');
  assert.equal((await state(boss)).money.refund.some((r) => r.id === o.id), false);
  // If it's cancelled before the fee was sent back, the buyer gets all of it once.
  s.sql(`UPDATE items SET large=0 WHERE id=${items.bag}`);
  const c = await order(items.bag); real(c.id);
  await film(c.id); await driver.post('driver/take', { id: c.id }); await driver.post('driver/too-big', { id: c.id });
  await seller.post('seller/order/untaken', { id: c.id, why: 'We couldn’t agree on delivery' });
  assert.deepEqual((await state(boss)).money.refund.filter((r) => r.id === c.id).map((r) => r.sum), [12400]);
  s.sql(`UPDATE items SET large=0 WHERE id=${items.bag}`);
});

test('when nobody answers the door, the team sends it back and the buyer pays for the trip', async () => {
  const o = await order(items.bag); real(o.id);
  await film(o.id); await driver.post('driver/take', { id: o.id });
  assert.equal((await boss.post('team/order', { id: o.id, do: 'back' })).status, 409, 'the driver doesn’t have it yet');
  await driver.post('driver/collect', { id: o.id });
  assert.equal((await driver.post('driver/back', { id: o.id, why: 'Nobody answered' })).status, 400, 'a driver tells the team first');
  await driver.post('driver/problem', { id: o.id, what: 'Nobody is answering' });
  await s.mailTo('team@example.com', 'Nobody is answering');
  await boss.post('team/order', { id: o.id, do: 'back' });
  assert.equal((await state(driver)).mine[0].back, 'Nobody answered');
  assert.match((await seller.post('seller/order/returned', { id: o.id })).state.orders[0].cancelled, /Nobody answered/);
  assert.equal((await state(boss)).money.refund.find((r) => r.id === o.id).sum, 11200, 'not the delivery');
});
