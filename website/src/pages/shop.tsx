import { useState } from 'preact/hooks';
import { NewPassword } from '../account';
import { Alerts, forgetPhone } from '../alerts';
import { useBusy, type Bad } from '../api';
import { kinds, type Side } from '../art';
import { useDraft } from '../draft';
import { go } from '../router';
import { DrawingButton, PictureButton } from '../picture';
import { askBadge, count, isFood, live, lower, naira, now, owed, phoneOk, saveAccount, saveShop, toast, withdrawBadge } from '../store';
import { Badge, Empty, Field, Head, Ic, Paper, Pick, ShopFront, Switch, Thumb, toFirstError } from '../ui';
import { Week } from './today';

const early = ['5 am', '6 am'], hours = ['7 am', '8 am', '9 am', '10 am', '11 am', '12 pm', '1 pm', '2 pm', '3 pm', '4 pm', '5 pm', '6 pm', '7 pm', '8 pm', '9 pm', '10 pm', '11 pm'];
const Choose = ({ options, value, onPick, ...p }: { options: string[]; value: string; onPick: (v: string) => void; id: string }) => <select class="input" value={value} onChange={(e) => onPick(e.currentTarget.value)} {...p}>{options.map((o) => <option key={o}>{o}</option>)}</select>;

export function MyShop() {
  // The picture is saved on its own, straight away.
  const { d, set, changed, saved } = useDraft({ ...now().shop, photo: '', hours: { ...now().shop.hours } });
  const { items, shop } = now(), food = d.side === 'food', what = food ? 'kitchen' : 'shop', times = food ? [...early, ...hours] : hours;
  const [bad, setBad] = useState<Bad>({}), v = now().check.stage, [busy, run] = useBusy((b) => { setBad(b); toFirstError(); });
  const save = (e: Event) => {
    e.preventDefault();
    const b: Bad = {};
    if (d.name.trim().length < 2) b.name = `Enter your ${what}’s name`;
    if (d.area.trim().length < 3) b.area = 'Tell buyers where to find you';
    if (times.indexOf(d.hours.closes) <= times.indexOf(d.hours.opens)) b.hours = 'Closing time has to be after opening time';
    setBad(b);
    if (Object.keys(b).length) return toFirstError();
    run(async () => { await saveShop(d); saved(); toast('Saved'); });
  };
  return (
    <>
      <Head title={isFood() ? 'My kitchen' : 'My shop'}><a class="btn soft small" href="/settings"><Ic name="gear" size={20} />Settings</a></Head>
      <div class="page edit">
        <form noValidate onSubmit={save}>
          <section class="mypicture"><ShopFront name={d.name} side={d.side} photo={shop.photo} badge={v === 3} /><p>{shop.photo ? 'This is the picture buyers see first.' : 'We drew this one for you. A photo of your own place tells buyers more.'}</p><div><PictureButton /><DrawingButton /></div></section>
          <a class="row boxed" href="/verify">{v === 3 ? <Badge size={34} /> : <span class="blob"><Ic name="shield" /></span>}<span><b>{['Get the verified badge', 'We’re reading your details', 'Your visit is booked', 'You’re verified'][v]}</b><small>{['Show buyers someone has seen your shop', 'We’ll email you when we’re done', `${now().check.day}, ${lower(now().check.time)}`, 'Buyers see the badge beside your name'][v]}</small></span><Ic name="right" size={20} /></a>
          {!items.length && <Pick label="Where are you in the app?" name="side" options={['Marketplace', 'Food']} value={food ? 'Food' : 'Marketplace'} onPick={(p) => { const side: Side = p === 'Food' ? 'food' : 'market'; set({ side, kind: kinds[side].includes(d.kind) ? d.kind : kinds[side][0] }); }} />}
          <Field label={food ? 'Kitchen name' : 'Shop name'} maxLength={24} value={d.name} onInput={(e) => set({ name: e.currentTarget.value })} error={bad.name} hint={v === 3 ? 'If you change it, we’ll need to check your badge again.' : undefined} />
          <Pick label={food ? 'What do you mostly cook?' : 'What do you mostly sell?'} name="kind" options={kinds[d.side]} value={d.kind} onPick={(kind) => set({ kind })} />
          <Field label="Where is it?" value={d.area} onInput={(e) => set({ area: e.currentTarget.value })} error={bad.area} />
          <Field label={`About your ${what}`} optional hint={food ? 'What you cook, and why people come back.' : 'What you sell, and why people come back.'}>{(p) => <textarea class="input" rows={4} maxLength={300} value={d.about} onInput={(e) => set({ about: e.currentTarget.value })} {...p} />}</Field>
          <Field label="Days you open">{(p) => <Choose options={['Every day', 'Monday to Saturday', 'Monday to Friday']} value={d.hours.days} onPick={(days) => set({ hours: { ...d.hours, days } })} {...p} />}</Field>
          <div class="pair">
            <Field label="Opens">{(p) => <Choose options={times} value={d.hours.opens} onPick={(opens) => set({ hours: { ...d.hours, opens } })} {...p} />}</Field>
            <Field label="Closes" error={bad.hours}>{(p) => <Choose options={times} value={d.hours.closes} onPick={(closes) => set({ hours: { ...d.hours, closes } })} {...p} />}</Field>
          </div>
          <Switch on={d.pickup} label={`Buyers can collect from my ${what}`} onChange={(pickup) => set({ pickup })}>Turn it off to only send items with a driver</Switch>
          <div class="savebar"><button class="btn" disabled={!changed || busy}>Save changes</button></div>
        </form>
        <aside class="asbuyer"><h2>How buyers will see it</h2><div class="sees"><ShopFront name={d.name} side={d.side} photo={shop.photo} badge={v === 3} /><b class="named">{d.name || `Your ${what}`}{v === 3 && <Badge />}</b><span>{d.area}</span><span>{d.hours.days}, {d.hours.opens} to {d.hours.closes}</span>{d.about && <p>{d.about}</p>}</div></aside>
      </div>
    </>
  );
}

