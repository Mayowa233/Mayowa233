/** The team's accounts and the customers' accounts are two separate things, even for one person with one email. */
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { start, stop, open, as, button, tidy, shot, wide, errors } = require('./browser.cjs'), { person } = require('./serve.cjs');

const pw = 'plenty good words', own = 'only for the admin', mine = { email: 'may@example.com', phone: '08030000050' }, HOME = '/vis-ghf1', phoneOf = 'https://fcm.googleapis.com/fcm/send/one-browser';
let s, seller, boss, link;
const code = async (n) => (await s.mailTo(mine.email, 'is your Malete', n)).subject.replace(/\D/g, '');
const count = (q) => Number(Object.values(s.sql(q)[0])[0]);

before(async () => {
  s = await start(8230);
  seller = person(s.site); await seller.post('signup', { name: 'May Shop', ...mine, password: pw, agree: true });
  assert.equal((await seller.post('signup/code', { email: mine.email, code: await code(0) })).who.user.name, 'May Shop');
  await seller.post('seller/shop', { agree: true, name: 'May Bags', kind: 'Bags', area: 'Near the school gate' });
});
after(() => stop());

test('someone with a shop joins the team with the same email and number', async () => {
  const p = await as(seller);
  await p.goto(`${s.site}${HOME}`); await p.getByRole('heading', { name: 'Malete admin' }).waitFor();
  await p.goto(`${s.site}${HOME}/join?key=first-key`); await p.getByRole('heading', { name: 'Join the Malete team' }).waitFor(); await tidy(p); await shot(p, 'door-join');
  await p.getByLabel('Full name').fill('May Admin'); await p.getByLabel('Email').fill(mine.email); await p.getByLabel('Phone number').fill(mine.phone); await p.getByLabel('Choose a password').fill(own);
  await button(p, 'Continue').click(); await p.getByRole('heading', { level: 1, name: 'Overview' }).waitFor();
  // The shop is still open in the same browser, and logging out of the admin leaves it that way.
  await p.goto(`${s.site}/today`); await p.getByText('May Bags').first().waitFor({ state: 'attached' });
  await p.goto(`${s.site}${HOME}/settings`); await p.getByText(`May Admin, ${mine.email}`).waitFor(); await tidy(p); await shot(p, 'door-settings'); await wide(p, 'door-settings');
  await button(p, 'Log out').click(); await p.getByRole('heading', { name: 'Malete admin' }).waitFor(); await shot(p, 'door-login');
  await p.goto(`${s.site}/today`); await p.getByText('May Bags').first().waitFor({ state: 'attached' });
  assert.deepEqual(errors, []);
});

test('neither password opens the other side', async () => {
  boss = person(s.site); const login = mine.email, phone = mine.phone;
  for (const at of [login, phone]) {
    assert.equal((await person(s.site).post('team/login', { login: at, password: pw })).status, 422, at);
    assert.equal((await person(s.site).post('login', { login: at, password: own })).status, 422, at);
  }
  // Nobody checked the address when they joined with the first link, so that happens now.
  let n = s.mail().length; assert.equal((await boss.post('team/login', { login, password: own })).sent, true);
  const c = await code(n); assert.ok((await person(s.site).post('login/code', { email: login, code: c })).status >= 400, 'a code for the team doesn’t open the shop');
  assert.equal((await boss.post('team/login/code', { email: login, code: c })).who.user.name, 'May Admin');
  n = s.mail().length; await person(s.site).post('login/send', { email: login }); const d = await code(n);
  assert.ok((await person(s.site).post('team/login/code', { email: login, code: d })).status >= 400, 'and a code for the shop doesn’t open the admin');
  assert.equal((await person(s.site).post('login/code', { email: login, code: d })).who.user.name, 'May Shop');
  assert.equal((await boss.get('team/state')).state.me.manager, true); assert.equal((await boss.get('me')).who, null); assert.equal((await seller.get('team/me')).who, null);
});

