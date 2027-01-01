/** Getting in with Google first, then with an email address. */
import type { ComponentChildren } from 'preact';
import { useEffect, useRef, useState } from 'preact/hooks';
import { googleId, post, useBusy, type Who } from './api';
import { Google } from './ui';
import { termsAt, toast } from './words';

type Any = any;
/** Which way our phone app opens this page: 0 in a browser. Google won't open inside other apps, so from 2 on the phone itself asks. */
export const phoneApp = Number(/MaleteApp\/(\d+)/.exec(navigator.userAgent)?.[1] ?? 0);

let loading: Promise<Any> | null = null;
/** Google's own script, only fetched on pages with its button. */
const script = () => loading ??= new Promise((yes, no) => {
  const s = document.createElement('script');
  s.src = 'https://accounts.google.com/gsi/client';
  s.async = true;
  s.onload = () => yes((window as Any).google.accounts.id);
  s.onerror = () => { loading = null; s.remove(); no(); };
  document.head.append(s);
});

/** Google's button, then the email form once it's asked for, or when they've `started` on it. Without Google, only the form. */
export function Ways({ onWho, started, children }: { onWho: (w: Who) => unknown; started: boolean; children: ComponentChildren }) {
  const [is, setIs] = useState<'wait' | 'on' | 'off'>(!googleId || phoneApp === 1 ? 'off' : phoneApp ? 'on' : 'wait');
  const [email, setEmail] = useState(started), [asking, setAsking] = useState(false), [busy, run] = useBusy();
  const button = useRef<HTMLDivElement>(null), form = useRef<HTMLDivElement>(null);
  const enter = useRef((_: string) => {});
  enter.current = (token) => { run(async () => { await onWho((await post('google', { token })).who); }); };
  useEffect(() => {
    if (phoneApp) {
      (window as Any).maleteGoogle = (token: string | null, wrong: string | null) => { setAsking(false); if (token) enter.current(token); else if (wrong) toast(wrong); };
      return;
    }
    if (is !== 'wait') return;
    let here = true;
    const off = () => { if (here) setIs((s) => (s === 'wait' ? 'off' : s)); }, slow = setTimeout(off, 10000);
    script().then((id) => {
      if (!here) return;
      const box = button.current!;
      id.initialize({ client_id: googleId, callback: (r: { credential: string }) => enter.current(r.credential) });
      id.renderButton(box, { type: 'standard', theme: 'outline', size: 'large', text: 'continue_with', shape: 'rectangular', logo_alignment: 'center', width: Math.min(400, Math.floor(box.clientWidth)) });
      setIs('on');
    }).catch(off);
    return () => { here = false; clearTimeout(slow); };
  }, []);
  useEffect(() => { if (email && !started) form.current?.querySelector('input')?.focus(); }, [email]);
  if (is === 'off') return <>{children}</>;
  return (
    <>
      <div class={`google${busy ? ' busy' : ''}`}>
        {phoneApp ? <button type="button" class="btn withg" disabled={asking || busy} onClick={() => { setAsking(true); location.href = `malete://google?client=${encodeURIComponent(googleId)}`; }}><Google />Continue with Google</button>
          : <>{is === 'wait' && <span class="btn withg" aria-hidden="true"><Google />Continue with Google</span>}<div ref={button} class="gsi" /></>}
      </div>
      <p class="fine">By continuing you agree to the <a href={termsAt()} target="_blank" rel="noopener">terms</a> and <a href="/privacy" target="_blank" rel="noopener">privacy page</a>.</p>
      {email ? <><p class="or"><span>or</span></p><div ref={form}>{children}</div></> : <button type="button" class="btn soft" disabled={busy} onClick={() => setEmail(true)}>Use email</button>}
    </>
  );
}
