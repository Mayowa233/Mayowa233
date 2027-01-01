/** The bikers' side: joining, sending papers, deliveries, and getting paid. It does what the app does, for phones that can't have it. */
import './old';
import { render } from 'preact';
import { useEffect, useState } from 'preact/hooks';
import { Agree, DeleteLink, Enter, Join, Leaving, LogIn, NewPassword } from './account';
import { Alerts, forgetPhone } from './alerts';
import { Live, post, useBusy, type Bad, type User, type Who } from './api';
import { keep, kept, useDraft } from './draft';
import { AppFrame, startApp } from './frame';
import { ring } from './ring';
import { phoneApp } from './google';
import { HelpChat } from './help';
import { Tour, TourLink } from './tour';
import type { IconName } from './icons';
import { go, setFits, setInside, usePath } from './router';
import { Draw, Empty, Field, Head, Ic, Paper, Pick, Score, Sheet, Switch, Thumb, toFirstError, Waiting } from './ui';
import { bikerTerms, count, first, lower, naira, often, opensAt, payOften, phoneOk, phoneText, phoneWrong, small, toast, useShared, when } from './words';

interface Me { status: 'waiting' | 'fix' | 'approved' | 'declined' | 'paused'; note: string; duty: boolean; byEmail: boolean; vehicle: string; plate: string; area: string; idKind: string; backer: string; backerPhone: string; face: string; paper: string; licence: string; ride: string; bank: { bank: string; number: string; name: string } | null }
interface Job { id: string; shop: string; area: string; place: string; pay: number; count: number; side: 'market' | 'food'; photo: string; packed: number; test: boolean; stage: 1 | 2; video: string; score: number | null; /** What our check noticed in the video. */ look: string[]; lines: { photo: string; name: string; option: string; qty: number }[] }
interface Mine extends Job { shopPhone: string; buyer: string; buyerPhone: string; note: string; /** Why it's going back to the shop. */ back: string; problem: string; /** They've said that they arrived. */ here: boolean }
interface Past { id: string; shop: string; place: string; at: number; pay: number; test: boolean; back: boolean; paid: boolean; asked: boolean; ready: boolean }
interface Payout { id: number; sum: number; count: number; status: 'waiting' | 'sent' | 'back'; note: string; at: number; done: number }
interface Money { /** day, week or month, or nothing yet. */ every: string; opens: number; ready: number; readyCount: number; coming: number; today: number; week: number; month: number; earned: number; payouts: Payout[] }
interface State { user: User; /** Answers from the Malete team they haven't read. */ help: number; driver: Me | null; free: Job[]; mine: Mine[]; past: Past[]; money: Money | null; pay: number }

let seen: Set<string> | null = null;
/** Rings when a delivery shows up while the page is open. */
const listen = (s: State) => { const ids = s.free.map((j) => j.id); if (seen && ids.some((i) => !seen!.has(i))) ring(); seen = new Set(ids); };
const live = new Live<State>('driver/state', () => true, 12000, (s) => { listen(s); return [s, null]; });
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
        <ul>{([['phone', 'A phone with internet'], ['truck', 'A motorbike, tricycle, car, van or bicycle'], ['cardi', 'Your ID, and a rider’s or driver’s licence unless you ride a bicycle'], ['me', 'Someone who can speak for you, and their phone number']] as [IconName, string][]).map(([i, t]) => <li key={t}><span class="blob"><Ic name={i} /></span>{t}</li>)}</ul>
        <p class="lead">We check every application before anyone starts. Your papers are only seen by the Malete team.</p><a class="btn" href="/drive/join">Apply to deliver</a></section>
    </main>
    <footer class="base"><a href="/biker-terms">Terms</a><a href="/privacy">Privacy</a></footer>
  </>
);

async function welcome(w: Who) { live.who = w; await live.pull(); go('/drive', { replace: true, force: true }); }

