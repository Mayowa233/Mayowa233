import { useState } from 'preact/hooks';
import { go } from '../router';
import { useBusy } from '../api';
import { accept, bringIt, buyerPaid, cancelOrder, chatFor, count, dayOf, earns, first, foodReady, gotBack, handOver, haveItIn, isFood, isOpen, lower, naira, now, orderSays, sendBiker, setOff, small, stages, toast, total, until, untaken, when, type Order } from '../store';
import { Draw, Empty, Field, Head, Ic, InApp, Sheet, Thumb } from '../ui';

const tone = (o: Order) => (o.cancelled ? 'field' : o.stage === 3 ? 'sage' : o.stage === 0 ? 'sand' : o.way === 'delivery' ? 'peach' : 'sky');

export function Orders() {
  const [tab, setTab] = useState<'open' | 'done'>('open');
  const open = now().orders.filter(isOpen).sort((a, b) => a.stage - b.stage || a.at - b.at), done = now().orders.filter((o) => !isOpen(o));
  const list = tab === 'open' ? open : done;
  return (
    <>
      <Head title="Orders" />
      <div class="page">
        <div class="tabs" role="tablist" aria-label="Orders">
          <button role="tab" aria-selected={tab === 'open'} onClick={() => setTab('open')}>To do{open.length > 0 && ` (${open.length})`}</button>
          <button role="tab" aria-selected={tab === 'done'} onClick={() => setTab('done')}>Finished</button>
        </div>
        {!list.length ? <Empty title={tab === 'open' ? 'No orders right now' : 'Nothing finished yet'} action={tab === 'open' && !now().items.length ? <a class="btn" href="/items/new">{isFood() ? 'Add a dish' : 'Add an item'}</a> : undefined}>{tab === 'open' ? 'New orders show up here.' : 'Orders you’ve finished show up here.'}</Empty> : (
          <ul class="orders">
            {list.map((o) => (
              <li key={o.id}><a href={`/orders/${o.id}`}>
                <span class="stack">{o.lines.slice(0, 2).map((l, i) => <Thumb key={i} src={l.photo} size={76} tone={tone(o)} />)}</span>
                <span class="what"><b>{o.buyer}</b><span>{o.lines.map((l) => `${l.qty > 1 ? `${l.qty} × ` : ''}${l.name}${l.option ? `, ${lower(l.option)}` : ''}`).join('; ')}</span><small>{o.id}, {lower(when(o.at))}</small></span>
                <span class="state"><strong class={!o.stage && !o.cancelled && !o.waitDay ? 'now' : ''}>{orderSays(o)}</strong>{o.test && <small>Test order</small>}</span>
                <span class="price">{naira(total(o))}</span>
              </a></li>
            ))}
          </ul>
        )}
      </div>
    </>
  );
}

/** How well the video matches the listing. */
export const Score = ({ o }: { o: { score: number | null; checking?: boolean; look: string[] } }) => (o.checking ? <p class="aside"><Ic name="clock" size={20} />Checking the video</p> : o.score === null ? null
  : <div class={`scored ${o.score >= 75 ? 'good' : o.score >= 50 ? 'fair' : 'low'}`}><b>{o.score}%</b><div><span>{o.score >= 75 ? 'It matches the listing' : o.score >= 50 ? 'It partly matches the listing' : 'It may be the wrong item'}</span>{o.look.map((t) => <small key={t}>{t}</small>)}</div></div>);

/** A biker is called, or the seller takes it to the buyer. */
function Yes({ o, label, off }: { o: Order; label: string; off?: boolean }) {
  const [busy, run] = useBusy(), yes = (self: boolean) => run(async () => { await accept(o.id, self); toast(o.way === 'delivery' && !self ? 'Accepted. We’re finding a biker.' : 'Accepted'); });
  return <><button class="btn go" disabled={busy || off} onClick={() => yes(false)}>{label}</button>{o.way === 'delivery' && <Bring o={o} busy={busy || !!off} onBring={() => yes(true)} />}</>;
}
const Bring = ({ o, busy, onBring }: { o: Order; busy: boolean; onBring: () => void }) => <button class="btn soft" disabled={busy} onClick={onBring}>I’ll take it there{o.trip > 0 && `, +${naira(o.trip)}`}</button>;

