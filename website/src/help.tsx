/** Writing to the Malete team. */
import { useEffect, useRef, useState } from 'preact/hooks';
import { get, post, useBusy } from './api';
import { Empty, Head, Ic } from './ui';
import { when } from './words';

interface Line { me: boolean; text: string; at: number }

export function HelpChat({ back, onRead }: { back: string; onRead: () => unknown }) {
  const [lines, setLines] = useState<Line[] | null>(null), [text, setText] = useState(''), [busy, run] = useBusy(), log = useRef<HTMLDivElement>(null), n = lines?.length ?? 0;
  useEffect(() => {
    let here = true;
    const load = () => { if (!document.hidden) get('help').then((r) => { if (here) setLines(r.help); }).catch(() => { if (here) setLines((l) => l ?? []); }); };
    load();
    const t = setInterval(load, 8000);
    return () => { here = false; clearInterval(t); };
  }, []);
  useEffect(() => { if (log.current) log.current.scrollTop = log.current.scrollHeight; if (n && !lines![n - 1].me) post('help/read').then(onRead).catch(() => {}); }, [n]);
  return (
    <div class="talk alone"><section class="thread" aria-label="Messages with Malete">
      <Head title="Malete support" back={back} />
      <div class="bubbles" role="log" tabIndex={0} aria-label="Messages" ref={log}>
        {lines && !n && <Empty title="How can we help?" icon="ask">Ask about an order, your money or your account. We’ll reply here.</Empty>}
        {lines?.map((m, i) => <div key={i} class={m.me ? 'me' : ''}><p>{m.text}</p><small>{when(m.at)}</small></div>)}
      </div>
      <form class="write" onSubmit={(e) => { e.preventDefault(); const t = text.trim(); if (t) run(async () => { setLines((await post('help/send', { text: t })).help); setText(''); }); }}>
        <input class="input" aria-label="Message Malete" placeholder="Message" maxLength={1000} value={text} onInput={(e) => setText(e.currentTarget.value)} /><button class="btn" aria-label="Send" disabled={busy || !text.trim()}><Ic name="send" /></button></form>
    </section></div>
  );
}
