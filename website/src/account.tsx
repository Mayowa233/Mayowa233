/** Joining and logging in. Sellers and bikers use the same account, and the team has its own. */
import type { ComponentChildren } from 'preact';
import { useEffect, useLayoutEffect, useRef, useState } from 'preact/hooks';
import { keep, kept } from './draft';
import { door, mailOn, post, useBusy, type Bad, type Problem, type Who } from './api';
import { phoneApp, Ways } from './google';
import { useStep } from './router';
import { Empty, Field, Ic, Password, Tick, toFirstError } from './ui';
import { emailOk, phoneOk, phoneText, phoneWrong, toast } from './words';

/** Our phone app has an arrow of its own above the page. */
export const Up = () => (
  <div class="up">
    {!phoneApp && <a class="icon" href={/^\/drive\/(join|login)/.test(location.pathname) ? '/drive' : '/'} data-back aria-label="Back"><Ic name="back" /></a>}
    <a class="brand" href="/"><img src="/mark.svg?2" alt="" width="36" height="36" />Malete Marketplace</a>
  </div>
);
export const Enter = ({ scene, steps, at = 0, children }: { scene: ComponentChildren; steps?: string[]; at?: number; children: ComponentChildren }) => (
  <main class="enter">
    <aside>{scene}<div class="road" /></aside>
    <div class="side">
      <Up />
      {steps && <ol class="where" aria-label="Steps">{steps.map((s, i) => <li key={s} class={at >= i ? 'on' : ''} aria-current={at === i ? 'step' : undefined}>{s}</li>)}</ol>}
      {children}
    </div>
  </main>
);

export const easy = (pw: string, phone = '') => /^(.)\1+$/.test(pw) || /^(?:password|qwerty|12345678|abcdefgh)\d*$/i.test(pw) || (!!phone && pw.replace(/\D/g, '') === phone.replace(/\D/g, ''));
export const passwordBad = (pw: string, phone = '') => (!pw ? 'Choose a password' : pw.length < 8 ? 'Make it at least 8 characters' : easy(pw, phone) && 'That’s easy to guess. Try a few words together.');
/** Keeps only the rules that were broken, and goes to the first one. */
export function useBad(): [Bad, (rules: Record<string, string | false | undefined>) => boolean, (k: string) => void, (b: Bad) => void] {
  const [bad, setBad] = useState<Bad>({});
  const show = (b: Bad) => { setBad(b); if (Object.keys(b).length) toFirstError(); };
  return [bad, (rules) => { const b = Object.fromEntries(Object.entries(rules).filter(([, v]) => v)) as Bad; show(b); return !Object.keys(b).length; }, (k) => setBad(({ [k]: _, ...rest }) => rest), show];
}

/** Six boxes that behave as one. */
function Code({ email, onCode, onBack, onAgain }: { email: string; onCode: (code: string) => Promise<void>; onBack: () => void; onAgain: () => Promise<void> }) {
  const [code, setCode] = useState(''), [wrong, setWrong] = useState(''), [busy, setBusy] = useState(false), [asking, run] = useBusy();
  const box = useRef<HTMLInputElement>(null);
  useStep(true, onBack);
  useLayoutEffect(() => box.current?.focus(), []);
  const type = async (v: string) => {
    let d = v.replace(/\D/g, '');
    if (wrong && d.length > 6) d = d.slice(6);
    d = d.slice(0, 6);
    setCode(d);
    setWrong('');
    if (d.length < 6 || busy) return;
    setBusy(true);
    try { await onCode(d); } catch (e) { setWrong((e as Problem).message); setBusy(false); requestAnimationFrame(() => box.current?.focus()); }
  };
  return (
    <div class="form">
      <h1>Enter the code</h1>
      <p class="lead">We emailed a 6-digit code to {email}. <button class="link" onClick={onBack}>Change it</button></p>
      <div class={`field code${wrong ? ' wrong' : ''}`} aria-busy={busy}>
        <label for="code">6-digit code</label>
        <input ref={box} id="code" inputMode="numeric" autocomplete="one-time-code" value={code} readOnly={busy} aria-invalid={wrong ? true : undefined} onInput={(e) => { type(e.currentTarget.value); }} />
        <span class="boxes" aria-hidden="true">{[0, 1, 2, 3, 4, 5].map((i) => <i class={i === code.length ? 'now' : ''} key={i}>{code[i]}</i>)}</span>
        {wrong && <p class="error" role="alert">{wrong}</p>}
      </div>
      <p class="other">Not there yet? Look in your spam folder, or <button class="link" disabled={asking} onClick={() => run(async () => { await onAgain(); setCode(''); setWrong(''); toast('We sent a new code'); })}>send a new code</button></p>
    </div>
  );
}

