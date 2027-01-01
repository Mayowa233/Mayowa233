/** A seller's journey in a real browser, with the team checking their item. Run "npm run build" first. SHOTS=folder saves pictures. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { button, errors, img, join, open, paper, pill, pw, shot, start, stop, tidy, wide } = require('./browser.cjs');

let s, seller, team;
before(async () => { s = await start(8192); });
after(stop);

test('the front page starts a shop, and every address opens', async () => {
  const p = (seller = await open());
  await p.goto(s.site);
  assert.equal(await p.locator('.preview').count(), 0);
  await tidy(p);
  await shot(p, 'home');
  assert.deepEqual(await p.locator('footer a').allTextContents(), ['Open a shop', 'Log in', 'Deliver for us', 'Terms', 'Privacy']);
  for (const [at, h1] of [['/terms', 'What we all agree to'], ['/biker-terms', 'Terms for bikers'], ['/privacy', 'What we keep about you, and why'], ['/drive', 'Deliver for shops in Malete'], ['/vis-ghf1', 'Malete admin'], ['/team', 'Log in to your shop'], ['/signup', 'What are you opening?'], ['/signup?side=food', 'Open a kitchen in Food'], ['/today', 'Log in to your shop']]) {
    await p.goto(s.site + at);
    await p.getByRole('heading', { level: 1, name: h1 }).waitFor();
    await tidy(p);
    await shot(p, `first${at.replace('/', '-')}`);
    if (['/drive', '/terms', '/biker-terms', '/signup'].includes(at)) await wide(p, `first${at.replace('/', '-')}`);
  }
  await p.goto(s.site);
  await p.getByRole('radio', { name: /^Food/ }).check();
  await p.getByLabel('What is your kitchen called?').fill('Fola Gadgets');
  assert.equal(await p.evaluate(() => document.documentElement.dataset.side), 'food', 'the page turns dark for food');
  await tidy(p); await shot(p, 'home-food');
  await p.getByRole('radio', { name: /^Marketplace/ }).check();
  await p.getByLabel('What is your shop called?').waitFor();
  assert.equal(await p.locator('#sign').textContent(), 'Fola Gadgets');
  await p.getByRole('button', { name: 'Open my shop' }).click();
  await p.waitForURL(/signup\?side=market&shop=Fola/);
  await p.getByRole('heading', { level: 1, name: 'Open a shop in the Marketplace' }).waitFor();
});

test('a seller joins with an emailed code and opens a shop', async () => {
  const p = seller;
  await button(p, 'Continue').click();
  assert.equal(await p.locator('.error').count(), 5);
  await shot(p, 'join-errors');
  await join(p, 'Fola Adeyemi', 'fola@example.com', '08030000010');
  await p.getByRole('heading', { name: 'Set up your shop' }).waitFor();
  assert.equal(await p.getByLabel('Shop name').inputValue(), 'Fola Gadgets', 'the name from the front page is kept');
  await p.reload();
  await p.getByRole('heading', { name: 'Set up your shop' }).waitFor();
  await p.getByLabel('Shop name').fill('Fola Gadgets');
  await pill(p, 'Gadgets');
  await p.getByLabel('Where is your shop?').fill('Beside the school gate');
  const days = p.locator('.weekdays .pill');
  assert.equal(new Set(await days.evaluateAll((l) => l.map((e) => Math.round(e.getBoundingClientRect().top)))).size, 1, 'the days are on one row');
  await p.getByLabel('Closes').selectOption('8 am'); await days.nth(5).click(); await tidy(p);
  await button(p, 'Open my shop').click(); assert.match(await p.locator('.error').innerText(), /after opening time/);
  await p.getByLabel('Closes').selectOption('8 pm');
  await shot(p, 'open-shop');
  await button(p, 'Open my shop').click(); await button(p, 'I agree').click();
  await p.getByRole('heading', { name: 'Add your first item' }).waitFor();
  await tidy(p);
  await shot(p, 'today-new');
  await p.reload();
  await p.getByRole('heading', { name: 'Add your first item' }).waitFor();
});

test('an item is a photo, a name, a price and a few words', async () => {
  const p = seller;
  await p.getByRole('link', { name: 'Add an item' }).click();
  await button(p, 'Send for review').click();
  assert.equal(await p.locator('.error').count(), 5);
  await tidy(p);
  await shot(p, 'item-new');
  await wide(p, 'item-new');
  await p.locator('.photos input').setInputFiles([img('headphones'), img('yellow-earbuds')]);
  await p.locator('.photos li .full').nth(1).waitFor();
  await p.getByLabel('Name', { exact: true }).fill('Wireless headphones');
  await p.getByLabel('Your price', { exact: true }).fill('24000');
  assert.match(await p.locator('.split').textContent(), /₦24,000.*₦2,880.*₦26,880/, 'the new price shows before it’s sent');
  await pill(p, 'New');
  await p.getByLabel('Description').fill('Over-ear headphones with a charging cable and a bag in the box.');
  await button(p, 'One more, this item').click();
  await p.getByText('More choices').click();
  await pill(p, 'Yes, it’s sealed');
  await shot(p, 'item-filled');
  await button(p, 'Send for review').click();
  await p.locator('.toast', { hasText: 'We’ll email you' }).waitFor();
  await p.locator('.shutdoor', { hasText: 'In review' }).waitFor();
  await shot(p, 'items');
  await p.goto(`${s.site}/today`);
  await p.getByRole('heading', { name: 'Nothing to do right now' }).waitFor();
  await p.getByText('1 item in review.').waitFor();
  await tidy(p);
  await shot(p, 'today-review');
  await p.goto(`${s.site}/items`);
});

test('the team joins with the setup link and sends the item back, then approves it', async () => {
  const p = (team = await open());
  await p.goto(`${s.site}/vis-ghf1/join?key=first-key`);
  await p.getByLabel('Full name').fill('Team Lead');
  await p.getByLabel('Email').fill('team@example.com');
  await p.getByLabel('Phone number').fill('08030000020');
  await p.getByLabel('Choose a password').fill(pw);
  await shot(p, 'team-join');
  await button(p, 'Continue').click();
  await p.getByRole('heading', { level: 1, name: 'Overview' }).waitFor();
  await p.getByRole('link', { name: '1 item to check' }).click();
  await p.getByRole('heading', { level: 1, name: 'Items' }).waitFor();
  await tidy(p);
  await shot(p, 'team-items');
  await p.getByRole('link', { name: /Wireless headphones/ }).click();
  await tidy(p);
  await shot(p, 'team-review');
  await wide(p, 'team-review');
  await button(p, 'Ask for a fix').click();
  await button(p, 'Send it back').click();
  await p.locator('.sheet .error').waitFor();
  await p.locator('.sheet .pill', { hasText: 'too dark' }).click();
  await shot(p, 'team-why', false);
  await button(p, 'Send it back').click();
  await p.getByText('Nothing to check').waitFor();
  await s.mailTo('fola@example.com', 'too dark');
  const q = seller;
  await q.reload();
  await q.locator('.why', { hasText: 'too dark' }).waitFor();
  await q.getByRole('link', { name: /Wireless headphones/ }).click();
  await q.locator('.fix').waitFor();
  await shot(q, 'item-fix');
  await q.getByLabel('Description').fill('Sealed over-ear headphones, black and white, with a cable and a bag in the box.');
  await button(q, 'Send for review').click();
  await q.locator('.shutdoor', { hasText: 'In review' }).waitFor();
  await p.reload();
  await p.getByRole('link', { name: /Wireless headphones/ }).click();
  await button(p, 'Approve it').click();
  await p.getByText('Nothing to check').waitFor();
  await s.mailTo('fola@example.com', 'Wireless headphones is live');
  await q.reload();
  await q.getByRole('link', { name: 'Wireless headphones, Live' }).waitFor();
});

test('stock changes stay after a reload, and hiding works', async () => {
  const p = seller;
  await p.goto(`${s.site}/items`);
  await p.locator('.stockline').click();
  await p.getByLabel('How many, Wireless headphones').fill('7');
  await button(p, 'One more, Wireless headphones').click();
  await p.waitForTimeout(1200);
  await p.reload();
  await p.locator('.stockline', { hasText: '8 left' }).waitFor();
  await p.getByRole('link', { name: /Wireless headphones/ }).click();
  await p.getByRole('switch').click();
  await p.locator('.toast', { hasText: 'Hidden from buyers' }).waitFor();
  await p.getByRole('switch').click();
  await p.locator('.toast', { hasText: 'see it again' }).waitFor();
  await p.getByRole('link', { name: 'Back' }).click();
  await p.getByRole('heading', { name: 'Items' }).waitFor();
});

test('the badge: asked for, visited, shown', async () => {
  const p = seller, t = team;
  await p.goto(`${s.site}/verify`);
  await button(p, 'Send for checking').click();
  assert.equal(await p.locator('.error').count(), 6);
  await paper(p, 'The front of your shop', 'case'); await paper(p, 'Inside your shop', 'mug'); await paper(p, 'Your ID', 'wine');
  await pill(p, 'National ID \\(NIN\\)');
  await p.getByRole('group', { name: 'Which day suits you?' }).locator('.pill').first().click();
  await pill(p, 'Morning');
  await tidy(p);
  await shot(p, 'verify');
  await button(p, 'Send for checking').click();
  await p.getByRole('heading', { name: 'We’re reading your details' }).waitFor();
  await t.goto(`${s.site}/vis-ghf1/shops`);
  await tidy(t);
  await shot(t, 'team-shops');
  await t.locator('.opens', { hasText: 'Wants the badge' }).getByRole('link').click();
  await shot(t, 'team-shop');
  await button(t, 'Book the visit').click();
  await button(t, 'We went, and it matches').click();
  await t.locator('.toast', { hasText: 'is verified' }).waitFor();
  await p.reload();
  await p.getByRole('heading', { name: 'Fola Gadgets is verified' }).waitFor();
});

test('settings are saved, leaving unsaved changes asks first, and logging out works', async () => {
  const p = seller;
  await p.goto(`${s.site}/settings`);
  await p.getByLabel('Bank', { exact: true }).fill('Some Bank');
  await button(p, 'Save changes').click();
  assert.equal(await p.locator('.error').count(), 2);
  await p.getByRole('link', { name: 'Back' }).click();
  await button(p, 'Stay here').click();
  await p.getByLabel('Account number').fill('0123456789');
  await p.getByLabel('Name on the account').fill('Fola Adeyemi');
  await button(p, 'Save changes').click();
  await p.locator('.toast', { hasText: 'Settings saved' }).waitFor();
  await tidy(p);
  await shot(p, 'settings');
  for (const at of ['/sales', '/shop', '/messages', '/orders', '/nothing-here']) { await p.goto(s.site + at); await p.locator('main h1').waitFor(); await tidy(p); await shot(p, `seller${at.replace('/', '-')}`); }
  await p.goto(`${s.site}/settings`);
  await button(p, 'Log out').click();
  await p.getByRole('heading', { name: 'Log in to your shop' }).waitFor();
  await p.getByLabel('Email').fill('fola@example.com');
  await p.getByLabel('Password', { exact: true }).fill('wrong password');
  await button(p, 'Log in').click();
  await p.locator('.error').waitFor();
  const n = s.mail().length;
  await p.getByLabel('Email').fill('fola@example.com');
  await button(p, 'Email me a code instead').click();
  await p.locator('#code').fill((await s.mailTo('fola@example.com', 'is your Malete', n)).subject.replace(/\D/g, ''));
  await p.getByRole('heading', { name: 'Nothing to do right now' }).waitFor();
});

test('losing the connection says so, and nothing broke on the way', async () => {
  await seller.context().setOffline(true);
  await seller.getByRole('switch').click();
  await seller.locator('.toast', { hasText: 'can’t reach the internet' }).waitFor();
  await seller.context().setOffline(false);
  // Connected, but the network doesn't get to us.
  await seller.route('**/api/**', (r) => r.abort());
  await seller.getByRole('switch').click();
  await seller.locator('.toast', { hasText: 'turn on a VPN' }).waitFor({ timeout: 9000 });
  await seller.reload();
  await seller.locator('.wait', { hasText: 'Your network provider isn’t connecting to Malete' }).waitFor({ timeout: 9000 });
  await seller.unroute('**/api/**');
  await button(seller, 'Try again').click();
  await seller.getByRole('switch').waitFor();
  assert.deepEqual(errors.filter((e) => !/ERR_INTERNET_DISCONNECTED|ERR_FAILED/.test(e)), []);
});
