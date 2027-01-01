/** The bikers' side: joining, sending papers, and what they earned. The deliveries are in the app. */
import './old';
import { render } from 'preact';
import { useEffect, useState } from 'preact/hooks';
import { Agree, DeleteLink, Enter, Join, Leaving, LogIn, NewPassword } from './account';
import { Alerts, forgetPhone } from './alerts';
import { Live, post, useBusy, type Bad, type User, type Who } from './api';
import { keep, kept, useDraft } from './draft';
import { AppFrame, startApp } from './frame';
import { HelpChat } from './help';
import { Tour, TourLink } from './tour';
import type { IconName } from './icons';
import { go, setFits, setInside, usePath } from './router';
import { Draw, Empty, Field, Head, Ic, InApp, Paper, Pick, Sheet, Switch, toFirstError, Waiting } from './ui';
import { bikerTerms, count, first, lower, naira, phoneOk, phoneText, phoneWrong, small, toast, useShared, when } from './words';

interface Me { status: 'waiting' | 'fix' | 'approved' | 'declined' | 'paused'; note: string; duty: boolean; byEmail: boolean; vehicle: string; plate: string; area: string; idKind: string; backer: string; backerPhone: string; face: string; paper: string; licence: string; ride: string; bank: { bank: string; number: string; name: string } | null }
interface State { user: User; /** Answers from the Malete team they haven't read. */ help: number; driver: Me | null; mine: { id: string }[]; past: { id: string; shop: string; place: string; at: number; pay: number; test: boolean; back: boolean }[]; pay: number }

const live = new Live<State>('driver/state', () => true, 30000);
const act = (at: string, body?: object) => live.post(`driver/${at}`, body);
const now = () => live.value!, driver = () => now().driver!;
setInside((p) => /^\/drive(\/|$)/.test(p));
setFits((p) => (!live.who ? /^\/drive(\/join|\/login)?$/.test(p) : !live.value?.driver ? p === '/drive/apply' : !/^\/drive\/(join|login|apply)$/.test(p)));
const Road = () => <div class="stretch"><Draw what="rider" /></div>;

// ——— Before joining

const Landing = () => (
  <>
    <header class="top"><a class="brand" href="/"><img src="/mark.svg?2" alt="" width="40" height="40" />Malete Marketplace</a><nav aria-label="Main"><a href="/drive/login">Log in</a></nav></header>
    <main class="landing">
      <section class="opening"><div><h1>Deliver for shops in Malete</h1><p class="lead">Collect from shops, deliver to buyers, and work when it suits you.</p><a class="btn" href="/drive/join">Apply to deliver</a></div><div class="stretch"><Draw what="rider" /></div><div class="road" /></section>
      <section class="walk"><h2>What happens on a delivery</h2>
        <ol>
          <li><b>Accept a delivery</b>Your phone rings when an order is ready. The first biker to accept gets it.</li>
          <li><b>Collect it</b>Check the item against the seller’s video, then take it with you.</li>
          <li><b>Hand it over</b>The buyer checks it and gives you a 4-digit code. Enter the code, and you’re done.</li>
        </ol></section>
      <section class="need"><h2>What you’ll need</h2>
        <ul>{([['phone', 'An Android phone with internet'], ['truck', 'A motorbike, tricycle, car, van or bicycle'], ['cardi', 'Your ID, and a rider’s or driver’s licence unless you ride a bicycle'], ['me', 'Someone who can speak for you, and their phone number']] as [IconName, string][]).map(([i, t]) => <li key={t}><span class="blob"><Ic name={i} /></span>{t}</li>)}</ul>
        <p class="lead">We check every application before anyone starts. Your papers are only seen by the Malete team.</p><a class="btn" href="/drive/join">Apply to deliver</a></section>
    </main>
    <footer class="base"><a href="/">Sell on Malete</a><a href="/biker-terms">Terms</a><a href="/privacy">Privacy</a></footer>
  </>
);

async function welcome(w: Who) { live.who = w; await live.pull(); go('/drive', { replace: true, force: true }); }

/** What matters most in the terms, short enough to be read. */
const ShortTerms = () => <ul class="short">{bikerTerms.map(([icon, t]) => <li key={t}><Ic name={icon} size={22} />{t}</li>)}</ul>;

