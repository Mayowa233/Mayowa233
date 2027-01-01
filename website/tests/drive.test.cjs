/** Drivers joining and delivering, in a real browser. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { as, button, errors, img, join, open, paper, pill, shot, sign, start, stop, tidy, wide } = require('./browser.cjs');
const { mp4, person, png } = require('./serve.cjs');

let s, seller, team, driver, second, u, ada;
before(async () => {
  s = await start(8193);
  // A shop with one approved item, and someone on the team.
  u = await sign('Fola Adeyemi', 'fola@example.com', '08030000010'); const t = person(s.site);
  await t.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: 'plenty good words' });
  await u.post('seller/shop', { agree: true, name: 'Fola Gadgets', kind: 'Gadgets', area: 'Beside the school gate' });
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
  await p.getByLabel('Their phone number').fill('08030000099'); await pill(p, 'Weekly');
};

test('drivers apply, and the team approves them', async () => {
  driver = await open(); second = await open();
  const p = driver;
  await p.goto(`${s.site}/drive/join`);
  await shot(p, 'drive-join');
  // The links on the way in lead to the terms for bikers.
  for (const a of await p.getByRole('link', { name: 'terms', exact: true }).all()) assert.equal(await a.getAttribute('href'), '/biker-terms');
  await apply(p, 'Ada Musa', 'ada@example.com', '08030000040');
  await tidy(p);
  await shot(p, 'drive-apply');
  await button(p, 'Send my application').click();
  // What matters most in the terms, before they say yes.
  await p.getByRole('heading', { name: 'Delivering for Malete' }).waitFor(); assert.equal(await p.locator('.short li').count(), 6);
  await tidy(p); await shot(p, 'drive-agree', false); await wide(p, 'drive-agree');
  assert.equal(await p.getByRole('link', { name: 'Read the full terms' }).getAttribute('href'), '/biker-terms');
  await button(p, 'I agree').click();
  await p.getByRole('heading', { name: 'We’re checking your application' }).waitFor();
  await tidy(p);
  await shot(p, 'drive-wait');
  await apply(second, 'Bayo Ali', 'bayo@example.com', '08030000050');
  await button(second, 'Send my application').click(); await button(second, 'Close').click();
  await second.getByRole('heading', { name: 'Tell us how you’ll deliver' }).waitFor();
  await button(second, 'Send my application').click(); await button(second, 'I agree').click();
  await second.getByRole('heading', { name: 'We’re checking your application' }).waitFor();
  const t = team;
  await t.reload();
  await t.goto(`${s.site}/vis-ghf1/drivers`);
  await t.getByRole('heading', { level: 1, name: 'Bikers' }).waitFor();
  await shot(t, 'team-drivers');
  for (const n of ['Ada', 'Bayo']) {
    await t.locator('.opens', { hasText: n }).filter({ hasText: 'Check papers' }).getByRole('link').click();
    if (n === 'Ada') { await tidy(t); await shot(t, 'team-driver'); }
    await button(t, `Approve ${n}`).click();
    await t.locator('.toast', { hasText: `${n} can start` }).waitFor();
    await t.getByRole('link', { name: 'Back' }).click();
  }
  await s.mailTo('ada@example.com', 'You can start delivering');
  await p.reload();
  await p.getByRole('heading', { name: 'You’re off work' }).waitFor();
  await tidy(p);
  await shot(p, 'drive-ready'); await wide(p, 'drive-ready');
  // The app and the website are the same account.
  ada = person(s.site); const c = (await p.context().cookies()).find((x) => x.name === 'malete'); ada.cookie = `${c.name}=${c.value}`;
  await button(p, 'Start working').click(); await p.getByRole('heading', { name: 'You’re working' }).waitFor(); assert.equal((await ada.get('driver/state')).state.driver.duty, true);
});

const record = async (id) => assert.equal((await u.post('seller/order/film', { id, video: (await u.video(mp4())).url })).status, 200);
/** The seller records it, and accepts it. */
const film = async (id) => { await record(id); assert.equal((await u.post('seller/order/accept', { id })).status, 200); };
const last = async () => (await u.get('seller/state')).state.orders[0];

