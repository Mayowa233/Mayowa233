/** Everything that talks to the server. */
import { useRef, useState } from 'preact/hooks';
import { forgetForms } from './draft';
import { redraw, toast } from './words';

export interface User { name: string; email: string; phone: string }
export interface Who { user: User; shop: boolean; /** The sides they have a shop on, and which of those we've paused. */ shops: string[]; paused: string[]; driver: string | null; /** Said yes to the terms as they are now. */ agreed: boolean; /** They have one, so they can be asked for it. */ password: boolean; /** When they asked us to delete the account, while we still owe them money. */ closing: number }

export type Bad = Record<string, string>;
export class Problem extends Error {
  constructor(message: string, public status: number, public fields: Bad = {}, public data: any = {}) { super(message); }
}
const OFF = 'We can’t reach the internet. Check your connection and try again.', OURS = 'Something went wrong on our side. Please try again in a minute.';
/** They're connected, and still nothing gets to us. */
export const FAR = 'Your network provider isn’t connecting to Malete. Switch to another network or turn on a VPN, then try again.';
const ours = { 'X-Malete': '1' };

/** The team has accounts of its own, and gets in through its own door. The admin pages set this before anything else. */
export let door = '';
export const teamDoor = () => { door = 'team/'; };

/** Which of a seller's shops this is about: market or food. */
let counter = '';
export const standAt = (side: string) => { counter = side; };

const pause = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** Asks once. Gives up after a while, because a weak network can leave us waiting for ever. */
async function reach(method: string, at: string, body: BodyInit | undefined, headers: Record<string, string>, wait: number): Promise<[Response, any]> {
  const stop = new AbortController(), timer = setTimeout(() => stop.abort(), wait);
  try {
    const r = await fetch(`/api/${at}`, { method, body, headers: { ...(method === 'POST' ? ours : {}), ...(counter ? { 'X-Side': counter } : {}), ...headers }, signal: stop.signal }), text = await r.text();
    let data: any = null;
    try { data = JSON.parse(text); } catch { /* Our program always answers in JSON, so this came from something in between. */ }
    if (!data && r.status !== 413) throw new Error(r.status >= 500 ? OURS : FAR);
    return [r, data ?? { error: 'That file is too big to send.' }];
  } finally { clearTimeout(timer); }
}
/** Asks again when nothing came back. `tries` is 1 for things that must not be repeated. */
async function ask(method: string, at: string, body?: BodyInit, headers: Record<string, string> = {}, tries = 3, wait = 30000): Promise<any> {
  let got: [Response, any] | null = null;
  for (let n = 1; !got; n += 1) {
    try { got = await reach(method, at, body, headers, wait); } catch (e) { if (n >= tries || !navigator.onLine) throw new Problem(!navigator.onLine ? OFF : (e as Error).message === OURS ? OURS : FAR, 0); await pause(n * 900); }
  }
  const [r, data] = got;
  if (!r.ok || data.error) throw new Problem(data.error, r.ok ? 500 : r.status, data.fields ?? {}, data);
  return data;
}
/** Whether the website can send emails yet. Without them, nobody is asked for a code. */
export let mailOn = true;
/** The name Google knows our website by. Empty until the team adds it. */
export let googleId = '';
export const get = (at: string) => ask('GET', at);
/** Things we sent that nobody answered. Sending the same again carries the same name, so the server never does it twice. */
const lost = new Map<string, { id: string; at: number }>();
const newId = () => [...crypto.getRandomValues(new Uint8Array(16))].map((b) => b.toString(16).padStart(2, '0')).join('');
export async function post(at: string, body: object = {}) {
  const words = JSON.stringify(body), key = `${at} ${words}`, before = lost.get(key), id = before && Date.now() - before.at < 9e5 ? before.id : newId();
  lost.delete(key);
  try { return await ask('POST', at, words, { 'Content-Type': 'application/json', 'X-Once': id }); } catch (e) {
    if ((e as Problem).status === 0 || (e as Problem).status === 503) lost.set(key, { id, at: Date.now() });
    throw e;
  }
}

