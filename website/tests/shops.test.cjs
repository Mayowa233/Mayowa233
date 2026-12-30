/** Opening a kitchen, a shop's picture, and the admin dashboard, in a real browser. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { as, button, errors, img, join, open, pill, pw, shot, sign, start, stop, tidy, wide } = require('./browser.cjs');
const { person, png } = require('./serve.cjs');

let s, cook, boss, team, shop;
const HOME = '/vis-ghf1', DAY = 864e5, desk = { width: 1280, height: 850 };
before(async () => {
  s = await start(8198);
  boss = person(s.site);
  await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: pw });
  shop = await sign('Fola Adeyemi', 'fola@example.com', '08030000010');
  await shop.post('seller/shop', { agree: true, name: 'Fola Bags', side: 'market', kind: 'Bags', area: 'Beside the school gate' });
  await shop.post('seller/item', { name: 'Canvas backpack', kind: 'Bags', about: 'A strong backpack with two pockets.', used: false, large: false, sealed: false, price: 10000, was: 0, photos: [(await shop.photo('photo', png(300, 300))).url], stock: [{ label: '', left: 5 }] });
  const i = (await boss.get('team/state')).state.items[0];
  await boss.post('team/item', { id: i.id, sent: i.sent, do: 'approve' });
  team = await as(boss);
});
after(stop);

test('someone chooses Food and opens a kitchen', async () => {
  const p = (cook = await open());
  await p.goto(`${s.site}/signup`);
  await tidy(p); await shot(p, 'choose');
  await p.getByRole('link', { name: /^Food/ }).click();
  await p.getByRole('heading', { level: 1, name: 'Open a kitchen in Food' }).waitFor();
  await join(p, 'Bisi Alade', 'bisi@example.com', '08030000030');
  await p.getByRole('heading', { name: 'Set up your kitchen' }).waitFor();
  await p.getByLabel('Kitchen name').fill('Mama Bisi Kitchen');
  await pill(p, 'Rice');
  await p.getByLabel(/^Where is/).fill('Behind the main market');
  await tidy(p); await shot(p, 'open-kitchen');
  await button(p, 'Open my kitchen').click();
  // What matters most in the terms, before they say yes.
  await p.getByRole('heading', { name: 'Selling on Malete' }).waitFor(); assert.equal(await p.locator('.short li').count(), 6);
  await tidy(p); await shot(p, 'open-terms');
  await button(p, 'I agree').click();
  await p.getByRole('heading', { name: 'Add your first dish' }).waitFor();
  assert.equal(await p.evaluate(() => document.documentElement.dataset.side), 'food');
  await tidy(p); await shot(p, 'kitchen-today'); await wide(p, 'kitchen-today');
  // It opens dark, before the server has said whose shop it is.
  await p.route('**/api/**', () => {});
  await p.reload({ waitUntil: 'domcontentloaded' });
  assert.equal(await p.evaluate(() => document.documentElement.dataset.side), 'food', 'no light flash');
  await p.unroute('**/api/**'); await p.reload();
  await p.getByRole('heading', { name: 'Add your first dish' }).waitFor();
  assert.equal((await boss.get('team/state')).state.shops[0].side, 'food');
});

test('the same account opens a shop in the Marketplace, and turns between the two', async () => {
  const p = cook, side = () => p.evaluate(() => document.documentElement.dataset.side ?? 'market'), sides = p.locator('.onlyphone .counters');
  assert.equal(await sides.getByRole('link').count(), 2);
  await sides.getByRole('link', { name: 'Open a shop in the Marketplace' }).click();
  await p.getByRole('heading', { name: 'Set up your shop' }).waitFor(); assert.equal(await side(), 'market');
  // What we know about them is filled in already.
  assert.equal(await p.getByLabel(/^Where is/).inputValue(), 'Behind the main market');
  await tidy(p); await shot(p, 'second-shop');
  await p.getByRole('link', { name: 'Not now' }).click(); await p.getByRole('heading', { name: 'Add your first dish' }).waitFor(); assert.equal(await side(), 'food');
  await sides.getByRole('link', { name: 'Open a shop in the Marketplace' }).click();
  await p.getByLabel('Shop name').fill('Mama Bisi Bags'); await pill(p, 'Bags');
  await button(p, 'Open my shop').click(); await button(p, 'I agree').click();
  await p.getByRole('heading', { name: 'Add your first item' }).waitFor(); assert.equal(await side(), 'market');
  assert.equal(new URL(p.url()).pathname, '/today');
  await tidy(p); await shot(p, 'two-today'); await wide(p, 'two-today');
  // Signing up again leads back here, because there's nothing left to open.
  await p.goto(`${s.site}/signup?side=food`); await p.waitForURL('**/today');
  await sides.getByRole('link', { name: /^Food/ }).click();
  await p.locator('.whose', { hasText: 'Mama Bisi Kitchen' }).waitFor(); assert.equal(await side(), 'food');
  // It's still the kitchen after a reload, and on every page.
  await p.reload(); await p.locator('.whose', { hasText: 'Mama Bisi Kitchen' }).waitFor();
  await p.goto(`${s.site}/items`); await p.getByRole('heading', { level: 1, name: 'Menu' }).waitFor();
  await tidy(p); await shot(p, 'two-items');
  await sides.getByRole('link', { name: /^Marketplace/ }).click(); await p.getByRole('heading', { level: 1, name: 'Items' }).waitFor();
  assert.equal(p.url(), `${s.site}/items`);
  // An email or the app says which shop a page is about.
  await p.goto(`${s.site}/shop?side=food`); await p.getByRole('heading', { level: 1, name: 'My kitchen' }).waitFor(); assert.equal(p.url(), `${s.site}/shop`);
  await p.goto(`${s.site}/items/new?side=market`); await p.getByRole('heading', { level: 1, name: 'Add an item' }).waitFor(); assert.equal(await side(), 'market');
  // Leaving a half-filled page asks first.
  await p.goto(`${s.site}/shop?side=market`); await p.getByLabel('Shop name').fill('Something else');
  await sides.getByRole('link', { name: /^Food/ }).click(); await button(p, 'Stay here').click(); assert.equal(await side(), 'market');
  await sides.getByRole('link', { name: /^Food/ }).click(); await button(p, 'Leave').click();
  await p.getByRole('heading', { level: 1, name: 'My kitchen' }).waitFor(); assert.equal(await p.getByLabel('Kitchen name').inputValue(), 'Mama Bisi Kitchen');
  // A kitchen we've paused doesn't stop the shop.
  s.sql("UPDATE shops SET blocked=1 WHERE name='Mama Bisi Kitchen'"); await p.reload();
  await p.getByRole('heading', { level: 1, name: 'My shop' }).waitFor();
  await sides.getByRole('button', { name: 'Food' }).click(); await p.locator('.toast', { hasText: 'Your kitchen is paused' }).waitFor();
  s.sql("UPDATE shops SET blocked=0 WHERE name='Mama Bisi Kitchen'"); await p.goto(`${s.site}/today?side=food`); await p.locator('.whose', { hasText: 'Mama Bisi Kitchen' }).waitFor();
});

