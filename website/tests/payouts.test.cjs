/** What bikers earn and when they can ask for it: days, weeks and months, to the second. All over HTTP. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { person, png, serve } = require('./serve.cjs');

let s, boss, helper, shop, ada, bayo;
const pw = 'plenty good words', bank = { bank: 'Some Bank', number: '0123456789', holder: 'Ada Rider' };
/** A time in Nigeria. */
const at = (t) => new Date(`${t}+01:00`).getTime();
const join = async (name, email, phone) => {
  const p = person(s.site), n = s.mail().length;
  await p.post('signup', { name, email, phone, password: pw, agree: true });
  await p.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') });
  return p;
};
const papers = async (p) => ({ agree: true, vehicle: 'Motorbike', plate: 'KWL 123 XA', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Bello', backerPhone: '08030000099', face: (await p.photo()).url, paper: (await p.photo('private')).url, licence: (await p.photo('private')).url, ride: (await p.photo('private')).url });
const money = async (p) => (await p.get('driver/state')).state.money;
const team = async () => (await boss.get('team/state')).state;
/** A trip that ended then, or whatever else is said, straight into the database. */
const trip = (ended, o = {}) => {
  const row = { shop_id: 1, bits: "'[]'", code: "'1234'", test: 0, buyer: "'Zainab Musa'", buyer_phone: "'08030000077'", way: "'delivery'", place: "'Hostel B'", fee: 1200, paid: 1, stage: 3, done: at(ended), trip: at(ended), collected: at(ended) - 6e5, created: at(ended) - 36e5, pay: 700, driver_id: 1, ...o };
  s.sql(`INSERT INTO orders (${Object.keys(row).join(',')}) VALUES (${Object.values(row).join(',')})`);
  return Number(s.sql('SELECT MAX(id) id FROM orders')[0].id);
};
/** Nothing earned, nothing asked for, and a new choice. */
const fresh = (every = '', driver = 1) => { s.sql(`DELETE FROM orders WHERE driver_id=${driver} OR driver_id IS NULL`); s.sql(`DELETE FROM payouts WHERE driver_id=${driver}`); s.sql(`UPDATE drivers SET pay_every='${every}', pay_from=0, pay_told=0 WHERE id=${driver}`); s.sql('DELETE FROM limits'); };
const ask = (p) => p.post('driver/payout');

before(async () => {
  s = await serve(path.join(__dirname, '../public'), 8247);
  boss = person(s.site);
  await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: pw });
  const r = await boss.post('team/invite', { email: 'help@example.com', helper: true });
  helper = person(s.site); await helper.post('team/join', { key: r.link.split('key=')[1], name: 'Kemi Help', email: 'help@example.com', phone: '08030000021', password: pw });
  shop = await join('Fola Ade', 'fola@example.com', '08030000010');
  await shop.post('seller/shop', { agree: true, name: 'Fola Wears', kind: 'Bags', area: 'Near the school gate' });
  ada = await join('Ada Rider', 'ada@example.com', '08030000040'); bayo = await join('Bayo Ali', 'bayo@example.com', '08030000050');
});
after(() => s?.stop());

test('a biker says how often they want their pay when they apply, and can change it later', async () => {
  assert.equal((await ada.post('driver/every', { every: 'day' })).status, 409, 'not a biker yet');
  const none = await ada.post('driver/apply', { ...await papers(ada), every: '' });
  assert.deepEqual(none.fields, { every: 'Choose daily, weekly or monthly' });
  assert.equal((await ada.post('driver/apply', { ...await papers(ada), every: 'year' })).fields.every, 'Choose daily, weekly or monthly');
  assert.equal((await ada.post('driver/apply', { ...await papers(ada), every: 'week' })).status, 200);
  // A page that was open from before doesn't know about it.
  assert.equal((await bayo.post('driver/apply', await papers(bayo))).status, 200);
  assert.equal((await ada.post('driver/payout')).status, 403); assert.equal(await money(ada), null);
  for (const id of [1, 2]) await boss.post('team/driver', { id, do: 'approve' });
  assert.deepEqual([(await money(ada)).every, (await money(bayo)).every], ['week', '']);
  assert.deepEqual((await team()).drivers.map((d) => d.every).sort(), ['', 'week']);
  for (const every of ['', 'year', 'hour', 7, null]) assert.equal((await ada.post('driver/every', { every })).status, 400);
  assert.equal((await ada.post('driver/every', { every: 'month' })).state.money.every, 'month');
  // Without a choice there's nothing to ask for, and everything waits.
  trip('2026-12-20T10:00:00', { driver_id: 2 });
  const m = await money(bayo); assert.deepEqual([m.ready, m.coming, m.earned], [0, 700, 700]);
  assert.match((await ask(bayo)).error, /Choose daily, weekly or monthly/);
  fresh('', 2);
});