/** What one of the three apps (sellers, bikers, team) knows. It asks again every so often while the page is open. */
export class Live<S> {
  value: S | null = null;
  /** The seller's shop on the other side, if they have one. */
  also: S | null = null;
  who: Who | null = null;
  /** starting, ready, lost (no connection), or stopped by the team. */
  phase: 'starting' | 'ready' | 'lost' | 'stopped' = 'starting';
  why = '';
  /** We were in, and now nothing answers. */
  cut = false;
  private turn = 0;
  constructor(private at: string, private has: (w: Who) => boolean, every: number, private keep: (next: S, also: S | null) => [S, S | null] = (n, a) => [n, a], private before: (w: Who) => void = () => {}) {
    const again = () => { if (!document.hidden && this.value) this.pull().catch(() => {}); };
    setInterval(again, every);
    document.addEventListener('visibilitychange', again);
    // The connection is back, so what's on the page is brought up to date.
    addEventListener('online', () => { if (this.value) again(); else if (this.phase === 'lost') this.start(); });
    addEventListener('offline', () => { if (this.value && !this.cut) { this.cut = true; redraw(); } });
  }
  private put(r: { state: S; also?: S | null }) {
    const [s, also] = this.keep(r.state, r.also ?? null);
    if (JSON.stringify([s, also]) === JSON.stringify([this.value, this.also])) return;
    this.value = s;
    this.also = also;
    redraw();
  }
  /** Turns to the seller's other shop. It's here already, and is brought up to date. */
  swap() { [this.value, this.also] = [this.also, this.value]; redraw(); this.pull().catch(() => {}); }
  edit(change: (s: S) => void) { const next = structuredClone(this.value!); change(next); this.value = next; redraw(); }
  async start() {
    try {
      const me = await get(`${door}me`);
      this.who = me.who;
      mailOn = me.mail;
      googleId = me.google ?? '';
      if (this.who && this.has(this.who)) { this.before(this.who); await this.pull(); }
      this.phase = 'ready';
    } catch (e) { this.stop(e); }
    redraw();
  }
  private stop(e: unknown) {
    const p = e as Problem;
    if (p.status === 403) { this.phase = 'stopped'; this.why = p.message; } else if (p.status === 401) { this.out(); this.phase = 'ready'; } else { this.phase = 'lost'; this.why = p.message; }
  }
  async pull() {
    const turn = ++this.turn;
    try {
      const r = await get(this.at);
      if (this.cut) { this.cut = false; redraw(); }
      // Something was changed while we were asking, so this answer is already old.
      if (turn === this.turn) this.put(r);
    } catch (e) {
      if (this.phase !== 'ready') throw e;
      if ([401, 403].includes((e as Problem).status)) { this.stop(e); redraw(); } else if (!(e as Problem).status && !this.cut) { this.cut = true; redraw(); }
    }
  }
  async post(at: string, body: object = {}) {
    this.turn += 1;
    try {
      const r = await post(at, body);
      this.turn += 1;
      if (r.who) { this.who = r.who; redraw(); }
      if (r.state) this.put(r);
      return r;
    } catch (e) {
      const p = e as Problem;
      if (p.data?.state) this.put(p.data);
      if (p.status === 401) { this.out(); redraw(); }
      throw e;
    }
  }
  private out() { this.who = null; this.value = this.also = null; forgetForms(); }
  async logOut() { await this.post(`${door}logout`).catch(() => {}); this.out(); redraw(); }
}

/** Runs one thing at a time, and says what went wrong if it does. */
export function useBusy(onBad?: (b: Bad) => void): [boolean, (job: () => Promise<unknown>) => Promise<boolean>] {
  const [busy, setBusy] = useState(false), on = useRef(false);
  return [busy, async (job) => {
    if (on.current) return false;
    on.current = true;
    setBusy(true);
    try { await job(); return true; } catch (e) {
      const p = e as Problem;
      if (onBad && p.fields && Object.keys(p.fields).length) onBad(p.fields);
      else toast(p instanceof Problem ? p.message : 'Something went wrong. Please try again.');
      if (!(p instanceof Problem)) console.error(e);
      return false;
    } finally { on.current = false; setBusy(false); }
  }];
}

// ——— Photos and videos

/** Makes a photo smaller before sending it, to save data. */
async function shrink(file: File, max: number): Promise<Blob> {
  const url = URL.createObjectURL(file);
  try {
    const img = new Image();
    img.src = url;
    await img.decode();
    const k = Math.min(1, max / Math.max(img.naturalWidth, img.naturalHeight)), c = document.createElement('canvas');
    c.width = Math.max(1, Math.round(img.naturalWidth * k));
    c.height = Math.max(1, Math.round(img.naturalHeight * k));
    const g = c.getContext('2d')!;
    g.fillStyle = '#fff';
    g.fillRect(0, 0, c.width, c.height);
    g.drawImage(img, 0, 0, c.width, c.height);
    return await new Promise<Blob>((yes, no) => c.toBlob((b) => (b ? yes(b) : no(new Error('empty'))), 'image/jpeg', .85));
  } catch { throw new Problem('That photo couldn’t be opened. Use a JPG or PNG photo.', 400); } finally { URL.revokeObjectURL(url); }
}
export async function sendPhoto(file: File, kind: 'photo' | 'private' = 'photo'): Promise<string> {
  const f = new FormData();
  f.set('kind', kind);
  f.set('file', await shrink(file, kind === 'private' ? 1800 : 1200), 'photo.jpg');
  return (await ask('POST', 'upload/photo', f, {}, 3, 120000)).url;
}
