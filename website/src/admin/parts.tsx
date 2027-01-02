/** What every page of the admin dashboard shares. */
import type { ComponentChildren } from 'preact';
import { useEffect, useRef, useState } from 'preact/hooks';
import { forgetPhone } from '../alerts';
import type { Side } from '../art';
import { get, Live, teamDoor, useBusy, type Bad, type Problem } from '../api';
import { go } from '../router';
import type { Item, Order } from '../store';
import { Empty, Field, Ic, Photo, Sheet } from '../ui';
import { naira, small, toast } from '../words';

export type Queue = Item & { shop: string; shopId: number; side: Side; badge: boolean; owner: string; phone: string; again: boolean; noticed: string[] };
/** How many people rated something, and what they gave it. */
export interface Rated { count: number; rating: number }
export interface LiveItem extends Rated { id: number; name: string; price: number; large: boolean; photo: string; kind: string; shop: string; shopId: number; /** Points a day. */ boost: number }
export interface ShopRow extends Rated { id: number; shop: string; side: Side; photo: string; kind: string; area: string; badge: number; blocked: boolean; /** Its owner is deleting their account. */ leaving: boolean; live: number; refused: number; owner: string; email: string; phone: string; since: number; ask: { id: string; address: string; landmark: string; day: string; time: string; files: Record<string, string> } | null }
export interface DriverRow { id: number; status: string; note: string; duty: boolean; vehicle: string; plate: string; area: string; /** day, week or month, or nothing yet. */ every: string; idKind: string; backer: string; backerPhone: string; sent: number; done: number; face: string; files: Record<string, string>; name: string; email: string; phone: string }
export type TeamOrder = Order & { shop: string; shopId: number; side: Side; phone: string; fee: number; /** What our checks noticed in the video. */ noticed: string[]; code: string | null; fullPlace: string; packedAt: number; takenAt: number; collectedAt: number; doneAt: number; refundedAt: number; inWallet: boolean; driverPaidAt: number; /** What the buyer gave it, or 0. */ stars: number; said: string; /** Whoever delivered it, also after it's finished. */ by: { name: string; phone: string } | null };
export interface BankOf { bank: string; number: string; name: string }
export interface Money { pay: { id: number; shop: string; phone: string; bank: BankOf | null; sum: number; less: number; count: number }[]; /** What bikers have earned and haven't asked for. */ drivers: { id: number; name: string; phone: string; bank: BankOf | null; sum: number; count: number; every: string }[]; /** What they asked us to send. */ payouts: { id: number; driver: number; name: string; phone: string; bank: BankOf | null; sum: number; count: number; at: number; every: string }[]; refund: { id: string; buyer: string; phone: string; why: string; sum: number }[]; held: number; heldCount: number; /** Transfers from buyers that someone has to find in the bank. */ pays: Payment[]; /** People who want the money in their wallet sent to their bank. */ cashouts: { id: number; name: string; phone: string; sum: number; bank: BankOf; at: number }[]; /** What is in everyone's wallets together. */ wallets: number }
export interface Payment { id: number; ref: string; sum: number; wallet: number; status: 'waiting' | 'said' | 'never'; until: number; sender: string; at: number; saidAt: number; name: string; phone: string; what: string }
export interface Mate { id: number; name: string; email: string; phone: string; manager: boolean }
export interface Share { name: string; part: number }
/** What a manager sees on top of what a helper does. */
interface Managers { team: Mate[]; log: { who: string; did: string; at: number }[]; pay: number; money: Money; shares: Share[]; /** Where buyers send their money, and the name Google knows our app by. */ payBank: BankOf | null; google: string; /** When the website opened, or 0, and how many left their email before that. */ early: { open: number; people: number }; /** The newest app, and the one people were last told about. */ app: { build: number; pushed: number; at: number; least: number; url: string } | null; /** Mistakes in the phone app. */ slips: { what: string; spot: string; build: number; phone: string; n: number; last: number }[] }
export interface State extends Managers { me: { id: number; name: string; manager: boolean }; items: Queue[]; live: LiveItem[]; shops: ShopRow[]; drivers: DriverRow[]; orders: TeamOrder[]; mail: boolean; fee: number; delivery: number; foodDelivery: number; /** People waiting for an answer. */ help: number }

