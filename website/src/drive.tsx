/** The drivers' side: joining, sending papers, and doing deliveries. */
import './old';
import { render } from 'preact';
import { useEffect, useState } from 'preact/hooks';
import { Agree, Enter, Join, LogIn, NewPassword } from './account';
import { Alerts, forgetPhone } from './alerts';
import { Live, post, useBusy, type Bad, type User, type Who } from './api';
import { useDraft } from './draft';
import { AppFrame, startApp } from './frame';
import type { IconName } from './icons';
import { go, setInside, usePath } from './router';
import { Draw, Empty, Field, Head, Ic, Paper, Pick, Sheet, Switch, toFirstError, Waiting } from './ui';
import { count, first, lower, naira, phoneOk, phoneText, small, toast, useShared, when } from './words';

interface Job { id: string; shop: string; area: string; place: string; pay: number; count: number; packed: number; test: boolean; stage: 1 | 2 }
interface Mine extends Job { shopPhone: string; buyer: string; buyerPhone: string; note: string; video: string; /** What the AI noticed in the video. */ look: string[]; back: string; problem: string; lines: { name: string; option: string; qty: number }[] }
interface Me { status: 'waiting' | 'fix' | 'approved' | 'declined' | 'paused'; note: string; duty: boolean; byEmail: boolean; vehicle: string; plate: string; area: string; idKind: string; backer: string; backerPhone: string; face: string; paper: string; licence: string; ride: string; bank: { bank: string; number: string; name: string } | null }
interface State { user: User; driver: Me | null; free: Job[]; mine: Mine[]; past: { id: string; shop: string; place: string; at: number; pay: number; test: boolean; back: boolean }[]; pay: number }

const live = new Live<State>('driver/state', () => true, 12000, (s) => { noticeNew(s); return s; });
const act = (at: string, body?: object) => live.post(`driver/${at}`, body);
const now = () => live.value!;
let seen: Set<string> | null = null;
/** Buzzes when a delivery appears while the page is open. */
function noticeNew(s: State) {
  const ids = s.free.map((j) => j.id);
  if (seen && ids.some((i) => !seen!.has(i))) navigator.vibrate?.([200, 100, 200]);
  seen = new Set(ids);
}
setInside((p) => /^\/drive(\/|$)/.test(p));
const tel = (p: string) => `tel:${p.replace(/ /g, '')}`;
const map = (t: string) => `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(`${t}, Malete, Kwara`)}`;
const Road = () => <div class="stretch"><Draw what="rider" /></div>;

// ——— Before joining

const Landing = () => (
  <>
    <header class="top"><a class="brand" href="/"><img src="/mark.svg?2" alt="" width="40" height="40" />Malete Marketplace</a><nav aria-label="Main"><a href="/drive/login">Log in</a></nav></header>
    <main class="landing">
      <section class="opening"><div><h1>Deliver for shops in Malete</h1><p class="lead">Buyers order in the app. You collect it from the shop and take it to them. You choose when you work.</p><a class="btn" href="/drive/join">Apply to deliver</a></div><div class="stretch"><Draw what="rider" /></div><div class="road" /></section>
      <section class="walk"><h2>What happens on a delivery</h2>
        <ol>
          <li><b>Your phone tells you</b>We send an alert and an email when something is ready. The first driver to accept gets it.</li>
          <li><b>You collect it</b>Watch the seller’s short video and check it’s the same item before you take it.</li>
          <li><b>You take it to the buyer</b>They check it and give you a 4-digit code. Type it in, and the delivery is done.</li>
        </ol></section>
      <section class="need"><h2>What you’ll need</h2>
        <ul>{([['phone', 'A phone with internet'], ['truck', 'A motorbike, tricycle, car, van or bicycle'], ['cardi', 'Your ID, and a rider’s or driver’s licence unless you ride a bicycle'], ['me', 'Someone who can speak for you, and their phone number']] as [IconName, string][]).map(([i, t]) => <li key={t}><span class="blob"><Ic name={i} /></span>{t}</li>)}</ul>
        <p class="lead">We check every application before anyone starts. Your papers are only seen by the Malete team.</p><a class="btn" href="/drive/join">Apply to deliver</a></section>
    </main>
    <footer class="base"><a href="/">Sell on Malete</a><a href="/terms">Terms</a><a href="/privacy">Privacy</a></footer>
  </>
);

async function welcome(w: Who) { live.who = w; await live.pull(); go('/drive', { replace: true, force: true }); }