test('daily: it opens at midnight, and not a second before', async () => {
  fresh('day'); s.clock('2026-12-23T18:00');
  trip('2026-12-23T00:00:00'); trip('2026-12-23T17:30:00', { pay: 450 });
  let m = await money(ada);
  assert.deepEqual([m.ready, m.coming, m.today, m.week, m.month, m.earned, m.opens], [0, 1150, 1150, 1150, 1150, 1150, at('2026-12-24T00:00:00')]);
  assert.match((await ask(ada)).error, /nothing to request yet/);
  s.clock('2026-12-23T23:59'); assert.equal((await money(ada)).ready, 0);
  trip('2026-12-23T23:59:59', { pay: 300 }); trip('2026-12-24T00:00:00', { pay: 1000 });
  s.clock('2026-12-24T00:00'); m = await money(ada);
  assert.deepEqual([m.ready, m.readyCount, m.coming, m.today, m.opens], [1450, 3, 1000, 1000, at('2026-12-25T00:00:00')]);
  // Days that nobody asked about add up.
  s.clock('2026-12-27T09:00'); m = await money(ada);
  assert.deepEqual([m.ready, m.coming, m.today, m.week], [2450, 0, 0, 2450]);
});

test('weekly: Monday to Sunday, over the new year too', async () => {
  fresh('week'); s.clock('2026-12-23T12:00');
  trip('2026-12-20T23:59:59', { pay: 100 }); trip('2026-12-21T00:00:00', { pay: 200 }); trip('2026-12-23T11:00:00', { pay: 400 });
  let m = await money(ada);
  assert.deepEqual([m.ready, m.coming, m.week, m.opens], [100, 600, 600, at('2026-12-28T00:00:00')]);
  s.clock('2026-12-27T23:59'); assert.equal((await money(ada)).ready, 100, 'Sunday is still this week');
  s.clock('2026-12-28T00:00'); m = await money(ada); assert.deepEqual([m.ready, m.week, m.opens], [700, 0, at('2027-01-04T00:00:00')]);
  trip('2026-12-31T22:00:00', { pay: 800 }); trip('2027-01-02T08:00:00', { pay: 1600 });
  s.clock('2027-01-03T20:00'); m = await money(ada); assert.deepEqual([m.ready, m.coming, m.week, m.month], [700, 2400, 2400, 1600]);
  s.clock('2027-01-04T00:00'); assert.equal((await money(ada)).ready, 3100);
});

test('monthly: short months, long ones and a leap year', async () => {
  fresh('month');
  for (const [now, opens, last] of [['2026-12-31T23:59', '2027-01-01T00:00', '2026-12-31T23:59:59'], ['2027-02-28T23:59', '2027-03-01T00:00', '2027-02-28T23:00:00'], ['2028-02-28T23:59', '2028-03-01T00:00', '2028-02-29T10:00:00'], ['2028-02-29T23:59', '2028-03-01T00:00', '2028-02-29T11:00:00'], ['2027-04-30T12:00', '2027-05-01T00:00', '2027-04-30T09:00:00']]) {
    s.sql('DELETE FROM orders'); trip(last);
    s.clock(now); let m = await money(ada); assert.deepEqual([m.ready, m.opens], [0, at(`${opens}:00`)], now);
    s.clock(opens); m = await money(ada); assert.deepEqual([m.ready, m.coming, m.month], [700, 0, 0], opens);
  }
});

