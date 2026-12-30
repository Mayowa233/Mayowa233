/** The columns on the overview. One scale, and nothing that needs its colour to be understood. */
import { useState } from 'preact/hooks';
import { cash, shortly } from './parts';

export interface Bar { /** Under the column, and in full. */ short: string; long: string; values: number[]; /** Said with it when someone points at it. */ also?: [string, string][] }

/** Clean steps for the scale, always with a zero. */
function scale(bars: Bar[], money: boolean) {
  const top = Math.max(0, ...bars.map((b) => b.values.reduce((a, v) => a + Math.max(0, v), 0))), low = Math.min(0, ...bars.map((b) => Math.min(0, ...b.values)));
  const rough = (top - low) / 4 || (money ? 250 : 1), p = 10 ** Math.floor(Math.log10(rough));
  const step = Math.max(1, [1, 2, 2.5, 5, 10].map((n) => n * p).find((n) => n >= rough && Number.isInteger(n)) || 10 * p);
  const from = Math.floor(low / step) * step, ticks: number[] = [];
  for (let t = from; ; t += step) { ticks.push(t); if (t >= top && ticks.length > 1) break; }
  return { from, size: ticks[ticks.length - 1] - from, ticks };
}

export function Columns({ bars, names, title, money = true }: { bars: Bar[]; names: string[]; title: string; money?: boolean }) {
  const [at, setAt] = useState(-1), { from, size, ticks } = scale(bars, money), n = bars.length;
  const up = (v: number) => `${((v - from) / size) * 100}%`, say = money ? cash : (v: number) => v.toLocaleString('en-NG');
  const sum = (b: Bar) => b.values.reduce((a, v) => a + v, 0), best = bars.reduce((a, b, i) => (sum(b) > sum(bars[a]) ? i : a), 0);
  const every = Math.ceil(n / (innerWidth < 350 ? 4 : innerWidth < 820 ? 5 : 8)), seen = bars[at] as Bar | undefined, x = (i: number) => (n > 1 ? (i / (n - 1)) * 100 : 50);
  // Beside the column on a computer, so it doesn't hide the others. Above them all on a phone.
  const beside = (i: number) => (innerWidth < 820 ? { left: `${x(i)}%`, bottom: 'calc(100% + 6px)', transform: `translateX(-${x(i)}%)` } : i < n / 2 ? { left: `calc(${((i + 1) / n) * 100}% + 8px)`, top: 0 } : { right: `calc(${(1 - i / n) * 100}% + 8px)`, top: 0 });
  const point = (e: PointerEvent) => { const r = (e.currentTarget as Element).getBoundingClientRect(); setAt(Math.max(0, Math.min(n - 1, Math.floor(((e.clientX - r.left) / r.width) * n)))); };
  return (
    <figure class={`chart${names.length > 1 ? '' : ' plain-bars'}`}>
      <div class="plot">
        {ticks.map((t) => <span class={`rule${t === 0 ? ' zero' : ''}`} key={t} style={{ bottom: up(t) }} aria-hidden="true"><i>{shortly(t, money)}</i></span>)}
        <div class="cols" tabIndex={0} role="group" aria-label={`${title}. The highest is ${say(sum(bars[best]))}, ${bars[best].long}. Use the arrow keys to hear each one, or open the table below.`}
          onPointerDown={point} onPointerMove={point} onPointerLeave={(e) => { if (e.pointerType === 'mouse') setAt(-1); }} onBlur={() => setAt(-1)}
          onKeyDown={(e) => { const go = { ArrowRight: 1, ArrowLeft: -1 }[e.key]; if (go) { e.preventDefault(); setAt((i) => Math.max(0, Math.min(n - 1, i < 0 ? (go > 0 ? 0 : n - 1) : i + go))); } }}>
          {bars.map((b, i) => { let on = 0; const filled = b.values.filter((v) => v > 0).length; let k = 0; return (
            <div class={`col${i === at ? ' on' : ''}`} key={b.long}>
              {b.values.map((v, s) => { if (!v) return null; const y = v < 0 ? v : on; if (v > 0) { on += v; k += 1; } return <i key={s} class={`s${s}${v < 0 ? ' under' : k === filled ? ' cap' : ''}`} style={{ bottom: up(y), height: `${(Math.abs(v) / size) * 100}%` }} />; })}
              {i === best && sum(b) > 0 && at < 0 && <b style={{ bottom: up(sum(b)), transform: `translateX(-${x(i)}%)` }}>{shortly(sum(b), money)}</b>}
            </div>); })}
          {seen && <div class="tip" role="status" style={beside(at)}><b>{seen.long}</b>{names.length > 1 && <span><em>Total</em><strong>{say(sum(seen))}</strong></span>}{names.map((t, s) => <span key={t}><em>{names.length > 1 && <i class={`key s${s}`} />}{t}</em><strong>{say(seen.values[s])}</strong></span>)}{seen.also?.map(([k, v]) => <span key={k}><em>{k}</em><strong>{v}</strong></span>)}</div>}
        </div>
      </div>
      <div class="under" aria-hidden="true">{bars.map((b, i) => <span key={b.long}>{(n - 1 - i) % every === 0 && <i>{b.short}</i>}</span>)}</div>
    </figure>
  );
}
