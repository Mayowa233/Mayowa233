/** Our checks and large items in a real browser, with a pretend matching program. Run "npm run build" first. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const { as, button, errors, img, open, pill, shot, sign, start, stop, tidy, wide } = require('./browser.cjs');
const { jpeg, matcher } = require('./matcher.cjs');
const { mp4, person, png } = require('./serve.cjs');

let s, match, seller, team, driver, u, t, d;
before(async () => {
  match = await matcher();
  s = await start(8195, match.url);
  t = person(s.site); u = await sign('Fola Adeyemi', 'fola@example.com', '08030000010');
  d = await sign('Ada Musa', 'ada@example.com', '08030000040');
  await t.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000020', password: 'plenty good words' });
  await u.post('seller/shop', { agree: true, name: 'Fola Home', kind: 'Home', area: 'Beside the school gate' });
  const f = async (k) => (await d.photo(k, png(300, 300))).url;
  await d.post('driver/apply', { agree: true, vehicle: 'Motorbike', plate: 'abc 123', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: await f('photo'), paper: await f('private'), licence: await f('private'), ride: await f('private') });
  await t.post('team/driver', { id: (await t.get('team/state')).state.drivers[0].id, do: 'approve' });
  await d.post('driver/duty', { on: true });
  [seller, team, driver] = [await as(u), await as(t), await as(d)];
});
after(async () => { await stop(); match?.stop(); });

test('we ask about the size and the photos, and the seller decides', async () => {
  const p = seller;
  await p.goto(`${s.site}/items/new`);
  await p.locator('.photos input').setInputFiles(img('mug'));
  await p.locator('.photos li .full').first().waitFor();
  await p.getByLabel('Name', { exact: true }).fill('Three-seat sofa');
  await p.getByLabel('Your price', { exact: true }).fill('150000');
  await p.getByLabel('Description').fill('A brown leather sofa. One arm has a small scratch.');
  await pill(p, 'Fairly used');
  await shot(p, 'sofa'); await wide(p, 'sofa');
  match.says = { looks: 'a mug' };
  await button(p, 'Send for review').click();
  await p.getByRole('dialog').getByRole('button', { name: 'Yes, it’s too big' }).waitFor();
  await shot(p, 'ask-size', false);
  await button(p, 'Yes, it’s too big').click();
  await p.getByRole('dialog').getByText('The photo looks like a mug').waitFor();
  await shot(p, 'ask-problems', false);
  await button(p, 'Change it').click();
  assert.equal(await p.getByLabel(/too big for a bike/).isChecked(), true, 'the box is ticked for them');
  await button(p, 'Send for review').click();
  await button(p, 'It’s right, send it').click();
  await p.locator('.toast', { hasText: 'We’ll email you' }).waitFor();
  await team.goto(`${s.site}/vis-ghf1/items`);
  await shot(team, 'team-noticed');
  await team.getByRole('link', { name: /Three-seat sofa/ }).click();
  await team.getByText('Our check noticed this').waitFor();
  await tidy(team); await shot(team, 'team-review-ai'); await wide(team, 'team-review-ai');
  await button(team, 'Approve it').click();
  await team.getByText('Nothing to check').waitFor();
});

/** The app does this: it sends the video with a few pictures from it. */
const record = async () => { const o = (await u.get('seller/state')).state.orders[0], shots = Array(5).fill(jpeg()); return u.post('seller/order/film', { id: o.id, video: (await u.video(mp4())).url, frames: shots }); };

