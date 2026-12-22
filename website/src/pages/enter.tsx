import { useEffect, useLayoutEffect, useRef, useState } from 'preact/hooks';
import { kinds } from '../art';
import { go } from '../router';
import { emptyShop, logIn, openSample, openShop, phoneOk, phoneText, toast } from '../store';
import { Field, Ic, Password, Pick, ShopFront, toFirstError } from '../ui';

const CODE = '482915';
const easy = (pw: string, phone: string) => /^(.)\1+$/.test(pw) || /^(?:password|qwerty|12345678|abcdefgh)\d*$/i.test(pw) || pw.replace(/\D/g, '') === phone.replace(/\D/g, '');

/** Six boxes that behave as one. The sample text message fills them in. */
function Code({ phone, onDone, onBack }: { phone: string; onDone: () => void; onBack: () => void }) {
  const [code, setCode] = useState(''), [wrong, setWrong] = useState(false), [sent, setSent] = useState(false);
  const box = useRef<HTMLInputElement>(null);
  useLayoutEffect(() => box.current?.focus(), []);
  useEffect(() => { const t = setTimeout(() => setSent(true), 1200); return () => clearTimeout(t); }, []);
  const type = (v: string) => {
    let d = v.replace(/\D/g, '');
    if (wrong && d.length > 6) d = d.slice(6);
    d = d.slice(0, 6);
    setCode(d);
    setWrong(d.length === 6 && d !== CODE);
    if (d === CODE) onDone();
  };
  return (
    <div class="form">
      {sent && <button class="sms" onClick={() => type(CODE)}><Ic name="msg" /><span><small>Sample text message</small>482 915 is your Malete Marketplace code. Tap to use it.</span></button>}
      <h1>Enter the code</h1>
      <p class="lead">We texted a 6-digit code to {phone}. <button class="link" onClick={onBack}>Change number</button></p>
      <div class={`field code${wrong ? ' wrong' : ''}`}>
        <label for="code">6-digit code</label>
        <input ref={box} id="code" inputMode="numeric" autocomplete="one-time-code" value={code} aria-invalid={wrong || undefined} onInput={(e) => { type(e.currentTarget.value); }} />
        <span class="boxes" aria-hidden="true">{[0, 1, 2, 3, 4, 5].map((i) => <i class={i === code.length ? 'now' : ''} key={i}>{code[i]}</i>)}</span>
        {wrong && <p class="error" role="alert">That’s not the right code. Check the text message.</p>}
      </div>
    </div>
  );
}

