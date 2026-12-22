/** Drivers joining and delivering, in a real browser. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { mp4, png } = require('./serve.cjs');
const { as, button, errors, img, join, open, paper, pill, shot, sign, start, stop, tidy, wide } = require('./browser.cjs');
const { person } = require('./serve.cjs');

let s, seller, team, driver, second;
before(async () => {
  s = await start(8193);
  // A shop with one approved item, and someone on the team.
  const u = await sign('Fola Adeyemi', 'fola@example.com', '08030000010'), t = person(s.site);
  await t.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: 'plenty good words' });
  await u.post('seller/shop', { name: 'Fola Gadgets', kind: 'Gadgets', area: 'Beside the school gate' });
  const c = await u.get('seller/video-code');
  await u.post('seller/item', { name: 'Wireless headphones', kind: 'Gadgets', about: 'Sealed over-ear headphones with a cable.', used: false, sealed: true, price: 24000, was: 0, photos: [(await u.photo('photo', png(300, 300))).url], video: (await u.video(mp4())).url, videoCode: c.code, videoProof: c.proof, stock: [{ label: '', left: 5 }] });
  const q = (await t.get('team/state')).state.items[0];
  await t.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  [seller, team] = [await as(u), await as(t)];
  await team.goto(`${s.site}/team`);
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
  await t.getByRole('link', { name: /Drivers/ }).click();
  await shot(t, 'team-drivers');
  for (const n of ['Ada', 'Bayo']) {
    await t.getByRole('link', { name: new RegExp(`${n} .*check their papers`) }).click();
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

test('a test order goes from the shop, through a driver, to the buyer', async () => {
  const t = team, p = seller, d = driver;
  await t.getByRole('link', { name: 'Team', exact: true }).click();
  await t.getByLabel('For each delivery').fill('400');
  await button(t, 'Save').click();
  await t.locator('.toast', { hasText: 'Saved' }).waitFor();
  await tidy(t);
  await shot(t, 'team-people');
  await t.getByRole('link', { name: /^Orders/ }).click();
  await button(t, 'Make a test order').first().click();
  await shot(t, 'team-test', false);
  await button(t, 'Make the order').click();
  await t.getByRole('link', { name: /Test buyer/ }).waitFor();
  await p.goto(`${s.site}/today`);
  await p.getByRole('heading', { name: '1 order to pack' }).waitFor();
  await tidy(p);
  await shot(p, 'today');
  await p.getByRole('link', { name: /Pack Test buyer/ }).click();
  assert.ok(await button(p, 'It’s packed').isDisabled(), 'needs a photo first');
  await shot(p, 'order-pack');
  await p.locator('.packshot input').setInputFiles(img('headphones'));
  await p.locator('.packshot img').waitFor();
  await tidy(p);
  await button(p, 'It’s packed').click();
  await p.getByRole('heading', { name: 'Packed. We’re finding a driver.' }).waitFor();
  await s.mailTo('ada@example.com', 'A bag is ready to collect');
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
  const hand = await d.locator('.show b').textContent();
  await p.reload();
  await p.getByRole('heading', { name: 'Ada is coming to collect it' }).waitFor();
  await p.getByLabel('Ada’s 4-digit code').fill(hand === '0000' ? '1111' : '0000');
  await button(p, 'Hand over the bag').click();
  await p.locator('.error', { hasText: 'Don’t hand over' }).waitFor();
  await tidy(p);
  await shot(p, 'order-hand');
  await wide(p, 'order-hand');
  await p.getByLabel('Ada’s 4-digit code').fill(hand);
  await button(p, 'Hand over the bag').click();
  await p.getByRole('heading', { name: 'Ada has it' }).waitFor();
  await d.reload();
  await d.getByRole('heading', { name: 'Take it to Test buyer' }).waitFor();
  await tidy(d);
  await shot(d, 'drive-deliver');
  await button(d, 'I can’t deliver this').click();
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
});

test('nothing broke on the way', () => assert.deepEqual(errors, []));
