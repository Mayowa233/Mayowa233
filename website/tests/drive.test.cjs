/** Drivers joining and delivering, in a real browser. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { png } = require('./serve.cjs');
const { as, button, errors, img, join, open, paper, pill, shot, sign, start, stop, tidy, wide } = require('./browser.cjs');
const { person } = require('./serve.cjs');

let s, seller, team, driver, second;
before(async () => {
  s = await start(8193);
  // A shop with one approved item, and someone on the team.
  const u = await sign('Fola Adeyemi', 'fola@example.com', '08030000010'), t = person(s.site);
  await t.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: 'plenty good words' });
  await u.post('seller/shop', { name: 'Fola Gadgets', kind: 'Gadgets', area: 'Beside the school gate' });
  await u.post('seller/item', { name: 'Wireless headphones', kind: 'Gadgets', about: 'Sealed over-ear headphones with a cable.', used: false, sealed: true, price: 24000, was: 0, photos: [(await u.photo('photo', png(300, 300))).url], stock: [{ label: '', left: 5 }] });
  const q = (await t.get('team/state')).state.items[0];
  await t.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  [seller, team] = [await as(u), await as(t)];
  await team.goto(`${s.site}/vis-ghf1`);
});
after(stop);

const apply = async (p, name, email, number) => {
  await p.goto(`${s.site}/drive`);
  await p.getByRole('link', { name: 'Apply to deliver' }).first().click();
  await join(p, name, email, number);
  await p.getByRole('heading', { name: 'Tell us how you’ll deliver' }).waitFor();
  await pill(p, 'Motorbike');
  await p.getByLabel('Plate number').fill('kwl 123 xa');
  await paper(p, 'Your motorbike', 'case'); await paper(p, 'Your licence', 'mat');
  await p.getByLabel('Where will you be working?').fill('Malete town and the campus');
  await paper(p, 'Your face', 'polo-w'); await pill(p, 'National ID \\(NIN\\)'); await paper(p, 'Your ID', 'wine');
  await p.getByLabel('Their full name').fill('Sola Bello');
  await p.getByLabel('Their phone number').fill('08030000099');
};

test('drivers apply, and the team approves them', async () => {
  driver = await open(); second = await open();
  const p = driver;
  await p.goto(`${s.site}/drive/join`);
  await shot(p, 'drive-join');
  await apply(p, 'Ada Musa', 'ada@example.com', '08030000040');
  await tidy(p);
  await shot(p, 'drive-apply');
  await button(p, 'Send my application').click();
  await p.getByRole('heading', { name: 'We’re checking your application' }).waitFor();
  await tidy(p);
  await shot(p, 'drive-wait');
  await apply(second, 'Bayo Ali', 'bayo@example.com', '08030000050');
  await button(second, 'Send my application').click();
  await second.getByRole('heading', { name: 'We’re checking your application' }).waitFor();
  const t = team;
  await t.reload();
  await t.goto(`${s.site}/vis-ghf1/drivers`);
  await t.getByRole('heading', { level: 1, name: 'Drivers' }).waitFor();
  await shot(t, 'team-drivers');
  for (const n of ['Ada', 'Bayo']) {
    await t.locator('.opens', { hasText: n }).filter({ hasText: 'Check papers' }).getByRole('link').click();
    if (n === 'Ada') { await tidy(t); await shot(t, 'team-driver'); }
    await button(t, `Approve ${n}`).click();
    await t.locator('.toast', { hasText: `${n} can start` }).waitFor();
    await t.getByRole('link', { name: 'Back' }).click();
  }
  await s.mailTo('ada@example.com', 'You can start delivering');
  for (const d of [driver, second]) {
    await d.reload();
    await d.getByRole('heading', { name: /^Hello/ }).waitFor();
    await d.getByRole('switch').click();
    await d.getByText('Ready for deliveries', { exact: true }).waitFor();
  }
  await tidy(p);
  await shot(p, 'drive-ready');
});

/** Films with the pretend camera, which stops by itself, then sends it. */
const film = async (p, pictures) => {
  await button(p, 'Film it').click();
  if (pictures) await shot(p, 'camera-ready', false);
  await button(p, 'Start filming').click();
  if (pictures) { await p.locator('.camera .say', { hasText: 'Turn it' }).waitFor(); await shot(p, 'camera', false); }
  await button(p, 'Yes, send it').waitFor({ timeout: 16000 });
  if (pictures) { await tidy(p); await shot(p, 'filmed'); }
  await button(p, 'Yes, send it').click();
};

