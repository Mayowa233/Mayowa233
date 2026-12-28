/** Where anyone can delete their account, with or without the app. */
import './old';
import { render } from 'preact';
import { useEffect, useState } from 'preact/hooks';
import { LogIn, useBad } from './account';
import { get, Live, post, useBusy, type Who } from './api';
import { AppFrame } from './frame';
import { setInside } from './router';
import { Ic, Password, Tick, Waiting } from './ui';
import { naira, redraw, useShared } from './words';

setInside(() => false);
interface Left { unfinished: string[]; wallet: number; owed: number; bank: boolean; password: boolean; closing: number; shop: string; biker: boolean }
const live = new Live<never>('me', () => false, 6e5);

function App() {
  useShared();
  const { phase, who } = live, [left, setLeft] = useState<Left | null>(null), [lost, setLost] = useState(false), [gone, setGone] = useState(false);
  const load = () => { setLost(false); get('me/delete').then(setLeft, () => setLost(true)); };
  useEffect(() => { if (who) load(); else setLeft(null); }, [who?.user.email]);
  if (gone) return <div class="form"><h2>Your account is deleted</h2><p class="lead">Thank you for being part of Malete Marketplace. You can join again with the same email.</p><a class="btn soft" href="/">Go to the home page</a></div>;
  if (phase !== 'ready') return <Waiting phase={phase} why={live.why} retry={() => live.start()} />;
  if (!who) return <LogIn title="Log in to continue" onWho={(w) => { live.who = w; redraw(); }} />;
  if (lost) return <div class="form"><p class="lead">We couldn’t load this.</p><button class="btn" onClick={load}>Try again</button></div>;
  if (!left) return <p class="loading" role="status">Loading…</p>;
  return left.closing ? <Closing who={who} left={left} onKeep={load} /> : <Ask who={who} left={left} onGone={() => setGone(true)} onWait={load} />;
}

const Out = () => <p class="other"><button type="button" class="link" onClick={() => live.logOut()}>Use a different account</button></p>;

function Closing({ who, left, onKeep }: { who: Who; left: Left; onKeep: () => void }) {
  const [busy, run] = useBusy();
  return (
    <div class="form"><h2>We’re closing your account</h2>
      <p class="lead">{left.owed ? `We’ll send you ${naira(left.owed)} first. Then ${who.user.email} is deleted.` : `${who.user.email} will be deleted in a few minutes.`}</p>
      <button class="btn soft" disabled={busy} onClick={() => run(async () => { live.who = (await post('me/keep')).who; onKeep(); })}>Keep my account</button><Out /></div>
  );
}

function Ask({ who, left, onGone, onWait }: { who: Who; left: Left; onGone: () => void; onWait: () => void }) {
  const [password, setPassword] = useState(''), [leave, setLeave] = useState(false), [bad, check, clear, setBad] = useBad(), [busy, run] = useBusy(setBad);
  const stop = left.unfinished.length > 0 || !left.bank;
  return (
    <form class="form" noValidate onSubmit={(e) => {
      e.preventDefault();
      if (!check({ leave: left.wallet > 0 && !leave && 'Send it to your bank in the app, or tick this box', pw: left.password && !password && 'Enter your password' })) return;
      run(async () => { const r = await post('me/delete', { password, leave }); if (r.gone) { live.who = null; onGone(); } else { live.who = r.who; onWait(); } });
    }}>
      <h2>Delete this account?</h2><p class="mailof">{who.user.email}</p>
      {stop ? <div class="fix"><Ic name="ask" /><div><b>Not yet</b>{left.unfinished.map((t) => <p key={t}>{t}</p>)}{!left.bank && <p>We owe you {naira(left.owed)}. Add your bank account in your settings, so we can send it.</p>}</div></div> : <>
        <p class="lead">You can’t undo this.</p>
        {left.owed > 0 && <p class="hint">We’ll send you {naira(left.owed)} first, then delete it. {left.shop ? `${left.shop} closes now.` : ''}</p>}
        {left.wallet > 0 && <Tick on={leave} onChange={(v) => { setLeave(v); clear('leave'); }} label={`I don’t want the ${naira(left.wallet)} in my wallet`} error={bad.leave} />}
        {left.password && <Password label="Your password" auto="current-password" value={password} onInput={(v) => { setPassword(v); clear('pw'); }} error={bad.pw} hint="Forgot it? Log out, then log in with a code from your email." />}
        <button class="btn red wide" disabled={busy}>{busy ? 'Deleting…' : 'Delete my account'}</button></>}
      <Out />
    </form>
  );
}

live.start();
render(<AppFrame><App /></AppFrame>, document.getElementById('app')!);