test('only real trips count, and only their own', async () => {
  fresh('day'); fresh('day', 2); s.clock('2026-12-24T09:00');
  const t = '2026-12-23T10:00:00';
  trip(t); trip(t, { driver_id: 2, pay: 9000 });
  trip(t, { test: 1 }); trip(t, { paid: 0 }); trip(t, { way: "'pickup'" }); trip(t, { way: "'seller'" }); trip(t, { driver_id: 'NULL', by_seller: 1 }); trip(t, { pay: 0 });
  trip(t, { stage: 2, done: 0, trip: 0 }); trip(t, { stage: 1, done: 0, trip: 0 });
  // Cancelled before anyone rode, on its way back, and back at the shop.
  trip(t, { stage: 1, done: 0, trip: 0, cancelled: "'The shop closed'" }); trip(t, { stage: 2, done: 0, trip: 0, back: "'It’s damaged'" });
  trip(t, { stage: 2, done: 0, back: "'It’s damaged'", cancelled: "'It was damaged'", pay: 50 });
  // Delivered, and the buyer got their money back afterwards. The biker still rode there.
  trip(t, { cancelled: "'It was the wrong item'", pay: 30 });
  const m = await money(ada); assert.deepEqual([m.ready, m.readyCount, m.coming, m.earned], [780, 3, 0, 780]);
  assert.equal((await money(bayo)).ready, 9000);
  s.sql("DELETE FROM orders WHERE paid=0 OR way<>'delivery'");
  const past = (await ada.get('driver/state')).state.past; assert.equal(past.length, 5, 'the test and the one without pay are listed as well');
  assert.equal(past.reduce((n, p) => n + (p.ready && !p.test ? p.pay : 0), 0), 780);
  const { money: all } = await team(); assert.deepEqual(all.drivers.map((d) => [d.name, d.sum, d.count, d.every]), [['Ada Rider', 780, 3, 'day'], ['Bayo Ali', 9000, 1, 'day']]);
});

test('asking: once, for the right trips, however often they tap', async () => {
  fresh('day'); fresh('day', 2); s.clock('2026-12-24T09:00');
  const old = [trip('2026-12-22T10:00:00'), trip('2026-12-23T10:00:00', { pay: 800 })], later = trip('2026-12-24T08:00:00', { pay: 5000 });
  assert.match((await ask(ada)).error, /Add your bank account/); assert.equal((await money(ada)).payouts.length, 0);
  assert.equal((await ada.post('account', { name: 'Ada Rider', phone: '08030000040', ...bank, for: 'driver' })).status, 200);
  const n = s.mail().length, all = await Promise.all(Array.from({ length: 8 }, () => ask(ada)));
  assert.deepEqual([...new Set(all.map((r) => r.status))], [200]);
  let m = await money(ada);
  assert.deepEqual(m.payouts.map((p) => [p.sum, p.count, p.status]), [[1500, 2, 'waiting']]); assert.deepEqual([m.ready, m.coming, m.earned], [0, 5000, 6500]);
  assert.deepEqual(s.sql('SELECT id FROM orders WHERE payout>0 ORDER BY id').map((o) => Number(o.id)), old);
  assert.match((await s.mailTo('team@example.com', 'asked for ₦1,500 for 2 deliveries', n)).words, /Ada Rider/);
  // The next day is a request of its own, after this one.
  s.clock('2026-12-25T00:00'); m = await money(ada); assert.equal(m.ready, 5000);
  assert.equal((await ask(ada)).state.money.payouts.length, 1, 'one at a time');
  const [p] = (await team()).money.payouts;
  assert.deepEqual([p.name, p.sum, p.count, p.every, p.bank.number, p.phone], ['Ada Rider', 1500, 2, 'day', '0123456789', '0803 000 0040']);
  assert.deepEqual((await team()).money.drivers.map((d) => d.sum), [5000]);

  assert.equal((await helper.post('team/payout', { id: p.id, do: 'sent' })).status, 403); assert.equal((await ada.post('team/payout', { id: p.id, do: 'sent' })).status, 401);
  assert.equal((await boss.post('team/payout', { id: 999, do: 'sent' })).status, 404); assert.equal((await boss.post('team/payout', { id: p.id })).status, 400);
  const k = s.mail().length, twice = await Promise.all(Array.from({ length: 6 }, () => boss.post('team/payout', { id: p.id, do: 'sent' })));
  assert.deepEqual(twice.map((r) => r.status).sort(), [200, 409, 409, 409, 409, 409]);
  assert.match((await s.mailTo('ada@example.com', 'We sent you ₦1,500', k)).words, /for 2 deliveries/);
  await new Promise((r) => setTimeout(r, 200)); assert.equal(s.mail().slice(k).filter((x) => x.to === 'ada@example.com').length, 1);
  assert.deepEqual(s.sql('SELECT id FROM orders WHERE driver_paid>0 ORDER BY id').map((o) => Number(o.id)), old, 'and not the one that came later');
  m = await money(ada); assert.deepEqual([m.ready, m.coming, m.earned, m.payouts[0].status], [5000, 0, 6500, 'sent']);
  m = (await ask(ada)).state.money; assert.deepEqual([m.ready, m.payouts.map((x) => x.sum)], [0, [5000, 1500]]);
  assert.equal(Number(s.sql(`SELECT payout FROM orders WHERE id=${later}`)[0].payout), m.payouts[0].id);
  assert.deepEqual((await ada.get('driver/state')).state.past.map((x) => [x.pay, x.paid, x.asked, x.ready]), [[5000, false, true, false], [800, true, false, false], [700, true, false, false]]);
});