test('a test order goes from the shop, through a biker, to the buyer', async () => {
  const t = team, p = seller;
  await t.getByRole('link', { name: /^More/ }).click();
  await t.getByRole('link', { name: 'Settings' }).click();
  const price = t.locator('.box', { has: t.getByRole('heading', { name: 'Prices' }) });
  await price.getByLabel('What a biker earns').fill('400');
  await price.getByText('We keep ₦800 of each Marketplace delivery and ₦600 of each food delivery').waitFor();
  await button(price, 'Save').click();
  await t.locator('.toast', { hasText: 'Saved' }).waitFor();
  const pays = t.locator('.box', { has: t.getByRole('heading', { name: 'Where buyers pay' }) });
  await pays.getByLabel('Bank', { exact: true }).fill('Some Bank'); await pays.getByLabel('Account number').fill('12');
  await button(pays, 'Save').click(); await pays.locator('.error').first().waitFor();
  await pays.getByLabel('Account number').fill('1234567890'); await pays.getByLabel('Name on the account').fill('Malete Marketplace');
  await button(pays, 'Save').click();
  await pays.getByText('Buyers send their transfers').waitFor();
  await tidy(t);
  await shot(t, 'admin-settings'); await wide(t, 'admin-settings');
  await t.getByRole('link', { name: /^Orders/ }).click();
  await button(t, 'Make a test order').first().click();
  await shot(t, 'team-test', false);
  await button(t, 'Make the order').click();
  await t.getByRole('link', { name: /Test buyer/ }).waitFor();
  await p.goto(`${s.site}/today`);
  await p.getByRole('heading', { name: 'New order from Test buyer' }).waitFor();
  await tidy(p);
  await shot(p, 'today');
  await wide(p, 'today');
  await p.getByRole('link', { name: 'Answer it' }).click();
  await p.getByRole('heading', { name: 'New order from Test buyer' }).waitFor();
  assert.equal(await p.locator('.days .pill').count(), 7);
  await p.locator('.days .pill', { hasText: '3 days' }).click();
  await tidy(p); await shot(p, 'order-answer'); await wide(p, 'order-answer');
  await button(p, 'Ask Test buyer to wait 3 days').click();
  await p.getByRole('heading', { name: /^You’ll have it on/ }).waitFor();
  await tidy(p); await shot(p, 'order-wait');
  await p.goto(`${s.site}/today`); await p.getByRole('link', { name: 'See the order' }).click();
  await p.getByRole('link', { name: 'Record the item' }).waitFor();
  assert.equal(await p.locator('video, input[type=file]').count(), 0, 'the website has no camera');
  assert.equal(await button(p, 'Accept').count(), 0, 'it’s recorded first');
  await tidy(p); await shot(p, 'order-record'); await wide(p, 'order-record');
  const { id } = await last();
  await record(id); await p.reload();
  await p.locator('video').waitFor();
  await tidy(p); await shot(p, 'order-accept'); await wide(p, 'order-accept');
  await button(p, 'Accept').click();
  await p.getByRole('heading', { name: 'We’re finding a biker' }).waitFor();
  await s.mailTo('ada@example.com', 'to Test address');
  await ada.post('driver/take', { id }); await p.reload();
  await p.getByRole('heading', { name: 'Ada is coming to collect it' }).waitFor();
  await tidy(p); await shot(p, 'order-driver');
  await driver.reload(); await driver.getByRole('heading', { name: 'You have this one' }).waitFor();
  // The first one doesn't match, so the seller records it again and Ada takes it.
  await ada.post('driver/mismatch', { id }); await p.reload();
  await p.locator('.fix', { hasText: 'doesn’t match your video' }).waitFor();
  await shot(p, 'order-again');
  await film(id); await ada.post('driver/take', { id }); await ada.post('driver/collect', { id }); await p.reload();
  await p.getByRole('heading', { name: 'Ada is taking it to Test buyer' }).waitFor();
  await ada.post('driver/problem', { id, what: 'I can’t find the place' });
  await t.reload();
  await t.getByRole('link', { name: /Problem: I can’t find the place/ }).click();
  await tidy(t);
  await shot(t, 'team-order');
  const code = await t.locator('.show b').textContent();
  await button(t, 'It’s solved').click();
  await t.locator('.toast', { hasText: 'Marked as solved' }).waitFor();
  assert.equal((await ada.post('driver/done', { id, code })).status, 200);
  const d = driver;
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
  const t = team, p = seller;
  const make = async () => {
    await t.goto(`${s.site}/vis-ghf1/orders`);
    await button(t, 'Make a test order').first().click();
    await button(t, 'Make the order').click();
    await t.locator('.toast').waitFor();
    s.sql('UPDATE orders SET test=0, buyer_id=(SELECT id FROM users WHERE email="bayo@example.com")');
    const { id } = await last();
    await film(id); await ada.post('driver/take', { id }); await ada.post('driver/collect', { id });
    return id;
  };
  let id = await make();
  await ada.post('driver/back', { id, why: 'It’s the wrong item' });
  await p.goto(`${s.site}/today`);
  await p.getByRole('link', { name: 'See the order' }).click();
  await p.getByRole('heading', { name: 'It’s coming back to you' }).waitFor();
  await tidy(p);
  await shot(p, 'order-back');
  await button(p, 'I have it back').click();
  await p.getByRole('heading', { name: 'This order was cancelled' }).waitFor();
  id = await make();
  s.sql("UPDATE orders SET code='4321' WHERE stage=2 AND cancelled=''");
  await ada.post('driver/done', { id, code: '4321' });
  await p.goto(`${s.site}/orders/${id}`);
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
  await t.getByText('₦1,200, Ada Musa').waitFor(); await t.getByText('3 deliveries, paid weekly').waitFor();
  await tidy(t);
  await shot(t, 'team-money');
  s.sql(`UPDATE drivers SET bank='{"bank":"Some Bank","number":"0123456789","name":"Ada Musa"}' WHERE id=1`); await t.reload();
  await t.getByText('In people’s wallets').waitFor();
  for (const name of ['I’ve sent it', 'Pay now']) { await button(t, name).first().click(); await button(t, 'Yes, I’ve sent it').click(); await t.locator('.sheet').waitFor({ state: 'detached' }); }
  await t.getByText('Nothing to send').waitFor();
  await p.goto(`${s.site}/orders`);
  await p.getByRole('tab', { name: 'Finished' }).click();
  await p.locator('.orders a', { hasText: 'Delivered' }).first().click();
  await p.getByText('We sent you').waitFor();
});

