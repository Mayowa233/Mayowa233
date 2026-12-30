/** Weak phones and bad networks: the tab is closed while they're in another app, answers get lost, a part of the page
    never comes, and they press again because nothing seems to happen. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { button, errors, img, open, paper, pill, pw, start, stop, tidy } = require('./browser.cjs');
const { person } = require('./serve.cjs');

let s;
before(async () => { s = await start(8211); await person(s.site).post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: pw }); });
after(() => stop());

const h1 = (p, name) => p.getByRole('heading', { level: 1, name, exact: true }).waitFor();
const count = (q) => Number(Object.values(s.sql(q)[0])[0]);
const code = async (email, n = 0) => (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '');
const fill = async (p, all) => { for (const [k, v] of Object.entries(all)) await p.getByLabel(k, { exact: true }).fill(v); };
const joining = (name, email, number) => ({ 'Full name': name, Email: email, 'Phone number': number, 'Choose a password': pw });
/** Someone with an account, in a browser. */
const inside = async (name, email, number, shop) => {
  const u = person(s.site), n = s.mail().length; await u.post('signup', { name, email, phone: number, password: pw, agree: true });
  await u.post('signup/code', { email, code: await code(email, n) }); if (shop) await u.post('seller/shop', { agree: true, area: 'Under G', kind: 'Bags', ...shop });
  const p = await open(), [k, value] = u.cookie.split('='); await p.context().addCookies([{ name: k, value, url: s.site }]); return p;
};

test('the phone closes the page while they read the email with the code', async () => {
  const p = await open(); await p.goto(`${s.site}/signup?side=market`);
  await fill(p, joining('Sade Bello', 'sade@example.com', '08030000101'));
  await p.reload(); await h1(p, 'Open a shop in the Marketplace');
  assert.equal(await p.getByLabel('Email').inputValue(), 'sade@example.com');
  assert.equal(await p.getByLabel('Choose a password').inputValue(), '', 'the password isn’t kept');
  assert.doesNotMatch(await p.evaluate(() => JSON.stringify(sessionStorage)), new RegExp(pw));
  await p.getByLabel('Choose a password').fill(pw); await p.getByLabel(/I agree to the terms/).check(); await button(p, 'Continue').click(); await h1(p, 'Enter the code');
  const first = await code('sade@example.com');
  await p.reload(); await h1(p, 'Enter the code'); await tidy(p);
  // They can still ask for another one, though the password is gone from this page.
  const n = s.mail().length; await button(p, 'send a new code').click(); const second = await code('sade@example.com', n); assert.notEqual(first, second);
  await p.locator('#code').fill(second); await h1(p, 'Set up your shop');
  await fill(p, { 'Shop name': 'Sade Bags', 'Where is your shop?': 'Beside the school gate' }); await pill(p, 'Bags');
  await p.reload(); await h1(p, 'Set up your shop');
  assert.equal(await p.getByLabel('Where is your shop?').inputValue(), 'Beside the school gate');
  await button(p, 'Open my shop').click(); await button(p, 'I agree').click(); await p.waitForURL('**/today');
  assert.equal(count("SELECT COUNT(*) FROM shops WHERE name='Sade Bags'"), 1);
  // The password they chose is the one that works.
  assert.equal((await person(s.site).post('login', { login: 'sade@example.com', password: pw })).status, 200);
  await p.context().close();
});

