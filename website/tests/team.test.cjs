/** Points, boosts and reviews in the admin dashboard, in a real browser. Run "npm run build" first. SHOTS=folder saves pictures. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { as, button, errors, img, shot, sign, start, stop, tidy, wide } = require('./browser.cjs');
const { person } = require('./serve.cjs');

const DAY = 864e5, sellers = {}, item = {};
let s, t, team, zee, bag;
const row = (p, name) => p.locator('tbody tr', { hasText: name });
const pages = ['points', 'reviews', 'shops', 'shops/1', 'live', ''];
before(async () => {
  s = await start(8207); t = person(s.site);
  await t.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: 'plenty good words' });
  const shops = [['Fola Adeyemi', 'fola', 'Fola Footwear', 'market', 'Shoes', [['Running shoes', 'runner'], ['Classic slip-on', 'slip-b3']]], ['Kike Bello', 'kike', 'Kike Home', 'market', 'Home', [['Coffee mug', 'mug'], ['Armchair', 'armchair']]], ['Tobi Musa', 'tobi', 'Tobi Gadgets', 'market', 'Gadgets', [['Headphones', 'headphones']]], ['Basirat Ojo', 'iya', 'Iya Basira Kitchen', 'food', 'Rice', [['Smoky jollof rice', 'f-jollof']]]];
  for (const [n, [name, mail, shop, side, kind, things]] of shops.entries()) {
    const u = (sellers[mail] = await sign(name, `${mail}@example.com`, `0803000001${n}`));
    await u.post('seller/shop', { agree: true, name: shop, side, kind, area: 'Under G' });
    await u.post('seller/hours', { on: [1, 2, 3, 4, 5, 6, 7], opens: '5 am', closes: '11 pm' });
    for (const [what, pic] of things) { const r = await u.post('seller/item', { name: what, kind, about: 'It’s in good shape, and it works well.', used: false, sealed: false, large: false, price: 12000, was: 0, photos: [(await u.photo('photo', fs.existsSync(img(pic)) ? fs.readFileSync(img(pic)) : undefined)).url], stock: [{ label: '', left: 40 }], sure: true, sureSize: true }); assert.equal(r.status, 200, r.error); item[what] = Number(r.state.items[0].id); }
  }
  for (const i of (await t.get('team/state')).state.items) await t.post('team/item', { id: i.id, sent: i.sent, do: 'approve' });
  zee = await sign('Zainab Musa', 'zee@example.com', '08030000030');
  for (let k = 1; k <= 4; k += 1) s.sql(`INSERT INTO points (shop_id,what,sum,created) VALUES (${k},'old',${300 + 90 * k},${Date.now() - 3 * DAY})`);
  for (const [who, what, power, days] of [['fola', 'Running shoes', 80, 3], ['fola', 'Running shoes', 20, 1], ['fola', 'Classic slip-on', 40, 1], ['kike', 'Coffee mug', 30, 7], ['iya', 'Smoky jollof rice', 60, 3]]) assert.equal((await sellers[who].post('seller/boost', { id: item[what], power, days })).status, 200);
  // Bought and rated before.
  const words = ['Very comfortable, and it came the same day.', '', 'Good shoe. A little tight at first.', 'It came late and the box was open.', 'I’ll buy it again.', ''];
  for (let n = 0; n < 46; n += 1) {
    const shop = 1 + (n % 4), id = [item['Running shoes'], item['Coffee mug'], item.Headphones, item['Smoky jollof rice']][shop - 1], stars = n % 11 === 3 ? 1 : n % 5 === 0 ? 4 : 5, at = Date.now() - (50 - n) * 3e6;
    s.sql(`INSERT INTO orders (shop_id,buyer,buyer_id,buyer_phone,place,way,bits,code,stage,paid,test,created,done) SELECT ${shop},'Zainab Musa',(SELECT id FROM users WHERE email='zee@example.com'),'08030000030','Room 12','delivery',JSON_ARRAY(JSON_OBJECT('item',id,'name',name,'label','','option','','photo','','price',13440,'gets',12000,'qty',1)),'1234',3,1,0,${at},${at} FROM items WHERE id=${id}`);
    s.sql(`INSERT INTO reviews (order_id,shop_id,user_id,name,items,stars,words,created) SELECT MAX(o.id),${shop},(SELECT id FROM users WHERE email='zee@example.com'),'${['Zainab', 'Musa', 'Grace'][n % 3]}','${id}',${stars},'${words[n % 6].replace(/'/g, "''")}',${at} FROM orders o`);
  }
  team = await as(t);
});
after(stop);

test('what’s boosted, with its place, and ending one', async () => {
  const p = team; await p.goto(`${s.site}/vis-ghf1/points`);
  await row(p, 'Running shoes').waitFor(); await tidy(p); await shot(p, 'points'); await wide(p, 'points');
  assert.match(await row(p, 'Running shoes').innerText(), /100 a day, 1st in Shoes/); assert.match(await row(p, 'Classic slip-on').innerText(), /40 a day, 2nd in Shoes/);
  assert.deepEqual(await p.locator('.tile b').allTextContents(), ['4', '230', '2,170', '1,480']);
  await row(p, 'Coffee mug').getByRole('button', { name: 'End it' }).click();
  await p.getByRole('button', { name: 'This item isn’t allowed.' }).click(); await shot(p, 'points-end', false);
  await p.getByRole('dialog').getByRole('button', { name: 'End it' }).click();
  await p.getByRole('dialog').waitFor({ state: 'detached' }); assert.equal(await row(p, 'Coffee mug').count(), 0);
  assert.equal((await sellers.kike.get('seller/state')).state.points.sum, 480 + 10 + 10 - 1);
});

test('points for a shop, given and taken with a reason', async () => {
  const p = team; await p.getByRole('button', { name: /^Shops/ }).first().click(); await row(p, 'Tobi Gadgets').waitFor(); await tidy(p); await shot(p, 'points-shops'); await wide(p, 'points-shops');
  await row(p, 'Tobi Gadgets').getByRole('button', { name: 'Give or take' }).click();
  const d = p.getByRole('dialog'); await d.getByRole('button', { name: 'Give points' }).click(); await d.getByText('Enter how many').waitFor();
  await d.getByLabel('Points').fill('50'); await d.getByRole('button', { name: 'You won this week.' }).click(); await shot(p, 'points-give', false);
  await d.getByRole('button', { name: 'Give 50 points' }).click(); await d.waitFor({ state: 'detached' }); assert.match(await row(p, 'Tobi Gadgets').innerText(), /630 now/);
  await row(p, 'Tobi Gadgets').getByRole('button', { name: 'Give or take' }).click(); await d.getByText('Take', { exact: true }).click(); await d.getByLabel('Points').fill('9000'); await d.getByRole('button', { name: 'We gave them by mistake.' }).click(); await d.getByRole('button', { name: 'Take 9000 points' }).click();
  await p.getByText('Tobi Gadgets has 630 points.').waitFor(); await d.getByLabel('Points').fill('40'); await d.getByRole('button', { name: 'Take 40 points' }).click(); await d.waitFor({ state: 'detached' });
  assert.equal((await sellers.tobi.get('seller/state')).state.points.sum, 600);
  await p.getByRole('button', { name: 'Latest' }).click(); await row(p, 'We gave them by mistake.').waitFor(); await tidy(p); await shot(p, 'points-latest'); await wide(p, 'points-latest');
});

test('what gives points can be changed', async () => {
  const p = team; await p.getByRole('button', { name: 'What gives points' }).click(); await p.getByLabel('Order delivered').waitFor(); await tidy(p); await shot(p, 'points-rules'); await wide(p, 'points-rules');
  assert.equal(await button(p, 'Save').isDisabled(), true);
  await p.getByLabel('Order delivered').fill(''); await button(p, 'Save').click(); await p.getByText('From 0 to 1,000').waitFor();
  await p.getByLabel('Order delivered').fill('8'); await button(p, 'Save').click(); await p.getByText('Saved').waitFor();
  assert.equal((await sellers.tobi.get('seller/state')).state.points.each.find((x) => x.id === 'done').sum, 8);
});

test('reviews, the low ones, and hiding one', async () => {
  const p = team; await p.goto(`${s.site}/vis-ghf1/reviews`); await p.locator('.said li').first().waitFor(); await tidy(p); await shot(p, 'reviews'); await wide(p, 'reviews');
  assert.equal(await p.locator('.said li').count(), 30); await button(p, 'Older').click(); await p.getByText('Page 2 of 2').waitFor(); await p.waitForFunction(() => document.querySelectorAll('.said li').length === 16);
  await p.getByRole('button', { name: '1 and 2 stars' }).click(); await p.waitForFunction(() => document.querySelectorAll('.said li').length === 4);
  const has = () => t.get('team/reviews').then((r) => r.by.reduce((a, n) => a + n, 0)); assert.equal(await has(), 46);
  await p.locator('.said button').first().click(); await p.getByText('Nobody sees it now').waitFor(); assert.equal(await has(), 45);
  await p.getByRole('button', { name: 'Hidden' }).click(); await p.waitForFunction(() => document.querySelectorAll('.said li').length === 1); await p.getByRole('button', { name: /^Show the review/ }).click(); await p.getByText('None yet').waitFor(); assert.equal(await has(), 46);
  await p.getByRole('button', { name: 'All', exact: true }).click(); await p.getByLabel('Search shops, items, buyers or words').fill('tight'); await p.waitForFunction(() => document.querySelectorAll('.said li').length && [...document.querySelectorAll('.said li')].every((l) => l.innerText.includes('tight')));
});

test('ratings and boosts are on the shops, the items, the orders and the first page', async () => {
  const p = team;
  for (const [at, says] of [['shops', /Fola Footwear/], ['shops/1', /Give or take/], ['live', /Running shoes/], ['', /Boosted now/]]) {
    await p.goto(`${s.site}/vis-ghf1/${at}`); await p.getByText(says).first().waitFor(); await tidy(p); await shot(p, `with-${at.replace('/', '-') || 'overview'}`); await wide(p, `with-${at.replace('/', '-') || 'overview'}`);
  }
  await p.setViewportSize({ width: 1280, height: 800 });
  await p.goto(`${s.site}/vis-ghf1/live`); assert.match(await row(p, 'Running shoes').innerText(), /\d\.\d\s+\(\d+\)[\s\S]*100 a day/);
  await p.goto(`${s.site}/vis-ghf1/shops/1`); await row(p, 'Running shoes').waitFor(); assert.match(await row(p, 'Running shoes').innerText(), /\(\d+\), 100 points a day/);
  await p.goto(`${s.site}/vis-ghf1/reviews`); await p.locator('.said a[href*="orders"]').first().click(); await p.getByText('Their review').waitFor();
  for (const at of pages) for (const width of [320, 768, 1024, 1440]) { await p.setViewportSize({ width, height: 800 }); await p.goto(`${s.site}/vis-ghf1/${at}`); await p.locator('.page').first().waitFor(); await tidy(p); }
  await p.setViewportSize({ width: 390, height: 844 });
});

test('an update is pushed with one button, and only then does the app hear of it', async () => {
  const p = team, told = async () => (await t.get('front')).app, out = (n) => s.sql(`REPLACE INTO settings (k,v) VALUES ('app',JSON_MERGE_PATCH(COALESCE((SELECT v FROM settings x WHERE k='app'),'{}'),'{"build":${n},"url":"https://example.com/${n}.apk"}'))`), box = p.locator('section', { has: p.getByRole('heading', { name: 'App update' }) });
  await p.goto(`${s.site}/vis-ghf1/settings`); await box.getByText('There’s no app yet.').waitFor(); assert.equal(await box.getByRole('button').count(), 0);
  out(35); await p.reload(); await box.getByText('None yet').waitFor(); await tidy(p); await shot(p, 'push'); await wide(p, 'push'); assert.equal(await told(), null);
  // Changing their mind pushes nothing.
  await box.getByRole('button', { name: 'Push update' }).click(); await p.getByText('Push build 35?').waitFor(); await tidy(p); await shot(p, 'push-sure'); await p.keyboard.press('Escape'); await p.getByText('Push build 35?').waitFor({ state: 'detached' }); assert.equal(await told(), null);
  await box.getByRole('button', { name: 'Push update' }).click(); await p.locator('dialog, [role=dialog]').getByRole('button', { name: 'Push update' }).click(); await p.getByText('Update pushed').waitFor();
  assert.deepEqual(await told(), { build: 35, least: 0, url: 'https://example.com/35.apk' }); assert.equal(await box.getByRole('button', { name: 'Pushed' }).isDisabled(), true); await tidy(p); await shot(p, 'pushed');
  // The next one waits for the button too.
  out(36); await p.reload(); await box.getByText(/^Build 35, /).waitFor(); assert.equal(await box.getByRole('button', { name: 'Push update' }).isEnabled(), true); assert.equal((await told()).build, 35);
  await p.goto(`${s.site}/vis-ghf1/team`); await p.getByText('Pushed the update to build 35').waitFor();
});

test('helpers can look, but not change points', async () => {
  const { link } = await t.post('team/invite', { email: 'help@example.com', helper: true }), helper = person(s.site);
  await helper.post('team/join', { key: link.split('key=')[1], name: 'Kemi Help', email: 'help@example.com', phone: '08030000021', password: 'plenty good words' }); const p = await as(helper);
  await p.goto(`${s.site}/vis-ghf1/points`); await row(p, 'Running shoes').waitFor(); assert.equal(await p.getByRole('button', { name: 'End it' }).count(), 0); assert.equal(await p.getByRole('button', { name: 'What gives points' }).count(), 0);
  await p.goto(`${s.site}/vis-ghf1/shops/1`); await p.getByText('Points', { exact: true }).last().waitFor(); assert.equal(await p.getByRole('button', { name: 'Give or take' }).count(), 0);
  assert.deepEqual(errors, []);
});