/** The item is recorded in the app, and accepted once the seller has seen the score. */
function Record({ o }: { o: Order }) {
  if (!o.video) return <><p>Take a {10 * Math.min(3, o.lines.length)}-second video of what you’re sending.</p><InApp to={`orders/${o.id}`} class="btn go"><Ic name="cam" size={22} />Record the item</InApp></>;
  return <><video class="inline" src={o.video} controls playsInline preload="none" aria-label="Your video" /><Score o={o} /><Yes o={o} label="Accept" off={o.checking} /><InApp to={`orders/${o.id}`} class="btn soft"><Ic name="cam" size={22} />Record it again</InApp></>;
}

/** Yes, or the day they'll have it. A kitchen can only say yes. */
function Answer({ o }: { o: Order }) {
  const [days, setDays] = useState(0), [busy, run] = useBusy(), food = isFood();
  return (
    <>
      {o.waitDay > 0 && !o.video && <p class="aside"><Ic name="clock" size={20} />{`You said you’ll have it ${dayOf(o.waitDay)}. ${o.waitOk ? `${o.buyer} is happy to wait.` : `${o.buyer} hasn’t answered yet.`}`}</p>}
      {food ? <Yes o={o} label="Accept and cook" /> : <Record o={o} />}
      {!food && !o.video && (
        <fieldset class="days"><legend>{o.waitDay ? 'I need more time' : 'I’ll have it in'}</legend>
          <div class="pills">{Array.from({ length: now().most }, (_, i) => i + 1).map((n) => <button type="button" class="pill" key={n} aria-pressed={days === n} onClick={() => setDays(days === n ? 0 : n)}>{count(n, 'day')}</button>)}</div>
          {days > 0 && <button class="btn soft" disabled={busy} onClick={() => run(async () => { await haveItIn(o.id, days); setDays(0); toast(`We’ve asked ${o.buyer} to wait`); })}>Ask {o.buyer} to wait {count(days, 'day')}</button>}
        </fieldset>
      )}
      <p class="by"><Ic name="clock" size={18} />{o.video ? 'Accept it' : 'Answer'} before {o.waitDay ? `the end of the day ${dayOf(o.waitDay)}` : until(o.answerBy)}, or the order is cancelled.</p>
    </>
  );
}

/** Where the money for a finished order is. */
function Money({ o }: { o: Order }) {
  if (o.test) return null;
  if (o.settledAt) return <p class="aside"><Ic name="chk" size={20} />We sent you {naira(earns(o))}, {lower(when(o.settledAt))}.</p>;
  if (o.report) return <div class="fix"><Ic name="ask" /><div><b>The buyer reported a problem</b><p>{o.report} We’ll call you to sort it out. The money stays with us until then.</p></div></div>;
  return <p class="aside"><Ic name="bank" size={20} /><span>{o.dueAt > Date.now() ? `We keep the ${naira(earns(o))} until ${until(o.dueAt)}, in case the buyer reports a problem. Then we send it to you.` : `We’re sending you ${naira(earns(o))}.`}{!now().bank && <> <a href="/settings">Add your bank account</a></>}</span></p>;
}

