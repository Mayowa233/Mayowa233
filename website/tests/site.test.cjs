// Runs the built site in a real browser. Needs Playwright: npm run build && npm test
const { test, before, after, beforeEach, afterEach } = require('node:test');
const assert = require('node:assert/strict');
const { spawn } = require('node:child_process');
const { chromium } = require('playwright');

const PORT = 4300 + (process.pid % 500), URL = `http://localhost:${PORT}`;
let server, browser, context, page, errors;

before(async () => {
  server = spawn(process.execPath, ['node_modules/vite/bin/vite.js', 'preview', '--port', String(PORT), '--strictPort'], { cwd: `${__dirname}/..`, stdio: 'ignore' });
  let up = false;
  for (let i = 0; i < 80 && !up; i++) { try { up = (await fetch(URL)).ok; } catch {} if (!up) await new Promise((r) => setTimeout(r, 100)); }
  assert.ok(up, 'The site did not start. Build it first, and stop any other "npm run preview".');
  browser = await chromium.launch();
});
after(async () => { await browser?.close(); server?.kill(); });

const fresh = async (options = {}) => {
  context = await browser.newContext({ viewport: { width: 390, height: 800 }, reducedMotion: 'reduce', ...options });
  page = await context.newPage();
  page.setDefaultTimeout(5000);
  errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => m.type() === 'error' && errors.push(m.text()));
  page.on('request', (r) => { if (!r.url().startsWith(URL) && !/^(data|blob):/.test(r.url())) errors.push(`Asked another site for ${r.url()}`); });
};
beforeEach(() => fresh());
afterEach(async () => { const e = errors; await context.close(); assert.deepEqual(e, []); });

const sample = async (then = '/today') => { await page.goto(`${URL}/login`); await page.click('text=Open the sample shop'); await page.waitForURL('**/today'); if (then !== '/today') await page.goto(URL + then); };
const attempt = async (what) => { await page.click('text=Try things out'); await page.locator('.tries button', { hasText: what }).click(); };
const see = (text) => page.getByText(text, { exact: false }).first().waitFor();
const click = (name) => page.getByRole('button', { name, exact: true }).click();
const saved = () => page.evaluate(() => localStorage.getItem('malete.sellers.v1'));
/** A real 1200 x 900 photo, made in the page. */
const photo = async (name = 'photo.png') => ({ name, mimeType: 'image/png', buffer: Buffer.from((await page.evaluate(() => { const c = document.createElement('canvas'); c.width = 1200; c.height = 900; const g = c.getContext('2d'); g.fillStyle = `hsl(${Math.random() * 360} 60% 50%)`; g.fillRect(0, 0, 1200, 900); return c.toDataURL(); })).split(',')[1], 'base64') });

const signUp = async (shop = 'Ade Shoes') => {
  await page.getByLabel('Full name').fill('Ade Bello');
  await page.getByLabel('Phone number').fill('08031234567');
  await page.getByLabel('Choose a password', { exact: true }).fill('blue door market');
  await click('Continue');
  await page.click('.sms');
  if (shop) await page.getByLabel('Shop name').fill(shop);
  await page.getByLabel('Where is your shop?').fill('Main market road');
  await click('Open my shop');
  await see('Now put something on the shelf');
};

test('a shop named on the front page carries through sign-up and stays after a reload', async () => {
  await page.goto(URL);
  await page.locator('input[name=shop]').fill('Mama Blessing Fashion MW');
  await page.evaluate(() => document.fonts.ready); await page.waitForTimeout(100);
  const spill = await page.evaluate(() => { const b = document.querySelector('.sign').getBoundingClientRect(), r = document.createRange(); r.selectNodeContents(document.querySelector('#sign')); const t = r.getBoundingClientRect(); return Math.max(b.left - t.left, t.right - b.right); });
  assert.ok(spill < 0, 'a long name fits on the sign');
  await page.locator('input[name=shop]').fill('Ade Shoes');
  await page.locator('label', { hasText: 'Bags' }).first().click();
  await page.locator('.shop.open').waitFor(); await page.waitForTimeout(200);
  const [form, shop] = await Promise.all([page.locator('form').boundingBox(), page.locator('.shop').boundingBox()]);
  assert.ok(shop.width < 400 && shop.y >= form.y + form.height - 40, 'the open shop stays clear of the form');
  await page.locator('form button').click();
  await page.waitForURL('**/signup?*');
  assert.match(await page.locator('.sign').innerText(), /Ade Shoes/);
  await signUp('');
  await page.reload();
  await see('Your shop is open');
  assert.match(await page.locator('.sign').innerText(), /Ade Shoes/);
  assert.ok(!(await saved()).includes('blue door market'), 'the password is never saved');
  assert.equal(JSON.parse(await saved()).shop?.kind ?? 'Bags', 'Bags');
});