test('a shop starts with our picture, and they can put their own', async () => {
  const p = cook, front = p.locator('.front > img');
  assert.match(await front.getAttribute('src'), /kitchen\.svg/);
  await p.locator('.front .sign', { hasText: 'Mama Bisi Kitchen' }).waitFor();
  await p.locator('.over input').setInputFiles(img('case'));
  await p.locator('.front > .full[src^="/media/"]').waitFor();
  assert.equal(await p.locator('.front .sign').count(), 0, 'our sign isn’t drawn on their photo');
  await shot(p, 'kitchen-photo');
  await p.goto(`${s.site}/shop`);
  await tidy(p); await shot(p, 'kitchen-shop');
  await button(p, 'Use our drawing instead').click();
  await p.locator('.front > img[src*="kitchen.svg"]').first().waitFor();
});

test('a dish is checked, paid for, accepted, cooked and ready', async () => {
  const p = cook, t = team;
  await p.goto(`${s.site}/items/new`);
  assert.equal(await p.getByText(/too big for a bike|Fairly used/).count(), 0, 'nobody asks if food is used');
  const row = p.locator('.newdishes > li').first();
  await row.locator('input[type=file]').setInputFiles(img('mug'));
  await row.locator('.snap img[src^="/media/"]').waitFor();
  await row.getByLabel(/^Name of/).fill('Jollof rice');
  await row.getByLabel(/^Price of/).fill('2500');
  await tidy(p); await shot(p, 'dish-new');
  await button(p, 'Send').click();
  await p.locator('.shutdoor', { hasText: 'In review' }).waitFor();
  await t.goto(`${s.site}${HOME}/items`);
  await t.getByRole('link', { name: /Jollof rice/ }).click();
  await t.getByText('It’s food or a drink').waitFor();
  await button(t, 'Approve it').click();
  await t.getByText('Nothing to check').waitFor();
  await boss.post('team/test-order', { item: (await boss.get('team/state')).state.live.find((i) => i.name === 'Jollof rice').id, way: 'pickup' });
  await p.goto(`${s.site}/today`);
  await p.getByRole('link', { name: 'Answer it' }).click();
  assert.equal(await p.locator('.days').count(), 0, 'food can’t wait for another day');
  await button(p, 'Accept and cook').click();
  await p.getByRole('heading', { name: 'Start cooking' }).waitFor();
  await tidy(p); await shot(p, 'kitchen-order');
  await t.goto(`${s.site}${HOME}/orders`);
  await t.locator('.chip', { hasText: 'Being cooked' }).waitFor();
  await button(p, 'It’s ready').click();
  await p.getByRole('heading', { name: 'Waiting for Test buyer' }).waitFor();
  await tidy(p); await shot(p, 'kitchen-ready');
});