test('buying a large item opens the chat, and the seller hands it over with the code', async () => {
  match.says = { score: 91 };
  await team.goto(`${s.site}/vis-ghf1/orders`);
  await button(team, 'Make a test order').first().click();
  await team.getByText('It’s too big for a bike').waitFor();
  await button(team, 'Make the order').click();
  await team.getByRole('link', { name: /Test buyer/ }).waitFor();
  const p = seller;
  await p.goto(`${s.site}/today`);
  await tidy(p); await shot(p, 'today-large');
  await p.goto(`${s.site}/messages`);
  await p.getByRole('link', { name: /Test buyer/ }).click();
  await p.getByRole('log').getByText('Can you deliver it to Test address').waitFor();
  await p.getByText('Sent automatically').waitFor();
  await tidy(p); await shot(p, 'chat-large'); await wide(p, 'chat-large');
  await p.goto(`${s.site}/today`);
  await p.getByRole('link', { name: 'Answer it' }).click();
  await p.getByRole('link', { name: 'Record the item' }).waitFor();
  await tidy(p); await shot(p, 'large-record');
  assert.equal((await record()).status, 200); await p.reload();
  assert.equal(match.asked.at(-1).frames.length, 5, 'pictures from the video were sent');
  await p.getByText('91%').waitFor();
  await tidy(p); await shot(p, 'large-score'); await wide(p, 'large-score');
  await button(p, 'Accept').click();
  await p.getByLabel(/4-digit code/).waitFor();
  await tidy(p); await shot(p, 'large-hand'); await wide(p, 'large-hand');
  await button(p, 'They didn’t take it').click();
  await shot(p, 'large-untaken', false);
  await p.locator('dialog[open]').waitFor();
  await p.keyboard.press('Escape');
  await p.locator('dialog').waitFor({ state: 'detached' });
  const code = (await t.get('team/state')).state.orders[0].code;
  await p.getByLabel(/4-digit code/).fill(code);
  await p.locator('main .btn', { hasText: /hand|deliver|has it/i }).first().click();
  await p.getByRole('heading', { name: 'Test buyer has it' }).waitFor();
  await tidy(p); await shot(p, 'large-done');
});

test('a low score is shown, accepted anyway, and seen by the biker and the team', async () => {
  const photo = (await u.photo('photo', require('node:fs').readFileSync(img('mug')))).url;
  match.says = null;
  await u.post('seller/item', { name: 'White mug', kind: 'Home', about: 'A plain white mug that holds a lot of tea.', used: false, large: false, sealed: false, price: 2500, was: 0, photos: [photo], stock: [{ label: '', left: 5 }] });
  const q = (await t.get('team/state')).state.items[0];
  await t.post('team/item', { id: q.id, sent: q.sent, do: 'approve' });
  await t.post('team/test-order', { item: q.id, way: 'delivery' });
  match.says = { score: 18 };
  const p = seller; await record();
  await p.goto(`${s.site}/today`); await p.goto(`${s.site}/orders`); await p.locator('.orders a').first().click();
  await p.getByText('18%').waitFor(); await p.getByText('This doesn’t look like White mug.').waitFor();
  await tidy(p); await shot(p, 'order-low'); await wide(p, 'order-low');
  await button(p, 'Accept').click(); await p.getByRole('heading', { name: 'We’re finding a biker' }).waitFor();
  await d.post('driver/take', { id: (await t.get('team/state')).state.orders[0].id });
  assert.match((await d.get('driver/state')).state.mine[0].look[0], /White mug/);
  await p.goto(`${s.site}/today`);
  await team.goto(`${s.site}/vis-ghf1/orders`);
  await shot(team, 'team-orders-ai');
  await team.getByRole('link', { name: /The video may not match/ }).click();
  await team.getByText('18%').first().waitFor();
  await tidy(team); await shot(team, 'team-order-ai'); await wide(team, 'team-order-ai');
  await button(team, 'Ask for a new video').first().click();
  await team.locator('.sheet .pill', { hasText: 'isn’t the item' }).click();
  await team.locator('.sheet').getByRole('button', { name: 'Ask for a new video' }).click();
  await team.locator('.toast', { hasText: 'asked the seller' }).waitFor();
  await p.goto(`${s.site}/orders`); await p.locator('.orders a').first().click();
  await p.getByText('It isn’t the item they bought').waitFor();
  await shot(p, 'order-refilm');
});

test('someone who joined before the terms agrees once', async () => {
  s.sql("UPDATE users SET terms=0 WHERE email IN ('fola@example.com','ada@example.com')");
  for (const [p, at] of [[seller, '/today'], [driver, '/drive']]) {
    await p.goto(s.site + at);
    await p.getByLabel(/I agree to the terms/).waitFor();
    await tidy(p); await shot(p, `agree${at.replace('/', '-')}`);
    await p.getByRole('button', { name: /^Carry on|^Continue/ }).click();
    await p.locator('.error').waitFor();
    await p.getByLabel(/I agree to the terms/).check();
    await p.getByRole('button', { name: /^Carry on|^Continue/ }).click();
    await p.getByLabel(/I agree to the terms/).waitFor({ state: 'detached' });
  }
  const p = await open();
  await p.goto(`${s.site}/terms`);
  await shot(p, 'terms');
});

test('nothing broke on the way', () => assert.deepEqual(errors, []));