test('a test order goes from the shop, through a driver, to the buyer', async () => {
  const t = team, p = seller, d = driver;
  await t.getByRole('link', { name: /^More/ }).click();
  await t.getByRole('link', { name: 'Settings' }).click();
  const price = t.locator('.box', { has: t.getByRole('heading', { name: 'Prices' }) });
  await price.getByLabel('What a driver earns').fill('400');
  await price.getByText('We keep ₦800 of each delivery').waitFor();
  await button(price, 'Save').click();
  await t.locator('.toast', { hasText: 'Saved' }).waitFor();
  await tidy(t);
  await shot(t, 'admin-settings');
  await t.getByRole('link', { name: /^Orders/ }).click();
  await button(t, 'Make a test order').first().click();
  await shot(t, 'team-test', false);
  await button(t, 'Make the order').click();
  await t.getByRole('link', { name: /Test buyer/ }).waitFor();
  await p.goto(`${s.site}/today`);
  await p.getByRole('heading', { name: 'Film Test buyer’s order' }).waitFor();
  await tidy(p);
  await shot(p, 'today');
  await wide(p, 'today');
  await p.getByRole('link', { name: 'Film it now' }).click();
  await p.getByRole('heading', { name: 'Test buyer has paid. Film it now.' }).waitFor();
  await tidy(p);
  await shot(p, 'order-film');
  await wide(p, 'order-film');
  await film(p, true);
  await p.getByRole('heading', { name: 'We’re finding a driver' }).waitFor();
  await s.mailTo('ada@example.com', 'An item is ready to collect');
  await d.reload(); await second.reload();
  await shot(d, 'drive-free');
  const accept = (x) => button(x, 'Accept and earn ₦400').click();
  await second.getByRole('button', { name: /Accept/ }).waitFor();
  await accept(d);
  await d.getByRole('heading', { name: 'Collect from Fola Gadgets' }).waitFor();
  await accept(second);
  await second.locator('.toast', { hasText: 'Another driver got this one first' }).waitFor();
  await second.getByText('Nothing right now.').waitFor();
  await tidy(d);
  await shot(d, 'drive-collect');
  await wide(d, 'drive-collect');
  assert.ok(await d.locator('.match video').evaluate((v) => new Promise((y) => { if (v.videoWidth) y(true); v.onloadedmetadata = () => y(v.videoWidth > 0); setTimeout(() => y(false), 5000); })), 'the seller’s video plays for the driver');
  await p.reload();
  await p.getByRole('heading', { name: 'Ada is coming to collect it' }).waitFor();
  await tidy(p);
  await shot(p, 'order-driver');
  // The first one doesn't match, so the seller films it again and Ada takes it.
  await button(d, 'It doesn’t match').click();
  await shot(d, 'drive-mismatch', false);
  await button(d, 'It’s different').click();
  await d.locator('.toast', { hasText: 'leave it with the seller' }).waitFor();
  await p.reload();
  await p.locator('.fix', { hasText: 'doesn’t match your video' }).waitFor();
  await shot(p, 'order-again');
  await film(p);
  await p.getByRole('heading', { name: 'We’re finding a driver' }).waitFor();
  await d.reload();
  await accept(d);
  await button(d, 'It matches, I’ve collected it').click();
  await p.reload();
  await p.getByRole('heading', { name: 'Ada is taking it to Test buyer' }).waitFor();
  await d.getByRole('heading', { name: 'Take it to Test buyer' }).waitFor();
  await tidy(d);
  await shot(d, 'drive-deliver');
  await button(d, 'I can’t deliver it').click();
  await d.locator('.sheet .pill', { hasText: 'find the place' }).click();
  await button(d, 'Tell the Malete team').click();
  await t.reload();
  await t.getByRole('link', { name: /Problem: I can’t find the place/ }).click();
  await tidy(t);
  await shot(t, 'team-order');
  const code = await t.locator('.show b').textContent();
  await button(t, 'It’s solved').click();
  await d.getByLabel('Test buyer’s 4-digit code').fill(code);
  await button(d, 'It’s delivered').click();
  await d.locator('.toast', { hasText: 'Delivered' }).waitFor();
  await d.goto(`${s.site}/drive/done`);
  await d.getByText('Fola Gadgets to Test address').waitFor();
  await tidy(d);
  await shot(d, 'drive-done');
  await d.goto(`${s.site}/drive/me`);
  await tidy(d);
  await shot(d, 'drive-me');
  await p.reload();
  await p.getByRole('heading', { name: 'Test buyer has it' }).waitFor();
  await tidy(p);
  await shot(p, 'order-done');
});