test('a pass from one side is worth nothing on the other', async () => {
  const shop = seller.cookie.split('=')[1], team = boss.cookie.split('=')[1], p = person(s.site);
  p.cookie = `malete_team=${shop}; malete=${team}`;
  for (const at of ['team/state', 'seller/state', 'team/people']) assert.equal((await p.get(at)).status, 401, at);
  assert.equal((await seller.post('team/logout')).status, 200); assert.equal((await seller.get('seller/state')).status, 200);
});

test('one browser gets the alerts of both, until it logs out of one', async () => {
  const both = person(s.site); both.cookie = `${seller.cookie}; ${boss.cookie}`;
  await both.post('push/on', { endpoint: phoneOf }); await both.post('team/push/on', { endpoint: phoneOf });
  assert.equal(count('SELECT COUNT(*) FROM pushes'), 2);
  await both.post('team/push/test'); assert.equal(s.sql('SELECT url,staff FROM notices ORDER BY id DESC LIMIT 1')[0].url, HOME);
  assert.equal((await both.get('push/latest')).notice.title, 'Alerts are working');
  assert.equal((await seller.get('push/latest')).notice, null, 'the shop doesn’t see what the team is told'); assert.equal((await person(s.site).get('push/latest')).status, 401);
  assert.equal((await both.post('team/push/off', { endpoint: phoneOf })).left, true); assert.equal((await both.post('push/off', { endpoint: phoneOf })).left, false);
});

test('a new password, a pause or a deleted account on one side changes nothing on the other', async () => {
  const n = s.mail().length;
  await boss.post('team/password', { old: own, password: 'a newer admin one' }); assert.match((await s.mailTo(mine.email, 'password was changed', n)).words, /admin account/);
  assert.equal((await person(s.site).post('login', { login: mine.email, password: pw })).who.user.name, 'May Shop');
  assert.equal((await person(s.site).post('team/login', { login: mine.email, password: 'a newer admin one' })).who.manager, true);
  // The manager can pause their own shop's account, and still has the admin.
  const id = Number(s.sql(`SELECT id FROM users WHERE email='${mine.email}'`)[0].id); assert.equal(id, Number(s.sql('SELECT id FROM staff')[0].id), 'the same number on both sides, which is the hard case');
  await boss.post('team/person', { id, blocked: true, note: 'Only for this test.' }); assert.equal((await seller.get('seller/state')).status, 401); assert.equal((await boss.get('team/state')).status, 200);
  await boss.post('team/person', { id, blocked: false });
  const people = (await boss.get('team/people')).people; assert.deepEqual(people.map((p) => p.name), ['May Shop'], 'the team isn’t among the customers');
  await boss.post('team/push/on', { endpoint: phoneOf }); await boss.post('team/erase', { id });
  assert.equal(count(`SELECT COUNT(*) FROM users WHERE email='${mine.email}'`), 0); assert.equal((await boss.get('team/state')).state.team[0].email, mine.email); assert.equal(count('SELECT COUNT(*) FROM pushes WHERE staff=1'), 1);
  assert.ok((await boss.get('team/state')).state.log.every((l) => l.who === 'May Admin'));
});

test('someone who leaves the team is out at once, and can be invited again', async () => {
  const invite = async () => (await boss.post('team/invite', { email: 'kemi@example.com', helper: true })).link.split('key=')[1], kemi = person(s.site), her = { name: 'Kemi Help', email: 'kemi@example.com', phone: '08030000021', password: pw };
  await kemi.post('team/join', { key: await invite(), ...her }); assert.ok((await boss.post('team/invite', { email: 'kemi@example.com' })).fields.email);
  const id = (await kemi.get('team/state')).state.me.id; await boss.post('team/remove', { id });
  assert.equal((await kemi.get('team/state')).status, 401); assert.ok((await person(s.site).post('team/login', { login: her.email, password: pw })).status >= 400);
  const st = (await boss.get('team/state')).state; assert.deepEqual(st.team.map((t) => t.name), ['May Admin']); assert.match(st.log[0].did, /Removed Kemi Help/);
  assert.equal((await kemi.post('team/join', { key: await invite(), ...her })).who.user.name, 'Kemi Help'); assert.equal((await kemi.get('team/state')).status, 200);
});