const vehicles = ['Motorbike', 'Tricycle', 'Car', 'Van', 'Bicycle'], ids = ['National ID (NIN)', 'Voter’s card', 'Driver’s licence', 'International passport'];
function Apply({ old }: { old: Me | null }) {
  const [d, setD] = useState({ vehicle: old?.vehicle ?? '', plate: old?.plate ?? '', area: old?.area ?? '', idKind: old?.idKind ?? '', backer: old?.backer ?? '', backerPhone: old?.backerPhone ?? '', face: old?.face ?? '', paper: old?.paper ?? '', licence: old?.licence ?? '', ride: old?.ride ?? '' });
  const [bad, setBad] = useState<Bad>({}), show = (b: Bad) => { setBad(b); toFirstError(); }, [busy, run] = useBusy(show);
  const set = (k: keyof typeof d) => (v: string) => { setD((o) => ({ ...o, [k]: v })); setBad(({ [k]: _, ...r }) => r); };
  const motor = d.vehicle !== 'Bicycle', it = d.vehicle ? lower(d.vehicle) : 'vehicle';
  const send = (e: Event) => {
    e.preventDefault();
    const b = Object.fromEntries(Object.entries({
      vehicle: !d.vehicle && 'Choose what you’ll deliver with', plate: motor && d.plate.trim().length < 5 && 'Enter the plate number', ride: !d.ride && `Add a photo of your ${it}`, licence: motor && !d.licence && 'Add a photo of your licence',
      area: d.area.trim().length < 3 && 'Tell us where you’ll be working', face: !d.face && 'Add a clear photo of your face', idKind: !d.idKind && 'Choose the ID you’re sending', paper: !d.paper && 'Add a photo of your ID',
      backer: d.backer.trim().length < 2 && 'Enter their full name', backerPhone: !phoneOk(d.backerPhone) && 'Enter an 11-digit number',
    }).filter(([, v]) => v)) as Bad;
    if (Object.keys(b).length) return show(b);
    run(async () => { await act('apply', d); scrollTo(0, 0); });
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
      <Pick label="Which ID are you sending?" name="idKind" options={ids} value={d.idKind} onPick={set('idKind')} error={bad.idKind} />
      <Paper label="Your ID" hint="All four corners, easy to read" icon="cardi" kind="private" value={d.paper} onValue={set('paper')} error={bad.paper} />
      <h2>Someone who can speak for you</h2>
      <p class="hint below">An adult who knows you well. We’ll call them before we approve you.</p>
      <Field label="Their full name" value={d.backer} onInput={(e) => set('backer')(e.currentTarget.value)} error={bad.backer} />
      <Field label="Their phone number" type="tel" value={d.backerPhone} onInput={(e) => set('backerPhone')(e.currentTarget.value)} onBlur={() => phoneOk(d.backerPhone) && set('backerPhone')(phoneText(d.backerPhone))} error={bad.backerPhone} />
      <button class="btn" disabled={busy}>{busy ? 'Sending…' : 'Send my application'}</button>
      <p class="other">Only the Malete team sees your papers. <a href="/privacy">How we keep them</a></p>
    </form>
  );
}

const leaveNow = async () => { await forgetPhone(); await live.logOut(); go('/drive', { force: true }); };
/** Sent, declined or paused: nothing to do but wait or read why. */
function Hold({ me }: { me: Me }) {
  const [t, say] = { waiting: ['We’re checking your application', 'We look at your papers and call the person you named. We’ll email you as soon as we’re done.'], declined: ['We can’t take you on', me.note], paused: ['Your driver account is paused', me.note], fix: ['', ''], approved: ['', ''] }[me.status];
  return (
    <div class="form hold"><h1>{t}</h1><p class="lead">{say}</p>
      {me.status === 'waiting' && <Alerts title="Know when you’re approved" url="/drive">Your phone tells you as soon as we’ve checked your papers.</Alerts>}
      {me.status === 'paused' && <p>Reply to our email if you think this is a mistake.</p>}
      <button class="link" onClick={leaveNow}><Ic name="out" size={20} />Log out</button></div>
  );
}

// ——— Working