/** A finished order, straight into the database. */
const sold = (shopId, price, gets, ago, more = '') => { const at = Date.now() - ago * DAY; return s.sql(`INSERT INTO orders (shop_id,bits,code,test,buyer,buyer_id,buyer_phone,way,place,fee,paid,stage,done,created,pay,cancelled) VALUES (${shopId},'[{"item":1,"name":"Canvas backpack","photo":"","option":"","label":"","price":${price},"gets":${gets},"qty":1}]','1234',0,'Zainab Musa',2,'08100000000','pickup','',0,1,3,${at},${at},0,'${more}')`); };

test('the overview shows the sales and where every naira goes', async () => {
  sold(1, 11200, 10000, 1); sold(2, 2800, 2500, 2); sold(1, 11200, 10000, 40); sold(1, 11200, 10000, 3, 'Not filmed');
  const t = team;
  await t.goto(s.site + HOME);
  await t.locator('.big-sum', { hasText: '₦14,000' }).waitFor();
  await tidy(t); await shot(t, 'admin'); 
  assert.match(await t.locator('.legend').innerText(), /₦11,200[\s\S]*₦2,800/);
  assert.match(await t.locator('.ledger').first().innerText(), /₦25,200[\s\S]*−₦11,200[\s\S]*−₦12,500[\s\S]*We keep\s+₦1,500/);
  await t.locator('.tile', { hasText: 'Cancelled' }).getByText('1', { exact: true }).waitFor();
  await t.locator('.cols').focus(); await t.keyboard.press('ArrowLeft'); await t.keyboard.press('ArrowLeft');
  assert.match(await t.locator('.tip').innerText(), /₦11,200/, 'the arrow keys go through the days');
  await t.getByText('See it as a table').click();
  assert.equal(await t.locator('.sums tbody tr').count(), 30);
  await button(t, '7 days').click();
  await t.locator('.sums tbody tr').nth(7).waitFor({ state: 'detached' });
  await button(t, '90 days').click();
  await t.locator('.big-sum', { hasText: '₦25,200' }).waitFor();
  const [file] = await Promise.all([t.context().waitForEvent('page').then((p) => p.waitForEvent('download')).catch(() => null), t.getByRole('link', { name: /Download/ }).click()]);
  if (file) assert.match(file.suggestedFilename(), /^malete-orders-.*\.csv$/);
  await t.bringToFront();
});

test('the profit is shared the way they set it', async () => {
  const t = team;
  await t.goto(`${s.site}${HOME}/settings`);
  await t.getByLabel('Name 1').fill('Person one'); await t.getByLabel(/Share of Person one/).fill('60');
  await t.getByLabel('Name 2').fill('Person two'); await t.getByLabel(/Share of Person two/).fill('50');
  await t.getByText('10% too much').waitFor();
  const box = t.locator('.box', { hasText: 'Who shares the profit' });
  await button(box, 'Save').click();
  await box.locator('.error', { hasText: 'more than 100%' }).waitFor();
  await t.getByLabel(/Share of Person two/).fill('30');
  await button(box, 'Save').click();
  await t.locator('.toast', { hasText: 'Saved' }).waitFor();
  await tidy(t); await shot(t, 'admin-settings');
  await t.goto(s.site + HOME);
  await button(t, '30 days').click();
  await t.locator('.big-sum', { hasText: '₦14,000' }).waitFor();
  const card = t.locator('.box', { has: t.getByRole('heading', { name: 'Who gets what we keep' }) });
  assert.match(await card.innerText(), /Person one\s+60%\s+₦900[\s\S]*Person two\s+30%\s+₦450[\s\S]*Not shared\s+10%\s+₦150/);
});