test('sign-up says how to fix each mistake', async () => {
  await page.goto(`${URL}/signup`);
  await click('Continue');
  await see('Enter your full name'); await see('Enter an 11-digit number'); await see('Choose a password');
  await page.waitForFunction(() => document.activeElement?.closest('.field')?.textContent.includes('Full name'));
  await page.getByLabel('Full name').fill('Ade');
  await page.getByLabel('Phone number').fill('0123');
  await page.getByLabel('Choose a password', { exact: true }).fill('password1');
  await click('Continue');
  await see('That’s easy to guess');
  await page.getByLabel('Phone number').fill('+234 803 123 4567');
  await page.getByLabel('Choose a password', { exact: true }).fill('blue door market');
  await click('Continue');
  await page.getByLabel('6-digit code').fill('111111');
  await see('That’s not the right code');
  await page.getByLabel('6-digit code').fill('482915');
  await click('Open my shop');
  await see('Enter your shop’s name'); await see('Tell buyers where to find you');
});

test('logging out keeps the shop, and logging in brings it back', async () => {
  await page.goto(`${URL}/signup`); await signUp();
  await page.goto(`${URL}/settings`); await click('Log out');
  await page.waitForURL('**/login');
  await page.goto(`${URL}/orders`); await page.waitForURL('**/login');
  await page.getByLabel('Phone number').fill('08099999999'); await page.getByLabel('Password', { exact: true }).fill('something');
  await click('Log in'); await see('There’s no shop with this number');
  await page.getByLabel('Phone number').fill('08031234567'); await click('Log in');
  await see('Your shop is open');
});

test('a new item is checked before it goes live', async () => {
  await page.goto(`${URL}/signup`); await signUp();
  await page.getByRole('link', { name: 'Add your first item' }).click();
  await click('Send for checking');
  for (const m of ['Add at least one photo', 'Give it a name', 'Say a little more', 'Set a price']) await see(m);
  await page.locator('input[type=file]').setInputFiles([await photo(), { name: 'notes.png', mimeType: 'image/png', buffer: Buffer.from('not a photo') }]);
  await see('couldn’t be opened');
  assert.equal(await page.locator('.photos li img').count(), 1);
  await page.getByLabel('Name', { exact: true }).fill('Leather sandals');
  await page.locator('.pill', { hasText: 'Shoes' }).first().click();
  await page.getByLabel('Description').fill('Soft brown leather with a rubber sole.');
  await page.getByLabel('Price', { exact: true }).fill('12500');
  assert.equal(await page.getByLabel('Price', { exact: true }).inputValue(), '12,500');
  await page.getByLabel(/Old price/).fill('9000'); await click('Send for checking'); await see('The old price has to be higher');
  await page.getByLabel(/Old price/).fill('15000');
  await click('Size 41'); await click('Size 42');
  await page.getByLabel('How many, size 42').fill('4');
  await click('Send for checking');
  await see('We’ll text you when it’s checked');
  await page.getByRole('link', { name: 'Leather sandals, Being checked' }).waitFor();
  await see('5 left');
  await attempt('We ask for a fix');
  await page.getByRole('link', { name: 'Leather sandals, Needs a fix' }).click();
  await see('We need one thing fixed');
  await click('Send for checking');
  await attempt('We approve your items');
  await page.getByRole('link', { name: 'Leather sandals, Live' }).waitFor();
  await page.reload(); await page.getByRole('link', { name: 'Leather sandals, Live' }).waitFor();
});

test('changing a price stays live, changing the words is checked again', async () => {
  await sample('/items');
  await page.getByRole('link', { name: 'Splash slip-ons, Live' }).click();
  await page.getByLabel('Price', { exact: true }).fill('9900'); await click('Save');
  await see('Splash slip-ons saved'); await see('₦9,900');
  await page.getByRole('link', { name: 'Splash slip-ons, Live' }).click();
  await page.getByLabel('Description').fill('These are now a completely different description.'); await click('Send for checking');
  await page.getByRole('link', { name: 'Splash slip-ons, Being checked' }).waitFor();
});

test('unsaved changes are kept unless you say so', async () => {
  await sample('/items');
  await page.getByRole('link', { name: 'Splash slip-ons, Live' }).click();
  await page.getByLabel('Name', { exact: true }).fill('Something else');
  await page.goBack(); await see('Leave without saving?'); await click('Stay here');
  assert.equal(await page.getByLabel('Name', { exact: true }).inputValue(), 'Something else');
  await page.getByRole('link', { name: 'Back' }).click(); await click('Leave');
  await page.getByRole('link', { name: 'Splash slip-ons, Live' }).waitFor();
});