function Work() {
  const { driver, free, mine, user, pay } = now(), me = driver!, [busy, run] = useBusy();
  const title = mine.length ? (mine.length === 1 ? 'You have a delivery' : `You have ${mine.length} deliveries`) : !me.duty ? `Hello, ${first(user.name)}` : free.length ? `${count(free.length, 'delivery', 'deliveries')} ready` : 'Waiting for the next one';
  return (
    <>
      <section class={`facade drive${me.duty ? '' : ' closed'}`}>
        <div class="says"><h1>{title}</h1>
          <Switch on={me.duty} label={me.duty ? 'Ready for deliveries' : 'Not working'} onChange={(on) => run(() => act('duty', { on }))}>{me.duty ? 'We tell you when something is ready' : 'Turn this on when you want to work'}</Switch></div>
        {me.duty && <Draw what="rider" />}<div class="road" aria-hidden="true" />
      </section>
      <div class="page two">
        <div>
          {mine.map((j) => <Current key={j.id} j={j} />)}
          {me.duty ? (
            <section><h2>{mine.length ? 'More deliveries' : 'Ready to collect'}</h2>
              {!free.length ? <p class="lead quiet">Nothing right now. {mine.length ? '' : 'We’ll tell you the moment something is ready.'}</p> : (
                <ul class="jobs">{free.map((j) => (
                  <li key={j.id}><div class="trip"><span><small>From</small><b>{j.shop}</b>{j.area}</span><span><small>To</small><b>{j.place}</b></span></div>
                    <p>{count(j.count, 'item')}, ready {lower(when(j.packed))}{j.test && '. This is a test.'}</p>
                    <button class="btn" disabled={busy} onClick={() => run(async () => { await act('take', { id: j.id }); toast('It’s yours. Go to the shop to collect it.'); scrollTo(0, 0); })}>Accept{j.pay > 0 && <> and earn {naira(j.pay)}</>}</button></li>
                ))}</ul>
              )}
            </section>
          ) : !mine.length && <p class="lead quiet">Turn on “Ready for deliveries” to see what’s waiting to be collected.</p>}
        </div>
        <aside>
          <Alerts title="Get deliveries on your phone" url="/drive" quiet>Your phone rings the moment something is ready, even when this page is closed. The first driver to accept gets it.</Alerts>
          <a class="row boxed" href="/drive/done"><span class="blob"><Ic name="chk" /></span><span><b>{count(now().past.filter((p) => !p.test).length, 'delivery', 'deliveries')} done</b><small>{pay > 0 ? `${naira(now().past.reduce((n, p) => n + (p.test ? 0 : p.pay), 0))} earned` : 'See where you’ve been'}</small></span><Ic name="right" size={20} /></a>
        </aside>
      </div>
    </>
  );
}