test('an email goes to a whole group, and to one person', async () => {
  const t = team, n = s.mail().length;
  await t.goto(`${s.site}${HOME}/emails`);
  await button(t, 'Send to 2 people').click();
  await t.locator('.error').nth(1).waitFor();
  await pill(t, 'Food kitchens *1');
  await t.getByLabel('Subject').fill('Food is open');
  await t.getByLabel('Message').fill('Hello {name},\n\nPeople near you can order now.');
  await t.getByRole('button', { name: 'Add a button' }).click();
  await t.getByLabel('Button').fill('See my kitchen'); await t.getByLabel('It opens').fill(`${new URL(s.site).host.replace('localhost', 'maletemarketplace.tech').split(':')[0]}/today`);
  await button(t, 'See how it looks').click();
  await t.frameLocator('.lookmail').getByText('People near you can order now.').waitFor();
  await shot(t, 'email-look', false);
  await button(t, 'Close').click();
  await button(t, 'Send to 1 person').click();
  await t.getByRole('dialog').getByText('in the next few minutes').or(t.getByText('over the next few minutes')).first().waitFor();
  await button(t, 'Send it').click();
  await t.locator('.sends', { hasText: 'Food is open' }).waitFor();
  assert.match((await s.mailTo('bisi@example.com', 'Food is open', n)).words, /Hello Bisi,[\s\S]*See my kitchen \| https:\/\/maletemarketplace\.tech\/today/);
  assert.equal(s.mail().slice(n).filter((m) => m.to === 'fola@example.com').length, 0, 'only kitchens get it');
  await tidy(t); await shot(t, 'emails'); await wide(t, 'emails');
  await t.goto(`${s.site}${HOME}/people`);
  await t.getByLabel(/^Search a name/).fill('fola');
  await t.getByText('1 person', { exact: true }).waitFor();
  await t.getByRole('link', { name: /Fola Adeyemi/ }).click();
  await t.getByRole('link', { name: 'Email Fola' }).click();
  await t.getByText('To Fola Adeyemi').waitFor();
  await t.getByLabel('Subject').fill('About your shop'); await t.getByLabel('Message').fill('Please call us when you can.');
  await button(t, 'Send to Fola').click(); await button(t, 'Send it').click();
  await s.mailTo('fola@example.com', 'About your shop', n);
});

test('a helper checks things, and never sees money or people', async () => {
  const { link } = await boss.post('team/invite', { email: 'help@example.com', helper: true }), p = await open(desk);
  await p.goto(link);
  await p.getByLabel('Full name').fill('Help Er'); await p.getByLabel('Email').fill('help@example.com'); await p.getByLabel('Phone number').fill('08030000077'); await p.getByLabel('Choose a password').fill(pw);
  await button(p, 'Continue').click();
  await p.getByRole('heading', { level: 1, name: 'Items' }).waitFor();
  assert.deepEqual((await p.locator('.menu .tab:visible').allInnerTexts()).map((x) => x.trim()), ['Orders', 'Items', 'Shops', 'Help', 'Reviews', 'Points', 'Bikers', 'Settings']);
  for (const at of ['money', 'people', 'emails', 'team']) { await p.goto(`${s.site}${HOME}/${at}`); await p.locator('main h1').waitFor(); assert.match(await p.locator('main h1').innerText(), /Orders|Items|Settings/, at); }
});

test('the old address gives nothing away', async () => {
  const p = await open();
  await p.goto(`${s.site}/team`);
  await p.getByRole('heading', { name: 'Log in to your shop' }).waitFor();
  assert.doesNotMatch(await p.content(), /vis-ghf1/);
  assert.doesNotMatch(await (await fetch(`${s.site}/`)).text(), /vis-ghf1/);
});

test('nothing broke on the way', () => assert.deepEqual(errors, []));
