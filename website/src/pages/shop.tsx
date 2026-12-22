import { useEffect, useRef, useState } from 'preact/hooks';
import { kinds } from '../art';
import { go, setDirty } from '../router';
import { change, count, logOut, naira, phoneOk, phoneText, state, toast, type Check } from '../store';
import { Badge, Empty, Field, Head, Ic, Pick, ShopFront, Switch, Thumb, toFirstError } from '../ui';
import { Week } from './today';

const times = ['7 am', '8 am', '9 am', '10 am', '11 am', '12 pm', '1 pm', '2 pm', '3 pm', '4 pm', '5 pm', '6 pm', '7 pm', '8 pm', '9 pm', '10 pm'];
const Choose = ({ options, value, onPick, ...p }: { options: string[]; value: string; onPick: (v: string) => void; id: string }) => <select class="input" value={value} onChange={(e) => onPick(e.currentTarget.value)} {...p}>{options.map((o) => <option key={o}>{o}</option>)}</select>;

/** A form that remembers whether it was changed. */
function useDraft<T>(start: T) {
  const [d, setD] = useState(start), [first, setFirst] = useState(() => JSON.stringify(start)), now = useRef('');
  now.current = JSON.stringify(d);
  const base = useRef(first);
  base.current = first;
  useEffect(() => { setDirty(() => now.current !== base.current); return () => setDirty(null); }, []);
  return { d, set: (more: Partial<T>) => setD((o) => ({ ...o, ...more })), changed: now.current !== first, saved: () => { base.current = now.current; setFirst(now.current); } };
}

export function MyShop() {
  const { d, set, changed, saved } = useDraft({ ...state.shop, hours: { ...state.shop.hours } });
  const [bad, setBad] = useState<Record<string, string>>({}), v = state.check.stage;
  const save = (e: Event) => {
    e.preventDefault();
    const b: Record<string, string> = {};
    if (d.name.trim().length < 2) b.name = 'Enter your shop’s name';
    if (d.area.trim().length < 3) b.area = 'Tell buyers where to find you';
    if (times.indexOf(d.hours.closes) <= times.indexOf(d.hours.opens)) b.hours = 'Closing time has to be after opening time';
    setBad(b);
    if (Object.keys(b).length) return toFirstError();
    change((s) => { s.shop = { ...d, name: d.name.trim(), area: d.area.trim(), about: d.about.trim(), open: s.shop.open }; });
    saved();
    toast('Shop saved');
  };
  return (
    <>
      <Head title="My shop"><a class="btn soft small" href="/settings"><Ic name="gear" size={20} />Settings</a></Head>
      <div class="page edit">
        <form noValidate onSubmit={save}>
          <a class="row boxed" href="/verify">{v === 3 ? <Badge size={34} /> : <span class="blob"><Ic name="shield" /></span>}<span><b>{['Get the verified badge', 'We’re reading your details', 'Your visit is booked', 'Your shop is verified'][v]}</b><small>{['Show buyers someone has seen your shop', 'We’ll text you when we’re done', `${state.check.day}, ${state.check.time.toLowerCase()}`, 'Buyers see the badge beside your name'][v]}</small></span><Ic name="right" size={20} /></a>
          <Field label="Shop name" maxLength={24} value={d.name} onInput={(e) => set({ name: e.currentTarget.value })} error={bad.name} hint={v === 3 ? 'If you change it, we’ll need to check your badge again.' : undefined} />
          <Pick label="What do you mostly sell?" name="kind" options={kinds} value={d.kind} onPick={(kind) => set({ kind })} />
          <Field label="Where is it?" value={d.area} onInput={(e) => set({ area: e.currentTarget.value })} error={bad.area} />
          <Field label="About your shop" optional hint="What you sell, and why people come back.">{(p) => <textarea class="input" rows={4} maxLength={300} value={d.about} onInput={(e) => set({ about: e.currentTarget.value })} {...p} />}</Field>
          <Field label="Days you open">{(p) => <Choose options={['Every day', 'Monday to Saturday', 'Monday to Friday']} value={d.hours.days} onPick={(days) => set({ hours: { ...d.hours, days } })} {...p} />}</Field>
          <div class="pair">
            <Field label="Opens">{(p) => <Choose options={times} value={d.hours.opens} onPick={(opens) => set({ hours: { ...d.hours, opens } })} {...p} />}</Field>
            <Field label="Closes" error={bad.hours}>{(p) => <Choose options={times} value={d.hours.closes} onPick={(closes) => set({ hours: { ...d.hours, closes } })} {...p} />}</Field>
          </div>
          <Switch on={d.pickup} label="Buyers can collect from my shop" onChange={(pickup) => set({ pickup })}>Turn it off to only send items with a rider</Switch>
          <div class="savebar"><button class="btn" disabled={!changed}>Save changes</button></div>
        </form>
        <aside class="asbuyer"><h2>How buyers will see it</h2><div class="sees"><div class="scene lilac"><ShopFront name={d.name} kind={d.kind} open badge={v === 3} /><div class="road" /></div><b class="named">{d.name || 'Your shop'}{v === 3 && <Badge />}</b><span>{d.area}</span><span>{d.hours.days}, {d.hours.opens} to {d.hours.closes}</span>{d.about && <p>{d.about}</p>}</div></aside>
      </div>
    </>
  );
}

