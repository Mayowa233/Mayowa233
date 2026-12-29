/** Emails to many people at once, or to one. */
import { useRef, useState } from 'preact/hooks';
import { post, useBusy, type Bad } from '../api';
import { go } from '../router';
import { Empty, Field, Head, Ic, Sheet, Tick, toFirstError } from '../ui';
import { count, first, lower, toast, when } from '../words';
import { act, Certain, Chip, HOME, Loading, useLoad, type Sure } from './parts';
import type { Person } from './people';

interface Send { id: number; who: string; subject: string; words: string; must: boolean; people: number; sent: number; failed: number; left: number; stopped: number; by: string; at: number }
interface Mail { mail: { groups: Record<string, { every: number; news: number }>; on: boolean; day: number; today: number; room: number; most: number; sends: Send[] } }
const names: Record<string, string> = { everyone: 'Everyone', customers: 'Customers', shops: 'All shop owners', market: 'Marketplace shops', food: 'Food kitchens', drivers: 'Bikers', person: 'One person' };
const blank = { subject: '', words: '', button: '', link: '', must: false };

/** How long it takes, since the mailbox only sends so many a day. */
export function takes(n: number, m: { room: number; day: number; most: number }) {
  if (n <= m.room) return 'It goes out over the next few minutes.';
  const days = 1 + Math.ceil((n - m.room) / Math.max(1, m.most));
  return `Your mailbox can send ${m.day} emails in a day, and we keep some of them for codes and orders. So this takes about ${count(days, 'day')}.`;
}