test('money that couldn’t be sent can be asked for again', async () => {
  fresh('week'); s.clock('2026-12-24T09:00'); trip('2026-12-19T10:00:00');
  let m = (await ask(ada)).state.money; const { id } = m.payouts[0], n = s.mail().length;
  assert.ok((await boss.post('team/payout', { id, do: 'back' })).fields.note);
  const after = (await boss.post('team/payout', { id, do: 'back', note: 'The bank says the account number is wrong.' })).state.money;
  assert.deepEqual([after.payouts.length, after.drivers[0].sum], [0, 700]);
  assert.match((await s.mailTo('ada@example.com', 'We couldn’t send your payout', n)).words, /account number is wrong/);
  m = await money(ada); assert.deepEqual([m.ready, m.payouts[0].status, m.payouts[0].note], [700, 'back', 'The bank says the account number is wrong.']);
  assert.equal((await boss.post('team/payout', { id, do: 'sent' })).status, 409);
  // They choose again in between. It could be asked for already, so it still can.
  m = (await ada.post('driver/every', { every: 'month' })).state.money; assert.deepEqual([m.ready, m.every], [700, 'month']);
  await ada.post('account', { name: 'Ada Rider', phone: '08030000040', ...bank, number: '9876543210', for: 'driver' });
  m = (await ask(ada)).state.money; assert.deepEqual(m.payouts.map((p) => p.status), ['waiting', 'back']);
  assert.equal((await team()).money.payouts[0].bank.number, '9876543210', 'to the account they have now');
  await boss.post('team/payout', { id: m.payouts[0].id, do: 'sent' });
  assert.match(s.sql("SELECT bank FROM payouts WHERE status='sent'")[0].bank, /9876543210/);
});

test('choosing again never locks what was open, and never opens what isn’t', async () => {
  fresh('day'); s.clock('2026-12-24T09:00');
  trip('2026-12-22T10:00:00', { pay: 100 }); trip('2026-12-23T10:00:00', { pay: 200 }); trip('2026-12-24T08:00:00', { pay: 400 });
  const pick = async (every) => { const m = (await ada.post('driver/every', { every })).state.money; return [m.ready, m.coming]; };
  assert.deepEqual(await pick('month'), [300, 400]); assert.deepEqual(await pick('week'), [300, 400]); assert.deepEqual(await pick('week'), [300, 400]); assert.deepEqual(await pick('day'), [300, 400]);
  await pick('month'); s.clock('2026-12-31T09:00'); let m = await money(ada); assert.deepEqual([m.ready, m.coming], [300, 400], 'the rest waits for the month to end');
  s.clock('2027-01-01T00:00'); m = await money(ada); assert.deepEqual([m.ready, m.coming], [700, 0]);
  // From a month to a day opens the days that are over.
  fresh('month'); s.clock('2026-12-24T09:00'); trip('2026-12-03T10:00:00', { pay: 100 }); trip('2026-12-24T08:00:00', { pay: 400 });
  m = await money(ada); assert.deepEqual([m.ready, m.coming], [0, 500]); assert.deepEqual(await pick('day'), [100, 400]);
});

test('the team can pay someone who hasn’t asked, and then it can’t be asked for', async () => {
  fresh('month'); s.clock('2026-12-24T09:00'); trip('2026-12-22T10:00:00'); trip('2026-12-24T08:00:00');
  assert.equal((await boss.post('team/driver-paid', { driver: 1, sum: 700 })).status, 409);
  const r = await Promise.all([1, 2, 3].map(() => boss.post('team/driver-paid', { driver: 1, sum: 1400 }))); assert.deepEqual(r.map((x) => x.status).sort(), [200, 409, 409]);
  const m = await money(ada); assert.deepEqual([m.ready, m.coming, m.payouts.map((p) => [p.sum, p.count, p.status])], [0, 0, [[1400, 2, 'sent']]]);
  // One of them asks while the other pays. Only one of the two can happen to a trip.
  for (let i = 0; i < 6; i += 1) {
    fresh('day'); trip('2026-12-22T10:00:00');
    await Promise.all([ask(ada), boss.post('team/driver-paid', { driver: 1, sum: 700 })]);
    const [row] = s.sql('SELECT COUNT(*) n, SUM(sum) sum FROM payouts WHERE driver_id=1'); assert.deepEqual([Number(row.n), Number(row.sum)], [1, 700]);
  }
});