test('the phone closes the page while the camera is open', async () => {
  const p = await inside('Tola Ade', 'tola@example.com', '08030000102', { name: 'Tola Bags' }); await p.goto(`${s.site}/items/new`);
  await p.locator('.photos input[type=file]').setInputFiles(img('slip-y3')); await p.locator('.photos li .full').first().waitFor();
  await fill(p, { Name: 'Canvas slip-on', Description: 'Clean and hardly worn, size 41.' }); await p.locator('.money input').first().fill('8500'); await pill(p, 'Shoes'); await pill(p, '41');
  await p.reload(); await h1(p, 'Add an item');
  assert.equal(await p.getByLabel('Name', { exact: true }).inputValue(), 'Canvas slip-on');
  assert.equal(await p.locator('.money input').first().inputValue(), '8,500');
  assert.equal(await p.locator('.photos li .full').count(), 1);
  await pill(p, 'New'); await button(p, 'Send for review').click();
  // Our own check may ask something first.
  await Promise.race([p.waitForURL('**/items'), button(p, 'It’s right, send it').click().then(() => p.waitForURL('**/items'))]);
  await p.goto(`${s.site}/items/new`); await h1(p, 'Add an item');
  assert.equal(await p.getByLabel('Name', { exact: true }).inputValue(), '', 'once it’s sent the page is empty again');
  // Leaving it on purpose empties it too.
  await p.getByLabel('Name', { exact: true }).fill('Half a thought'); await p.locator('[data-back]').first().click(); await p.getByRole('button', { name: /Leave/ }).click(); await p.waitForURL('**/items');
  await p.goto(`${s.site}/items/new`); assert.equal(await p.getByLabel('Name', { exact: true }).inputValue(), '');
  await p.context().close();
});

test('a biker’s papers are still there after the camera, and gone once they log out', async () => {
  const p = await inside('Musa Ali', 'musa@example.com', '08030000103'); await p.goto(`${s.site}/drive/apply`); await h1(p, 'Tell us how you’ll deliver');
  await pill(p, 'Motorbike'); await p.getByLabel('Plate number').fill('KWL 214 QA'); await paper(p, 'Your motorbike', 'slip-y3');
  await p.reload(); await h1(p, 'Tell us how you’ll deliver');
  assert.equal(await p.getByLabel('Plate number').inputValue(), 'KWL 214 QA'); await p.locator('.paper .hole img').first().waitFor();
  await p.evaluate(() => fetch('/api/logout', { method: 'POST', headers: { 'X-Malete': '1' } }));
  await p.goto(`${s.site}/drive/login`); await p.locator('h1').first().waitFor();
  await p.context().close();
});

/** Half of what's asked goes wrong, in all the ways it does here. The same seed goes wrong in the same places. */
const rough = async (p, seed) => {
  let x = seed; const dice = (n) => { x = (x * 1103515245 + 12345) % 2147483648; return Math.floor((x / 2147483648) * n); }, seen = {};
  await p.route('**/api/**', async (r) => {
    const how = dice(100) < 50 ? ['dropped', 'lost', 'page', 'sick', 'slow'][dice(5)] : 'fine'; seen[how] = (seen[how] || 0) + 1;
    try {
      if (how === 'dropped') return await r.abort('connectionreset');
      if (how === 'lost') { await r.fetch(); return await r.abort('connectionreset'); }
      if (how === 'page' || how === 'sick') return await r.fulfill({ status: how === 'page' ? 200 : 503, contentType: 'text/html', body: '<title>Hostel Wi-Fi</title>' });
      if (how === 'slow') await new Promise((ok) => setTimeout(ok, 700));
      await r.continue();
    } catch { /* The page moved on. */ }
  });
  // Waiting between tries is for real networks. Here it only takes time.
  await p.addInitScript(() => { const wait = window.setTimeout; window.setTimeout = (f, ms, ...a) => wait(f, ms >= 900 && ms <= 1800 ? ms / 15 : ms, ...a); });
  return seen;
};
/** Presses it again until they've got where they were going. */
const until = async (p, press, there) => { for (let i = 0; i < 25; i += 1) { if (await there()) return; await press().catch(() => {}); for (let k = 0; k < 12 && !(await there()); k += 1) await p.waitForTimeout(100); } assert.ok(await there(), `stuck at ${p.url()}: ${(await p.locator('body').innerText()).slice(0, 400)}`); };
const sees = (p, name) => async () => (await p.getByRole('heading', { level: 1, name, exact: true }).count()) > 0;