const nextDays = () => Array.from({ length: 12 }, (_, i) => new Date(Date.now() + (i + 2) * 864e5)).filter((d) => d.getDay() !== 0 && !['25/12', '26/12', '01/01'].includes(d.toLocaleDateString('en-GB', { day: '2-digit', month: '2-digit' }))).slice(0, 5).map((d) => d.toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' }));
const ids = ['National ID (NIN)', 'Voter’s card', 'Driver’s licence', 'International passport'];
const papers = [['front', 'The front of your shop', 'Show the sign and the door'], ['inside', 'Inside your shop', 'Show the shelves and what you sell'], ['id', 'Your ID', 'All four corners, easy to read'], ['cac', 'Business papers', 'Your CAC certificate. Skip this if you don’t have one.']] as const;

export function Verify() {
  const c = state.check;
  const [d, setD] = useState<Check>({ ...c, address: c.address || state.shop.area });
  // Photos of an ID are never saved in the browser. Only this page holds them.
  const [files, setFiles] = useState<Record<string, { name: string; url: string }>>({}), [bad, setBad] = useState<Record<string, string>>({}), [days] = useState(nextDays);
  const live = useRef(files);
  live.current = files;
  useEffect(() => () => Object.values(live.current).forEach((f) => URL.revokeObjectURL(f.url)), []);
  const set = (k: keyof Check, v: string) => { setD((o) => ({ ...o, [k]: v })); setBad(({ [k]: _, ...r }) => r); };
  const steps = [['Details sent', 'We read them and look at your photos.'], ['Visit booked', c.stage ? `${c.day}, ${c.time.toLowerCase()}, at your shop: ${c.address}. They’ll call before they arrive.` : ''], ['Badge on your shop', 'It shows beside your name everywhere in the app.']];
  if (c.stage) return (
    <>
      <Head title="Verified badge" back="/shop" />
      <div class="page narrow">
        <div class="scene lilac tall"><ShopFront name={state.shop.name} kind={state.shop.kind} open badge={c.stage === 3} />{c.stage === 2 && <span class="visitor"><Ic name="pin" size={30} /></span>}<div class="road" /></div>
        <h2 class="big">{['', 'We’re reading your details', `We’re visiting on ${c.day}`, `${state.shop.name} is verified`][c.stage]}</h2>
        {c.stage === 3 ? <p class="lead">We’ve seen your shop and it matches what you sent. Buyers now see the badge beside your name.</p> : <ol class="path">{steps.map(([t, s], i) => <li key={t} class={c.stage > i ? 'on' : ''} aria-current={c.stage === i + 1 ? 'step' : undefined}><b>{t}</b><p>{s}</p></li>)}</ol>}
        {c.stage < 3 && <button class="link" onClick={() => { change((s) => { s.check.stage = 0; }); toast('Request withdrawn'); }}>Withdraw my request</button>}
        {c.stage === 3 && <a class="btn" href="/today">Back to your shop</a>}
      </div>
    </>
  );
  const send = (e: Event) => {
    e.preventDefault();
    const b: Record<string, string> = {};
    if (!files.front) b.front = 'Add a photo of the front';
    if (!files.inside) b.inside = 'Add a photo of the inside';
    if (!d.id) b.idKind = 'Choose the ID you’re sending';
    if (!files.id) b.id = 'Add a photo of your ID';
    if (d.address.trim().length < 6) b.address = 'Enter the full address';
    if (!d.day) b.day = 'Choose a day';
    if (!d.time) b.time = 'Choose a time';
    setBad(b);
    if (Object.keys(b).length) return toFirstError();
    change((s) => { s.check = { ...d, address: d.address.trim(), stage: 1, files: Object.keys(files) }; });
    scrollTo(0, 0);
    toast('Sent. We’ll text you when we’ve read it.');
  };
  const Paper = ({ at }: { at: 0 | 1 | 2 | 3 }) => {
    const [k, t, s] = papers[at], f = files[k];
    return (
      <div class={`field paper${bad[k] ? ' wrong' : ''}`}><label>
        <input type="file" accept="image/*" onChange={(e) => { const x = e.currentTarget.files?.[0]; if (!x) return; if (f) URL.revokeObjectURL(f.url); setFiles((o) => ({ ...o, [k]: { name: x.name, url: URL.createObjectURL(x) } })); setBad(({ [k]: _, ...r }) => r); }} />
        <span class="hole">{f ? <img src={f.url} alt="" /> : <Ic name={k === 'id' ? 'cardi' : k === 'cac' ? 'doc' : 'cam'} size={28} />}</span>
        <span><b>{t}</b><small>{f ? f.name : s}</small></span><u>{f ? 'Change' : 'Add'}</u></label>
        {bad[k] && <p class="error" role="alert">{bad[k]}</p>}</div>
    );
  };
  return (
    <>
      <Head title="Get verified" back="/shop" />
      <form class="page edit" noValidate onSubmit={send}>
        <div>
          <p class="lead">Send us a few details, then choose a day for us to visit. If your shop matches, you get the badge.</p>
          <h2>Your shop</h2>{Paper({ at: 0 })}{Paper({ at: 1 })}
          <h2>You</h2>
          <Pick label="Which ID are you sending?" name="id" options={ids} value={d.id} onPick={(v) => { set('id', v); setBad(({ idKind: _, ...r }) => r); }} error={bad.idKind} />
          {Paper({ at: 2 })}{Paper({ at: 3 })}
          <h2>The visit</h2>
          <Field label="Shop address" value={d.address} onInput={(e) => set('address', e.currentTarget.value)} error={bad.address} />
          <Field label="Nearest landmark" optional value={d.landmark} onInput={(e) => set('landmark', e.currentTarget.value)} hint="A gate, mosque, church or bank helps us find you." />
          <Pick label="Which day suits you?" name="day" options={days} value={d.day} onPick={(v) => set('day', v)} error={bad.day} />
          <Pick label="What time?" name="time" options={['Morning', 'Afternoon']} value={d.time} onPick={(v) => set('time', v)} error={bad.time} />
          <div class="savebar"><p>Only the people who check shops see your ID.</p><button class="btn">Send for checking</button></div>
        </div>
        <aside class="asbuyer"><h2>What you get</h2><div class="sees"><div class="scene lilac"><ShopFront name={state.shop.name} kind={state.shop.kind} open badge /><div class="road" /></div><b class="named">{state.shop.name}<Badge /></b><p>The badge tells buyers that someone from Malete Marketplace has been to your shop.</p></div></aside>
      </form>
    </>
  );
}

export function Sales() {
  const { days, orders } = state, sum = days.reduce((a, b) => a + b, 0);
  const paid = orders.filter((o) => !o.cancelled).flatMap((o) => o.lines);
  const top = Object.values(paid.reduce<Record<string, { name: string; photo: string; n: number; money: number }>>((m, l) => { const x = (m[l.item] ??= { name: l.name, photo: l.photo, n: 0, money: 0 }); x.n += l.qty; x.money += l.qty * l.price; return m; }, {})).sort((a, b) => b.money - a.money);
  return (
    <>
      <Head title="Sales" />
      <div class="page">
        {!sum && !top.length ? <Empty title="No sales yet" action={<a class="btn" href="/items">See your items</a>}>Once an order reaches its buyer, you’ll see what it earned here.</Empty> : (
          <>
            <section class="earned"><div><h2>{naira(sum)}</h2><p>sold in the last 7 days</p></div><Week days={days} /></section>
            <div class="two">
              <section><h2>What’s selling</h2><ol class="best">{top.map((t) => <li key={t.name}><Thumb src={t.photo} size={56} /><span><b>{t.name}</b><i style={{ width: `${(t.money / top[0].money) * 100}%` }} /></span><span class="qty"><b>{naira(t.money)}</b>{count(t.n, 'sold', 'sold')}</span></li>)}</ol></section>
              <section><h2>Your money</h2>{state.bank ? <p class="lead">We send it to {state.bank.bank}, account ending {state.bank.number.slice(-4)}.</p> : <p class="lead">Tell us which bank account to send it to.</p>}<a class="btn soft" href="/settings">{state.bank ? 'Change account' : 'Add your bank account'}</a></section>
            </div>
          </>
        )}
      </div>
    </>
  );
}

export function Settings() {
  const { user, bank } = state;
  const { d, set, changed, saved } = useDraft({ name: user!.name, phone: user!.phone, bank: bank?.bank ?? '', number: bank?.number ?? '', holder: bank?.name ?? '' });
  const [bad, setBad] = useState<Record<string, string>>({});
  const save = (e: Event) => {
    e.preventDefault();
    const b: Record<string, string> = {}, any = d.bank || d.number || d.holder;
    if (d.name.trim().length < 2) b.name = 'Enter your full name';
    if (!phoneOk(d.phone)) b.phone = 'Enter an 11-digit number';
    if (any && d.bank.trim().length < 2) b.bank = 'Enter the bank’s name';
    if (any && !/^\d{10}$/.test(d.number.replace(/\s/g, ''))) b.number = 'An account number has 10 digits';
    if (any && d.holder.trim().length < 2) b.holder = 'Enter the name on the account';
    setBad(b);
    if (Object.keys(b).length) return toFirstError();
    change((s) => { s.user = { name: d.name.trim(), phone: phoneText(d.phone) }; s.bank = any ? { bank: d.bank.trim(), number: d.number.replace(/\s/g, ''), name: d.holder.trim() } : null; });
    saved();
    toast('Settings saved');
  };
  return (
    <>
      <Head title="Settings" back="/shop" />
      <div class="page narrow">
        <form noValidate onSubmit={save}>
          <h2>You</h2>
          <Field label="Full name" autocomplete="name" value={d.name} onInput={(e) => set({ name: e.currentTarget.value })} error={bad.name} />
          <Field label="Phone number" type="tel" autocomplete="tel" value={d.phone} onInput={(e) => set({ phone: e.currentTarget.value })} error={bad.phone} hint="We text you here about new orders and checks." />
          <h2>Where we send your money</h2>
          <Field label="Bank" value={d.bank} onInput={(e) => set({ bank: e.currentTarget.value })} error={bad.bank} />
          <Field label="Account number" inputMode="numeric" maxLength={12} autocomplete="off" value={d.number} onInput={(e) => set({ number: e.currentTarget.value })} error={bad.number} />
          <Field label="Name on the account" value={d.holder} onInput={(e) => set({ holder: e.currentTarget.value })} error={bad.holder} hint="It should match your name or your shop’s name." />
          <div class="savebar"><button class="btn" disabled={!changed}>Save changes</button></div>
        </form>
        <button class="link red" onClick={() => { logOut(); go('/login', { force: true }); }}><Ic name="out" size={20} />Log out</button>
      </div>
    </>
  );
}