const nextDays = () => Array.from({ length: 12 }, (_, i) => new Date(Date.now() + (i + 2) * 864e5)).filter((d) => d.getDay() !== 0 && !['25/12', '26/12', '01/01'].includes(d.toLocaleDateString('en-GB', { day: '2-digit', month: '2-digit' }))).slice(0, 5).map((d) => d.toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' }));
const ids = ['National ID (NIN)', 'Voter’s card', 'Driver’s licence', 'International passport'];
export function Verify() {
  const c = now().check, { shop } = now();
  const [d, setD] = useState({ id: c.id, address: c.address || shop.area, landmark: c.landmark, day: '', time: c.time, front: '', inside: '', paper: '', cac: '' });
  const [bad, setBad] = useState<Bad>({}), [days] = useState(nextDays), [busy, run] = useBusy((b) => { setBad(b); toFirstError(); });
  const set = (k: keyof typeof d, err: string = k) => (v: string) => { setD((o) => ({ ...o, [k]: v })); setBad(({ [err]: _, ...r }) => r); };
  const steps = [['Details sent', 'We read them and look at your photos.'], ['Visit booked', c.stage ? `${c.day}, ${lower(c.time)}, at your shop: ${c.address}. They’ll call before they arrive.` : ''], ['Badge on your shop', 'It shows beside your name everywhere in the app.']];
  if (c.stage) return (
    <>
      <Head title="Verified badge" back="/shop" />
      <div class="page narrow">
        <div class="tall"><ShopFront name={shop.name} side={shop.side} photo={shop.photo} badge={c.stage === 3}>{c.stage === 2 && <span class="visitor"><Ic name="pin" size={30} /></span>}</ShopFront></div>
        <h2 class="big">{['', 'We’re reading your details', `We’re visiting on ${c.day}`, `${shop.name} is verified`][c.stage]}</h2>
        {c.stage === 3 ? <p class="lead">We’ve seen your shop and it matches what you sent. Buyers now see the badge beside your name.</p> : <ol class="path">{steps.map(([t, s], i) => <li key={t} class={c.stage > i ? 'on' : ''} aria-current={c.stage === i + 1 ? 'step' : undefined}><b>{t}</b><p>{s}</p></li>)}</ol>}
        {c.stage < 3 && <button class="link" disabled={busy} onClick={() => run(async () => { await withdrawBadge(); toast('Request withdrawn'); })}>Withdraw my request</button>}
        {c.stage === 3 && <a class="btn" href="/today">Back to Today</a>}
      </div>
    </>
  );
  const send = (e: Event) => {
    e.preventDefault();
    const b = Object.fromEntries(Object.entries({
      front: !d.front && 'Add a photo of the front', inside: !d.inside && 'Add a photo of the inside', idKind: !d.id && 'Choose the ID you’re sending', paper: !d.paper && 'Add a photo of your ID',
      address: d.address.trim().length < 6 && 'Enter the full address', day: !d.day && 'Choose a day', time: !d.time && 'Choose a time',
    }).filter(([, v]) => v)) as Bad;
    setBad(b);
    if (Object.keys(b).length) return toFirstError();
    run(async () => { await askBadge(d); scrollTo(0, 0); toast('Sent. We’ll email you when we’ve read it.'); });
  };
  return (
    <>
      <Head title="Get verified" back="/shop" />
      <form class="page edit" noValidate onSubmit={send}>
        <div>
          {c.note && <div class="fix"><Ic name="pen" /><div><b>From the Malete team</b><p>{c.note}</p></div></div>}
          <p class="lead">Send us a few details, then choose a day for us to visit. If your shop matches, you get the badge.</p>
          <h2>Your shop</h2>
          <Paper label="The front of your shop" hint="Show the sign and the door" kind="private" value={d.front} onValue={set('front')} error={bad.front} />
          <Paper label="Inside your shop" hint="Show the shelves and what you sell" kind="private" value={d.inside} onValue={set('inside')} error={bad.inside} />
          <h2>You</h2>
          <Pick label="Which ID are you sending?" name="id" options={ids} value={d.id} onPick={set('id', 'idKind')} error={bad.idKind} />
          <Paper label="Your ID" hint="All four corners, easy to read" icon="cardi" kind="private" value={d.paper} onValue={set('paper')} error={bad.paper} />
          <Paper label="Business papers" hint="Your CAC certificate. Skip this if you don’t have one." icon="doc" kind="private" value={d.cac} onValue={set('cac')} />
          <h2>The visit</h2>
          <Field label="Shop address" value={d.address} onInput={(e) => set('address')(e.currentTarget.value)} error={bad.address} />
          <Field label="Nearest landmark" optional value={d.landmark} onInput={(e) => set('landmark')(e.currentTarget.value)} hint="A gate, mosque, church or bank helps us find you." />
          <Pick label="Which day suits you?" name="day" options={days} value={d.day} onPick={set('day')} error={bad.day} />
          <Pick label="What time?" name="time" options={['Morning', 'Afternoon']} value={d.time} onPick={set('time')} error={bad.time} />
          <div class="savebar"><p>Only the Malete team sees your ID.</p><button class="btn" disabled={busy}>Send for checking</button></div>
        </div>
        <aside class="asbuyer"><h2>What you get</h2><div class="sees"><ShopFront name={shop.name} side={shop.side} photo={shop.photo} badge /><b class="named">{shop.name}<Badge /></b><p>The badge tells buyers that someone from Malete Marketplace has been to your shop.</p></div></aside>
      </form>
    </>
  );
}

export function Sales() {
  const { days, orders, bank } = now(), sum = days.reduce((a, b) => a + b, 0), money = owed();
  const paid = orders.filter((o) => o.stage === 3 && !o.cancelled && !o.test).flatMap((o) => o.lines);
  const top = Object.values(paid.reduce<Record<string, { name: string; photo: string; n: number; money: number }>>((m, l) => { const x = (m[l.item] ??= { name: l.name, photo: l.photo, n: 0, money: 0 }); x.n += l.qty; x.money += l.qty * l.gets; return m; }, {})).sort((a, b) => b.money - a.money);
  return (
    <>
      <Head title="Sales" />
      <div class="page">
        {!sum && !top.length ? <Empty title="No sales yet" icon="sales" action={<a class="btn" href="/items">{isFood() ? 'See your menu' : 'See your items'}</a>}>Once an order reaches its buyer, you’ll see what it earned here.</Empty> : (
          <>
            <section class="earned"><div><h2>{naira(sum)}</h2><p>sold in the last 7 days</p></div><Week days={days} /></section>
            <div class="two">
              <section><h2>What’s selling</h2><ol class="best">{top.map((t) => <li key={t.name}><Thumb src={t.photo} size={56} /><span><b>{t.name}</b><i style={{ width: `${(t.money / top[0].money) * 100}%` }} /></span><span class="qty"><b>{naira(t.money)}</b>{count(t.n, 'sold', 'sold')}</span></li>)}</ol></section>
              <section><h2>Your money</h2>
                <dl class="facts">{([['On its way to you', money.ready], ['Waiting 2 days after delivery', money.waiting], ['Held while we sort out a problem', money.held], ['Taken off for returns', money.trips]] as [string, number][]).filter(([, n], i) => n > 0 || i === 1).map(([k, n]) => <div key={k}><dt>{k}</dt><dd>{naira(n)}</dd></div>)}</dl>
                {bank ? <p class="lead">We send it to {bank.bank}, account ending {bank.number.slice(-4)}.</p> : <p class="lead">Tell us which bank account to send it to.</p>}<a class="btn soft" href="/settings">{bank ? 'Change account' : 'Add your bank account'}</a></section>
            </div>
          </>
        )}
      </div>
    </>
  );
}

export function Settings() {
  const { user, bank } = now();
  const { d, set, changed, saved } = useDraft({ name: user.name, phone: user.phone, bank: bank?.bank ?? '', number: bank?.number ?? '', holder: bank?.name ?? '' });
  const [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy((b) => { setBad(b); toFirstError(); });
  const save = (e: Event) => {
    e.preventDefault();
    const b: Bad = {}, any = d.bank || d.number || d.holder;
    if (d.name.trim().length < 2) b.name = 'Enter your full name';
    if (!phoneOk(d.phone)) b.phone = 'Enter an 11-digit number';
    if (any && d.bank.trim().length < 2) b.bank = 'Enter the bank’s name';
    if (any && !/^\d{10}$/.test(d.number.replace(/\s/g, ''))) b.number = 'An account number has 10 digits';
    if (any && d.holder.trim().length < 2) b.holder = 'Enter the name on the account';
    setBad(b);
    if (Object.keys(b).length) return toFirstError();
    run(async () => { await saveAccount(d); saved(); toast('Settings saved'); });
  };
  return (
    <>
      <Head title="Settings" back="/shop" />
      <div class="page narrow">
        <form noValidate onSubmit={save}>
          <h2>You</h2>
          <Field label="Full name" autocomplete="name" value={d.name} onInput={(e) => set({ name: e.currentTarget.value })} error={bad.name} />
          <Field label="Phone number" type="tel" autocomplete="tel" value={d.phone} onInput={(e) => set({ phone: e.currentTarget.value })} error={bad.phone} hint="Drivers and the Malete team call you on this." />
          <p class="hint mail">We email you at <b>{user.email}</b> about orders and checks.</p>
          <h2>Where we send your money</h2>
          <Field label="Bank" value={d.bank} onInput={(e) => set({ bank: e.currentTarget.value })} error={bad.bank} />
          <Field label="Account number" inputMode="numeric" maxLength={12} autocomplete="off" value={d.number} onInput={(e) => set({ number: e.currentTarget.value })} error={bad.number} />
          <Field label="Name on the account" value={d.holder} onInput={(e) => set({ holder: e.currentTarget.value })} error={bad.holder} hint="It should match your name or your shop’s name." />
          <div class="savebar"><button class="btn" disabled={!changed || busy}>Save changes</button></div>
        </form>
        <Alerts title="Alerts on this phone" url="/today">Your phone tells you when someone orders, even when this page is closed.</Alerts>
        <NewPassword />
        <p class="legal"><a href="/terms" target="_blank" rel="noopener">Terms</a><a href="/privacy" target="_blank" rel="noopener">Privacy</a></p>
        <button class="link red" disabled={busy} onClick={() => run(async () => { await forgetPhone(); await live.logOut(); go('/login', { force: true }); })}><Ic name="out" size={20} />Log out</button>
      </div>
    </>
  );
}
