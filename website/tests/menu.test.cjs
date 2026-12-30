/** A kitchen's menu: many dishes at once, with a photo or without, checked and approved together. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { as, button, errors, img, open, shot, sign, start, stop, tidy, wide } = require('./browser.cjs');
const { person, png } = require('./serve.cjs');

let s, boss, team, cook, kitchen, shop, zee;
const state = async (who) => (await who.get(who === boss ? 'team/state' : 'seller/state')).state;
const front = () => person(s.site).get('front');
const dish = (name, more = {}) => ({ name, kind: 'Rice', price: 2500, was: 0, stock: [{ label: '', left: 20 }], ...more });
before(async () => {
  s = await start(8205);
  boss = person(s.site);
  await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: 'plenty good words' });
  shop = await sign('Fola Ade', 'fola@example.com', '08030000010');
  kitchen = await sign('Bisi Alade', 'bisi@example.com', '08030000011');
  zee = await sign('Zainab Musa', 'zee@example.com', '08030000077');
  await shop.post('seller/shop', { agree: true, name: 'Fola Wears', side: 'market', kind: 'Bags', area: 'Under G' });
  await kitchen.post('seller/shop', { agree: true, name: 'Mama Bisi', side: 'food', kind: 'Rice', area: 'Oke-Odo', on: [1, 2, 3, 4, 5, 6, 7], opens: '8 am', closes: '9 pm', pickup: true });
  s.sql('UPDATE sessions SET app=1'); await boss.post('team/push/on', { endpoint: 'https://fcm.googleapis.com/fcm/send/the-team' });
  team = await as(boss); cook = await as(kitchen);
});
after(stop);

test('a name and a price are enough for a dish, and only for a dish', async () => {
  const n = s.mail().length;
  const bag = (await shop.post('seller/item', { ...dish('Canvas backpack', { kind: 'Bags' }), used: false })).fields;
  assert.deepEqual(Object.keys(bag), ['photos', 'about']);
  assert.deepEqual(Object.keys((await kitchen.post('seller/item', dish('', { price: 0 }))).fields), ['name', 'price']);
  const first = (await kitchen.post('seller/item', dish('Smoky jollof'))).state.items[0];
  assert.deepEqual([first.photos, first.pic, first.about, first.status], [[], '/img/dish-rice.webp', '', 'checking']);
  await kitchen.post('seller/item', dish('Cold zobo', { kind: 'Drinks', price: 500 }));
  const snapped = (await kitchen.photo('photo', png(400, 400))).url;
  const third = (await kitchen.post('seller/item', dish('Amala and ewedu', { kind: 'Swallow', photos: [snapped] }))).state.items[0];
  assert.deepEqual([third.photos, third.pic], [[snapped], snapped]);
  // Nobody can point at our drawings, or at anyone else's photo.
  assert.deepEqual((await kitchen.post('seller/item', dish('Rice and beans', { photos: ['/img/dish-swallow.webp', 'dish-swallow'] }))).state.items[0].photos, []);
  assert.equal(s.sql("SELECT COUNT(*) n FROM notices WHERE staff=1 AND title='Something to check'")[0].n, 1, 'the team hears about a menu once');
  await s.mailTo('team@example.com', 'Mama Bisi sent food to be checked', n);
});

test('the team approves the menu in one go, and the kitchen hears about it once', async () => {
  const q = (await state(boss)).items, n = s.mail().length, ids = q.map(({ id, sent }) => ({ id, sent }));
  assert.deepEqual(q.map((i) => i.pic), ['/img/dish-rice.webp', '/img/dish-drinks.webp', q[2].photos[0], '/img/dish-rice.webp']);
  assert.equal((await kitchen.post('team/menu', { shop: q[0].shopId, dishes: ids })).status, 401);
  await kitchen.post('seller/item', { ...dish('Rice and beans, extra'), id: q[3].id });
  const r = await boss.post('team/menu', { shop: q[0].shopId, dishes: ids });
  assert.deepEqual(r.state.items.map((i) => i.name), ['Rice and beans, extra'], 'what changed since is left out');
  const m = await s.mailTo('bisi@example.com', 'live', n);
  assert.equal(m.subject, 'Smoky jollof, Cold zobo and Amala and ewedu are live');
  assert.equal(s.mail().slice(n).filter((x) => x.to === 'bisi@example.com').length, 1);
  assert.equal(s.sql("SELECT COUNT(*) n FROM bells WHERE body='Buyers can order now.'")[0].n, 1);
  assert.equal((await boss.post('team/menu', { shop: q[0].shopId, dishes: ids })).status, 409, 'not twice');
  assert.equal((await boss.post('team/menu', { shop: 1, dishes: [{ id: q[3].id, sent: r.state.items[0].sent }] })).status, 409, 'only this kitchen’s');
});

test('buyers see our drawing where there’s no photo, and can order it', async () => {
  const f = await front(), by = (n) => f.items.find((i) => i.name === n);
  assert.deepEqual(by('Smoky jollof').photos, ['/img/dish-rice.webp']);
  assert.match(by('Amala and ewedu').photos[0], /^\/media\/[a-f0-9]{32}\.jpg$/);
  assert.equal((await fetch(`${s.site}/img/dish-rice.webp`)).status, 200);
  await boss.post('team/pay-bank', { bank: 'Zenith Bank', number: '1234567890', holder: 'Malete Marketplace' });
  const r = await zee.post('buy', { name: 'Zainab Musa', phone: '08030000077', place: 'Hostel B', parts: [{ shop: f.shops[0].id, way: 'delivery', note: '', lines: [{ item: by('Smoky jollof').id, label: '', qty: 2 }] }], total: 5600 + 1200, how: 'transfer' });
  assert.equal(r.status, 200, JSON.stringify(r));
  assert.equal(r.mine.orders[0].lines[0].photo, '/img/dish-rice.webp');
});

test('a kitchen types its menu and sends it', async () => {
  const p = cook, rows = p.locator('.newdishes > li');
  await p.goto(`${s.site}/items/new`);
  await p.getByRole('heading', { level: 1, name: 'Add dishes' }).waitFor();
  assert.equal(await rows.count(), 3);
  // Nothing written yet.
  await button(p, 'Send').click();
  await p.getByText('What is it called?').waitFor(); await p.getByText('Set a price').waitFor();
  const fill = async (n, name, price) => { await rows.nth(n).getByLabel(/^Name of/).fill(name); await rows.nth(n).getByLabel(/^Price of/).fill(price); };
  await fill(0, 'Egusi and pounded yam', '2800');
  assert.equal(await rows.nth(0).locator('.snap img').getAttribute('src'), '/img/dish-swallow.webp', 'it finds the right place by itself');
  await rows.nth(0).getByText('Buyers pay ₦3,136').waitFor();
  await fill(1, 'Chicken suya, call 08030000011', '1500');
  await rows.nth(1).getByLabel(/^Where/).selectOption('Snacks');
  await fill(2, 'Bread and egg', '900');
  await rows.nth(2).locator('input[type=file]').setInputFiles(img('mug'));
  await rows.nth(2).locator('.snap img[src^="/media/"]').waitFor();
  // Two more from photos: a row each.
  await p.locator('.morerows input').setInputFiles([img('case'), img('hat')]);
  await p.waitForFunction(() => document.querySelectorAll('.newdishes .snap.has').length === 3);
  assert.equal(await rows.count(), 5);
  await fill(3, 'Orange juice', '700');
  await rows.nth(4).getByRole('button', { name: /^Remove dish/ }).click();
  assert.equal(await rows.count(), 4);
  await p.getByLabel('How many, of each dish').fill('12');
  // Every price and every part of the menu can be read in full, on the narrowest phone too.
  for (const width of [320, 390]) {
    await p.setViewportSize({ width, height: 844 });
    assert.deepEqual(await p.evaluate(() => [...document.querySelectorAll('.newdishes .money .input')].filter((e) => e.scrollWidth > e.clientWidth).map((e) => e.value)), [], `prices at ${width}`);
    await tidy(p);
  }
  await shot(p, 'menu-new'); await wide(p, 'menu-new');
  // A phone short of memory closes the page while its camera is open.
  p.once('dialog', (d) => d.accept());
  await p.reload();
  await rows.nth(3).waitFor();
  assert.equal(await rows.nth(0).getByLabel(/^Name of/).inputValue(), 'Egusi and pounded yam');
  assert.equal(await p.locator('.newdishes .snap.has').count(), 2);
  await p.getByLabel('How many, of each dish').fill('12');
  await button(p, 'Send 4 dishes').click();
  // The one with a phone number in it stays, with the reason.
  await p.getByText('Take out the phone number.').waitFor();
  await p.waitForFunction(() => document.querySelectorAll('.newdishes > li').length === 1);
  await p.getByText('3 dishes sent').waitFor();
  await tidy(p); await shot(p, 'menu-ask');
  await rows.nth(0).getByLabel(/^Name of/).fill('Chicken suya');
  await button(p, 'Send').click();
  await p.getByRole('heading', { level: 1, name: 'Menu' }).waitFor();
  const mine = (await state(kitchen)).items.slice(0, 4);
  assert.deepEqual(mine.map((i) => [i.name, i.kind, i.price, i.stock[0].left, i.photos.length]), [['Chicken suya', 'Snacks', 1500, 12, 0], ['Orange juice', 'Drinks', 700, 12, 1], ['Bread and egg', 'Breakfast', 900, 12, 1], ['Egusi and pounded yam', 'Swallow', 2800, 12, 0]]);
  await tidy(p); await shot(p, 'menu'); await wide(p, 'menu');
  await p.goto(`${s.site}/items/new`); await rows.nth(2).waitFor();
  assert.equal(await rows.nth(0).getByLabel(/^Name of/).inputValue(), '', 'it starts empty next time');
});

test('a dish can get its photo later', async () => {
  const p = cook;
  await p.goto(`${s.site}/items`);
  await p.getByRole('link', { name: /^Smoky jollof/ }).click();
  await p.getByRole('heading', { level: 1, name: 'Edit dish' }).waitFor();
  assert.equal(await p.locator('.photos li .full').getAttribute('src'), '/img/dish-rice.webp');
  await tidy(p); await shot(p, 'dish-edit');
  await p.getByLabel('Your price', { exact: true }).fill('2600');
  await button(p, 'Save').click();
  await p.getByRole('heading', { level: 1, name: 'Menu' }).waitFor();
  assert.equal((await front()).items.find((i) => i.name === 'Smoky jollof').price, 2912, 'a new price needs no check');
  await p.getByRole('link', { name: /^Smoky jollof/ }).click();
  await p.locator('.photos input').setInputFiles(img('mug'));
  await p.locator('.photos li .full[src^="/media/"]').waitFor();
  await button(p, 'Send for review').click();
  await p.getByRole('heading', { level: 1, name: 'Menu' }).waitFor();
  assert.equal((await state(kitchen)).items.find((i) => i.name === 'Smoky jollof').status, 'checking');
});

test('the team sees the whole menu on one page', async () => {
  const p = team;
  await p.goto(`${s.site}/vis-ghf1/items`);
  await p.getByRole('link', { name: /Egusi and pounded yam/ }).click();
  await p.getByRole('heading', { name: 'Mama Bisi sent 6 dishes' }).waitFor();
  await p.getByText('No photo', { exact: true }).waitFor();
  await tidy(p); await shot(p, 'team-menu'); await wide(p, 'team-menu');
  await button(p, 'Approve all 6').click();
  await p.getByText('Nothing to check').waitFor();
  assert.equal((await front()).items.length, 8);
});

test('no page had an error', () => assert.deepEqual(errors, []));