export function OrderPage({ id }: { id: string }) {
  const o = now().orders.find((x) => x.id === id);
  const [stopping, setStopping] = useState<'' | 'stop' | 'untaken'>(''), [code, setCode] = useState(''), [wrong, setWrong] = useState('');
  const [busy, run] = useBusy((b) => setWrong(b.code ?? ''));
  if (!o) return <><Head title="Order" back="/orders" /><div class="page"><Empty title="We can’t find that order" action={<a class="btn" href="/orders">See all orders</a>}>It may belong to another shop.</Empty></div></>;
  const { names, at } = stages(o), food = isFood(), rider = o.way === 'delivery' && !o.self, own = o.way === 'seller', who = o.driver && first(o.driver.name), open = isOpen(o);
  const hand = (e: Event) => { e.preventDefault(); run(async () => { await handOver(o.id, code); setCode(''); toast('Handed over. This order is done.'); }); };
  const chat = () => run(async () => go(`/messages/${await chatFor(o)}`)), paid = buyerPaid(o);
  const title = o.cancelled ? 'This order was cancelled' : o.back ? 'It’s coming back to you' : [!o.accepted ? (o.video ? 'Ready to accept' : o.waitDay ? `You’ll have it ${dayOf(o.waitDay)}` : `New order from ${o.buyer}`) : food ? 'Start cooking' : o.video ? 'Ready to accept' : 'Record the item', o.self ? (food ? `Cook it, then take it to ${o.buyer}` : `Take it to ${o.buyer}`) : who ? `${who} is coming to collect it` : 'We’re finding a biker', o.self ? `On your way to ${o.buyer}` : rider ? `${who ?? 'The biker'} is taking it to ${o.buyer}` : own ? `Agree with ${o.buyer} on delivery` : `Waiting for ${o.buyer}`, o.way === 'pickup' ? `${o.buyer} collected it` : `${o.buyer} has it`][o.stage];
  return (
    <>
      <Head title={o.id} back="/orders"><button class="btn soft small" disabled={busy} onClick={chat}><Ic name="msg" size={20} />Message<span class="wideword"> {o.buyer}</span></button></Head>
      <div class={`scene ${tone(o)}`} aria-hidden="true">
        <div class="mini">{(o.stage < 2 || o.self) && o.stage < 3 && !o.cancelled && <img src={small(o.lines[0].photo)} alt="" />}{o.stage === 2 && !rider && !o.self && !o.cancelled && <Draw what="bag" />}</div>
        {((o.stage === 1 && who) || (o.stage === 2 && (rider || o.self))) && !o.cancelled && <Draw what="rider" />}
        <div class="mini">{o.stage === 3 ? <img src={small(o.lines[0].photo)} alt="" /> : <i><Ic name={o.way === 'pickup' ? 'people' : 'home'} size={34} />{first(o.buyer)}</i>}</div>
        <div class="road" />
      </div>
      <div class="page two order">
        <div>
          <h2 class="big">{title}</h2>
          {o.cancelled ? <p class="lead">{o.cancelled} {o.paid && !o.test && 'They have their money back.'}</p> : !o.back && (
            <ol class="stages" aria-label="Progress">{names.map((n, i) => <li key={n} class={i <= at ? 'on' : ''} aria-current={i === at ? 'step' : undefined}>{n}</li>)}</ol>
          )}
          {o.problem && o.stage === 0 && !o.cancelled && <div class="fix"><Ic name="ask" /><div><b>Record it again</b><p>{o.problem} </p></div></div>}
          {own && open && <p class="lead">This is too big for a bike. Deliver it yourself, or let {o.buyer} pick it up.</p>}
        </div>
        <aside class="action">
          {open && !o.stage && !o.accepted && <Answer o={o} />}
          {open && !o.stage && !!o.accepted && food && <><p>Pack it well, then tell {o.buyer} it’s ready.</p><button class="btn go" disabled={busy} onClick={() => run(async () => { await foodReady(o.id); toast(`We’ve told ${o.buyer}.`); })}>It’s ready</button></>}
          {open && !o.stage && !!o.accepted && !food && (
            <>
              <Record o={o} />
              <p class="by"><Ic name="clock" size={18} />{o.video ? 'Accept it' : 'Record and accept it'} before {until(o.filmBy)}, or the order is cancelled.</p>
              {own && <button class="btn soft" disabled={busy} onClick={chat}><Ic name="msg" size={20} />Agree on delivery in the chat</button>}
            </>
          )}
          {open && o.driver && (
            <div class="who">{o.driver.face && <img src={small(o.driver.face)} alt={o.driver.name} />}<div><b>{o.driver.name}</b><span>{o.driver.vehicle}{o.driver.plate && `, ${o.driver.plate}`}</span><a href={`tel:${o.driver.phone.replace(/ /g, '')}`}><Ic name="call" size={18} />{o.driver.phone}</a></div></div>
          )}
          {open && o.stage === 1 && rider && !o.driver && <><p>We’ll tell you who’s coming.</p><Bring o={o} busy={busy} onBring={() => run(async () => { await bringIt(o.id); toast('It’s yours to deliver'); })} /></>}
          {open && o.self && o.phone && <p><a class="link" href={`tel:${o.phone.replace(/ /g, '')}`}><Ic name="call" size={18} />Call {o.buyer}, {o.phone}</a></p>}
          {open && o.stage === 1 && o.self && <><button class="btn go" disabled={busy} onClick={() => run(async () => { await setOff(o.id); toast(`We’ve told ${o.buyer}`); })}>I’m on my way</button><button class="link" disabled={busy} onClick={() => run(async () => { await sendBiker(o.id); toast('We’re finding a biker'); })}>Send a biker instead</button></>}
          {open && o.stage === 1 && <Score o={o} />}
          {open && o.stage === 1 && o.driver && <p>Check their photo before you hand it over.</p>}
          {open && o.stage === 2 && !rider && (
            <form onSubmit={hand} noValidate>
              {own && <><p>If you deliver it, {o.buyer} pays you the delivery fee when it arrives.</p>{o.phone && <p><a class="link" href={`tel:${o.phone.replace(/ /g, '')}`}><Ic name="call" size={18} />Call {o.buyer}, {o.phone}</a></p>}<button type="button" class="btn soft" disabled={busy} onClick={chat}><Ic name="msg" size={20} />Open your chat</button></>}
              <p>Let {o.buyer} check it first, then ask for their code.</p>
              <Field label={`${o.buyer}’s 4-digit code`} error={wrong} hint="It’s on their order.">{(p) => <input class="input codebox" inputMode="numeric" maxLength={4} autocomplete="off" value={code} onInput={(e) => { setCode(e.currentTarget.value); setWrong(''); }} {...p} />}</Field>
              <button class="btn" disabled={busy}>Hand it over</button>
              <button type="button" class="link red" onClick={() => setStopping('untaken')}>They didn’t take it</button>
            </form>
          )}
          {open && o.stage === 2 && rider && (o.back
            ? <><p>{{ 'It’s the wrong item': `${o.buyer} said it’s the wrong item.`, 'It’s damaged': `${o.buyer} said it’s damaged.`, 'Nobody answered': `Nobody answered at ${o.buyer}’s address.` }[o.back] ?? `${o.buyer} changed their mind.`} {who} is bringing it to you.</p><button class="btn" disabled={busy} onClick={() => run(async () => { await gotBack(o.id); toast('Thank you. This order is closed.'); })}>I have it back</button></>
            : <p>{o.buyer} checks it, then gives {who ?? 'the biker'} a code.</p>)}
          {o.stage === 3 && !o.cancelled && <Money o={o} />}
        </aside>
        <div>
          {o.test && <p class="aside"><Ic name="ask" size={20} />This is a test order from the Malete team.</p>}
          {o.note && open && <p class="aside"><Ic name="msg" size={20} />“{o.note}”</p>}
          <h3>What they bought</h3>
          <ul class="lines">{o.lines.map((l, i) => <li key={i}><Thumb src={l.photo} size={76} tone={tone(o)} /><span><b>{l.name}</b><small>{l.option}</small></span><span class="qty">{l.qty > 1 && <b>{l.qty} of them</b>}{naira(l.gets * l.qty)}</span></li>)}</ul>
          <dl class="facts">
            <div><dt>{rider ? 'Going to' : own ? 'They live at' : 'How'}</dt><dd>{o.place}</dd></div>
            <div><dt>Ordered</dt><dd>{when(o.at)}</dd></div>
            {paid > total(o) && <div><dt>{o.buyer} paid, with our fee</dt><dd>{naira(paid)}</dd></div>}
            <div class="sum"><dt>You get, for {count(o.lines.reduce((n, l) => n + l.qty, 0), 'item')}</dt><dd>{naira(total(o))}</dd></div>
            {o.self && <div class="sum"><dt>With delivery</dt><dd>{naira(earns(o))}</dd></div>}
          </dl>
          {o.video && o.stage > 0 && <details class="more"><summary>Your video</summary><video class="inline" src={o.video} controls playsInline preload="none" /></details>}
          {o.stage < 2 && !o.cancelled && <button class="link red" onClick={() => setStopping('stop')}>{own ? 'I can’t send it' : 'I don’t have it any more'}</button>}
        </div>
      </div>
      {stopping && <Stop o={o} untook={stopping === 'untaken'} onClose={() => setStopping('')} />}
    </>
  );
}

