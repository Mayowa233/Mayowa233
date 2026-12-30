import { useEffect, useLayoutEffect, useState } from 'preact/hooks';
import { Agree, Enter, Join, LogIn as LogInForm, Up, useBad } from '../account';
import { useBusy, type Who } from '../api';
import { drawing, kinds, wear, type Side } from '../art';
import { HoursFields, hoursWrong } from '../hours';
import { keep, kept } from '../draft';
import { go } from '../router';
import { phoneApp } from '../google';
import { isSide, live, openShop, redraw, refresh } from '../store';
import { Field, Ic, Pick, Sheet, ShopFront } from '../ui';
import { phoneOk, phoneText, phoneWrong, sellerTerms } from '../words';

/** Someone is in. If they have a shop already, fetch it. */
async function welcome(w: Who) {
  live.who = w;
  if (w.shop) { await refresh(); go('/today', { replace: true, force: true }); } else { redraw(); go(`/signup${location.search}`, { replace: true, force: true }); }
}

const sides: [Side, string, string][] = [['market', 'Marketplace', 'Sell clothes, shoes, gadgets, things for the home and more'], ['food', 'Food', 'Cook meals, snacks and drinks to order']];
/** The first thing we ask: which side of the app they'll be on. */
const Sides = ({ query }: { query: URLSearchParams }) => (
  <main class="choose">
    <Up />
    <div>
      <h1>What are you opening?</h1>
      <ul>{sides.map(([side, name, say]) => {
        const to = new URLSearchParams(query);
        to.set('side', side);
        return <li key={side}><a class={side} href={`/signup?${to}`}><img src={drawing[side]} alt="" width="1200" height="750" /><span><b>{name}</b><small>{say}</small></span><Ic name="right" size={26} /></a></li>;
      })}</ul>
      {live.who ? <p class="other"><button type="button" class="link" onClick={() => live.logOut()}>Use a different account</button></p> : <p class="other">Have a shop already? <a href="/login">Log in</a></p>}
    </div>
  </main>
);