test('a trip ends at the buyer’s code, or when the shop has the item back', async () => {
  fresh('day'); s.clock('2026-12-24T22:30');
  const going = { stage: 2, done: 0, trip: 0 }, one = trip('2026-12-24T22:00:00', going), two = trip('2026-12-24T22:00:00', { ...going, pay: 650 });
  assert.equal((await ada.post('driver/done', { id: `MM-${one}`, code: '1234' })).status, 200);
  await ada.post('driver/back', { id: `MM-${two}`, why: 'They changed their mind' });
  let m = await money(ada); assert.deepEqual([m.coming, m.today], [700, 700], 'not before it’s back at the shop');
  // It's past midnight when they get back, so that trip belongs to the next day.
  s.clock('2026-12-25T00:20'); assert.equal((await shop.post('seller/order/returned', { id: `MM-${two}` })).status, 200);
  m = await money(ada); assert.deepEqual([m.ready, m.coming, m.today], [700, 650, 650]);
});

test('someone whose account is paused still gets their money', async () => {
  fresh('day'); s.clock('2026-12-24T09:00'); trip('2026-12-22T10:00:00');
  await boss.post('team/driver', { id: 1, do: 'pause', note: 'We couldn’t reach you.' });
  const st = (await ada.get('driver/state')).state; assert.deepEqual([st.money.ready, st.free, st.mine, st.past.length], [700, [], [], 1]);
  assert.equal((await ada.post('driver/duty', { on: true })).status, 403); assert.equal((await ask(ada)).state.money.payouts[0].status, 'waiting');
  await boss.post('team/driver', { id: 1, do: 'resume' });
});

test('in the morning they hear that it’s ready, once', async () => {
  fresh('day'); fresh('month', 2); trip('2026-12-22T10:00:00'); trip('2026-12-22T10:00:00', { driver_id: 2 });
  s.sql("INSERT INTO pushes (user_id,hash,endpoint,created) SELECT user_id, CONCAT('x',id), 'http://127.0.0.1:9/a', 1 FROM drivers");
  const told = () => s.sql("SELECT d.id, n.title FROM notices n JOIN drivers d ON d.user_id=n.user_id WHERE n.title LIKE '%is ready' ORDER BY n.id").map((x) => `${x.id} ${x.title}`);
  const sweep = async (t) => { s.clock(t); for (let i = 0; i < 2; i += 1) { s.sql('DELETE FROM limits'); await boss.get('me'); await new Promise((r) => setTimeout(r, 250)); } };
  await sweep('2026-12-24T06:50'); assert.deepEqual(told(), [], 'not in the night');
  await sweep('2026-12-24T07:05'); assert.deepEqual(told(), ['1 ₦700 is ready']);
  await sweep('2026-12-24T20:00'); assert.equal(told().length, 1);
  await sweep('2027-01-01T08:00'); assert.deepEqual(told(), ['1 ₦700 is ready', '1 ₦700 is ready', '2 ₦700 is ready']);
  s.sql('DELETE FROM pushes');
});