test('stock, hiding, searching, deleting and undo', async () => {
  await sample('/items');
  await click('None left Change stock of Teal T-shirt'); await page.getByRole('button', { name: /^One more/ }).first().click(); await click('Close');
  await page.getByRole('link', { name: 'Teal T-shirt, Live' }).waitFor();
  await page.getByPlaceholder('Search your items').fill('zzz'); await see('Nothing for “zzz”'); await click('Show everything');
  await page.getByRole('link', { name: 'Teal T-shirt, Live' }).click();
  await page.getByRole('switch', { name: /Show in the app/ }).click();
  await page.getByRole('link', { name: 'Back' }).click();
  if (await page.getByText('Leave without saving?').isVisible()) assert.fail('hiding is saved at once, so there is nothing to lose');
  await page.getByRole('link', { name: 'Teal T-shirt, Hidden' }).click();
  await click('Delete this item'); await click('Delete');
  await page.waitForFunction(() => !document.querySelector('.shelf-list').textContent.includes('Teal T-shirt'));
  await click('Undo'); await page.getByRole('link', { name: 'Teal T-shirt, Hidden' }).waitFor();
});

test('a delivery order goes from packed to the rider', async () => {
  await sample('/orders/MM-20431');
  await click('It’s packed'); await click('The rider has it'); await see('You’re done with this one');
});

test('a pickup order needs the buyer’s code', async () => {
  await sample('/orders/MM-20428');
  await click('It’s packed and ready');
  const code = JSON.parse(await saved()), order = (code.orders ?? Object.values(code).flatMap((x) => x?.orders ?? [])).find((o) => o.id === 'MM-20428');
  await click('Hand it over'); await see('Ask the buyer for their 4-digit code');
  await page.locator('.codebox').fill('0000'); await click('Hand it over'); await see('That’s not the code for this order');
  await page.locator('.codebox').fill(order.code); await click('Hand it over'); await see('Tunde collected it');
});

test('an order can be cancelled, and an unknown one is explained', async () => {
  await sample('/orders/MM-20431');
  await click('I can’t fill this order');
  assert.ok(await page.getByRole('button', { name: 'Cancel the order' }).isDisabled());
  await page.getByLabel(/It’s sold out/).check(); await click('Cancel the order'); await see('This order was cancelled');
  await page.goto(`${URL}/orders/MM-1`); await see('We can’t find that order');
  await page.goto(`${URL}/nothing-here`); await see('nothing behind this door');
});

test('the longest shop name fits its sign everywhere, badge included', async () => {
  await sample('/shop');
  await page.getByLabel('Shop name').fill('Mama Blessing Fashion MW'); await click('Save changes'); await see('Shop saved');
  const spill = () => page.evaluate(async () => {
    await document.fonts.ready; await new Promise((r) => setTimeout(r, 150));
    return Math.max(...[...document.querySelectorAll('.sign')].filter((b) => b.checkVisibility()).map((b) => { const s = b.getBoundingClientRect(); return Math.max(...[...b.children].flatMap((c) => { const r = c.getBoundingClientRect(); return [s.left - r.left, r.right - s.right]; })); }));
  });
  for (const width of [390, 1360]) {
    await page.setViewportSize({ width, height: 800 });
    for (const path of ['/today', ...(width > 1100 ? ['/shop', '/verify'] : [])]) { await page.goto(URL + path); await page.locator('.sign').first().waitFor(); const by = await spill(); assert.ok(by < 0, `${path} at ${width} spills by ${by}`); }
  }
});

test('opening a conversation straight away marks it read', async () => {
  await sample('/messages/c1');
  await page.waitForFunction(() => document.querySelector('.menu a[href="/messages"] .i b')?.textContent === '1');
});

test('messages are answered, and account numbers hidden', async () => {
  await sample('/messages');
  await page.locator('.people li a').first().click();
  await page.getByPlaceholder('Message').fill('Pay to 0123456789 please'); await click('Send');
  await see('We hid the account number');
  assert.ok(!(await page.locator('.bubbles').innerText()).includes('0123456789'));
  await page.getByRole('link', { name: 'Back' }).click();
  assert.equal(await page.locator('.people li').first().locator('.when i').count(), 0);
});