export function Emails() {
  const to = new URLSearchParams(location.search).get('to') || '', { value, bad: lost, again, put } = useLoad<Mail>('mail', 15000), one = useLoad<{ person: Person }>(to && `person?id=${encodeURIComponent(to)}`).value?.person;
  const [who, setWho] = useState('everyone'), [f, setF] = useState(blank), [more, setMore] = useState(false), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy((b) => { setBad(b); toFirstError(); });
  const [look, setLook] = useState(''), [sure, setSure] = useState<Sure | null>(null), [open, setOpen] = useState<Send | null>(null), box = useRef<HTMLTextAreaElement>(null);
  const m = value?.mail;
  if (!m) return <><Head title="Emails" /><div class="page board"><Loading bad={lost} again={again} /></div></>;
  const set = (k: keyof typeof blank) => (e: { currentTarget: { value: string } }) => { setF({ ...f, [k]: e.currentTarget.value }); setBad({}); };
  const n = to ? 1 : m.groups[who][f.must ? 'every' : 'news'], body = { ...f, ...(to ? { user: Number(to) } : { who }) };
  const name = () => { const t = box.current!, a = t.selectionStart, words = `${f.words.slice(0, a)}{name}${f.words.slice(t.selectionEnd)}`; setF({ ...f, words }); t.focus(); requestAnimationFrame(() => { t.setSelectionRange(a + 6, a + 6); }); };
  const send = async () => { put(await act('mail', body)); setF(blank); setMore(false); if (to) go(`${HOME}/emails`, { replace: true }); };
  return (
    <><Head title="Emails" /><div class="page board">
      {!m.on && <div class="fix"><Ic name="msg" /><div><b>Email isn’t set up yet</b><p>You can write here, but nothing can be sent until it is.</p></div></div>}
      <div class="halves mailing">
        <form class="box" noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await post('team/mail-look', body); setSure({ title: to ? `Send it to ${one ? first(one.name) : 'them'}?` : `Send it to ${count(n, 'person', 'people')}?`, text: <>“{f.subject}”<br />{to ? 'It goes out in the next few minutes.' : takes(n, m)}</>, yes: 'Send it', no: 'Not yet', done: to ? 'On its way' : `On its way to ${count(n, 'person', 'people')}`, send }); }); }}>
          <h2>Write an email</h2>
          {to ? <p class="toone"><span>To <b>{one ? one.name : '…'}</b>{one && <small>{one.email}</small>}</span><a href={`${HOME}/emails`}>Email a group instead</a></p>
            : <fieldset class={`field${bad.who ? ' wrong' : ''}`}><legend>Who gets it?</legend><div class="pills">{Object.keys(m.groups).map((k) => <label class={`pill${who === k ? ' on' : ''}`} key={k}><input type="radio" name="who" checked={who === k} onChange={() => setWho(k)} />{names[k]}<i>{m.groups[k][f.must ? 'every' : 'news'].toLocaleString('en-NG')}</i></label>)}</div></fieldset>}
          <Field label="Subject" value={f.subject} onInput={set('subject')} error={bad.subject} maxLength={110} />
          <Field label="Message" error={bad.words} hint={<>Leave an empty line between paragraphs. <button type="button" class="inline-link" onClick={name}>Add their first name</button></>}>{(p) => <textarea class="input" rows={9} maxLength={5000} value={f.words} ref={box} onInput={set('words')} {...p} />}</Field>
          {more || f.button || f.link ? <div class="pair"><Field label="Button" placeholder="See what’s new" value={f.button} onInput={set('button')} error={bad.button} maxLength={40} /><Field label="It opens" placeholder="maletemarketplace.tech/…" value={f.link} onInput={set('link')} error={bad.link} maxLength={300} /></div> : <button type="button" class="link" onClick={() => setMore(true)}><Ic name="plus" size={20} />Add a button</button>}
          <Tick on={f.must} onChange={(must) => setF({ ...f, must })} label="This is about their account, an order or safety">Then people who turned our news off get it too. Don’t use it for offers or adverts.</Tick>
          <div class="sendbar"><button class="btn" disabled={busy || !m.on || !n}>Send to {to ? (one ? first(one.name) : 'them') : count(n, 'person', 'people')}</button>
            <button type="button" class="btn soft" disabled={busy} onClick={() => run(async () => setLook((await post('team/mail-look', body)).html))}>See how it looks</button>
            <button type="button" class="link" disabled={busy || !m.on} onClick={() => run(async () => { const { tested } = await post('team/mail', { ...body, test: true }); toast(`Sent to ${tested}`); })}>Send me a test</button></div>
        </form>
        <section class="box"><h2>Sent</h2>
          <p class="room"><b>{m.today.toLocaleString('en-NG')}</b> of {m.day.toLocaleString('en-NG')} emails used today<i class="meter"><i style={{ width: `${Math.min(100, (m.today / m.day) * 100)}%` }} /></i></p>
          {!m.sends.length ? <Empty title="Nothing sent yet" icon="mail">Emails you send show here, with how many people have them.</Empty>
            : <ul class="sends">{m.sends.map((s) => <li key={s.id}><button onClick={() => setOpen(s)}><b>{s.subject}</b><small>{names[s.who]}, {lower(when(s.at))}</small></button>{s.stopped ? <Chip>Stopped at {s.sent}</Chip> : s.left ? <Chip tone="look">{s.sent} of {s.people} sent</Chip> : <Chip tone={s.failed ? 'look' : 'good'}>{s.sent} sent{s.failed > 0 && `, ${s.failed} failed`}</Chip>}</li>)}</ul>}
        </section>
      </div>
      {look && <Sheet title="How it looks" onClose={() => setLook('')}><iframe class="lookmail" title="The email" sandbox="" srcDoc={look} /></Sheet>}
      {open && <Sheet title={open.subject} onClose={() => setOpen(null)}><p class="about">{open.words}</p><p>To {lower(names[open.who])}, by {open.by}, {lower(when(open.at))}. {open.sent} of {open.people} sent{open.failed > 0 && `, ${open.failed} failed`}{open.left > 0 && `, ${open.left} still to go`}.</p>
        <div class="both"><button class="btn soft" onClick={() => { const [, words, button, link] = open.words.match(/^([\s\S]*?)(?:\n\n([^\n|]+) \| (\S+))?$/)!; setF({ subject: open.subject, words, button: button || '', link: link || '', must: open.must }); setOpen(null); scrollTo(0, 0); }}>Use it again</button>{open.left > 0 && <button class="btn red" disabled={busy} onClick={() => run(async () => { put(await act('mail-stop', { id: open.id })); setOpen(null); toast('Stopped. Nobody else gets it.'); })}>Stop sending</button>}</div></Sheet>}
      {sure && <Certain ask={sure} onClose={() => setSure(null)} />}
    </div></>
  );
}
