/** Before launch day: who left their email, what they'll get, and the button that opens the website. */
import { useEffect, useState } from 'preact/hooks';
import { post, useBusy, type Bad } from '../api';
import { Empty, Field, Head, Ic, Sheet, toFirstError } from '../ui';
import { count, lower, toast, when } from '../words';
import { takes } from './emails';
import { act, Certain, Chip, Find, live, Loading, Table, useLoad, type Sure } from './parts';

interface Joined { id: number; email: string; at: number; stopped: boolean; lost: boolean; told: number }
interface Answer { early: { people: number; today: number; stopped: number; lost: number; told: number; waiting: number; /** When each happened, or 0. */ open: number; go: number; mail: { subject: string; words: string }; on: boolean; day: number; room: number; most: number; count: number; page: number; each: number; list: Joined[] } }
const n = (v: number) => v.toLocaleString('en-NG');

export function Early() {
  const [q, setQ] = useState(''), [sent, setSent] = useState(''), [page, setPage] = useState(0), [sure, setSure] = useState<Sure | null>(null), [launch, setLaunch] = useState(false);
  useEffect(() => { const t = setTimeout(() => { setSent(q.trim()); setPage(0); }, 300); return () => clearTimeout(t); }, [q]);
  const { value, bad, again } = useLoad<Answer>(`early?q=${encodeURIComponent(sent)}&page=${page}`, 20000), e = value?.early;
  const [kept, setKept] = useState<Answer['early'] | null>(null);
  useEffect(() => { if (e) setKept(e); }, [e]);
  const s = e || kept;
  if (!s) return <><Head title="Early access" /><div class="page board"><Loading bad={bad} again={again} /></div></>;
  const last = Math.ceil(s.count / s.each) - 1, all = s.told + s.waiting, fresh = async () => { await Promise.all([again(), live.pull()]); };
  return (
    <><Head title="Early access">{s.people > 0 && <a class="btn soft small" href="/api/team/early.csv" download target="_blank"><Ic name="down" size={20} /><span>Download<span class="wideword"> the list</span></span></a>}</Head><div class="page board">
      <div class="halves">
        <section class="box waitlist"><h2>People who joined</h2>
          <p class="big-sum">{n(s.people)}</p>
          <p class="how">{s.today > 0 ? `${n(s.today)} today` : 'Nobody yet today'}{s.stopped > 0 && `, ${n(s.stopped)} unsubscribed`}{s.lost > 0 && `, ${n(s.lost)} with a wrong address`}</p>
          <div class="state">{s.open ? <Chip tone="good">Website open since {lower(when(s.open))}</Chip> : <Chip tone="look">Coming soon</Chip>}</div>
          {s.go > 0 && all > 0 && <div class="room"><b>{n(s.told)}</b> of {n(all)} launch emails sent<i class="meter"><i style={{ width: `${(s.told / all) * 100}%` }} /></i></div>}
          {!s.open ? <button class="btn" onClick={() => setLaunch(true)}>Launch</button>
            : <>{!s.go && <button class="btn" disabled={!s.waiting} onClick={() => setLaunch(true)}>Email everyone</button>}
              <button class="link" onClick={() => setSure({ title: 'Go back to coming soon?', text: <>The website closes until you launch again.{s.go > 0 && s.waiting > 0 && ' Emails that haven’t gone out will wait too.'}</>, yes: 'Close it', done: 'The website is closed', send: async () => { await act('launch-undo'); await fresh(); } })}>Go back to coming soon</button></>}
        </section>
        <Letter s={s} onSaved={again} />
      </div>
      <section class="group"><h2>The list</h2>
        <Find value={q} onValue={setQ} label="Search an email" />
        {!s.list.length ? <Empty title={sent ? `Nothing for “${sent}”` : 'Nobody has joined yet'} icon="mail">{sent ? 'Try part of the address.' : 'Share maletemarketplace.tech and emails show up here.'}</Empty> : <>
          <Table name="The list" first="Email" rows={s.list} id={(x) => x.id} main={(x) => ({ title: x.email, phone: `${when(x.at)}${x.lost ? ', wrong address' : x.stopped ? ', unsubscribed' : ''}` })}
            cols={[{ head: 'Joined', tight: true, cell: (x) => when(x.at) }, { head: 'Launch email', cell: (x) => (x.lost ? <Chip tone="bad">Wrong address</Chip> : x.stopped ? <Chip>Unsubscribed</Chip> : x.told ? <Chip tone="good">Sent</Chip> : <Chip tone="look">Waiting</Chip>) },
              { head: '', end: true, cell: (x) => <button class="link" aria-label={`Remove ${x.email}`} onClick={() => setSure({ title: 'Remove this email?', text: x.email, yes: 'Remove', no: 'Keep it', done: 'Removed', send: async () => { await act('early-off', { id: x.id }); await fresh(); } })}>Remove</button> }]} />
          {last > 0 && <nav class="turn" aria-label="Pages"><button class="btn soft small" disabled={!page} onClick={() => setPage(page - 1)}>Newer</button><span>Page {page + 1} of {last + 1}</span><button class="btn soft small" disabled={page >= last} onClick={() => setPage(page + 1)}>Older</button></nav>}</>}
      </section>
      {sure && <Certain ask={sure} onClose={() => setSure(null)} />}
      {launch && <Launch s={s} fresh={fresh} onClose={() => setLaunch(false)} />}
    </div></>
  );
}