test('the verified badge: request, visit, badge, and no ID photo is kept', async () => {
  await sample('/verify');
  await click('Send for checking'); await see('Add a photo of the front');
  await page.getByLabel(/The front of your shop/).setInputFiles(await photo('front.png'));
  await page.getByLabel(/Inside your shop/).setInputFiles(await photo('inside.png'));
  await page.getByLabel(/^Your ID/).setInputFiles(await photo('my-id.png'));
  await page.locator('.pill', { hasText: 'Voter’s card' }).click();
  await page.locator('fieldset', { hasText: 'Which day' }).locator('.pill').first().click();
  await page.locator('.pill', { hasText: 'Afternoon' }).click();
  await click('Send for checking'); await see('We’re reading your details');
  assert.ok(!/data:image|blob:/.test(await saved()), 'no photo of an ID or shop is saved');
  await attempt('We read your badge request'); await see('We’re visiting on');
  await attempt('We visit your shop'); await see('Fola Wears is verified');
  await page.goto(`${URL}/today`); await page.locator('.sign .tick').waitFor();
});

test('shop details and bank account are saved', async () => {
  await sample('/shop');
  await page.getByLabel('Shop name').fill('Fola and Sons'); await page.getByLabel('Closes').selectOption('8 am'); await click('Save changes');
  await see('Closing time has to be after'); await page.getByLabel('Closes').selectOption('8 pm'); await click('Save changes'); await see('Shop saved');
  await page.goto(`${URL}/settings`);
  await page.getByLabel('Account number').fill('123'); await click('Save changes'); await see('An account number has 10 digits');
  await page.waitForFunction(() => document.activeElement?.closest('.field.wrong'));
  await page.getByLabel('Bank', { exact: true }).fill('My bank'); await page.getByLabel('Account number').fill('0123456789'); await page.getByLabel('Name on the account').fill('Fola'); await click('Save changes');
  await see('Settings saved');
  await page.goto(`${URL}/sales`); await see('account ending 6789');
  await page.goto(`${URL}/today`); await page.getByRole('switch').click(); await see('Buyers can look, but not order');
  await page.reload(); await see('Buyers can look, but not order');
});

test('a new shop has something helpful on every empty page', async () => {
  await page.goto(`${URL}/signup`); await signUp();
  for (const [path, says] of [['/orders', 'No orders right now'], ['/items', 'Nothing on the shelf yet'], ['/messages', 'No messages yet'], ['/sales', 'No sales yet']]) { await page.goto(URL + path); await see(says); }
});

const paths = ['/', '/login', '/signup', '/today', '/orders', '/orders/MM-20428', '/items', '/items/new', '/items/slip', '/messages', '/messages/c1', '/sales', '/shop', '/verify', '/settings'];
for (const width of [320, 390, 768, 1024, 1440]) {
  test(`nothing spills over, is unlabelled or too small to tap at ${width}px`, async () => {
    await context.close(); await fresh({ viewport: { width, height: 760 } });
    const look = async (path) => {
      await page.goto(URL + path); await page.locator('h1').first().waitFor(); await page.waitForTimeout(60);
      const bad = await page.evaluate(() => {
        const out = [], shown = (e) => e.checkVisibility() && e.getBoundingClientRect().width > 2;
        if (document.documentElement.scrollWidth > innerWidth) out.push('page is wider than the screen');
        for (const e of document.querySelectorAll('a, button, select, input:not([type=file], [type=radio])')) {
          if (!shown(e)) continue;
          const r = e.getBoundingClientRect(), name = (e.getAttribute('aria-label') || e.labels?.[0]?.textContent || e.innerText || e.querySelector('img')?.alt || '').trim();
          if (!name) out.push(`no name: ${e.outerHTML.slice(0, 80)}`);
          if (r.height < 24 || r.width < 24) out.push(`small: ${name} ${Math.round(r.width)}x${Math.round(r.height)}`);
        }
        for (const i of document.images) if (i.complete && !i.naturalWidth && shown(i)) out.push(`missing picture ${i.src}`);
        if (document.querySelectorAll('h1').length !== 1) out.push('should have one h1');
        for (const e of document.querySelectorAll('h1, h2, h3, .btn, .pill, .row b, .tab')) if (shown(e) && e.scrollWidth > e.clientWidth + 1 && getComputedStyle(e).display !== 'inline') out.push(`text cut off: ${e.textContent}`);
        return out;
      });
      return bad.map((b) => `${path} ${b}`);
    };
    const found = [];
    for (const p of paths.slice(0, 3)) found.push(...await look(p));
    await sample();
    for (const p of paths.slice(3)) found.push(...await look(p));
    assert.deepEqual(found, []);
  });
}

test('the sign-up form works from the keyboard', async () => {
  await page.goto(`${URL}/signup`);
  await page.getByLabel('Full name').focus();
  await page.keyboard.type('Ade Bello'); await page.keyboard.press('Tab');
  await page.keyboard.type('08031234567'); await page.keyboard.press('Tab');
  await page.keyboard.type('blue door market'); await page.keyboard.press('Enter');
  await page.getByLabel('6-digit code').waitFor(); await page.keyboard.type('482915');
  await page.getByLabel('Shop name').waitFor();
});