test('a buyer refuses one at the door, another reports a problem, and the team sends the money', async () => {
  const t = team, p = seller, d = driver, real = () => s.sql('UPDATE orders SET test=0');
  const make = async () => {
    await t.goto(`${s.site}/vis-ghf1/orders`);
    await button(t, 'Make a test order').first().click();
    await button(t, 'Make the order').click();
    await t.locator('.toast').waitFor();
    real();
    await p.goto(`${s.site}/today`);
    await p.getByRole('link', { name: 'Film it now' }).click();
    await film(p);
    await p.getByRole('heading', { name: 'We’re finding a driver' }).waitFor();
    await d.goto(`${s.site}/drive`);
    await button(d, 'Accept and earn ₦400').click();
    await button(d, 'It matches, I’ve collected it').click();
    await d.getByRole('heading', { name: 'Take it to Test buyer' }).waitFor();
  };
  await make();
  await button(d, 'They don’t want it').click();
  await d.getByLabel('It’s the wrong item').check();
  await shot(d, 'drive-why', false);
  await button(d, 'Take it back to the shop').click();
  await d.getByRole('heading', { name: 'Take it back to Fola Gadgets' }).waitFor();
  await shot(d, 'drive-back');
  await p.goto(`${s.site}/today`);
  await p.getByRole('link', { name: 'See the order' }).click();
  await p.getByRole('heading', { name: 'It’s coming back to you' }).waitFor();
  await tidy(p);
  await shot(p, 'order-back');
  await button(p, 'I have it back').click();
  await p.getByRole('heading', { name: 'This order was cancelled' }).waitFor();
  await make();
  s.sql("UPDATE orders SET code='4321' WHERE stage=2 AND cancelled=''");
  await d.getByLabel('Test buyer’s 4-digit code').fill('4321');
  await button(d, 'It’s delivered').click();
  await d.locator('.toast', { hasText: 'Delivered' }).waitFor();
  await p.reload();
  await p.getByText('in case the buyer reports a problem').waitFor();
  await shot(p, 'order-money');
  await t.goto(`${s.site}/vis-ghf1/orders`);
  await t.locator('.opens').first().getByRole('link').click();
  await button(t, 'The buyer says something is wrong').click();
  await t.locator('.sheet .pill', { hasText: 'stopped working' }).click();
  await button(t, 'Hold the money').click();
  await button(t, 'Pay the seller').waitFor();
  await tidy(t);
  await shot(t, 'team-report');
  await p.reload();
  await p.getByText('The buyer reported a problem').waitFor();
  await button(t, 'Pay the seller').click();
  s.sql(`UPDATE orders SET done=${Date.now() - 3 * 864e5} WHERE stage=3`);
  await p.goto(`${s.site}/settings`);
  await p.getByLabel('Bank', { exact: true }).fill('Some Bank'); await p.getByLabel('Account number').fill('0123456789'); await p.getByLabel('Name on the account').fill('Fola Adeyemi');
  await button(p, 'Save changes').click();
  await p.locator('.toast', { hasText: 'Settings saved' }).waitFor();
  await p.goto(`${s.site}/sales`);
  await p.getByText('On its way to you').waitFor();
  await tidy(p);
  await shot(p, 'sales');
  await t.goto(`${s.site}/vis-ghf1/money`);
  await t.getByText('to Fola Gadgets').waitFor();
  await t.getByText('to Ada Musa').waitFor();
  await tidy(t);
  await shot(t, 'team-money');
  s.sql(`UPDATE drivers SET bank='{"bank":"Some Bank","number":"0123456789","name":"Ada Musa"}' WHERE id=1`); await t.reload();
  for (let i = 0; i < 3; i += 1) { await button(t, 'I’ve sent it').first().click(); await button(t, 'Yes, I’ve sent it').click(); await t.locator('.sheet').waitFor({ state: 'detached' }); }
  await t.getByText('Nothing to send').waitFor();
  await p.goto(`${s.site}/orders`);
  await p.getByRole('tab', { name: 'Finished' }).click();
  await p.locator('.orders a', { hasText: 'Delivered' }).first().click();
  await p.getByText('We sent you').waitFor();
});


test('nothing broke on the way', () => assert.deepEqual(errors, []));
