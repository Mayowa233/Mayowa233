/** Everything that talks to the server. */
import { useRef, useState } from 'preact/hooks';
import { redraw, toast } from './words';

export interface User { name: string; email: string; phone: string }
export interface Who { user: User; team: boolean; manager?: boolean; shop: boolean; driver: string | null; /** Said yes to the terms as they are now. */ agreed: boolean }

export type Bad = Record<string, string>;
export class Problem extends Error {
  constructor(message: string, public status: number, public fields: Bad = {}, public data: any = {}) { super(message); }
}
const OFF = 'We can’t reach the internet. Check your connection and try again.';
const ours = { 'X-Malete': '1' };

async function ask(method: string, at: string, body?: BodyInit, headers: Record<string, string> = {}): Promise<any> {
  let r: Response;
  try { r = await fetch(`/api/${at}`, { method, body, headers: method === 'POST' ? { ...ours, ...headers } : headers }); } catch { throw new Problem(OFF, 0); }
  const data = await r.json().catch(() => ({ error: 'Something went wrong on our side. Please try again in a minute.' }));
  if (!r.ok || data.error) throw new Problem(data.error, r.ok ? 500 : r.status, data.fields ?? {}, data);
  return data;
}
/** Whether the website can send emails yet. Without them, nobody is asked for a code. */
export let mailOn = true;
export const get = (at: string) => ask('GET', at);
export const post = (at: string, body: object = {}) => ask('POST', at, JSON.stringify(body), { 'Content-Type': 'application/json' });

/** What one of the three apps (sellers, drivers, team) knows. It asks again every so often while the page is open. */
export class Live<S> {
  value: S | null = null;
  who: Who | null = null;
  /** starting, ready, lost (no connection), or stopped by the team. */
  phase: 'starting' | 'ready' | 'lost' | 'stopped' = 'starting';
  why = '';
  private turn = 0;
  constructor(private at: string, private has: (w: Who) => boolean, every: number, private keep: (next: S) => S = (n) => n) {
    const again = () => { if (!document.hidden && this.value) this.pull().catch(() => {}); };
    setInterval(again, every);
    document.addEventListener('visibilitychange', again);
  }
  private put(s: S) {
    s = this.keep(s);
    if (JSON.stringify(s) === JSON.stringify(this.value)) return;
    this.value = s;
    redraw();
  }
  edit(change: (s: S) => void) { const next = structuredClone(this.value!); change(next); this.value = next; redraw(); }
  async start() {
    try {
      const me = await get('me');
      this.who = me.who;
      mailOn = me.mail;
      if (this.who && this.has(this.who)) await this.pull();
      this.phase = 'ready';
    } catch (e) { this.stop(e); }
    redraw();
  }
  private stop(e: unknown) {
    const p = e as Problem;
    if (p.status === 403) { this.phase = 'stopped'; this.why = p.message; } else if (p.status === 401) { this.out(); this.phase = 'ready'; } else this.phase = 'lost';
  }
  async pull() {
    const turn = ++this.turn;
    try {
      const r = await get(this.at);
      // Something was changed while we were asking, so this answer is already old.
      if (turn === this.turn) this.put(r.state);
    } catch (e) {
      if (this.phase !== 'ready') throw e;
      if ([401, 403].includes((e as Problem).status)) { this.stop(e); redraw(); }
    }
  }
  async post(at: string, body: object = {}) {
    this.turn += 1;
    try {
      const r = await post(at, body);
      this.turn += 1;
      if (r.who) { this.who = r.who; redraw(); }
      if (r.state) this.put(r.state);
      return r;
    } catch (e) {
      const p = e as Problem;
      if (p.data?.state) this.put(p.data.state);
      if (p.status === 401) { this.out(); redraw(); }
      throw e;
    }
  }
  private out() { this.who = null; this.value = null; }
  async logOut() { await this.post('logout').catch(() => {}); this.out(); redraw(); }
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
  return (await ask('POST', 'upload/photo', f)).url;
}
const PIECE = 1048576;
/** Sends a video in pieces. If the network drops, it waits and carries on from the last one. */
export async function sendVideo(video: Blob, onPart: (part: number) => void, stop: AbortSignal): Promise<string> {
  const { id } = await post('upload/video', { size: video.size });
  let has = 0, fails = 0;
  for (;;) {
    if (stop.aborted) throw new Problem('Stopped', 0);
    try {
      const r = await ask('POST', `upload/piece?id=${id}&at=${has}`, video.slice(has, has + PIECE));
      if (r.url) { onPart(1); return r.url; }
      if (r.has > has) fails = 0; else if (++fails > 5) throw new Problem('The video stopped sending. Try again.', 400);
      has = r.has;
      onPart(has / video.size);
    } catch (e) {
      const p = e as Problem;
      if (p.status >= 400 && p.status < 500) throw e;
      if (++fails > 5) throw new Problem(OFF, 0);
      await new Promise((r) => setTimeout(r, 1500 * fails));
    }
  }
}