test('transfers are confirmed by hand, and wallet money goes to a bank', async () => {
  const t = team, zee = await sign('Zainab Musa', 'zee@example.com', '08030000077'), item = s.sql('SELECT id FROM items')[0].id;
  s.sql(`INSERT INTO wallet (user_id,sum,why,created) SELECT id,5000,'Returned for MM-900',${Date.now()} FROM users WHERE email='zee@example.com'`);
  const buy = async () => { const r = await zee.post('buy', { name: 'Zainab Musa', phone: '08030000077', place: 'Room 12, Unity Hostel', parts: [{ shop: 1, way: 'delivery', lines: [{ item, label: '', qty: 1 }] }], total: 28080 }); assert.equal(r.status, 200, r.error); await zee.post('buy/sent', { payment: r.payment.id, sender: 'Zainab A Musa' }); };
  await buy(); await buy();
  await zee.post('wallet/cashout', { sum: 3000, bank: 'Some Bank', number: '0123456789', holder: 'Zainab Musa' });
  await t.goto(`${s.site}/vis-ghf1`); await t.getByText('transfers to confirm').waitFor();
  await t.goto(`${s.site}/vis-ghf1/money`);
  await t.getByText('Sent by Zainab A Musa').first().waitFor();
  await tidy(t); await shot(t, 'team-pays'); await wide(t, 'team-pays');
  await button(t, 'It’s here').first().click(); await button(t, 'Yes, it’s there').click();
  await t.locator('.toast', { hasText: 'Confirmed' }).waitFor();
  await button(t, 'It never came').first().click(); await button(t, 'It never came').last().click();
  await t.locator('.toast', { hasText: 'Order closed' }).waitFor();
  assert.deepEqual((await zee.get('buyer/state')).mine.orders.map((o) => o.paid), [true]);
  await button(t, 'I can’t send it').click(); await t.locator('.sheet .pill').first().click(); await button(t, 'Put it back').click();
  await t.locator('.toast', { hasText: 'back in their wallet' }).waitFor();
  assert.equal((await zee.get('buyer/state')).mine.wallet.sum, 5000);
  await t.goto(`${s.site}/vis-ghf1/people`); await t.getByRole('link', { name: /Zainab Musa/ }).click();
  await t.getByText('Returned for MM-900').waitFor();
  await tidy(t); await shot(t, 'team-wallet');
});

test('nothing broke on the way', () => assert.deepEqual(errors, []));
