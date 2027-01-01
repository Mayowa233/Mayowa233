/** Getting in with Google on the website, and going back page by page. A stand-in answers for Google. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const http = require('node:http');
const path = require('node:path');
const { button, errors, join, open, paper, pill, pw, shot, sign, start, stop, tidy, wide } = require('./browser.cjs');
const { person } = require('./serve.cjs');

const CLIENT = 'our.apps.googleusercontent.com';
let s, boss, keys, certs;
const jwt = (say) => {
  const e = (o) => Buffer.from(JSON.stringify(o)).toString('base64url'), body = `${e({ alg: 'RS256', kid: 'k1' })}.${e({ iss: 'https://accounts.google.com', aud: CLIENT, exp: Date.now() / 1000 + 900, email_verified: true, ...say })}`;
  return `${body}.${crypto.sign('RSA-SHA256', Buffer.from(body), keys.privateKey).toString('base64url')}`;
};
before(async () => {
  keys = crypto.generateKeyPairSync('rsa', { modulusLength: 2048, publicKeyEncoding: { type: 'spki', format: 'pem' }, privateKeyEncoding: { type: 'pkcs8', format: 'pem' } });
  certs = http.createServer((_, r) => { r.setHeader('Content-Type', 'application/json'); r.end(JSON.stringify({ k1: keys.publicKey })); }).listen(8189);
  process.env.MALETE_GOOGLE = 'http://127.0.0.1:8189';
  s = await start(8190);
  boss = person(s.site);
  await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: pw });
  await boss.post('team/google', { client: CLIENT });
  await sign('Amina Bello', 'amina@example.com', '08030000021');
});
after(async () => { await stop(); certs?.close(); });

/** Draws a plain button where Google would, which says who the next person is. */
const withGoogle = async (p, who) => {
  await p.route('https://accounts.google.com/gsi/client', (r) => r.fulfill({ contentType: 'text/javascript', body: `let c; window.google = { accounts: { id: { initialize: (o) => { c = o; }, renderButton: (el, o) => { window.asked = { ...c, ...o }; const b = document.createElement('button'); b.textContent = 'Google says hello'; b.style.cssText = 'height:40px;width:' + o.width + 'px'; b.onclick = () => c.callback({ credential: ${JSON.stringify(who ? jwt(who) : 'x')} }); el.append(b); } } } };` }));
};
const at = (p) => p.evaluate(() => location.pathname + location.search);
const back = async (p, to) => { await p.goBack({ waitUntil: 'commit' }).catch(() => {}); await p.waitForFunction((t) => location.pathname + location.search === t, to, { timeout: 4000 }).catch(async () => assert.equal(await at(p), to)); };
const h1 = (p, name) => p.getByRole('heading', { level: 1, name, exact: true }).waitFor();

test('Google comes first on every page for getting in, and email after it', async () => {
  const p = await open(); await withGoogle(p);
  for (const [to, name] of [['/signup?side=market', 'Open a shop in the Marketplace'], ['/signup?side=food', 'Open a kitchen in Food'], ['/login', 'Log in to your shop'], ['/drive/join', 'Apply to deliver'], ['/drive/login', 'Log in to deliver']]) {
    await p.goto(s.site + to); await h1(p, name);
    const g = button(p, 'Google says hello'), e = button(p, 'Use email'); await g.waitFor();
    assert.ok((await g.boundingBox()).y < (await e.boundingBox()).y, to);
    assert.equal(await p.locator('form input').count(), 0, 'the boxes come when they’re asked for');
    assert.deepEqual(await p.evaluate(() => [asked.client_id, asked.text, asked.width <= 400]), [CLIENT, 'continue_with', true]);
    await tidy(p); await shot(p, `google${to.replace(/\W+/g, '-')}`); if (to === '/login' || to === '/drive/join') await wide(p, `google${to.replace(/\W+/g, '-')}`);
    await e.click(); await p.getByLabel('Email').waitFor(); await g.waitFor(); await tidy(p); await shot(p, `google-email${to.replace(/\W+/g, '-')}`);
  }
  // The team's own page stays as it is.
  await p.goto(`${s.site}/vis-ghf1`); await p.getByLabel('Email').waitFor(); assert.equal(await button(p, 'Use email').count(), 0);
  await p.context().close();
});