const sentBack: Record<string, [string, string]> = { 'It’s the wrong item': ['It’s the wrong item', 'It isn’t what they ordered'], 'It’s damaged': ['It’s damaged', 'Broken, torn or not working'], 'They changed their mind': ['They changed their mind', 'Nothing is wrong with it'] };
function Current({ j }: { j: Mine }) {
  const [code, setCode] = useState(''), [wrong, setWrong] = useState(''), [busy, run] = useBusy((b) => setWrong(b.code ?? '')), [asking, setAsking] = useState(''), [what, setWhat] = useState('');
  const got = j.stage === 2, shop = !got || !!j.back;
  return (
    <section class="current">
      <header><h2>{j.back ? `Take it back to ${j.shop}` : got ? `Take it to ${j.buyer}` : `Collect from ${j.shop}`}</h2><small>{j.id}{j.test && ', a test'}</small></header>
      <address><b>{shop ? j.area : j.place}</b><span><a href={tel(shop ? j.shopPhone : j.buyerPhone)}><Ic name="call" size={20} />Call {shop ? 'the shop' : j.buyer}</a><a href={map(shop ? `${j.shop} ${j.area}` : j.place)} target="_blank" rel="noopener"><Ic name="pin" size={20} />Map</a></span></address>
      {j.note && got && !j.back && <p class="aside"><Ic name="msg" size={20} />“{j.note}”</p>}
      {!got && (
        <>
          {j.look.length > 0 && <div class="fix"><Ic name="ask" /><div><b>Look closely at this one</b>{j.look.map((t) => <p key={t}>{t}</p>)}<p>Our AI noticed this in the seller’s video, and it can be wrong. You decide when you see the item.</p></div></div>}
          <div class="match"><video src={j.video} controls playsInline preload="metadata" aria-label="The seller’s video of the item" /><div><h3>At the shop, watch the video</h3><p>Is this the item in front of you?</p><ul>{j.lines.map((l, i) => <li key={i}>{l.qty > 1 && `${l.qty} × `}{l.name}{l.option && `, ${lower(l.option)}`}</li>)}</ul></div></div>
          <button class="btn go" disabled={busy} onClick={() => run(async () => { await act('collect', { id: j.id }); toast(`Collected. Take it to ${j.buyer}.`); scrollTo(0, 0); })}>It matches, I’ve collected it</button>
          <button class="btn soft go" onClick={() => setAsking('mismatch')}>It doesn’t match</button>
          <div class="outs"><button class="link red" onClick={() => setAsking('big')}>It’s too big for my bike</button><button class="link red" onClick={() => setAsking('drop')}>I can’t collect this</button></div>
        </>
      )}
      {got && j.back && <p>{j.back === 'Nobody answered' ? 'We couldn’t reach them either.' : `${j.buyer} didn’t take it.`} Give it to the seller, and ask them to tap “I have it back”.</p>}
      {got && !j.back && (
        <>
          {j.problem ? <p class="aside"><Ic name="clock" size={20} />You told us about a problem. We’ll call you soon. Keep the item safe.</p> : null}
          <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('done', { id: j.id, code }); toast('Delivered. Well done.'); }); }}>
            <p class="first">Let {j.buyer} check it first. Then ask for their code.</p>
            <Field label={`${j.buyer}’s 4-digit code`} error={wrong} hint="It’s on the order in their app.">{(p) => <input class="input codebox" inputMode="numeric" maxLength={4} autocomplete="off" value={code} onInput={(e) => { setCode(e.currentTarget.value); setWrong(''); }} {...p} />}</Field>
            <button class="btn" disabled={busy}>It’s delivered</button>
          </form>
          <div class="outs"><button class="link red" onClick={() => setAsking('back')}>They don’t want it</button>{!j.problem && <button class="link red" onClick={() => setAsking('problem')}>I can’t deliver it</button>}</div>
        </>
      )}
      {asking === 'mismatch' && <Sheet title="Is it a different item?" onClose={() => setAsking('')}><p>Don’t take it. We’ll ask the seller to film the right one and send a driver again.</p><div class="both"><button class="btn soft" onClick={() => setAsking('')}>Look again</button><button class="btn red" disabled={busy} onClick={() => run(async () => { await act('mismatch', { id: j.id }); toast('Thank you. You can leave it with the seller.'); })}>It’s different</button></div></Sheet>}
      {asking === 'big' && <Sheet title="Is it too big to carry?" onClose={() => setAsking('')}><p>Leave it at the shop. The seller and the buyer will agree on how to get it there, and you won’t have this delivery any more.</p><div class="both"><button class="btn soft" onClick={() => setAsking('')}>I can carry it</button><button class="btn red" disabled={busy} onClick={() => run(async () => { await act('too-big', { id: j.id }); toast('Thank you. You can leave it with the seller.'); })}>It’s too big</button></div></Sheet>}
      {asking === 'back' && <Sheet title="Why don’t they want it?" onClose={() => setAsking('')}><p>Keep it with you and take it back to {j.shop}. We’ll tell the seller.</p>
        <div class="choices">{Object.entries(sentBack).map(([v, [t, s]]) => <label key={v}><input type="radio" name="back" checked={what === v} onChange={() => setWhat(v)} />{t}<small>{s}</small></label>)}</div>
        <button class="btn" disabled={busy || !sentBack[what]} onClick={() => run(async () => { await act('back', { id: j.id, why: what }); setAsking(''); toast(`Take it back to ${j.shop}.`); scrollTo(0, 0); })}>Take it back to the shop</button></Sheet>}
      {asking === 'drop' && <Sheet title="Give this delivery back?" onClose={() => setAsking('')}><p>Another driver will be asked to collect it.</p><div class="both"><button class="btn soft" onClick={() => setAsking('')}>Keep it</button><button class="btn red" disabled={busy} onClick={() => run(async () => { await act('drop', { id: j.id }); toast('Given back'); })}>Give it back</button></div></Sheet>}
      {asking === 'problem' && <Sheet title="What happened?" onClose={() => setAsking('')}>
        <p>Keep the item with you. We’ll call you about what to do next.</p>
        <div class="pills">{['They’re not answering', 'I can’t find the place', 'I had an accident'].map((t) => <button type="button" class="pill" key={t} aria-pressed={what === t} onClick={() => setWhat(t)}>{t}</button>)}</div>
        <Field label="In your own words">{(p) => <textarea class="input" rows={3} maxLength={300} value={what} onInput={(e) => setWhat(e.currentTarget.value)} {...p} />}</Field>
        <button class="btn" disabled={busy || what.trim().length < 5 || !!sentBack[what]} onClick={() => run(async () => { await act('problem', { id: j.id, what }); setAsking(''); toast('Sent. We’ll call you.'); })}>Tell the Malete team</button></Sheet>}
    </section>
  );
}