export function SignUp() {
  const asked = new URLSearchParams(location.search), kind = asked.get('kind') ?? '';
  const [step, setStep] = useState<'you' | 'code' | 'shop'>('you');
  const [f, setF] = useState({ name: '', phone: '', pw: '', shop: (asked.get('shop') ?? '').slice(0, 24), kind: kinds.includes(kind) ? kind : 'Clothes', area: '' });
  const [bad, setBad] = useState<Record<string, string>>({});
  const set = (k: keyof typeof f) => (v: string) => { setF((o) => ({ ...o, [k]: v })); setBad(({ [k]: _, ...rest }) => rest); };
  const check = (rules: Record<string, string | false>) => {
    const b = Object.fromEntries(Object.entries(rules).filter(([, v]) => v)) as Record<string, string>;
    setBad(b);
    if (Object.keys(b).length) toFirstError();
    return !Object.keys(b).length;
  };
  useEffect(() => scrollTo(0, 0), [step]);

  return (
    <main class="enter">
      <aside><ShopFront name={f.shop} kind={f.kind} open={step === 'shop'} /><div class="road" /></aside>
      <div class="side">
        <a class="brand" href="/"><img src="/logo.svg" alt="" width="36" height="36" />Malete Marketplace</a>
        <ol class="where" aria-label="Steps">{(['you', 'code', 'shop'] as const).map((s, i) => <li key={s} class={['you', 'code', 'shop'].indexOf(step) >= i ? 'on' : ''} aria-current={step === s ? 'step' : undefined}>{['You', 'Your number', 'Your shop'][i]}</li>)}</ol>
        {step === 'you' && (
          <form class="form" noValidate onSubmit={(e) => {
            e.preventDefault();
            if (check({
              name: f.name.trim().length < 2 && 'Enter your full name',
              phone: !phoneOk(f.phone) && 'Enter an 11-digit number that starts with 070, 080, 081, 090 or 091',
              pw: !f.pw ? 'Choose a password' : f.pw.length < 8 ? 'Make it at least 8 characters' : easy(f.pw, f.phone) && 'That’s easy to guess. Try a few words together.',
            })) setStep('code');
          }}>
            <h1>Create your seller account</h1>
            <Field label="Full name" autocomplete="name" value={f.name} onInput={(e) => set('name')(e.currentTarget.value)} error={bad.name} />
            <Field label="Phone number" type="tel" autocomplete="tel" value={f.phone} onInput={(e) => set('phone')(e.currentTarget.value)} onBlur={() => phoneOk(f.phone) && set('phone')(phoneText(f.phone))} error={bad.phone} hint="We’ll text you a code to check it’s yours." />
            <Password label="Choose a password" auto="new-password" value={f.pw} onInput={set('pw')} error={bad.pw} hint="At least 8 characters. A few words together are easy to remember." />
            <button class="btn">Continue</button>
            <p class="other">Have a shop already? <a href="/login">Log in</a></p>
          </form>
        )}
        {step === 'code' && <Code phone={phoneText(f.phone)} onBack={() => setStep('you')} onDone={() => setTimeout(() => setStep('shop'), 350)} />}
        {step === 'shop' && (
          <form class="form" noValidate onSubmit={(e) => {
            e.preventDefault();
            if (!check({ shop: f.shop.trim().length < 2 && 'Enter your shop’s name', area: f.area.trim().length < 3 && 'Tell buyers where to find you' })) return;
            openShop({ name: f.name.trim(), phone: phoneText(f.phone) }, { ...emptyShop(), name: f.shop.trim(), kind: f.kind, area: f.area.trim() });
            go('/today', { replace: true });
            toast(`${f.shop.trim()} is open`);
          }}>
            <h1>Set up your shop</h1>
            <Field label="Shop name" maxLength={24} value={f.shop} onInput={(e) => set('shop')(e.currentTarget.value)} error={bad.shop} hint="This is what buyers see." />
            <Pick label="What do you mostly sell?" name="kind" options={kinds} value={f.kind} onPick={set('kind')} />
            <Field label="Where is your shop?" value={f.area} onInput={(e) => set('area')(e.currentTarget.value)} error={bad.area} hint="A road and something near it, like “Main market road, beside the pharmacy”." />
            <button class="btn">Open my shop</button>
          </form>
        )}
      </div>
    </main>
  );
}

export function LogIn() {
  const [phone, setPhone] = useState(''), [pw, setPw] = useState(''), [bad, setBad] = useState<Record<string, string>>({});
  const [forgot, setForgot] = useState(false);
  const submit = (e: Event) => {
    e.preventDefault();
    const b: Record<string, string> = {};
    if (!phoneOk(phone)) b.phone = 'Enter an 11-digit number';
    if (!pw) b.pw = 'Enter your password';
    setBad(b);
    if (Object.keys(b).length) return toFirstError();
    if (logIn(phone)) go('/today', { replace: true });
    else { setBad({ phone: 'There’s no shop with this number on this phone yet' }); toFirstError(); }
  };
  return (
    <main class="enter">
      <aside><ShopFront name="Welcome back" kind="Bags" open /><div class="road" /></aside>
      <div class="side">
        <a class="brand" href="/"><img src="/logo.svg" alt="" width="36" height="36" />Malete Marketplace</a>
        {forgot ? <Code phone={phoneText(phone)} onBack={() => setForgot(false)} onDone={() => { if (logIn(phone)) go('/today', { replace: true }); else { setForgot(false); setBad({ phone: 'There’s no shop with this number on this phone yet' }); } }} /> : (
          <form class="form" noValidate onSubmit={submit}>
            <h1>Log in to your shop</h1>
            <Field label="Phone number" type="tel" autocomplete="username" value={phone} onInput={(e) => { setPhone(e.currentTarget.value); setBad({}); }} error={bad.phone} />
            <Password label="Password" auto="current-password" value={pw} onInput={(v) => { setPw(v); setBad({}); }} error={bad.pw} />
            <button class="btn">Log in</button>
            <button type="button" class="btn soft" onClick={() => { if (phoneOk(phone)) setForgot(true); else { setBad({ phone: 'Enter your number first, then we can text you a code' }); toFirstError(); } }}>Text me a code instead</button>
            <p class="other">New here? <a href="/signup">Open a shop</a></p>
          </form>
        )}
        <div class="try"><p><b>Just looking?</b> Walk around a sample shop with orders, items and messages in it.</p><button class="btn soft small" onClick={() => { openSample(); go('/today', { replace: true }); }}>Open the sample shop</button></div>
      </div>
    </main>
  );
}
