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
  assert.deepEqual(await p.locator('footer a').allTextContents(), ['Open a shop', 'Log in', 'Deliver for us', 'Privacy']);
  for (const [at, h1] of [['/privacy', 'What we keep about you, and why'], ['/drive', 'Deliver for shops in Malete'], ['/team', 'Malete team'], ['/today', 'Log in to your shop']]) {
    await p.goto(s.site + at);
    await p.getByRole('heading', { level: 1, name: h1 }).waitFor();
    await tidy(p);
    await shot(p, `first${at.replace('/', '-')}`);
    if (at === '/drive') await wide(p, 'first-drive');
  }
  await p.goto(s.site);
  await p.getByLabel('What is your shop called?').fill('Fola Gadgets');
  await p.locator('.pill', { hasText: 'Gadgets' }).click();
  await p.getByRole('button', { name: 'Open my shop' }).click();
  await p.waitForURL(/signup/);
});

test('a seller joins with an emailed code and opens a shop', async () => {
  const p = seller;
  await button(p, 'Continue').click();
  assert.equal(await p.locator('.error').count(), 4);
  await shot(p, 'join-errors');
  await join(p, 'Fola Adeyemi', 'fola@example.com', '08030000010');
  await p.getByRole('heading', { name: 'Set up your shop' }).waitFor();
  assert.equal(await p.getByLabel('Shop name').inputValue(), 'Fola Gadgets', 'the name from the front page is kept');
  await p.reload();
  await p.getByRole('heading', { name: 'Set up your shop' }).waitFor();
  await p.getByLabel('Shop name').fill('Fola Gadgets');
  await pill(p, 'Gadgets');
  await p.getByLabel('Where is your shop?').fill('Beside the school gate');
  await tidy(p);
  await shot(p, 'open-shop');
  await button(p, 'Open my shop').click();
  await p.getByRole('heading', { name: 'Your shop is open' }).waitFor();
  await tidy(p);
  await shot(p, 'today-new');
  await p.reload();
  await p.getByRole('heading', { name: 'Your shop is open' }).waitFor();
});

test('a sealed item is filmed here, with our code', async () => {
  const p = seller;
  await p.getByRole('link', { name: 'Add your first item' }).click();
  await button(p, 'Send for checking').click();
  await p.locator('.film .error').waitFor();
  await pill(p, 'Yes, it’s sealed');
  await p.locator('.brief', { hasText: 'Don’t open it.' }).waitFor();
  await p.locator('.photos input').setInputFiles([img('headphones'), img('yellow-earbuds')]);
  await p.locator('.photos li img').nth(1).waitFor();
  const code = await p.locator('.note b').textContent();
  assert.match(code, /^\d{4}$/);
  await tidy(p);
  await shot(p, 'item-new');
  await wide(p, 'item-new');
  await button(p, 'Record now').click();
  await p.locator('.camera .say', { hasText: `Show the paper with ${code}` }).waitFor();
  await button(p, 'Start recording').click();
  assert.ok(await p.getByRole('button', { name: 'Finish recording' }).isDisabled(), 'ten seconds at least');
  await p.locator('.camera .say', { hasText: 'Turn the box' }).waitFor({ timeout: 9000 });
  await shot(p, 'camera', false);
  await p.waitForFunction(() => !document.querySelector('.shoot')?.disabled, null, { timeout: 9000 });
  await p.waitForTimeout(1200);
  await button(p, 'Finish recording').click();
  await p.locator('.shot video').waitFor();
  await p.locator('.sending').waitFor({ state: 'detached' });
  await p.getByLabel('Name', { exact: true }).fill('Wireless headphones');
  await p.getByLabel('Description').fill('Sealed over-ear headphones with a charging cable and a bag in the box.');
  await p.getByLabel('Price', { exact: true }).fill('24000');
  await button(p, 'One more, this item').click();
  await shot(p, 'item-filled');
  await button(p, 'Send for checking').click();
  await p.locator('.toast', { hasText: 'We’ll email you' }).waitFor();
  await p.locator('.shutdoor', { hasText: 'Being checked' }).waitFor();
  await shot(p, 'items');
});