for (const seed of [3, 11, 29]) test(`opening a shop and adding an item on a terrible network, ${seed}`, { timeout: 60000 }, async () => {
  const p = await open(), email = `rough${seed}@example.com`; p.setDefaultTimeout(1500); const seen = await rough(p, seed);
  await until(p, () => p.goto(`${s.site}/signup?side=market`), async () => (await p.getByLabel('Full name').count()) > 0);
  await fill(p, joining('Kemi Ojo', email, `080300004${String(seed).padStart(2, '0')}`)); await p.getByLabel(/I agree to the terms/).check();
  await until(p, () => button(p, 'Continue').click(), sees(p, 'Enter the code'));
  await until(p, async () => p.locator('#code').fill(await code(email)), sees(p, 'Set up your shop'));
  await fill(p, { 'Shop name': `Kemi ${seed}`, 'Where is your shop?': 'Beside the school gate' }); await pill(p, 'Bags');
  await until(p, () => p.locator('.agreeing button').isVisible().then((v) => button(p, v ? 'I agree' : 'Open my shop').click()), async () => /\/today$/.test(p.url()));
  await until(p, () => p.goto(`${s.site}/items/new`), sees(p, 'Add an item'));
  await until(p, () => p.locator('.photos input[type=file]').setInputFiles(img('mug')), async () => (await p.locator('.photos li .full').count()) > 0);
  await fill(p, { Name: 'White mug', Description: 'A big mug that keeps tea hot.' }); await p.locator('.money input').first().fill('2500'); await pill(p, 'New');
  await until(p, async () => ((await button(p, 'It’s right, send it').count()) ? button(p, 'It’s right, send it') : button(p, 'Send for review')).click(), async () => /\/items$/.test(p.url()));
  const shop = `(SELECT id FROM shops WHERE name='Kemi ${seed}')`;
  assert.equal(count(`SELECT COUNT(*) FROM users WHERE email='${email}'`), 1); assert.equal(count(`SELECT COUNT(*) FROM shops WHERE name='Kemi ${seed}'`), 1); assert.equal(count(`SELECT COUNT(*) FROM items WHERE shop_id=${shop}`), 1);
  assert.ok(Object.keys(seen).length > 3, JSON.stringify(seen));
  await p.context().close();
});

test('pressing the button again and again sends it once', async () => {
  const p = await inside('Ife Oni', 'ife@example.com', '08030000104', { name: 'Ife Bags' }); 
  await p.route('**/api/help/send', async (r) => { await new Promise((ok) => setTimeout(ok, 900)); await r.continue(); });
  await p.goto(`${s.site}/help`); await p.locator('h1').first().waitFor(); await p.getByLabel('Message Malete').fill('How long does it take?');
  const send = button(p, 'Send'), box = await send.boundingBox();
  for (let i = 0; i < 5; i += 1) { await p.mouse.click(box.x + box.width / 2, box.y + box.height / 2); await p.waitForTimeout(80); }
  await p.waitForTimeout(1500); assert.equal(count('SELECT COUNT(*) FROM helps'), 1);
  await p.context().close();
});

test('a part of the page that doesn’t come is asked for again', async () => {
  const p = await open(); let bad = 1;
  await p.route('**/assets/*.js', (r) => (bad-- > 0 ? r.abort('connectionreset') : r.continue()));
  await p.goto(`${s.site}/login`); await h1(p, 'Log in to your shop');
  bad = 99; await p.goto(`${s.site}/login`).catch(() => {});
  await p.getByRole('heading', { name: 'This page didn’t open' }).waitFor({ timeout: 9000 }); await tidy(p);
  bad = 0; await p.getByRole('link', { name: 'Try again' }).click(); await h1(p, 'Log in to your shop');
  await p.context().close();
});

test('nothing broke on the way', () => assert.deepEqual(errors.filter((e) => !/net::ERR|Failed to load|CONNECTION/.test(e)), []));