const vehicles = ['Motorbike', 'Tricycle', 'Car', 'Van', 'Bicycle'], ids = ['National ID (NIN)', 'Voter’s card', 'Driver’s licence', 'International passport'];
function Apply({ old }: { old: Me | null }) {
  const [d, setD] = useState(() => kept('bike', { vehicle: old?.vehicle ?? '', plate: old?.plate ?? '', area: old?.area ?? '', idKind: old?.idKind ?? '', backer: old?.backer ?? '', backerPhone: old?.backerPhone ?? '', face: old?.face ?? '', paper: old?.paper ?? '', licence: old?.licence ?? '', ride: old?.ride ?? '', phone: '' })), noPhone = !live.who!.user.phone;
  const [bad, setBad] = useState<Bad>({}), show = (b: Bad) => { setBad(b); toFirstError(); }, [busy, run] = useBusy(show), [reading, setReading] = useState(false);
  const set = (k: keyof typeof d) => (v: string) => { setD((o) => { const n = { ...o, [k]: v }; keep('bike', n); return n; }); setBad(({ [k]: _, ...r }) => r); };
  const motor = d.vehicle !== 'Bicycle', it = d.vehicle ? lower(d.vehicle) : 'vehicle';
  const send = (e: Event) => {
    e.preventDefault();
    const b = Object.fromEntries(Object.entries({
      vehicle: !d.vehicle && 'Choose what you’ll deliver with', plate: motor && d.plate.trim().length < 5 && 'Enter the plate number', ride: !d.ride && `Add a photo of your ${it}`, licence: motor && !d.licence && 'Add a photo of your licence',
      area: d.area.trim().length < 3 && 'Tell us where you’ll be working', face: !d.face && 'Add a clear photo of your face', phone: noPhone && !phoneOk(d.phone) && phoneWrong, idKind: !d.idKind && 'Choose the ID you’re sending', paper: !d.paper && 'Add a photo of your ID',
      backer: d.backer.trim().length < 2 && 'Enter their full name', backerPhone: !phoneOk(d.backerPhone) && 'Enter an 11-digit number',
    }).filter(([, v]) => v)) as Bad;
    if (Object.keys(b).length) return show(b);
    setReading(true);
  };
  return (
    <form class="form apply" noValidate onSubmit={send}>
      <h1>{old ? 'Fix your application' : 'Tell us how you’ll deliver'}</h1>
      {old && <div class="fix"><Ic name="pen" /><div><b>We need something fixed</b><p>{old.note}</p></div></div>}
      <Pick label="What will you deliver with?" name="vehicle" options={vehicles} value={d.vehicle} onPick={set('vehicle')} error={bad.vehicle} />
      {motor && <Field label="Plate number" maxLength={12} autocomplete="off" value={d.plate} onInput={(e) => set('plate')(e.currentTarget.value.toUpperCase())} error={bad.plate} />}
      <Paper label={`Your ${it}`} hint={motor ? 'From the back, with the plate showing' : 'The whole bicycle'} icon="truck" kind="private" value={d.ride} onValue={set('ride')} error={bad.ride} />
      {motor && <Paper label="Your licence" hint="Rider’s or driver’s licence, all four corners" icon="cardi" kind="private" value={d.licence} onValue={set('licence')} error={bad.licence} />}
      <Field label="Where will you be working?" value={d.area} onInput={(e) => set('area')(e.currentTarget.value)} error={bad.area} hint="Like “Malete town and the campus”." />
      <h2>You</h2>
      <Paper label="Your face" hint="Sellers see this photo, so they know who to expect" icon="me" kind="photo" camera="user" value={d.face} onValue={set('face')} error={bad.face} />
      {noPhone && <Field label="Your phone number" type="tel" autocomplete="tel" value={d.phone} onInput={(e) => set('phone')(e.currentTarget.value)} onBlur={() => phoneOk(d.phone) && set('phone')(phoneText(d.phone))} error={bad.phone} hint="Sellers and buyers call you on this." />}
      <Pick label="Which ID are you sending?" name="idKind" options={ids} value={d.idKind} onPick={set('idKind')} error={bad.idKind} />
      <Paper label="Your ID" hint="All four corners, easy to read" icon="cardi" kind="private" value={d.paper} onValue={set('paper')} error={bad.paper} />
      <h2>Someone who can speak for you</h2>
      <p class="hint below">An adult who knows you well. We’ll call them before we approve you.</p>
      <Field label="Their full name" value={d.backer} onInput={(e) => set('backer')(e.currentTarget.value)} error={bad.backer} />
      <Field label="Their phone number" type="tel" value={d.backerPhone} onInput={(e) => set('backerPhone')(e.currentTarget.value)} onBlur={() => phoneOk(d.backerPhone) && set('backerPhone')(phoneText(d.backerPhone))} error={bad.backerPhone} />
      <button class="btn" disabled={busy}>{busy ? 'Sending…' : 'Send my application'}</button>
      <p class="other">Only the Malete team sees your papers. <a href="/privacy">How we keep them</a></p>
      {reading && (
        <Sheet title="Delivering for Malete" onClose={() => setReading(false)}>
          <ShortTerms />
          <div class="agreeing">
            <button type="button" class="btn" disabled={busy} onClick={() => run(async () => { await act('apply', { ...d, agree: true }); keep('bike', null); scrollTo(0, 0); }).then((ok) => { if (!ok) setReading(false); })}>{busy ? 'Sending…' : 'I agree'}</button>
            <a class="btn soft" href="/biker-terms" target="_blank" rel="noopener">Read the full terms</a>
          </div>
        </Sheet>
      )}
    </form>
  );
}

