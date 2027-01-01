/** The look around for new sellers, kitchens and bikers, on small and large screens. */
const { after, before, test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { person } = require('./serve.cjs');
const { errors, shot, start, stop, as, sign, pw } = require('./browser.cjs');

let s, boss, n = 0;
before(async () => { s = await start(8212); boss = person(s.site); await boss.post('team/join', { key: 'first-key', name: 'Team Lead', email: 'team@example.com', phone: '08030000001', password: pw }); });
after(stop);

const sizes = { small: { width: 320, height: 568 }, phone: { width: 390, height: 844 }, sideways: { width: 740, height: 360 }, computer: { width: 1280, height: 800 } };
const someone = (name) => { n += 1; return sign(name, `t${n}@example.com`, `080300001${String(n).padStart(2, '0')}`); };
const papers = async (p) => ({ agree: true, vehicle: 'Motorbike', plate: 'abc 123 xy', area: 'Malete and the campus', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: (await p.photo()).url, paper: (await p.photo('private')).url, licence: (await p.photo('private')).url, ride: (await p.photo('private')).url });
const words = async (p) => { await p.locator('.guide.on .bubble h2').waitFor(); return p.locator('.bubble h2').innerText(); };
const press = (p, name) => p.locator('.bubble').getByRole('button', { name, exact: true }).click();
/** Where everything is, once it has stopped moving. */
const look = async (p) => {
  await p.locator('.guide.on .bubble').waitFor(); await p.waitForTimeout(330);
  return p.evaluate(() => {
    const r = (q) => { const e = document.querySelector(q); if (!e) return null; const b = e.getBoundingClientRect(); return { l: b.left, t: b.top, r: b.right, b: b.bottom }; }, tip = r('.bubble .tip');
    const ring = r('.hole-lit'), bubble = r('.bubble'), under = ring && document.elementsFromPoint((ring.l + ring.r) / 2, (ring.t + ring.b) / 2).filter((e) => !e.closest('.guide'))[0];
    return { ring, bubble, tip, w: innerWidth, h: innerHeight, text: document.querySelector('.bubble > p').innerText, of: document.querySelector('.bubble .dots').getAttribute('aria-label'), at: location.pathname, under: under?.closest('section, form, nav, li, a, fieldset, .field, .facade')?.innerText?.slice(0, 40) ?? '', spill: [...document.querySelectorAll('.bubble .btn')].some((e) => e.scrollWidth > e.clientWidth + 1 || e.offsetHeight > 60), loose: [...document.querySelectorAll('.bubble :is(h2, p, button)')].some((e) => { const b = e.getBoundingClientRect(); return b.left < bubble.l || b.right > bubble.r + 1 || b.top < bubble.t || b.bottom > bubble.b + 1; }) };
  });
};
/** Goes through all of it with Next, and says what was wrong with each step. */
const walk = async (p, name) => {
  const seen = [], bad = []; let again = 0;
  for (let i = 0; i < 40; i += 1) {
    const title = await words(p), x = await look(p), say = (t) => bad.push(`${x.of}, ${title}: ${t}`);
    seen.push(title); await shot(p, `tour-${name}-${String(i + 1).padStart(2, '0')}`, false);
    if (x.bubble.l < 0 || x.bubble.t < 0 || x.bubble.r > x.w + 1 || x.bubble.b > x.h + 1) say(`off the screen ${JSON.stringify(x.bubble)}`);
    if (x.loose) say('something sticks out of it');
    if (x.spill) say('a button breaks into two lines');
    if (x.ring) {
      const over = Math.min(x.ring.r, x.bubble.r) - Math.max(x.ring.l, x.bubble.l) > 2 && Math.min(x.ring.b, x.bubble.b) - Math.max(x.ring.t, x.bubble.t) > 2;
      if (over) say('covers what it’s about'); if (!x.tip) say('has no arrow'); if (x.ring.t < 0 || x.ring.b > x.h + 1 || x.ring.b - x.ring.t < 20) say(`points off the screen ${JSON.stringify(x.ring)}`);
    } else if (!(await p.locator('.bubble .blob').count()) && x.h > 430) say('points at nothing');
    if (x.text.length > 115) say(`is long (${x.text.length})`);
    if (!(await p.locator('.bubble').getByRole('button', { name: 'Next', exact: true }).count())) break;
    // On a busy computer the page can still be settling as it's pressed. Like anyone would, it presses again, but not all the time.
    const on = () => p.waitForFunction((t) => document.querySelector('.bubble h2')?.innerText !== t, title, { timeout: 2500 });
    await press(p, 'Next'); try { await on(); } catch { again += 1; await press(p, 'Next'); await on(); }
  }
  assert.deepEqual(bad, []); assert.ok(again < 2, `pressed again ${again} times`); return seen;
};
const shopOf = async (name, side, kind) => { const u = await someone(name); await u.post('seller/shop', { agree: true, name: `${name.split(' ')[0]}’s place`, side, kind, area: 'Near the gate', on: [1, 2, 3, 4, 5, 6], opens: '9 am', closes: '6 pm' }); return u; };

for (const [size, view] of Object.entries(sizes)) test(`everyone is shown around, ${size}`, { timeout: 110000 }, async () => {
  const how = [view, { tour: true, touch: size !== 'computer' }];
  await Promise.all([
    (async () => {
      const p = await as(await shopOf('Fola Ade', 'market', 'Bags'), ...how); await p.goto(`${s.site}/today`);
      const seen = await walk(p, `shop-${size}`); assert.equal(seen.length, 4); assert.equal(seen[0], 'Start here');
      await press(p, 'Add an item'); await p.getByRole('heading', { name: 'Add an item' }).waitFor(); assert.equal(await p.locator('.guide').count(), 0);
      await p.reload(); await p.getByRole('heading', { name: 'Add an item' }).waitFor(); await p.waitForTimeout(900); assert.equal(await p.locator('.guide').count(), 0, 'only once');
    })(),
    (async () => {
      const p = await as(await shopOf('Bisi Ojo', 'food', 'Rice'), ...how); await p.goto(`${s.site}/today`);
      const seen = await walk(p, `kitchen-${size}`); assert.equal(seen.length, 4); assert.ok(!(await p.locator('.bubble').innerText()).includes('undefined'));
    })(),
    (async () => {
      const u = await someone('Musa Bello'), p = await as(u, ...how); await p.goto(`${s.site}/drive/apply`); await p.getByLabel('Your face').waitFor({ state: 'attached' }); await p.waitForTimeout(900); assert.equal(await p.locator('.guide').count(), 0, 'a form needs no tour');
      await u.post('driver/apply', await papers(u)); for (const d of (await boss.get('team/state')).state.drivers.filter((x) => x.status === 'waiting')) await boss.post('team/driver', { id: d.id, do: 'approve' });
      await p.goto(`${s.site}/drive`); assert.equal((await walk(p, `bike-${size}`)).length, 3); await press(p, 'Done'); assert.equal(await p.locator('.guide').count(), 0);
    })(),
    (async () => { const p = await as(await someone('Ada Obi'), ...how); await p.goto(`${s.site}/signup?side=market`); await p.getByLabel('Shop name').fill('Ada’s'); await p.waitForTimeout(900); assert.equal(await p.locator('.guide').count(), 0, 'a form needs no tour'); })(),
  ]);
});

test('skip, back, going back on the phone, closing it halfway, and seeing it again', async () => {
  const u = await shopOf('Tunde Alao', 'market', 'Bags'), p = await as(u, sizes.phone, { tour: true }); await p.goto(`${s.site}/today`);
  await words(p); await press(p, 'Next'); await press(p, 'Next'); await p.waitForURL(/settings$/); await look(p); const here = await words(p);
  await p.keyboard.press('ArrowLeft'); await p.waitForURL(/today$/); await press(p, 'Next'); await p.waitForURL(/settings$/); assert.equal(await words(p), here);
  // The page is closed halfway, and it carries on from there.
  await p.reload(); await p.locator('.guide.on').waitFor(); assert.equal(await words(p), here);
  // Tapping the lit part goes on too. Tapping the dark part does nothing.
  await p.mouse.click(5, 5); await p.waitForTimeout(150); assert.equal(await words(p), here); const r = (await look(p)).ring; await p.mouse.click((r.l + r.r) / 2, (r.t + r.b) / 2); await p.waitForFunction((t) => document.querySelector('.bubble h2')?.innerText !== t, here);
  await p.goto(`${s.site}/today?tour`); await words(p); await press(p, 'Skip'); await p.waitForURL(/today$/); assert.equal(await p.locator('.guide').count(), 0); await p.reload(); await p.locator('h1').waitFor(); await p.waitForTimeout(800); assert.equal(await p.locator('.guide').count(), 0);
  // Again, from Settings.
  await p.goto(`${s.site}/settings`); await p.getByRole('link', { name: /Take the tour/ }).click(); await p.locator('.guide.on').waitFor(); assert.equal(await words(p), 'Start here'); assert.ok(!p.url().includes('?tour'));
  // Back on the phone closes it, and so does Escape.
  await p.goBack(); await p.locator('.guide').waitFor({ state: 'detached' }); await p.goto(`${s.site}/today?tour`); await p.locator('.guide.on').waitFor(); await p.keyboard.press('Escape'); await p.locator('.guide').waitFor({ state: 'detached' });
  // Large letters, for someone who can't see well.
  await p.goto(`${s.site}/today?tour`); await p.addStyleTag({ content: 'html { font-size: 130% } .bubble > p { font-size: 22px !important } .bubble h2 { font-size: 27px !important }' }); await words(p); await walk(p, 'large');
});

test('no page made an error', () => assert.deepEqual(errors, []));
void path;