test('without an answer from Google, the email form is there', async () => {
  const p = await open(), n = errors.length;
  await p.route('https://accounts.google.com/**', (r) => r.abort());
  await p.goto(`${s.site}/login`); await p.getByLabel('Email').waitFor();
  assert.equal(await button(p, 'Use email').count(), 0);
  errors.length = n; await p.context().close();
});

test('someone opens a shop with Google, and gives their number there', async () => {
  const p = await open(); await withGoogle(p, { sub: '1', email: 'tola@example.com', name: 'Tola Bello' });
  await p.goto(`${s.site}/login`); await p.getByRole('link', { name: 'Open a shop' }).click();
  await p.getByRole('link', { name: /^Marketplace/ }).click(); await h1(p, 'Open a shop in the Marketplace');
  await button(p, 'Google says hello').click();
  await h1(p, 'Set up your shop'); await tidy(p); await shot(p, 'google-shop');
  await button(p, 'Open my shop').click();
  await p.getByText('Enter an 11-digit number').waitFor();
  await p.getByLabel('Shop name').fill('Tola Bags'); await pill(p, 'Bags'); await p.getByLabel(/^Where is/).fill('Beside the pharmacy');
  await p.getByLabel('Your phone number').fill('08030000021'); await button(p, 'Open my shop').click(); await button(p, 'I agree').click();
  await p.getByText('Another account uses this number').waitFor();
  await p.getByLabel('Your phone number').fill('08030000041'); await button(p, 'Open my shop').click(); await button(p, 'I agree').click();
  await p.waitForURL('**/today'); await p.locator('.front .sign', { hasText: 'Tola Bags' }).waitFor();
  assert.deepEqual(s.sql("SELECT phone FROM users WHERE email='tola@example.com'"), [{ phone: '08030000041' }]);
  // Nothing about joining is behind them now.
  await p.getByRole('link', { name: 'Orders' }).first().click(); await h1(p, 'Orders'); await back(p, '/today');
  await p.context().close();
  // Next time, it takes them straight to it.
  const q = await open(); await withGoogle(q, { sub: '1', email: 'tola@example.com', name: 'Tola Bello' });
  await q.goto(`${s.site}/login`); await button(q, 'Google says hello').click(); await q.waitForURL('**/today'); await q.context().close();
});

test('someone applies to deliver with Google, and gives their number there', async () => {
  const p = await open(); await withGoogle(p, { sub: '2', email: 'sani@example.com', name: 'Sani Garba' });
  await p.goto(`${s.site}/drive`); await p.getByRole('link', { name: 'Apply to deliver' }).first().click();
  await button(p, 'Google says hello').click(); await h1(p, 'Tell us how you’ll deliver');
  await pill(p, 'Bicycle'); await paper(p, 'Your bicycle', 'slip-y3'); await p.getByLabel('Where will you be working?').fill('Malete town');
  await paper(p, 'Your face', 'slip-y3'); await pill(p, 'National ID \\(NIN\\)'); await paper(p, 'Your ID', 'slip-y3');
  await p.getByLabel('Their full name').fill('Musa Garba'); await p.getByLabel('Their phone number').fill('08030000051');
  await pill(p, 'Monthly'); await button(p, 'Send my application').click(); await p.getByText('Enter an 11-digit number').waitFor(); await tidy(p); await shot(p, 'google-biker');
  await p.getByLabel('Your phone number').fill('08030000052'); await button(p, 'Send my application').click(); await button(p, 'I agree').click();
  await h1(p, 'We’re checking your application');
  assert.deepEqual(s.sql("SELECT phone FROM users WHERE email='sani@example.com'"), [{ phone: '08030000052' }]);
  await p.context().close();
});

