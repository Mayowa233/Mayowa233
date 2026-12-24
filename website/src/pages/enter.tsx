import { useEffect, useState } from 'preact/hooks';
import { Agree, Enter, Join, LogIn as LogInForm, useBad } from '../account';
import { useBusy, type Who } from '../api';
import { kinds } from '../art';
import { go } from '../router';
import { live, openShop, redraw, refresh } from '../store';
import { Field, Pick, ShopFront } from '../ui';

/** Someone is in. If they have a shop already, fetch it. */
async function welcome(w: Who) {
  live.who = w;
  if (w.shop) { await refresh(); go('/today', { replace: true, force: true }); } else { redraw(); go(`/signup${location.search}`, { replace: true, force: true }); }
}

export function SignUp() {
  const asked = new URLSearchParams(location.search), kind = asked.get('kind') ?? '';
  const [f, setF] = useState({ name: (asked.get('shop') ?? '').slice(0, 24), kind: kinds.includes(kind) ? kind : 'Clothes', area: '' });
  const [coding, setCoding] = useState(false), [bad, check, clear, setBad] = useBad(), [busy, run] = useBusy(setBad);
  const set = (k: keyof typeof f) => (v: string) => { setF((o) => ({ ...o, [k]: v })); clear(k); };
  const step = live.who ? 2 : coding ? 1 : 0;
  useEffect(() => scrollTo(0, 0), [step]);
  return (
    <Enter scene={<ShopFront name={f.name} kind={f.kind} open={step === 2} />} steps={['You', 'Your email', 'Your shop']} at={step}>
      {step < 2 ? <Join title="Create your seller account" login="/login" onStep={setCoding} onWho={welcome} /> : (
        <form class="form" noValidate onSubmit={(e) => {
          e.preventDefault();
          if (check({ name: f.name.trim().length < 2 && 'Enter your shop’s name', area: f.area.trim().length < 3 && 'Tell buyers where to find you' })) run(async () => { await openShop(f); go('/today', { replace: true }); });
        }}>
          <h1>Set up your shop</h1>
          <Field label="Shop name" maxLength={24} value={f.name} onInput={(e) => set('name')(e.currentTarget.value)} error={bad.name} hint="This is what buyers see." />
          <Pick label="What do you mostly sell?" name="kind" options={kinds} value={f.kind} onPick={set('kind')} />
          <Field label="Where is your shop?" value={f.area} onInput={(e) => set('area')(e.currentTarget.value)} error={bad.area} hint="A road and something near it, like “Main market road, beside the pharmacy”." />
          <button class="btn" disabled={busy}>{busy ? 'Opening…' : 'Open my shop'}</button>
          <p class="other"><button type="button" class="link" onClick={() => live.logOut()}>Use a different account</button></p>
        </form>
      )}
    </Enter>
  );
}

export const Terms = () => (
  <Enter scene={<ShopFront name="How we work" kind="Bags" open />}>
    <Agree onYes={() => live.post('agree')} onOut={() => live.logOut()} points={[
      'You set your price and get all of it. We add 12% on top, and that’s our fee.', 'Film each order within 24 hours of payment. After that we cancel it and return the money.', 'Send exactly what you listed. If it’s wrong or damaged, you pay for the trip back.',
      'We send your money 2 days after the buyer has the item, unless they report a problem.', 'If an item is too big for a bike, you and the buyer agree on delivery in your chat.', 'Take payment only in the app.']} />
  </Enter>
);

export const LogIn = () => (
  <Enter scene={<ShopFront name="Welcome back" kind="Bags" open />}>
    <LogInForm title="Log in to your shop" onWho={welcome}><p class="other">New here? <a href="/signup">Open a shop</a></p></LogInForm>
  </Enter>
);