/** What matters most in the terms, short enough to be read. */
const ShortTerms = () => <ul class="short">{bikerTerms.map(([icon, t]) => <li key={t}><Ic name={icon} size={22} />{t}</li>)}</ul>;

const vehicles = ['Motorbike', 'Tricycle', 'Car', 'Van', 'Bicycle'], ids = ['National ID (NIN)', 'Voter’s card', 'Driver’s licence', 'International passport'];
function Apply({ old }: { old: Me | null }) {
  const [d, setD] = useState(() => kept('bike', { vehicle: old?.vehicle ?? '', plate: old?.plate ?? '', area: old?.area ?? '', idKind: old?.idKind ?? '', backer: old?.backer ?? '', backerPhone: old?.backerPhone ?? '', every: '', face: old?.face ?? '', paper: old?.paper ?? '', licence: old?.licence ?? '', ride: old?.ride ?? '', phone: '' })), noPhone = !live.who!.user.phone;
  const [bad, setBad] = useState<Bad>({}), show = (b: Bad) => { setBad(b); toFirstError(); }, [busy, run] = useBusy(show), [reading, setReading] = useState(false);
  const set = (k: keyof typeof d) => (v: string) => { setD((o) => { const n = { ...o, [k]: v }; keep('bike', n); return n; }); setBad(({ [k]: _, ...r }) => r); };
  const motor = d.vehicle !== 'Bicycle', it = d.vehicle ? lower(d.vehicle) : 'vehicle';
  const send = (e: Event) => {
    e.preventDefault();
    const b = Object.fromEntries(Object.entries({
      vehicle: !d.vehicle && 'Choose what you’ll deliver with', plate: motor && d.plate.trim().length < 5 && 'Enter the plate number', ride: !d.ride && `Add a photo of your ${it}`, licence: motor && !d.licence && 'Add a photo of your licence',
      area: d.area.trim().length < 3 && 'Tell us where you’ll be working', face: !d.face && 'Add a clear photo of your face', phone: noPhone && !phoneOk(d.phone) && phoneWrong, idKind: !d.idKind && 'Choose the ID you’re sending', paper: !d.paper && 'Add a photo of your ID',
      backer: d.backer.trim().length < 2 && 'Enter their full name', backerPhone: !phoneOk(d.backerPhone) && 'Enter an 11-digit number', every: !d.every && 'Choose daily, weekly or monthly',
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
      <h2>Your pay</h2>
      <Pick label="How often do you want it?" name="every" options={payOften.map(([, t]) => t)} value={often(d.every)} onPick={(v) => set('every')(payOften.find(([, t]) => t === v)![0])} error={bad.every} />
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
      {me.status === 'paused' && now().money!.earned > 0 && <a class="btn" href="/drive/done">Your earnings</a>}
      {me.status !== 'waiting' && <a class="btn soft" href="/drive/help">Write to the team</a>}
      <button class="link" onClick={leaveNow}><Ic name="out" size={20} />Log out</button><DeleteLink /></div>
  );
}

// ——— Working

const tel = (p: string) => `tel:${p.replace(/ /g, '')}`, map = (t: string) => `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(`${t}, Malete, Kwara`)}`;
/** What they have to do next. */
const nextUp = (j: Mine) => (j.back ? `Take it back to ${j.shop}` : j.stage === 1 ? (j.here ? 'Check it' : `Go to ${j.shop}`) : j.here ? 'Hand it over' : `Take it to ${j.buyer}`);

function Work() {
  const { free, mine, money } = now(), me = driver(), [busy, run] = useBusy(), on = me.duty;
  return (
    <>
      <section class={`facade drive${on ? '' : ' closed'}`}>
        <div class="says"><h1>{on ? 'You’re working' : 'You’re off work'}</h1><button class={`btn go${on ? ' soft' : ''}`} disabled={busy} onClick={() => run(() => act('duty', { on: !on }))}>{on ? 'Stop working' : 'Start working'}</button></div>
        <Draw what="rider" /><div class="road" aria-hidden="true" />
      </section>
      <div class="page two">
        <div>
          {mine.length > 0 && <section class="jobs-on"><h2>{mine.length === 1 ? 'You have this one' : 'You have these'}</h2>{mine.map((j) => <a class="row boxed" key={j.id} href={`/drive/job/${j.id}`}><Thumb src={j.photo} /><span><b>{j.back ? `Take it back to ${j.shop}` : j.stage === 1 ? `Collect from ${j.shop}` : `Take it to ${j.buyer}`}</b><small>{j.stage === 1 || j.back ? j.area : j.place}</small></span><Ic name="right" size={20} /></a>)}</section>}
          {on ? <section><h2>{free.length ? 'Ready for pickup' : 'Waiting for deliveries'}</h2>{free.length ? <ul class="jobs">{free.map((j) => <Free key={j.id} j={j} alone={free.length === 1} />)}</ul> : <p class="lead quiet">Nothing nearby yet.</p>}</section>
            : !mine.length && <p class="lead quiet">Deliveries show up here while you’re working.</p>}
        </div>
        <aside>
          <Alerts title="Hear about deliveries" url="/drive" quiet>Even when this page is closed.</Alerts>
          {money && <a class="row boxed" href="/drive/done"><span class="blob"><Ic name="cash" /></span><span><b>{naira(money.today)}</b><small>Today</small></span><Ic name="right" size={20} /></a>}
        </aside>
      </div>
    </>
  );
}

const Package = ({ j }: { j: Job }) => <ul class="package">{j.lines.map((l, i) => <li key={i}><Thumb src={l.photo} size={56} /><span><b>{l.name}</b>{l.option && <small>{l.option}</small>}</span>{l.qty > 1 && <em>{l.qty} of them</em>}</li>)}</ul>;
const Video = ({ j, load = false }: { j: Job; load?: boolean }) => <video class="inline" src={j.video} controls playsInline preload={load ? 'metadata' : 'none'} aria-label="The shop’s video of the item" />;

/** One that nobody has taken yet. */
function Free({ j, alone }: { j: Job; alone: boolean }) {
  const [busy, run] = useBusy(), [watch, setWatch] = useState(alone);
  return (
    <li>
      <div class="trip"><span><small>From</small><b>{j.shop}</b>{j.area}</span><span><small>To</small><b>{j.place}</b></span></div>
      <p class="worth">{j.pay > 0 && <b>{naira(j.pay)}</b>}<span>{j.side === 'food' ? 'Food' : count(j.count, 'item')}{j.test && ', a test'}</span></p>
      <Package j={j} />
      {j.video && (watch ? <Video j={j} load /> : <button class="btn soft" onClick={() => setWatch(true)}><Ic name="film" size={22} />Watch the video</button>)}
      <Score o={j} />
      <button class="btn" disabled={busy} onClick={() => run(async () => { await act('take', { id: j.id }); go(`/drive/job/${j.id}`); })}>Accept</button>
    </li>
  );
}

const reasons = ['It’s the wrong item', 'It’s damaged', 'They changed their mind'], troubles = ['Nobody answers', 'I can’t find the place', 'My bike broke down', 'It was damaged'];
/** One delivery, from accepting it to handing it over. It shows the next thing to do. */
function JobPage({ id }: { id: string }) {
  const j = now().mine.find((x) => x.id === id), [code, setCode] = useState(''), [wrong, setWrong] = useState(''), [asking, setAsking] = useState<'' | 'different' | 'big' | 'back' | 'problem'>(''), [what, setWhat] = useState('');
  const [busy, run] = useBusy((b) => setWrong(b.code ?? b.what ?? '')), close = () => { setAsking(''); setWhat(''); setWrong(''); };
  // Turned over to someone else, or finished on another phone.
  if (!j) return <><Head title="Delivery" back="/drive" /><div class="page"><Empty title="This delivery has moved on" icon="truck" action={<a class="btn" href="/drive">See your deliveries</a>}>It isn’t with you any more.</Empty></div></>;
  const food = j.side === 'food', shop = j.stage === 1 || !!j.back, at = j.stage === 1 ? (j.here ? 1 : 0) : 2;
  const leave = (to: string, say: string) => run(async () => { await act(to, { id }); toast(say); go('/drive', { replace: true }); });
  return (
    <><Head title={nextUp(j)} back="/drive" />
      <div class="page two job">
        <div>
          {!j.back && <ol class="stages" aria-label="Progress">{['To the shop', 'Check it', 'To the buyer'].map((n, i) => <li key={n} class={i <= at ? 'on' : ''} aria-current={i === at ? 'step' : undefined}>{n}</li>)}</ol>}
          {j.test && <p class="aside"><Ic name="ask" size={20} />This is a test order from the Malete team.</p>}
          {(j.stage === 2 || !j.here) && <section class="current">
            <h2>{shop ? j.shop : j.buyer}</h2><p>{shop ? j.area : j.place}</p>{j.note && !shop && <p class="said">“{j.note}”</p>}
            <div class="both"><a class="btn soft" href={map(shop ? `${j.shop}, ${j.area}` : j.place)} target="_blank" rel="noopener"><Ic name="pin" size={22} />Map</a><a class="btn soft" href={tel(shop ? j.shopPhone : j.buyerPhone)}><Ic name="call" size={22} />Call</a></div>
          </section>}
          {j.back ? <p class="aside"><Ic name="clock" size={20} />This closes when {j.shop} says they have it.</p> : j.stage === 1 ? (!j.here ? <button class="btn go" disabled={busy} onClick={() => run(() => act('here', { id }))}>I’m at the shop</button> : (
            <>
              {food ? <p class="lead">Check that the food is packed and closed.</p> : <>{j.video && <><p class="lead">Watch the video. Is this the same item?</p><Video j={j} load /></>}<Score o={j} /></>}
              <button class="btn go" disabled={busy} onClick={() => run(async () => { await act('collect', { id }); toast(`Now take it to ${j.buyer}`); scrollTo(0, 0); })}>{food ? 'I have it' : 'It’s the same, I have it'}</button>
              {!food && <div class="both"><button class="btn soft" onClick={() => setAsking('different')}>It’s different</button><button class="btn soft" onClick={() => setAsking('big')}>It’s too big</button></div>}
            </>
          )) : !j.here ? <button class="btn go" disabled={busy} onClick={() => run(() => act('here', { id, door: true }))}>I’m at the door</button> : (
            <form class="handing" noValidate onSubmit={(e) => { e.preventDefault(); if (code.length !== 4) { setWrong('Enter the 4 digits'); toFirstError(); return; } run(async () => { await act('done', { id, code }); toast(j.pay > 0 && !j.test ? `Delivered. You earned ${naira(j.pay)}.` : 'Delivered. Well done.'); go('/drive', { replace: true }); }); }}>
              <p class="lead">{food ? `Give ${j.buyer} the food, then ask for the code.` : `Let ${j.buyer} check it, then ask for the code.`}</p>
              <Field label={`${j.buyer}’s 4-digit code`} error={asking ? undefined : wrong}>{(p) => <input class="input codebox" inputMode="numeric" maxLength={4} autocomplete="off" value={code} onInput={(e) => { setCode(e.currentTarget.value.replace(/\D/g, '')); setWrong(''); }} {...p} />}</Field>
              <button class="btn go" disabled={busy}>Delivered</button>
              <button type="button" class="btn soft go" onClick={() => setAsking('back')}>They don’t want it</button>
            </form>
          )}
          {j.problem && <p class="aside"><Ic name="clock" size={20} />We’re looking into it, and we’ll call you.</p>}
          {j.stage === 1 ? <button class="link red" disabled={busy} onClick={() => leave('drop', 'Given to another biker')}>I can’t do this one</button> : !j.back && <button class="link red" onClick={() => setAsking('problem')}>I can’t deliver this</button>}
        </div>
        <aside><h2>Package</h2><Package j={j} />{j.pay > 0 && <p class="worth"><span>You earn</span><b>{naira(j.pay)}</b></p>}<p class="hint">{j.id}</p></aside>
      </div>
      {(asking === 'different' || asking === 'big') && <Sheet title={asking === 'big' ? 'Too big for your bike?' : 'Is it the wrong item?'} onClose={close}><p>Leave it at the shop. We’ll tell {j.shop}.</p><div class="both"><button class="btn soft" onClick={close}>Go back</button><button class="btn" disabled={busy} onClick={() => leave(asking === 'big' ? 'too-big' : 'mismatch', 'Thank you. Leave it at the shop.')}>Yes, leave it</button></div></Sheet>}
      {asking === 'back' && <Sheet title="Why don’t they want it?" onClose={close}><div class="choices">{reasons.map((t) => <label key={t}><input type="radio" name="back" checked={what === t} onChange={() => setWhat(t)} />{t}</label>)}</div>
        <button class="btn" disabled={busy || !what} onClick={() => run(async () => { await act('back', { id, why: what }); close(); scrollTo(0, 0); })}>Take it back</button></Sheet>}
      {asking === 'problem' && <Sheet title="What happened?" onClose={close}><div class="pills">{troubles.map((t) => <button type="button" class="pill" key={t} aria-pressed={what === t} onClick={() => { setWhat(t); setWrong(''); }}>{t}</button>)}</div>
        <Field label="Tell us more" error={wrong}>{(p) => <textarea class="input" rows={3} maxLength={300} value={what} onInput={(e) => { setWhat(e.currentTarget.value); setWrong(''); }} {...p} />}</Field>
        <button class="btn" disabled={busy} onClick={() => { if (what.trim().length < 5) { setWrong('Tell us what happened'); return; } run(async () => { await act('problem', { id, what }); close(); toast('We’ll call you'); }); }}>Send</button></Sheet>}
    </>
  );
}

// ——— Getting paid

/** What's ready, what they asked for, and how often they get it. The sums come from the server. */
function Purse() {
  const m = now().money!, [busy, run] = useBusy(), asked = m.payouts.filter((p) => p.status === 'waiting').reduce((n, p) => n + p.sum, 0), last = m.payouts[0], bank = driver().bank;
  const [name, sum] = asked ? ['Your payout', asked] : m.ready ? ['Ready', m.ready] : ['Coming', m.coming];
  return (
    <>
      <section class="purse"><small>{name}</small><b>{naira(sum)}</b>
        {asked ? <button class="btn white go" disabled>Requested</button>
          : m.ready && !bank ? <a class="btn white go" href="/drive/me">Add your bank account</a>
          : <button class="btn white go" disabled={busy || !m.ready} onClick={() => run(async () => { await act('payout'); toast(`You asked for ${naira(m.ready)}`); })}>{m.ready || !m.every ? 'Request payout' : opensAt(m.every, m.opens)}</button>}
        {asked > 0 && m.ready > 0 && <p>{naira(m.ready)} more is ready</p>}
      </section>
      {last?.status === 'back' && <div class="fix"><Ic name="bank" /><div><b>We couldn’t send {naira(last.sum)}</b><p>{last.note}</p></div></div>}
      <ul class="earns">{([['Today', m.today], ['This week', m.week], ['This month', m.month]] as [string, number][]).map(([t, n]) => <li key={t}><small>{t}</small><b>{naira(n)}</b></li>)}</ul>
      <Pick label={m.every ? 'Get paid' : 'How often do you want your pay?'} name="every" options={payOften.map(([, t]) => t)} value={often(m.every)} onPick={(t) => { const [k] = payOften.find(([, x]) => x === t)!; if (k !== m.every) run(() => act('every', { every: k })); }} />
    </>
  );
}
const paidHow: Record<Payout['status'], string> = { waiting: 'Requested', sent: 'Sent', back: 'Not sent' };
function Done() {
  const { past, money } = now(), [all, setAll] = useState(false), list = money?.payouts ?? [];
  const state = (p: Past) => (p.paid ? 'Paid' : p.asked ? 'Requested' : p.ready ? 'Ready' : 'Coming');
  return (
    <><Head title="Earnings" /><div class="page two">
      <div>{money && <Purse />}
        {list.length > 0 && <section class="paidout"><h2>Payouts</h2><ul class="orders past">{list.slice(0, all ? list.length : 4).map((p) => <li key={p.id}><div><span class="what"><b>{naira(p.sum)}</b><small>{count(p.count, 'delivery', 'deliveries')}, {lower(when(p.done || p.at))}</small></span><span class={`state ${p.status}`}>{paidHow[p.status]}</span></div></li>)}</ul>{list.length > 4 && !all && <button class="link" onClick={() => setAll(true)}>See all {list.length}</button>}</section>}
      </div>
      <section><h2>Your deliveries</h2>
        {!past.length ? <p class="lead quiet">Nothing yet. Deliveries you finish show here.</p> : <ul class="orders past">{past.map((p) => <li key={p.id}><div><span class="what"><b>{p.shop} to {p.place}</b><small>{when(p.at)}{p.test ? ', test' : p.back ? ', taken back' : ''}</small></span>{p.pay > 0 && !p.test && <span class="price">{naira(p.pay)}<small class={p.paid ? 'yes' : ''}>{state(p)}</small></span>}</div></li>)}</ul>}
      </section>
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
      {!phoneApp && <Alerts title="Alerts on this phone" url="/drive">Hear about deliveries, even when this page is closed.</Alerts>}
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
  // Paused, but what they earned is still theirs.
  if (me?.status === 'paused' && /^\/drive\/(done|me)$/.test(path)) return <AppFrame title="Malete bikers" path={path} cut={live.cut}><main><div class="alone"><a class="link" href="/drive" data-back><Ic name="back" size={20} />Back</a></div>{path === '/drive/me' ? <Details /> : <Done />}</main></AppFrame>;
  if (!me || me.status !== 'approved') return <AppFrame><Enter scene={<Road />} steps={me && me.status !== 'waiting' && me.status !== 'fix' ? undefined : steps} at={at}>{!me || me.status === 'fix' ? <Apply key={me ? 'fix' : 'new'} old={me ?? null} /> : <Hold me={me} />}</Enter></AppFrame>;
  const [, , sub, id = ''] = path.split('/');
  const tabs = ([['/drive', 'Deliveries', 'truck'], ['/drive/done', 'Earnings', 'cash'], ['/drive/me', 'My details', 'me']] as [string, string, IconName][]).map(([href, label, icon]) => ({ href, label, icon, on: path === href || (href === '/drive/me' ? sub === 'help' : href === '/drive' && sub === 'job'), dot: href === '/drive' ? value.mine.length : 0 }));
  return <AppFrame name="Biker" home="/drive" brand={first(value.user.name)} title="Malete bikers" path={path} deep={phoneApp > 0 || sub === 'help' || sub === 'job'} cut={live.cut} tabs={tabs}>{sub === 'help' ? <HelpChat back="/drive/me" onRead={() => live.pull()} /> : sub === 'job' ? <JobPage key={id} id={id} /> : sub === 'done' ? <Done /> : sub === 'me' ? <Details /> : <Work />}<Tour name="bike" /></AppFrame>;
}

startApp(live);
render(<App />, document.getElementById('app')!);