test('in our phone app, the phone asks Google', async () => {
  const app = async (n) => { const p = await open(); await p.addInitScript((v) => { Object.defineProperty(navigator, 'userAgent', { get: () => `Mozilla/5.0 Android MaleteApp/${v}` }); }, n); return p; };
  const p = await app(2); let sent = '';
  await p.route('https://accounts.google.com/**', () => assert.fail('Google’s page can’t open inside an app'));
  p.on('request', (r) => { if (r.url().startsWith('malete:')) sent = r.url(); });
  await p.goto(`${s.site}/signup?side=market`); await tidy(p); await shot(p, 'google-app');
  assert.equal(await p.getByRole('link', { name: 'Back' }).count(), 0, 'the app has its own arrow');
  await button(p, 'Continue with Google').click().catch(() => {}); assert.equal(await button(p, 'Continue with Google').isDisabled(), true);
  await p.evaluate(() => maleteGoogle(null, null)); assert.equal(await button(p, 'Continue with Google').isDisabled(), false, 'they changed their mind');
  await p.evaluate(() => maleteGoogle(null, 'Google couldn’t sign you in. Use your email.')); await p.getByText('Google couldn’t sign you in').waitFor();
  await p.evaluate((t) => maleteGoogle(t, null), jwt({ sub: '3', email: 'ife@example.com', name: 'Ife Ojo' })); await h1(p, 'Set up your shop');
  await p.context().close();
  const old = await app(1); await old.goto(`${s.site}/signup?side=market`); await old.getByLabel('Full name').waitFor(); assert.equal(await button(old, 'Continue with Google').count(), 0, 'older apps can’t ask'); await old.context().close();
});

test('Back goes through every page, one at a time', async () => {
  const p = await open(); await withGoogle(p);
  await p.goto(`${s.site}/`); await p.goto(`${s.site}/signup`);
  await p.getByRole('link', { name: /^Marketplace/ }).click(); await button(p, 'Use email').click();
  // From the code, back to what they typed.
  await join(p, 'Fola Ade', 'fola@example.com', '08030000010', { code: false });
  await back(p, '/signup?side=market'); assert.equal(await p.getByLabel('Full name').inputValue(), 'Fola Ade');
  await back(p, '/signup'); await h1(p, 'What are you opening?');
  await p.getByRole('link', { name: 'Back' }).click(); await p.waitForURL(`${s.site}/`);
  // Coming back to it, what they typed is still there.
  await p.goto(`${s.site}/signup`); await p.getByRole('link', { name: /^Marketplace/ }).click(); assert.equal(await p.getByLabel('Full name').inputValue(), 'Fola Ade');
  await join(p, 'Fola Ade', 'fola@example.com', '08030000010'); await h1(p, 'Set up your shop');
  await back(p, '/signup'); await h1(p, 'What are you opening?'); await p.getByRole('link', { name: /^Marketplace/ }).click();
  await p.getByLabel('Shop name').fill('Fola Bags'); await pill(p, 'Bags'); await p.getByLabel(/^Where is/).fill('Beside the gate'); assert.equal(await p.getByLabel('Your phone number').count(), 0);
  await button(p, 'Open my shop').click(); await button(p, 'I agree').click(); await p.waitForURL('**/today');
  await p.goto(`${s.site}/today`);
  const tabs = (name) => p.getByRole('navigation').getByRole('link', { name: new RegExp(`^${name}`) }).click();
  await tabs('Orders'); await tabs('Items'); await h1(p, 'Items'); await tabs('My shop'); await p.getByRole('link', { name: /Settings/ }).first().click(); await h1(p, 'Settings');
  // The arrow on the page does the same as the phone's.
  await p.getByRole('link', { name: 'Back', exact: true }).click(); await p.waitForURL('**/shop'); await back(p, '/items'); await back(p, '/orders'); await back(p, '/today');
  // What was typed isn't lost by accident.
  await p.goto(`${s.site}/items`); await p.locator('a[href="/items/new"]').first().click(); await p.getByLabel(/name/i).first().fill('Red bag');
  await p.goBack({ waitUntil: 'commit' }).catch(() => {}); const sheet = p.getByRole('dialog'); await sheet.getByRole('heading', { name: 'Leave without saving?' }).waitFor(); assert.equal(await at(p), '/items/new');
  await p.goBack({ waitUntil: 'commit' }).catch(() => {}); await sheet.waitFor({ state: 'detached' }); assert.equal(await p.getByLabel(/name/i).first().inputValue(), 'Red bag', 'Back closes the question');
  await p.goBack({ waitUntil: 'commit' }).catch(() => {}); await button(p, 'Leave').click(); await p.waitForURL((u) => u.pathname === '/items' && !u.hash); await h1(p, 'Items');
  await p.context().close();
});

test('no page made an error', () => assert.deepEqual(errors, []));
