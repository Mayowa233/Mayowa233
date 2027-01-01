/** A shop, a kitchen, a biker, someone new and the Malete team, with orders at every step, for the tests that look at every page. */
const fs = require('node:fs'), path = require('node:path');
const { mp4, person, png, serve } = require('./serve.cjs');

const root = path.join(__dirname, '../dist'), img = (n) => path.join(root, 'img', `${n}.webp`), pw = 'plenty good words';
exports.world = async (port) => {
  const s = await serve(root, port), pages = [];
  const sign = async (name, email, phone) => {
    const u = person(s.site), n = s.mail().length;
    await u.post('signup', { name, email, phone, password: pw, agree: true });
    await u.post('signup/code', { email, code: (await s.mailTo(email, 'is your Malete', n)).subject.replace(/\D/g, '') });
    return u;
  };
  const boss = person(s.site);
  await boss.post('team/join', { key: 'first-key', name: 'Oluwadamilare Ogunbanjo', email: 'team@example.com', phone: '08030000020', password: pw });
  const [seller, driver, fresh] = [await sign('Folashade Adeyemi-Ogunleye', 'folashade.adeyemi@example.com', '08030000010'), await sign('Ada Musa', 'ada@example.com', '08030000040'), await sign('Bayo Sule', 'bayo@example.com', '08030000050')];
  await seller.post('seller/shop', { agree: true, name: 'Folashade Fashion House', kind: 'Clothes', area: 'Second gate, beside the University of Ilorin school gate' });
  const photo = async (n) => (await seller.photo('photo', fs.readFileSync(img(n)))).url;
  const add = async (n, name, price, more = {}) => { await seller.post('seller/item', { name, kind: 'Clothes', about: 'Soft and warm. It has been washed once, and there are no holes or stains anywhere on it.', used: false, large: false, sealed: false, price, was: 0, photos: [await photo(n)], stock: [{ label: '40', left: 3 }, { label: '41', left: 0 }], ...more }); return (await boss.get('team/state')).state.items.find((i) => i.name === name); };
  const items = [];
  for (const x of [['hood-o', 'Orange pullover hoodie with a front pocket', 9500], ['mug', 'White mug', 2500, { stock: [{ label: '', left: 5 }] }], ['runner', 'Leather three-seat sofa', 1250000, { large: true, used: true, stock: [{ label: '', left: 1 }] }]]) items.push(await add(...x));
  for (const i of items) await boss.post('team/item', { id: i.id, sent: i.sent, do: 'approve' });
  const bad = await add('redtee', 'Red tee', 4000); await boss.post('team/item', { id: bad.id, sent: bad.sent, do: 'fix', note: 'The photos are too dark. Take them outside in the daytime.' });
  await add('navy', 'Navy blue canvas shoes', 12000);
  const f = async (who, k) => (await who.photo(k, png(300, 300))).url;
  const apply = async (who) => who.post('driver/apply', { agree: true, vehicle: 'Motorbike', plate: 'abc 123', area: 'Malete', idKind: 'National ID (NIN)', backer: 'Sola Ade', backerPhone: '08030000099', face: await f(who, 'photo'), paper: await f(who, 'private'), licence: await f(who, 'private'), ride: await f(who, 'private') });
  await apply(driver);
  await boss.post('team/driver', { id: (await boss.get('team/state')).state.drivers[0].id, do: 'approve' });
  await driver.post('driver/duty', { on: true });
  const made = async (item, way) => { await boss.post('team/test-order', { item: item.id, way }); return (await boss.get('team/state')).state.orders[0]; };
  const film = async (o) => { const v = await seller.video(mp4()), r = await seller.post('seller/order/film', { id: o.id, video: v.url }); return r.error ? r : seller.post('seller/order/accept', { id: o.id }); };
  const orders = {};
  for (const [k, item, way] of [['done', items[0], 'delivery'], ['mine', items[0], 'delivery'], ['free', items[1], 'delivery'], ['pickup', items[1], 'pickup'], ['large', items[2], 'seller'], ['new', items[0], 'delivery']]) orders[k] = await made(item, way);
  for (const k of ['done', 'mine', 'free', 'pickup']) { const r = await film(orders[k]); if (r.error) console.log(k, r.error); }
  for (const k of ['done', 'mine']) await driver.post('driver/take', { id: orders[k].id });
  await driver.post('driver/collect', { id: orders.done.id });
  await driver.post('driver/done', { id: orders.done.id, code: orders.done.code });
  const cook = await sign('Bisi Alade', 'bisi@example.com', '08030000060');
  await cook.post('seller/shop', { agree: true, name: 'Mama Bisi’s Home Kitchen', side: 'food', kind: 'Rice', area: 'Second gate, beside the school' });
  await cook.post('seller/item', { name: 'Jollof rice and chicken', kind: 'Rice', about: 'A big plate of smoky jollof rice with a piece of fried chicken.', price: 2500, was: 0, photos: [(await cook.photo('photo', png(400, 300))).url], stock: [{ label: '', left: 12 }] });
  const dish = (await boss.get('team/state')).state.items.find((i) => i.side === 'food'); await boss.post('team/item', { id: dish.id, sent: dish.sent, do: 'approve' });
  const meal = await made(dish, 'delivery');
  const chats = (await seller.get('seller/state')).state.chats, st = (await boss.get('team/state')).state;
  await seller.post('help/send', { text: 'How long does it take before a new item shows up?' }); const help = (await boss.get('team/help')).asks[0].id; await boss.post('team/help', { id: help, text: 'Usually the same day.' });
  if (process.env.SEE) console.log(JSON.stringify({ orders: st.orders.map((o) => [o.id, o.ref, o.stage, o.way]), chats: chats.map((c) => c.id) }));
  pages.push(
    [null, ['/', '/terms', '/biker-terms', '/privacy', '/signup', '/login', '/drive', '/drive/join', '/drive/login', '/vis-ghf1', '/signup?side=food']],
    [seller, ['/today', '/orders', ...['done', 'free', 'pickup', 'large', 'new'].map((k) => `/orders/${orders[k].ref ?? orders[k].id}`), '/items', '/items/new', `/items/${items[0].id}`, `/items/${bad.id}`, '/messages', ...chats.slice(0, 1).map((c) => `/messages/${c.id}`), '/sales', '/shop', '/verify', '/settings', '/help', '/delete-account', '/nowhere']],
    [cook, ['/today', '/items', '/items/new', '/shop', '/orders', `/orders/${meal.id}`, '/messages', '/sales', '/settings']],
    [fresh, ['/signup?side=market', '/drive/apply']],
    [driver, ['/drive', '/drive/done', '/drive/me', '/drive/help']],
    [boss, ['/vis-ghf1', '/vis-ghf1/points', '/vis-ghf1/reviews', '/vis-ghf1/help', `/vis-ghf1/help/${help}`, '/vis-ghf1/items', '/vis-ghf1/live', `/vis-ghf1/items/${st.items[0]?.id}`, '/vis-ghf1/shops', `/vis-ghf1/shops/${st.shops[0]?.id}`, '/vis-ghf1/drivers', `/vis-ghf1/drivers/${st.drivers[0]?.id}`, '/vis-ghf1/orders', `/vis-ghf1/orders/${orders.done.id}`, `/vis-ghf1/orders/${orders.new.id}`, '/vis-ghf1/money', '/vis-ghf1/people', `/vis-ghf1/people/${st.team[0].id}`, '/vis-ghf1/emails', '/vis-ghf1/team', '/vis-ghf1/settings', '/vis-ghf1/more', '/vis-ghf1/ai']],
  );
  return { s, pages, boss, seller, driver, fresh, cook };
};
