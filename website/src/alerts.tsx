/** Alerts that reach the phone when the website is closed. */
import type { ComponentChildren } from 'preact';
import { useEffect, useState } from 'preact/hooks';
import { door, get, post, useBusy } from './api';
import { Ic } from './ui';
import { toast } from './words';

type Can = 'looking' | 'no' | 'iphone' | 'ask' | 'blocked' | 'on';
const works = () => 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;
const iphone = () => /iPhone|iPad|iPod/.test(navigator.userAgent) || (/Mac/.test(navigator.userAgent) && navigator.maxTouchPoints > 1);
const bytes = (t: string) => Uint8Array.from(atob(t.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));

async function now(): Promise<Can> {
  if (!works()) return iphone() ? 'iphone' : 'no';
  if (Notification.permission === 'denied') return 'blocked';
  const sub = await (await navigator.serviceWorker.getRegistration('/'))?.pushManager.getSubscription();
  if (!sub || Notification.permission !== 'granted') return 'ask';
  await post(`${door}push/on`, { endpoint: sub.endpoint }); // This phone may have belonged to another account before.
  return 'on';
}
async function turnOn() {
  if (await Notification.requestPermission() !== 'granted') return;
  await navigator.serviceWorker.register('/sw.js');
  const reg = await navigator.serviceWorker.ready, { key } = await get('push/key');
  const sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: bytes(key) });
  await post(`${door}push/on`, { endpoint: sub.endpoint });
}
/** Before logging out, so the next person on this phone doesn't get these alerts. */
export async function forgetPhone() {
  try {
    const sub = await (await navigator.serviceWorker?.getRegistration('/'))?.pushManager.getSubscription();
    // Someone with a shop and a place on the team keeps the alerts of the one they're still logged in to.
    if (sub && !(await post(`${door}push/off`, { endpoint: sub.endpoint })).left) await sub.unsubscribe();
  } catch { /* It wasn't on. */ }
}

/** With `quiet`, it goes away once alerts are on. */
export function Alerts({ title, children, url, quiet }: { title: string; children: ComponentChildren; url: string; quiet?: boolean }) {
  const [can, setCan] = useState<Can>('looking'), [busy, run] = useBusy();
  useEffect(() => { now().then(setCan, () => setCan('ask')); }, []);
  if (can === 'looking' || (quiet && (can === 'on' || can === 'no'))) return null;
  const say = { looking: '', no: 'This browser can’t show alerts. Open this page in Chrome to turn them on.', blocked: 'Alerts are blocked for this website. Open your browser’s settings for this site, allow notifications, then come back.', on: 'Alerts are on for this phone.', ask: children,
    iphone: 'On an iPhone, tap Share, then “Add to Home Screen”. Open Malete from your home screen and turn on alerts there.' }[can];
  return (
    <section class="ping"><span class="blob"><Ic name="bell" /></span>
      <div><h2>{title}</h2><p>{say}</p>
        {can === 'ask' && <button class="btn small" disabled={busy} onClick={() => run(async () => { try { await turnOn(); } finally { setCan(await now()); } })}>{busy ? 'Turning on…' : 'Turn on alerts'}</button>}
        {can === 'on' && <button class="link" disabled={busy} onClick={() => run(async () => { await post(`${door}push/test`, { url }); toast('Sent. It should show up in a few seconds.'); })}>Send me a test</button>}
      </div>
    </section>
  );
}