const leaveNow = async () => { await forgetPhone(); await live.logOut(); go('/drive', { force: true }); };
/** Sent, declined or paused: nothing to do but wait or read why. */
function Hold({ me }: { me: Me }) {
  const [t, say] = { waiting: ['We’re checking your application', 'We’ll read your papers, call the person you named, and email you when we’re done.'], declined: ['We can’t take you on', me.note], paused: ['Your biker account is paused', me.note], fix: ['', ''], approved: ['', ''] }[me.status];
  return (
    <div class="form hold"><h1>{t}</h1><p class="lead">{say}</p>
      {me.status === 'waiting' && <Alerts title="Know when you’re approved" url="/drive">Get an alert when we’ve checked your papers.</Alerts>}
      {me.status !== 'waiting' && <a class="btn soft" href="/drive/help">Write to the team</a>}
      <button class="link" onClick={leaveNow}><Ic name="out" size={20} />Log out</button><DeleteLink /></div>
  );
}

// ——— Working

/** Deliveries themselves are in the phone app: the alert, the video, the way there and the code. */
function Work() {
  const { mine, user, pay, past } = now(), me = driver();
  return (
    <>
      <section class={`facade drive${me.duty ? '' : ' closed'}`}>
        <div class="says"><h1>{mine.length ? (mine.length === 1 ? 'You have a delivery' : `You have ${mine.length} deliveries`) : `Ready when you are, ${first(user.name)}`}</h1><InApp to="drive" class="btn go">{mine.length ? 'Carry on' : 'Find deliveries'}</InApp></div>
        <Draw what="rider" /><div class="road" aria-hidden="true" />
      </section>
      <div class="page narrow">
          <a class="row boxed" href="/drive/done"><span class="blob"><Ic name="chk" /></span><span><b>{count(past.filter((p) => !p.test).length, 'delivery', 'deliveries')} done</b><small>{pay > 0 ? `${naira(past.reduce((n, p) => n + (p.test ? 0 : p.pay), 0))} earned` : 'See where you’ve been'}</small></span><Ic name="right" size={20} /></a>
          <a class="row boxed" href="/drive/me"><span class="blob"><Ic name="me" /></span><span><b>My details</b><small>{me.vehicle}{me.plate && `, ${me.plate}`}</small></span><Ic name="right" size={20} /></a>
      </div>
    </>
  );
}

function Done() {
  const { past, pay } = now(), real = past.filter((p) => !p.test), week = real.filter((p) => p.at > Date.now() - 7 * 864e5), sum = (l: typeof past) => l.reduce((n, p) => n + p.pay, 0);
  return (
    <><Head title="Deliveries done" /><div class="page">
      {!past.length ? <Empty title="No deliveries yet" >Deliveries you finish show up here.</Empty> : (
        <>
          <p class="lead">{count(week.length, 'delivery', 'deliveries')} in the last 7 days, {real.length} altogether.{(pay > 0 || sum(real) > 0) && <> You earned <b>{naira(sum(week))}</b> this week and <b>{naira(sum(real))}</b> altogether.</>}</p>
          <ul class="orders past">{past.map((p) => <li key={p.id}><div><span class="what"><b>{p.shop} to {p.place}</b><small>{p.id}, {lower(when(p.at))}{p.back && ', taken back to the shop'}{p.test && ', a test'}</small></span>{p.pay > 0 && !p.test && <span class="price">{naira(p.pay)}</span>}</div></li>)}</ul>
        </>
      )}
    </div></>
  );
}

