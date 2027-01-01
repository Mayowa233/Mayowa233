/** Words, numbers and short messages that every page uses. */
import { useEffect, useState } from 'preact/hooks';
import type { IconName } from './icons';

export const digits = (t: string) => { const d = t.replace(/\D/g, ''); return d.startsWith('234') && d.length === 13 ? `0${d.slice(3)}` : d; };
export const phoneText = (t: string) => { const d = digits(t).slice(0, 11); return [d.slice(0, 4), d.slice(4, 7), d.slice(7)].filter(Boolean).join(' '); };
export const phoneOk = (t: string) => /^0[789]\d{9}$/.test(digits(t));
export const phoneWrong = 'Enter an 11-digit number that starts with 070, 080, 081, 090 or 091';
export const emailOk = (t: string) => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(t.trim());
export const naira = (n: number) => `₦${n.toLocaleString('en-NG')}`;
/** The price buyers see: the seller's own price with our fee added. The server works it out the same way. */
export const withFee = (price: number, fee: number) => price + Math.floor((price * fee + 50) / 100);
type Priced = { lines: { price: number; gets: number; qty: number }[] };
/** What the seller gets for an order, and what the buyer paid for it. */
export const total = (o: Priced) => o.lines.reduce((n, l) => n + l.gets * l.qty, 0);
/** What the seller gets, with the delivery fee when they bring it. */
export const earns = (o: Priced & { self: boolean; trip: number }) => total(o) + (o.self ? o.trip : 0);
export const buyerPaid = (o: Priced) => o.lines.reduce((n, l) => n + l.price * l.qty, 0);
export const count = (n: number, one: string, many = `${one}s`) => `${n} ${n === 1 ? one : many}`;
export const first = (name: string) => name.trim().split(/\s+/)[0] ?? '';
export const lower = (t: string) => t.charAt(0).toLowerCase() + t.slice(1);
/** The small copy of a photo, for lists. */
export const small = (url: string) => url.replace(/^(\/media\/[a-f0-9]+)\.jpg$/, '$1-s.jpg');
/** What a seller has to know before opening, in a few words. The app has the same ones in lib/data/terms.dart. */
export const sellerTerms = (food: boolean): [IconName, string][] => [
  ['tag', 'You get your full price. We add 12%.'],
  ['clock', 'Answer each order within 1 hour.'],
  food ? ['pot', 'Cook it fresh, and say what’s in it.'] : ['cam', 'Record the item, and send that same one.'],
  ['truck', 'Wrong or damaged? You pay the return.'],
  ['bank', 'We pay you 1 day after the buyer gets it.'],
  ['lock', 'Only take payment through the app.'],
];
/** What a biker has to know before applying. The app has the same ones in lib/data/terms.dart. */
export const bikerTerms: [IconName, string][] = [
  ['cash', 'You see the pay before you accept.'],
  ['eye', 'Match it with the shop’s video first.'],
  ['lock', 'Code only after the buyer checks it.'],
  ['shop', 'Turned away? Take it back to the shop.'],
  ['bag', 'Careless with it? You may have to pay.'],
  ['shield', 'Keep numbers and addresses private.'],
];
/** Bikers have terms of their own. */
export const termsAt = () => (/^\/drive(\/|$)/.test(location.pathname) ? '/biker-terms' : '/terms');
/** How often a biker gets their pay. */
export const payOften: [string, string][] = [['day', 'Daily'], ['week', 'Weekly'], ['month', 'Monthly']];
export const often = (every: string) => payOften.find(([k]) => k === every)?.[1] ?? '';
/** When the next day, week or month starts, and with it the button. */
export const opensAt = (every: string, at: number) => (every === 'day' ? 'Opens at midnight' : every === 'week' ? 'Opens on Monday' : `Opens on ${new Date(at + 36e5).toLocaleDateString('en-GB', { day: 'numeric', month: 'long', timeZone: 'UTC' })}`);
const DAY = 864e5;
export function when(at: number): string {
  const d = new Date(at), now = new Date(), mins = Math.round((now.getTime() - at) / 6e4);
  if (mins < 1) return 'Just now';
  if (mins < 60) return `${mins} min ago`;
  const time = d.toLocaleTimeString('en-GB', { hour: 'numeric', minute: '2-digit', hour12: true }).replace(/^0/, '12');
  if (d.toDateString() === now.toDateString()) return `Today, ${time}`;
  if (d.toDateString() === new Date(now.getTime() - DAY).toDateString()) return `Yesterday, ${time}`;
  return d.toLocaleDateString('en-GB', { day: 'numeric', month: 'long' });
}

/** A time that's still to come, like “4:15 pm tomorrow”. */
export function until(at: number): string {
  const d = new Date(at), day = (n: number) => d.toDateString() === new Date(Date.now() + n * DAY).toDateString();
  const time = d.toLocaleTimeString('en-GB', { hour: 'numeric', minute: '2-digit', hour12: true }).replace(/^0/, '12');
  return `${time} ${day(0) ? 'today' : day(1) ? 'tomorrow' : `on ${d.toLocaleDateString('en-GB', { weekday: 'long' })}`}`;
}

/** A day that's still to come: today, tomorrow, or “on Friday”. */
export function dayOf(at: number): string {
  const d = new Date(at), day = (n: number) => d.toDateString() === new Date(Date.now() + n * DAY).toDateString();
  return day(0) ? 'today' : day(1) ? 'tomorrow' : `on ${d.toLocaleDateString('en-GB', { weekday: 'long' })}`;
}

export interface Toast { text: string; undo?: () => void }
export let toastNow: Toast | null = null;
const listeners = new Set<() => void>();
export const redraw = () => listeners.forEach((l) => l());
let timer = 0;
export function toast(text: string, undo?: () => void) {
  toastNow = { text, undo };
  clearTimeout(timer);
  timer = setTimeout(hideToast, undo ? 6000 : Math.max(3500, text.length * 70)) as unknown as number;
  redraw();
}
export function hideToast() { toastNow = null; redraw(); }

/** Draws again whenever something shared changes. */
export function useShared() {
  const [, again] = useState({});
  useEffect(() => {
    const l = () => again({});
    listeners.add(l);
    l(); // A page inside may have changed something before this started listening.
    return () => void listeners.delete(l);
  }, []);
}