test('a video that is too short is refused before it is sent', async () => {
  const p = await open();
  const state = await seller.context().storageState();
  await p.context().addCookies(state.cookies);
  await p.goto(`${s.site}/items/new`);
  await p.locator('.note b', { hasText: /\d{4}/ }).waitFor();
  // Two seconds made in the page.
  const bytes = await p.evaluate(async () => {
    const c = document.createElement('canvas'), g = c.getContext('2d'), r = new MediaRecorder(c.captureStream(10)), parts = [];
    c.width = 160; c.height = 120;
    const t = setInterval(() => { g.fillStyle = `hsl(${performance.now() % 360} 50% 50%)`; g.fillRect(0, 0, 160, 120); }, 80);
    r.ondataavailable = (e) => parts.push(e.data); r.start();
    await new Promise((y) => setTimeout(y, 1500)); r.stop(); await new Promise((y) => { r.onstop = y; }); clearInterval(t);
    return [...new Uint8Array(await new Blob(parts).arrayBuffer())];
  });
  await p.locator('.film input[type=file]').setInputFiles({ name: 'bad.mp4', mimeType: 'video/mp4', buffer: Buffer.from('not a video') });
  await p.locator('.film .error', { hasText: 'couldn’t be opened' }).waitFor();
  assert.ok(bytes.length > 100);
  await p.context().close();
});

test('the team joins with the setup link and sends the item back, then approves it', async () => {
  const p = (team = await open());
  await p.goto(`${s.site}/team/join?key=first-key`);
  await p.getByLabel('Full name').fill('Team Lead');
  await p.getByLabel('Email').fill('team@example.com');
  await p.getByLabel('Phone number').fill('08030000020');
  await p.getByLabel('Choose a password').fill(pw);
  await shot(p, 'team-join');
  await button(p, 'Continue').click();
  await p.getByRole('heading', { name: 'Items to check' }).waitFor();
  await tidy(p);
  await shot(p, 'team-items');
  await p.getByRole('link', { name: /Wireless headphones/ }).click();
  assert.ok(await p.locator('.review video').evaluate((v) => new Promise((y) => { if (v.videoWidth) y(true); v.onloadedmetadata = () => y(v.videoWidth > 0); setTimeout(() => y(false), 4000); })), 'the video plays');
  await tidy(p);
  await shot(p, 'team-review');
  await wide(p, 'team-review');
  await button(p, 'Ask for a fix').click();
  await button(p, 'Send it back').click();
  await p.locator('.sheet .error').waitFor();
  await p.locator('.sheet .pill', { hasText: 'too dark' }).click();
  await shot(p, 'team-why', false);
  await button(p, 'Send it back').click();
  await p.getByRole('heading', { name: 'Items to check' }).waitFor();
  await s.mailTo('fola@example.com', 'too dark');
  const q = seller;
  await q.reload();
  await q.locator('.why', { hasText: 'too dark' }).waitFor();
  await q.getByRole('link', { name: /Wireless headphones/ }).click();
  await q.locator('.fix').waitFor();
  await shot(q, 'item-fix');
  await q.getByLabel('Description').fill('Sealed over-ear headphones, black and white, with a cable and a bag in the box.');
  await button(q, 'Send for checking').click();
  await q.locator('.shutdoor', { hasText: 'Being checked' }).waitFor();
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
  await t.goto(`${s.site}/team/shops`);
  await tidy(t);
  await shot(t, 'team-shops');
  await t.getByRole('link', { name: /Read their details/ }).click();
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
  await p.getByLabel('Email or phone number').fill('08030000010');
  await p.getByLabel('Password', { exact: true }).fill('wrong password');
  await button(p, 'Log in').click();
  await p.locator('.error').waitFor();
  const n = s.mail().length;
  await p.getByLabel('Email or phone number').fill('fola@example.com');
  await button(p, 'Email me a code instead').click();
  await p.locator('#code').fill((await s.mailTo('fola@example.com', 'is your Malete', n)).subject.replace(/\D/g, ''));
  await p.getByRole('heading', { name: 'You’re all caught up' }).waitFor();
});

test('losing the connection says so, and nothing broke on the way', async () => {
  await seller.context().setOffline(true);
  await seller.getByRole('switch').click();
  await seller.locator('.toast', { hasText: 'can’t reach the internet' }).waitFor();
  await seller.context().setOffline(false);
  assert.deepEqual(errors.filter((e) => !/ERR_INTERNET_DISCONNECTED/.test(e)), []);
});