/** The address of the dashboard. ADMIN in admin.php, vite.config.ts and .htaccess know it too. */
export const HOME = '/vis-ghf1';
teamDoor();
export const live = new Live<State>('team/state', () => true, 20000);
export const act = (at: string, body?: object) => live.post(`team/${at}`, body);
export const now = () => live.value!;
export const boss = () => now().me.manager;

/** What pages asked for before, so going back to one shows it at once. */
const had = new Map<string, any>();
export async function leave() { await forgetPhone(); await live.logOut(); had.clear(); go(HOME, { force: true }); }

/** Asks the server for something only one page needs. The last answer stays until the next one comes. */
export function useLoad<T>(at: string, every = 0) {
  const [, draw] = useState({}), [bad, setBad] = useState(''), [waiting, setWaiting] = useState(false), here = useRef(at);
  here.current = at;
  const again = async () => {
    if (!at) return;
    setWaiting(true);
    try { had.set(at, await get(`team/${at}`)); if (here.current === at) setBad(''); } catch (e) {
      if ([401, 403].includes((e as Problem).status)) live.pull().catch(() => {});
      if (here.current === at) setBad((e as Problem).message);
    }
    if (here.current === at) setWaiting(false);
  };
  useEffect(() => {
    setBad('');
    again();
    if (!every) return;
    const t = setInterval(() => { if (!document.hidden) again(); }, every);
    return () => clearInterval(t);
  }, [at]);
  return { value: (at && had.has(at) ? had.get(at) : null) as T | null, bad, waiting, again, put: (v: T) => { had.set(at, v); draw({}); } };
}
/** While a page is still asking, or when it couldn't. */
export const Loading = ({ bad, again }: { bad: string; again: () => void }) => (bad ? <Empty title="We couldn’t load this" icon="ask" action={<button class="btn" onClick={again}>Try again</button>}>{bad}</Empty> : <p class="loading" role="status">Loading…</p>);

export const Call = ({ phone }: { phone: string }) => <a href={`tel:${phone.replace(/ /g, '')}`}>{phone}</a>;
export const Facts = ({ rows }: { rows: [string, ComponentChildren][] }) => <dl class="facts">{rows.filter(([, v]) => v || v === 0).map(([k, v]) => <div key={k}><dt>{k}</dt><dd>{v}</dd></div>)}</dl>;
export const Shots = ({ files }: { files: [string, string][] }) => <ul class="shots">{files.filter(([, u]) => u).map(([t, u]) => <li key={u}><a href={u} target="_blank" rel="noopener"><Photo src={small(u)} alt={t} lazy /></a>{t}</li>)}</ul>;
export const Find = ({ value, onValue, label }: { value: string; onValue: (v: string) => void; label: string }) => <label class="find wide"><Ic name="se" size={20} /><span class="sr">{label}</span><input type="search" placeholder={label} value={value} onInput={(e) => onValue(e.currentTarget.value)} /></label>;
/** A word about where something is, with a dot in front. The word says it all; the colour only helps. */
export const Chip = ({ tone = 'calm', children }: { tone?: 'calm' | 'good' | 'look' | 'bad'; children: ComponentChildren }) => <span class={`chip ${tone}`}>{children}</span>;
/** Buttons in a row, one of them chosen. */
export function Filter<T extends string>({ label, options, value, onPick }: { label: string; options: [T, string, number?][]; value: T; onPick: (v: T) => void }) {
  return <div class="pills scroll" role="group" aria-label={label}>{options.map(([k, t, n]) => <button type="button" key={k} class="pill" aria-pressed={k === value} onClick={() => onPick(k)}>{t}{n !== undefined && n > 0 && <i>{n.toLocaleString('en-NG')}</i>}</button>)}</div>;
}
/** What our checks think someone should look at. */
export const Noticed = ({ title, list, children }: { title: string; list: string[]; children?: ComponentChildren }) => (list.length ? <div class="fix"><Ic name="ask" /><div><b>{title}</b>{list.map((t) => <p key={t}>{t}</p>)}{children}</div></div> : null);