function Done() {
  const { past, pay } = now(), real = past.filter((p) => !p.test), week = real.filter((p) => p.at > Date.now() - 7 * 864e5), sum = (l: typeof past) => l.reduce((n, p) => n + p.pay, 0);
  return (
    <><Head title="Deliveries done" /><div class="page">
      {!past.length ? <Empty title="No deliveries yet" action={<a class="btn" href="/drive">See what’s ready</a>}>Each one you finish is kept here.</Empty> : (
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
      <Alerts title="Alerts on this phone" url="/drive">Your phone rings the moment something is ready, even when this page is closed.</Alerts>
      <Switch on={me.byEmail} label="Email me about deliveries" onChange={(on) => run(() => act('by-email', { on }))}>Sent to {user.email} when something is ready</Switch>
      <form noValidate onSubmit={(e) => { e.preventDefault(); setBad({}); run(async () => { await post('account', { ...d, for: 'driver' }); await live.pull(); saved(); toast('Details saved'); }); }}>
        <h2>You</h2>
        <Field label="Full name" autocomplete="name" {...box('name')} /><Field label="Phone number" type="tel" autocomplete="tel" {...box('phone')} hint="Sellers and buyers call you on this." />
        <h2>Where we send your money</h2>
        <Field label="Bank" {...box('bank')} /><Field label="Account number" inputMode="numeric" maxLength={12} autocomplete="off" {...box('number')} /><Field label="Name on the account" {...box('holder')} />
        <div class="savebar"><button class="btn" disabled={!changed || busy}>Save changes</button></div>
      </form>
      <NewPassword />
      <p class="legal"><a href="/terms" target="_blank" rel="noopener">Terms</a><a href="/privacy" target="_blank" rel="noopener">Privacy</a></p>
      <button class="link red" onClick={leaveNow}><Ic name="out" size={20} />Log out</button>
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
  if (phase !== 'ready') return <Waiting phase={phase} why={live.why} retry={() => live.start()} />;
  const at = !who ? (coding ? 1 : 0) : me && me.status !== 'fix' ? 3 : 2, steps = ['You', 'Your email', 'Your papers', 'We check'];
  if (!who || !value) return <AppFrame>{path === '/drive/join' ? <Enter scene={<Road />} steps={steps} at={at}><Join title="Apply to deliver" login="/drive/login" onStep={setCoding} onWho={welcome} /></Enter>
    : path === '/drive/login' ? <Enter scene={<Road />}><LogIn title="Log in to deliver" onWho={welcome}><p class="other">New here? <a href="/drive/join">Apply to deliver</a></p></LogIn></Enter> : <Landing />}</AppFrame>;
  if (!who.agreed) return <AppFrame><Enter scene={<Road />}><Agree onYes={() => live.post('agree')} onOut={leaveNow} points={[
    'Compare each item with the seller’s video before you take it. If it’s different, leave it at the shop.', 'Let the buyer check it, then ask for their code. Never ask for the code first.', 'If they don’t want it, take it back to the shop.',
    'You see what a delivery pays before you accept it.', 'Look after each item until you hand it over, and tell us straight away if something goes wrong.', 'Keep people’s addresses and numbers private.']} /></Enter></AppFrame>;
  if (!me || me.status !== 'approved') return <AppFrame><Enter scene={<Road />} steps={me && me.status !== 'waiting' && me.status !== 'fix' ? undefined : steps} at={at}>{!me || me.status === 'fix' ? <Apply key={me ? 'fix' : 'new'} old={me ?? null} /> : <Hold me={me} />}</Enter></AppFrame>;
  const [, , sub] = path.split('/');
  const tabs = ([['/drive', 'Deliveries', 'truck'], ['/drive/done', 'Done', 'chk'], ['/drive/me', 'My details', 'me']] as [string, string, IconName][]).map(([href, label, icon]) => ({ href, label, icon, on: path === href, dot: href === '/drive' ? value.mine.length : 0 }));
  return <AppFrame name="Driver" home="/drive" brand={first(value.user.name)} title="Malete drivers" path={path} tabs={tabs}>{sub === 'done' ? <Done /> : sub === 'me' ? <Details /> : <Work />}</AppFrame>;
}

startApp(live);
render(<App />, document.getElementById('app')!);