export function SignUp() {
  // Someone with a shop can open one on the other side too, with the same account.
  const query = new URLSearchParams(location.search), said = query.get('side'), side = isSide(said) ? said : null, food = side === 'food', list = kinds[side ?? 'market'], mine = live.value?.shop;
  // Google doesn't tell us their number, so it's asked for here.
  const [f, setF] = useState(() => kept('shop', { name: (query.get('shop') ?? '').slice(0, 24), kind: '', area: mine?.area ?? '', phone: '', hours: mine?.hours ?? { days: '', on: [1, 2, 3, 4, 5, 6], opens: '9 am', closes: '6 pm', set: true } })), noPhone = !!live.who && !live.who.user.phone, kind = list.includes(f.kind) ? f.kind : '';
  const [coding, setCoding] = useState(false), [bad, check, clear, setBad] = useBad(), [busy, run] = useBusy(setBad), [reading, setReading] = useState(false);
  // Kept as they choose it, not a moment later: the phone may close the page right after.
  const put = (more: Partial<typeof f>) => setF((o) => { const n = { ...o, ...more }; if (n.kind || n.area) keep('shop', n); return n; });
  const set = (k: 'name' | 'kind' | 'area' | 'phone') => (v: string) => { put({ [k]: v }); clear(k); };
  const step = live.who ? 2 : coding ? 1 : 0;
  useEffect(() => scrollTo(0, 0), [step, side]);
  useLayoutEffect(() => { wear(side ?? 'market'); }, [side]);
  if (!side) return <Sides query={query} />;
  const other = new URLSearchParams(query);
  other.delete('side');
  return (
    <Enter scene={<ShopFront name={f.name} side={side} />} steps={mine ? undefined : ['You', 'Your email', food ? 'Your kitchen' : 'Your shop']} at={step}>
      {step < 2 ? <Join title={food ? 'Open a kitchen in Food' : 'Open a shop in the Marketplace'} lead={<a class="link" href={`/signup?${other}`}>{food ? 'Open a shop in the Marketplace instead' : 'Open a kitchen in Food instead'}</a>} login="/login" onStep={setCoding} onWho={welcome} /> : (
        <form class="form" noValidate onSubmit={(e) => {
          e.preventDefault();
          if (check({ name: f.name.trim().length < 2 && `Enter your ${food ? 'kitchen' : 'shop'}’s name`, kind: !kind && 'Choose the closest one', area: f.area.trim().length < 3 && 'Tell buyers where to find you', ...hoursWrong(f.hours, food), phone: noPhone && !phoneOk(f.phone) && phoneWrong })) setReading(true);
        }}>
          <h1>Set up your {food ? 'kitchen' : 'shop'}</h1>
          {!mine && <p class="lead">It opens in {food ? 'Food' : 'the Marketplace'}. <a class="link" href={`/signup?${other}`}>Change</a></p>}
          <Field label={food ? 'Kitchen name' : 'Shop name'} maxLength={24} value={f.name} onInput={(e) => set('name')(e.currentTarget.value)} error={bad.name} hint="This is what buyers see." />
          <Pick label={food ? 'What do you mostly cook?' : 'What do you mostly sell?'} name="kind" options={list} value={kind} onPick={set('kind')} error={bad.kind} />
          <Field label={food ? 'Where is your kitchen?' : 'Where is your shop?'} value={f.area} onInput={(e) => set('area')(e.currentTarget.value)} error={bad.area} hint="A road and something near it, like “Main market road, beside the pharmacy”." />
          <HoursFields value={f.hours} food={food} onChange={(hours) => { put({ hours }); clear('days'); clear('hours'); }} bad={bad} />
          {noPhone && <Field label="Your phone number" type="tel" autocomplete="tel" value={f.phone} onInput={(e) => set('phone')(e.currentTarget.value)} onBlur={() => phoneOk(f.phone) && set('phone')(phoneText(f.phone))} error={bad.phone} hint="Bikers call you on this." />}
          <button class="btn" disabled={busy}>{busy ? 'Opening…' : food ? 'Open my kitchen' : 'Open my shop'}</button>
          <p class="other">{mine ? <a class="link" href="/today" data-back>Not now</a> : <button type="button" class="link" onClick={() => live.logOut()}>Use a different account</button>}</p>
          {reading && (
            <Sheet title="Selling on Malete" onClose={() => setReading(false)}>
              <ShortTerms food={food} />
              <div class="agreeing">
                <button type="button" class="btn" disabled={busy} onClick={() => run(async () => { await openShop({ ...f, ...f.hours, side }); keep('shop', null); opened(side); }).then((ok) => { if (!ok) setReading(false); })}>{busy ? 'Opening…' : 'I agree'}</button>
                <a class="btn soft" href="/terms" target="_blank" rel="noopener">Read the full terms</a>
              </div>
            </Sheet>
          )}
        </form>
      )}
    </Enter>
  );
}

/** The parts of the terms that matter most, short enough to be read. */
const ShortTerms = ({ food }: { food: boolean }) => <ul class="short">{sellerTerms(food).map(([icon, t]) => <li key={t}><Ic name={icon} size={22} />{t}</li>)}</ul>;
/** The app has a shop's pages of its own, so it goes on there. */
const opened = (side: Side) => { if (phoneApp) location.href = `malete://today?side=${side}`; else go('/today', { replace: true, force: true }); };

export const Terms = () => (
  <Enter scene={<ShopFront name="How we work" />}>
    <Agree title="Selling on Malete" onYes={() => live.post('agree')} onOut={() => live.logOut()}><ShortTerms food={live.value?.shop.side === 'food'} /></Agree>
  </Enter>
);

export const LogIn = () => (
  <Enter scene={<ShopFront name="Welcome back" />}>
    <LogInForm title="Log in to your shop" onWho={welcome}><p class="other">New here? <a href="/signup">Open a shop</a></p></LogInForm>
  </Enter>
);