/** Asks for a reason, with common ones ready to tap. */
export function Why({ title, lead, ready, button, onSend, onClose }: { title: string; lead: string; ready: string[]; button: string; onSend: (note: string) => Promise<unknown>; onClose: () => void }) {
  const [note, setNote] = useState(''), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad);
  return (
    <Sheet title={title} onClose={onClose}><p>{lead}</p>
      <div class="reasons">{ready.map((r) => <button type="button" class="pill" key={r} onClick={() => { setNote((n) => (n.includes(r) ? n : `${n}${n && ' '}${r}`)); setBad({}); }}>{r}</button>)}</div>
      <Field label="What to tell them" error={bad.note}>{(p) => <textarea class="input" rows={4} maxLength={400} value={note} onInput={(e) => { setNote(e.currentTarget.value); setBad({}); }} {...p} />}</Field>
      <div class="both"><button class="btn soft" onClick={onClose}>Go back</button><button class="btn" disabled={busy} onClick={() => run(async () => { await onSend(note); onClose(); })}>{button}</button></div>
    </Sheet>
  );
}

export interface Col<T> { head: string; cell: (t: T) => ComponentChildren; /** Numbers line up on the right. */ num?: boolean; /** The one that stays beside the name on a phone. */ end?: boolean; /** Never broken over two lines. */ tight?: boolean }
interface MainCell { pic?: ComponentChildren; title: ComponentChildren; /** Under the name: everywhere, or only on a phone, where the other columns are gone. */ sub?: ComponentChildren; phone?: ComponentChildren }
/** A table on a computer, a list on a phone. Pressing anywhere on a row opens it. */
export function Table<T>({ name, first, main, cols, rows, id, href }: { name: string; first: string; main: (t: T) => MainCell; cols: Col<T>[]; rows: T[]; id: (t: T) => string | number; href?: (t: T) => string }) {
  return (
    <div class="tablebox"><table class="table"><caption class="sr">{name}</caption>
      <thead><tr><th scope="col">{first}</th>{cols.map((c) => <th scope="col" key={c.head} class={c.num ? 'num' : ''}>{c.head}</th>)}</tr></thead>
      <tbody>{rows.map((t) => { const m = main(t), to = href?.(t), say = <><b>{m.title}</b>{m.sub && <small>{m.sub}</small>}{m.phone && <small class="onphone">{m.phone}</small>}</>; return (
        <tr key={id(t)} class={to ? 'opens' : ''} onClick={to ? (e) => { if (!(e.target as Element).closest('a, button') && !getSelection()?.toString()) go(to); } : undefined}>
          <th scope="row"><span class="cell">{m.pic}{to ? <a href={to}>{say}</a> : <span>{say}</span>}</span></th>
          {cols.map((c) => <td key={c.head} class={`${c.num ? 'num' : ''}${c.end ? ' end' : ''}${c.tight ? ' tight' : ''}`}>{c.cell(t)}</td>)}
        </tr>); })}</tbody></table></div>
  );
}

/** Asks once more before something that can't be taken back. */
export interface Sure { title: string; text: ComponentChildren; yes: string; no?: string; done: string; send: () => Promise<unknown> }
export function Certain({ ask, onClose }: { ask: Sure; onClose: () => void }) {
  const [busy, run] = useBusy();
  return <Sheet title={ask.title} onClose={onClose}><p>{ask.text}</p><div class="both"><button class="btn soft" onClick={onClose}>{ask.no || 'Not yet'}</button><button class="btn" disabled={busy} onClick={() => run(async () => { await ask.send(); onClose(); toast(ask.done); })}>{ask.yes}</button></div></Sheet>;
}

/** ₦1.2M for tight places. Whole numbers everywhere else. */
export function shortly(n: number, money = true): string {
  const a = Math.abs(n), s = a >= 1e6 ? `${+(a / 1e6).toFixed(a >= 1e7 ? 1 : 2)}M` : a >= 1e4 ? `${+(a / 1e3).toFixed(a >= 1e5 ? 0 : 1)}K` : Math.round(a).toLocaleString('en-NG');
  return `${n < 0 ? '−' : ''}${money ? '₦' : ''}${s}`;
}
export const cash = (n: number) => (n < 0 ? `−${naira(-n)}` : naira(n || 0));
export const sideName = (s: Side) => (s === 'food' ? 'Food' : 'Marketplace');