/** Name, email, number and password, then the emailed code. `at` changes where they are sent, for people joining the team. */
export function Join({ title, lead, login, onStep, onWho, at = 'signup', extra = {} }: { title: string; lead?: ComponentChildren; login?: string; onStep?: (code: boolean) => void; onWho: (w: Who) => void; at?: string; extra?: object }) {
  // Someone who went to read their email may come back to a page that was closed. The password isn't kept.
  const team = at !== 'signup', [had] = useState(() => (team ? null : kept('join', { name: '', email: '', phone: '', code: false }, 60)));
  const [f, setF] = useState({ name: had?.name ?? '', email: had?.email ?? '', phone: had?.phone ?? '', password: '' }), [agree, setAgree] = useState(false), [code, setCode] = useState(had?.code ?? false);
  const [bad, check, clear, setBad] = useBad(), [busy, run] = useBusy(setBad);
  const set = (k: keyof typeof f, err: string = k) => (v: string) => { setF((o) => ({ ...o, [k]: v })); clear(err); };
  useEffect(() => { if (!team && f.email) keep('join', { name: f.name, email: f.email, phone: f.phone, code }); }, [f.name, f.email, f.phone, code]);
  useEffect(() => { if (code) onStep?.(true); }, []);
  const step = (c: boolean) => { setCode(c); onStep?.(c); scrollTo(0, 0); };
  const send = async () => { const r = await post(at, { ...f, agree, ...extra }); if (r.who) inside(r.who); else step(true); };
  const inside = (w: Who) => { keep('join', null); onWho(w); };
  if (code) return <Code email={f.email.trim()} onBack={() => step(false)} onAgain={async () => { if (f.password) await send(); else await post('signup/again', { email: f.email }); }} onCode={async (c) => inside((await post('signup/code', { email: f.email, code: c })).who)} />;
  const form = (
    <form noValidate onSubmit={(e) => {
      e.preventDefault();
      if (check({
        name: f.name.trim().length < 2 && 'Enter your full name',
        email: !emailOk(f.email) && 'Enter an email address like name@example.com',
        phone: !phoneOk(f.phone) && phoneWrong,
        pw: passwordBad(f.password, f.phone),
        agree: !team && !agree && 'Tick this box to carry on',
      })) run(send);
    }}>
      <Field label="Full name" autocomplete="name" value={f.name} onInput={(e) => set('name')(e.currentTarget.value)} error={bad.name} />
      <Field label="Email" type="email" autocomplete="email" value={f.email} onInput={(e) => set('email')(e.currentTarget.value)} error={bad.email} hint={!team && mailOn ? 'We’ll email you a code to check it’s yours.' : undefined} />
      <Field label="Phone number" type="tel" autocomplete="tel" value={f.phone} onInput={(e) => set('phone')(e.currentTarget.value)} onBlur={() => phoneOk(f.phone) && set('phone')(phoneText(f.phone))} error={bad.phone} />
      <Password label="Choose a password" auto="new-password" value={f.password} onInput={set('password', 'pw')} error={bad.pw} hint="At least 8 characters. A few words together are easy to remember." />
      {!team && <Tick on={agree} onChange={(v) => { setAgree(v); clear('agree'); }} error={bad.agree} label={<>I agree to the <a href="/terms" target="_blank" rel="noopener">terms</a> and have read the <a href="/privacy" target="_blank" rel="noopener">privacy page</a></>} />}
      <button class="btn" disabled={busy}>{busy ? 'One moment…' : 'Continue'}</button>
    </form>
  );
  return (
    <div class="form">
      <h1>{title}</h1>
      {lead && <p class="lead">{lead}</p>}
      {team ? form : <Ways onWho={onWho} started={!!f.email}>{form}</Ways>}
      {login && <p class="other">Have an account already? <a href={login}>Log in</a></p>}
    </div>
  );
}