/** What everyone gets on launch day. The button to the Play Store is always at the end. */
function Letter({ s, onSaved }: { s: Answer['early']; onSaved: () => Promise<void> }) {
  const [f, setF] = useState(s.mail), [bad, setBad] = useState<Bad>({}), [look, setLook] = useState(''), [busy, run] = useBusy((b) => { setBad(b); toFirstError(); });
  const set = (k: 'subject' | 'words') => (e: { currentTarget: { value: string } }) => { setF({ ...f, [k]: e.currentTarget.value }); setBad({}); }, changed = f.subject !== s.mail.subject || f.words !== s.mail.words;
  return (
    <form class="box letter" noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('early-mail', f); await onSaved(); toast('Saved'); }); }}>
      <h2>Launch email</h2>
      <Field label="Subject" value={f.subject} onInput={set('subject')} error={bad.subject} maxLength={110} />
      <Field label="Message" error={bad.words}>{(p) => <textarea class="input" rows={7} maxLength={3000} value={f.words} onInput={set('words')} {...p} />}</Field>
      <div class="sendbar">{changed && <button class="btn" disabled={busy}>Save</button>}
        <button type="button" class="btn soft" disabled={busy} onClick={() => run(async () => setLook((await post('team/early-look', f)).html))}>See how it looks</button>
        <button type="button" class="link" disabled={busy || !s.on} onClick={() => run(async () => { const { tested } = await post('team/early-test', f); toast(`Sent to ${tested}`); })}>Send me a test</button></div>
      {look && <Sheet title="How it looks" onClose={() => setLook('')}><iframe class="lookmail" title="The email" sandbox="" srcDoc={look} /></Sheet>}
    </form>
  );
}

function Launch({ s, fresh, onClose }: { s: Answer['early']; fresh: () => Promise<void>; onClose: () => void }) {
  const [missing, setMissing] = useState(false), [busy, run] = useBusy(), who = count(s.waiting, 'person', 'people');
  const go = (body: object, said: string) => run(async () => {
    const a = await act('launch', body);
    if (a.play === false) { setMissing(true); return; }
    await fresh(); onClose(); toast(said);
  });
  if (missing) return <Sheet title="It’s not on Google Play yet" onClose={onClose}><p>The email leads to Google Play, and the app isn’t there yet.{!s.open && ' You can open the website now and email everyone later.'}</p>
    <div class="both"><button class="btn soft" onClick={onClose}>Go back</button>{!s.open && <button class="btn" disabled={busy} onClick={() => go({ mail: false }, 'The website is open')}>Open the website</button>}</div>
    <button class="link" disabled={busy} onClick={() => go({ mail: true, anyway: true }, 'Emails are on their way')}>Send the emails anyway</button></Sheet>;
  return <Sheet title={s.open ? `Email ${who}?` : 'Launch Malete Marketplace?'} onClose={onClose}><p>{!s.open && `The full website opens${s.waiting ? `, and ${who} get${s.waiting === 1 ? 's' : ''} your email` : ''}. `}{s.waiting > 0 && takes(s.waiting, s)}</p>
    <div class="both"><button class="btn soft" onClick={onClose}>Not yet</button><button class="btn" disabled={busy} onClick={() => go({ mail: s.waiting > 0 || s.open > 0 }, s.open ? 'Emails are on their way' : 'Malete Marketplace is live')}>{s.open ? 'Send it' : 'Launch'}</button></div></Sheet>;
}
