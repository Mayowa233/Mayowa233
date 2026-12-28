/** Questions from buyers, shops and bikers, and our answers. */
import { useEffect, useRef, useState } from 'preact/hooks';
import { useBusy } from '../api';
import { Empty, Head, Ic } from '../ui';
import { first, lower, toast, when } from '../words';
import { act, Chip, Filter, HOME, live, Loading, now, Table, useLoad } from './parts';

interface Ask { id: number; name: string; email: string; phone: string; shop: string | null; biker: boolean; since: number; about: string; text: string; ours: boolean; at: number }
interface Whole { id: number; name: string; since: number; lines: { me: boolean; who: string; about: string; text: string; at: number }[] }

export function Asks() {
  const [show, setShow] = useState<'waiting' | 'all'>('waiting'), { value, bad, again } = useLoad<{ asks: Ask[]; waiting: number }>(`help?show=${show}`, 15000);
  return (
    <><Head title="Help" /><div class="page board">
      <Filter label="Which" options={[['waiting', 'Waiting', value?.waiting], ['all', 'Everyone']]} value={show} onPick={setShow} />
      {!value ? <Loading bad={bad} again={again} /> : !value.asks.length ? <Empty title={show === 'waiting' ? 'Nobody is waiting' : 'No messages yet'} icon="ask">Questions people send from the app and the website come here.</Empty>
        : <Table name="People who wrote" first="Message" rows={value.asks} id={(a) => a.id} href={(a) => `${HOME}/help/${a.id}`} main={(a) => ({ title: a.name, sub: `${a.ours ? 'You: ' : ''}${a.text}` })}
          cols={[{ head: 'They are', cell: (a) => a.shop || (a.biker ? 'Biker' : 'Customer') }, { head: 'About', cell: (a) => a.about || '–' }, { head: 'When', tight: true, cell: (a) => when(a.at) }, { head: 'Answer', end: true, cell: (a) => (a.since ? <Chip tone="look">Waiting</Chip> : <Chip tone="good">Answered</Chip>) }]} />}
    </div></>
  );
}

export function AskPage({ id }: { id: string }) {
  const { value, bad, again, put } = useLoad<Whole>(`help-one?id=${id}`, 10000), [text, setText] = useState(''), [busy, run] = useBusy(), log = useRef<HTMLDivElement>(null), n = value?.lines.length ?? 0;
  useEffect(() => { if (log.current) log.current.scrollTop = log.current.scrollHeight; }, [n]);
  if (!value) return <><Head title="Help" back={`${HOME}/help`} /><div class="page"><Loading bad={bad} again={again} /></div></>;
  const shop = now().shops.find((s) => s.owner === value.name), done = (r: Whole) => { put(r); live.pull().catch(() => {}); };
  return (
    <div class="talk alone"><section class="thread" aria-label={`Messages with ${value.name}`}>
      <Head title={value.name} back={`${HOME}/help`}>{shop && <a class="btn soft small" href={`tel:${shop.phone.replace(/ /g, '')}`}><Ic name="call" size={20} />Call</a>}{value.since > 0 && <button class="btn soft small" disabled={busy} onClick={() => run(async () => { done(await act('help-done', { id: value.id })); toast('Marked as answered'); })}>No answer needed</button>}</Head>
      <div class="bubbles" role="log" tabIndex={0} aria-label="Messages" ref={log}>
        {value.lines.map((m, i) => <div key={i} class={m.me ? 'me' : ''}><p>{m.about && <b class="on">{m.about}</b>}{m.text}</p><small>{m.me && m.who ? `${first(m.who)}, ${lower(when(m.at))}` : when(m.at)}</small></div>)}
      </div>
      <form class="write" onSubmit={(e) => { e.preventDefault(); const t = text.trim(); if (t) run(async () => { done(await act('help', { id: value.id, text: t })); setText(''); }); }}>
        <textarea class="input" rows={2} aria-label={`Answer ${value.name}`} placeholder="Answer" maxLength={1000} value={text} onInput={(e) => setText(e.currentTarget.value)} /><button class="btn" aria-label="Send" disabled={busy || !text.trim()}><Ic name="send" /></button></form>
    </section></div>
  );
}