export function LogIn({ title, onWho, google = true, children }: { title: string; onWho: (w: Who) => void; google?: boolean; children?: ComponentChildren }) {
  const [login, setLogin] = useState(''), [password, setPassword] = useState(''), [email, setTo] = useState(() => kept(`${door}code`, { email: '' }, 30).email);
  const setEmail = (to: string) => { setTo(to); keep(`${door}code`, to ? { email: to } : null); };
  const [bad, check, clear, setBad] = useBad(), [busy, run] = useBusy(setBad);
  const sendCode = async (to: string) => { await post(`${door}login/send`, { email: to }); setEmail(to); };
  if (email) return <Code email={email} onBack={() => setEmail('')} onAgain={() => sendCode(email)} onCode={async (code) => { const { who } = await post(`${door}login/code`, { email, code }); keep(`${door}code`, null); onWho(who); }} />;
  const form = (
    <form noValidate onSubmit={(e) => {
      e.preventDefault();
      if (check({ login: !emailOk(login) && 'Enter an email address like name@example.com', pw: !password && 'Enter your password' })) run(async () => { const r = await post(`${door}login`, { login, password }); if (r.sent) setEmail(r.email); else onWho(r.who); });
    }}>
      <Field label="Email" type="email" autocomplete="username" value={login} onInput={(e) => { setLogin(e.currentTarget.value); clear('login'); }} error={bad.login} />
      <Password label="Password" auto="current-password" value={password} onInput={(v) => { setPassword(v); clear('pw'); }} error={bad.pw} />
      <button class="btn" disabled={busy}>Log in</button>
      <button type="button" class="btn soft" disabled={busy} onClick={() => { if (check({ login: !emailOk(login) && 'Enter your email first, then we can send you a code' })) run(() => sendCode(login.trim().toLowerCase())); }}>Email me a code instead</button>
    </form>
  );
  return <div class="form"><h1>{title}</h1>{google ? <Ways onWho={onWho} started={!!login}>{form}</Ways> : form}{children}</div>;
}

/** For people who joined before the terms. The points are the ones that cause arguments when nobody knows them. */
export function Agree({ title = 'How it works', points = [], children, onYes, onOut }: { title?: string; points?: string[]; children?: ComponentChildren; onYes: () => Promise<unknown>; onOut: () => void }) {
  const [on, setOn] = useState(false), [bad, setBad] = useState(''), [busy, run] = useBusy();
  return (
    <form class="form agree" noValidate onSubmit={(e) => { e.preventDefault(); if (!on) return setBad('Tick this box to carry on'); run(onYes); }}>
      <h1>{title}</h1>
      {children ?? <ul class="must">{points.map((p) => <li key={p}>{p}</li>)}</ul>}
      <Tick on={on} onChange={(v) => { setOn(v); setBad(''); }} error={bad} label={<>I agree to the <a href="/terms" target="_blank" rel="noopener">terms</a> and have read the <a href="/privacy" target="_blank" rel="noopener">privacy page</a></>} />
      <button class="btn" disabled={busy}>Carry on</button>
      <p class="other"><button type="button" class="link" onClick={onOut}>Log out</button></p>
    </form>
  );
}

/** Changing the password, on the settings pages. */
/** Where an account is deleted, the same page for everyone. */
export const DeleteLink = () => <a class="link leave" href="/delete-account"><Ic name="bin" size={20} />Delete my account</a>;
/** They asked us to delete it, and we're still sending their money. */
export const Leaving = ({ who }: { who: Who }) => <main class="wait"><Empty title="We’re closing your account" icon="bin" action={<a class="btn soft" href="/delete-account">Keep my account</a>}>It’s deleted once we’ve sent you your money. We’ll email {who.user.email} when it’s done.</Empty></main>;

export function NewPassword() {
  const [d, setD] = useState({ old: '', password: '' }), [bad, check, clear, setBad] = useBad(), [busy, run] = useBusy(setBad);
  return (
    <form noValidate onSubmit={async (e) => { e.preventDefault(); if (check({ pw: passwordBad(d.password) }) && await run(() => post(`${door}password`, d))) { setD({ old: '', password: '' }); toast('Password changed. Other phones were logged out.'); } }}>
      <h2>Password</h2>
      <Password label="Password now" auto="current-password" value={d.old} onInput={(old) => { setD((o) => ({ ...o, old })); clear('old'); }} error={bad.old} hint="Leave it empty if you just logged in with an emailed code." />
      <Password label="New password" auto="new-password" value={d.password} onInput={(password) => { setD((o) => ({ ...o, password })); clear('pw'); }} error={bad.pw} />
      <button class="btn soft" disabled={busy || !d.password}>Change password</button>
    </form>
  );
}