const noDeal = 'We couldn’t agree on delivery';
/** Ending an order: the seller can't send it, or the buyer didn't take it. */
function Stop({ o, untook, onClose }: { o: Order; untook: boolean; onClose: () => void }) {
  const why = [...(untook ? ['It’s the wrong item', 'It’s damaged', 'They changed their mind', o.self ? 'Nobody answered' : 'They never came for it'] : ['It’s sold out', isFood() ? 'We can’t make it now' : 'It’s damaged', 'The shop is closed']), ...(o.way === 'seller' ? [noDeal] : [])];
  const [pick, setPick] = useState(''), [busy, run] = useBusy();
  return (
    <Sheet title={untook ? `Why didn’t ${o.buyer} take it?` : 'Why can’t you send it?'} onClose={onClose}>
      <p>{o.buyer} gets their money back and sees your reason.</p>
      <div class="choices">{why.map((w) => <label key={w}><input type="radio" name="why" checked={pick === w} onChange={() => setPick(w)} />{w}{w === 'It’s sold out' && <small>We’ll also set it to 0 in your stock</small>}</label>)}</div>
      <div class="both"><button class="btn soft" onClick={onClose}>Keep the order</button><button class="btn red" disabled={!pick || busy} onClick={() => run(async () => { await (untook ? untaken : cancelOrder)(o.id, pick); onClose(); toast('Order cancelled'); })}>Cancel the order</button></div>
    </Sheet>
  );
}