test('thirty weeks of trips, choices and requests add up to the naira', async () => {
  const LAGOS = 36e5, DAY = 864e5, day = (t) => Math.floor((t + LAGOS) / DAY) * DAY - LAGOS;
  const start = { day, week: (t) => { const d = day(t), n = (new Date(d + LAGOS).getUTCDay() + 6) % 7; return d - n * DAY; }, month: (t) => { const d = new Date(t + LAGOS); return Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), 1) - LAGOS; } };
  let seed = 7; const rnd = (n) => { seed = (seed + 0x6d2b79f5) | 0; let x = Math.imul(seed ^ (seed >>> 15), 1 | seed); x = (x + Math.imul(x ^ (x >>> 7), 61 | x)) ^ x; return ((x ^ (x >>> 14)) >>> 0) % n; };
  fresh('day'); fresh('week', 2); await bayo.post('account', { name: 'Bayo Ali', phone: '08030000050', ...bank, for: 'driver' });
  const who = [{ p: ada, id: 1, every: 'day', from: 0, trips: [], sent: 0 }, { p: bayo, id: 2, every: 'week', from: 0, trips: [], sent: 0 }];
  let t = at('2026-12-01T06:00:00');
  for (let step = 0; step < 110; step += 1) {
    t += rnd(46) * 36e5 + rnd(60) * 60000;
    s.sql(`UPDATE settings SET v='${Math.round((t - Date.now()) / 1000)}' WHERE k='shift'`);
    const w = who[rnd(2)], cut = Math.max(start[w.every](t), w.from), open = w.trips.filter((x) => x.state === 'free' && x.at < cut), wait = w.trips.filter((x) => x.state === 'asked');
    const act = rnd(10);
    if (act < 5) for (let i = rnd(4); i >= 0; i -= 1) { const pay = 300 + rnd(900), ago = t - 60000 * (1 + rnd(20)); trip(new Date(ago + LAGOS).toISOString().slice(0, 19), { driver_id: w.id, pay }); w.trips.push({ at: Math.floor(ago / 1000) * 1000, pay, state: 'free' }); }
    else if (act < 8) { const r = await ask(w.p); if (wait.length) assert.equal(r.status, 200); else if (!open.length) assert.equal(r.status, 409); else { assert.equal(r.status, 200); for (const x of open) x.state = 'asked'; } }
    else if (act === 8 && wait.length) { const id = (await money(w.p)).payouts[0].id, ok = rnd(3) > 0; assert.equal((await boss.post('team/payout', { id, do: ok ? 'sent' : 'back', note: 'The bank is down.' })).status, 200); for (const x of wait) x.state = ok ? 'paid' : 'free'; }
    else { const every = ['day', 'week', 'month'][rnd(3)]; await w.p.post('driver/every', { every }); if (every !== w.every) { w.from = cut; w.every = every; } }
    for (const x of who) {
      const m = await money(x.p), c = Math.max(start[x.every](t), x.from), sum = (f) => x.trips.filter(f).reduce((n, y) => n + y.pay, 0), asked = m.payouts.filter((p) => p.status === 'waiting').reduce((n, p) => n + p.sum, 0);
      assert.deepEqual([m.ready, m.coming, asked, m.today, m.week, m.month, m.earned],
        [sum((y) => y.state === 'free' && y.at < c), sum((y) => y.state === 'free' && y.at >= c), sum((y) => y.state === 'asked'), sum((y) => y.at >= start.day(t)), sum((y) => y.at >= start.week(t)), sum((y) => y.at >= start.month(t)), sum(() => true)], `step ${step}`);
      const [row] = s.sql(`SELECT COALESCE(SUM(pay),0) paid FROM orders WHERE driver_id=${x.id} AND driver_paid>0`); assert.equal(m.ready + m.coming + asked + Number(row.paid), m.earned);
    }
  }
  assert.ok(who.every((w) => w.trips.some((x) => x.state === 'paid')), 'some of each were paid');
  const { money: all } = await team(), left = who.flatMap((w) => w.trips).filter((x) => x.state !== 'paid').reduce((n, x) => n + x.pay, 0);
  assert.equal([...all.payouts, ...all.drivers].reduce((n, x) => n + x.sum, 0), left);
});

test('someone who leaves gets everything first, without waiting for the month to end', async () => {
  fresh('month'); s.clock('2026-12-24T09:00'); trip('2026-11-22T10:00:00'); await ask(ada); trip('2026-12-22T10:00:00', { pay: 800 }); trip('2026-12-24T08:00:00', { pay: 100 });
  assert.equal((await ada.get('me/delete')).owed, 1600);
  assert.equal((await ada.post('me/delete', { password: pw })).gone, false);
  const asked = (await team()).money; const hers = asked.payouts.filter((p) => p.driver === 1);
  assert.deepEqual([hers.map((p) => p.sum), asked.drivers.filter((d) => d.id === 1)], [[700, 900], []]);
  for (const p of hers) await boss.post('team/payout', { id: p.id, do: 'sent' });
  s.sql('DELETE FROM limits'); await boss.get('me'); await new Promise((r) => setTimeout(r, 400));
  assert.equal(s.sql("SELECT status FROM drivers WHERE id=1")[0].status, 'gone');
  assert.deepEqual(s.sql('SELECT DISTINCT bank FROM payouts WHERE driver_id=1'), [{ bank: '{}' }]);
});