function Details() {
  const { user, driver } = now(), me = driver!, b = me.bank;
  const { d, set, changed, saved } = useDraft({ name: user.name, phone: user.phone, bank: b?.bank ?? '', number: b?.number ?? '', holder: b?.name ?? '' });
  const [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy((x) => { setBad(x); toFirstError(); });
  const box = (k: keyof typeof d) => ({ value: d[k], onInput: (e: { currentTarget: HTMLInputElement }) => { set({ [k]: e.currentTarget.value }); setBad(({ [k]: _, ...r }) => r); }, error: bad[k] });
  return (
    <><Head title="My details" /><div class="page narrow">
      <div class="who card-id"><img src={small(me.face)} alt="" /><div><b>{user.name}</b><span>{me.vehicle}{me.plate && `, ${me.plate}`}</span><span>{me.area}</span></div></div>
      <p class="hint mail">To change your photo, vehicle or papers, call or email the Malete team.</p>
      <Switch on={me.byEmail} label="Email me about deliveries" onChange={(on) => run(() => act('by-email', { on }))}>Sent to {user.email} when something is ready</Switch>
      <form noValidate onSubmit={(e) => { e.preventDefault(); setBad({}); run(async () => { await post('account', { ...d, for: 'driver' }); await live.pull(); saved(); toast('Details saved'); }); }}>
        <h2>You</h2>
        <Field label="Full name" autocomplete="name" {...box('name')} /><Field label="Phone number" type="tel" autocomplete="tel" {...box('phone')} hint="Sellers and buyers call you on this." />
        <h2>Where we send your money</h2>
        <Field label="Bank" {...box('bank')} /><Field label="Account number" inputMode="numeric" maxLength={12} autocomplete="off" {...box('number')} /><Field label="Name on the account" {...box('holder')} />
        <div class="savebar"><button class="btn" disabled={!changed || busy}>Save changes</button></div>
      </form>
      <TourLink to="/drive" />
      <a class="row boxed" href="/drive/help"><span class="blob"><Ic name="ask" /></span><span><b>Get help</b><small>{now().help ? 'You have an answer' : 'Write to the Malete team'}</small></span><Ic name="right" size={20} /></a>
      <NewPassword />
      <p class="legal"><a href="/biker-terms" target="_blank" rel="noopener">Terms</a><a href="/privacy" target="_blank" rel="noopener">Privacy</a></p>
      <button class="link red" onClick={leaveNow}><Ic name="out" size={20} />Log out</button>
      <DeleteLink />
    </div></>
  );
}

function App() {
  useShared();
  const path = usePath(), { phase, who, value } = live, me = value?.driver;
  const [coding, setCoding] = useState(false);
  useEffect(() => {
    if (phase !== 'ready' || !who) return;
    if (/^\/drive\/(join|login)$/.test(path) || (!me && path !== '/drive/apply')) go('/drive/apply', { replace: true, force: true });
    else if (me && path === '/drive/apply') go('/drive', { replace: true, force: true });
  }, [phase, path, !!who, !!me]);
  if (who?.closing) return <AppFrame><Leaving who={who} /></AppFrame>;
  if (phase !== 'ready') return <Waiting phase={phase} why={live.why} retry={() => live.start()} />;
  const at = !who ? (coding ? 1 : 0) : me && me.status !== 'fix' ? 3 : 2, steps = ['You', 'Your email', 'Your papers', 'We check'];
  if (!who || !value) return <AppFrame>{path === '/drive/join' ? <Enter scene={<Road />} steps={steps} at={at}><Join title="Apply to deliver" login="/drive/login" onStep={setCoding} onWho={welcome} /></Enter>
    : path === '/drive/login' ? <Enter scene={<Road />}><LogIn title="Log in to deliver" onWho={welcome}><p class="other">New here? <a href="/drive/join">Apply to deliver</a></p></LogIn></Enter> : <Landing />}</AppFrame>;
  if (!who.agreed) return <AppFrame><Enter scene={<Road />}><Agree title="Delivering for Malete" onYes={() => live.post('agree')} onOut={leaveNow}><ShortTerms /></Agree></Enter></AppFrame>;
  if (me && me.status !== 'approved' && path === '/drive/help') return <AppFrame title="Malete bikers" path={path}><main><HelpChat back="/drive" onRead={() => live.pull()} /></main></AppFrame>;
  if (!me || me.status !== 'approved') return <AppFrame><Enter scene={<Road />} steps={me && me.status !== 'waiting' && me.status !== 'fix' ? undefined : steps} at={at}>{!me || me.status === 'fix' ? <Apply key={me ? 'fix' : 'new'} old={me ?? null} /> : <Hold me={me} />}</Enter></AppFrame>;
  const [, , sub] = path.split('/');
  const tabs = ([['/drive', 'Start', 'truck'], ['/drive/done', 'Done', 'chk'], ['/drive/me', 'My details', 'me']] as [string, string, IconName][]).map(([href, label, icon]) => ({ href, label, icon, on: path === href || (href === '/drive/me' && path === '/drive/help'), dot: href === '/drive' ? value.mine.length : 0 }));
  return <AppFrame name="Biker" home="/drive" brand={first(value.user.name)} title="Malete bikers" path={path} deep={sub === 'help'} cut={live.cut} tabs={tabs}>{sub === 'help' ? <HelpChat back="/drive/me" onRead={() => live.pull()} /> : sub === 'done' ? <Done /> : sub === 'me' ? <Details /> : <Work />}<Tour name="bike" /></AppFrame>;
}

startApp(live);
render(<App />, document.getElementById('app')!);
