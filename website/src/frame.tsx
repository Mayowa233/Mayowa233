/** The menu, the messages at the bottom and "Leave without saving?", the same in every app. */
import type { ComponentChildren } from 'preact';
import { useEffect, useRef, useState } from 'preact/hooks';
import type { Live } from './api';
import type { IconName } from './icons';
import { onLink, setAsk } from './router';
import { Ic, Sheet, Toasts } from './ui';

export interface Tab { href: string; label: string; icon: IconName; dot: number; on: boolean; /** Only in the side menu, or only at the bottom of a phone. */ wide?: boolean; phone?: boolean }
interface Props { children: ComponentChildren; tabs?: Tab[]; name?: string; home?: string; brand?: ComponentChildren; title?: string; path?: string; deep?: boolean; /** No connection. */ cut?: boolean; /** Between a seller's two shops. */ sides?: ComponentChildren }

export function AppFrame({ children, tabs, name, home, brand, title, path, deep, cut, sides }: Props) {
  const [leave, setLeave] = useState<(() => void) | null>(null);
  useEffect(() => { setAsk((then) => setLeave(() => then)); }, []);
  // Tells screen readers the page changed, and names the browser tab.
  const main = useRef<HTMLElement>(null), last = useRef(path);
  useEffect(() => {
    const t = document.querySelector('main h1')?.textContent;
    document.title = t ? `${t} · ${title || 'Malete Marketplace'}` : 'Malete Marketplace';
    if (last.current !== path) main.current?.focus({ preventScroll: true });
    last.current = path;
  });
  return (
    <div onClick={onLink} class={tabs ? `frame${deep ? ' deep' : ''}` : ''}>
      {tabs ? (
        <>
          <nav class="menu" aria-label={name}>
            <a class="brand" href={home}><img src="/mark.svg?2" alt="Malete Marketplace" width="38" height="38" /><span>{brand}</span></a>
            {sides}
            {tabs.map((t) => <a key={t.href} href={t.href} class={`tab${t.wide ? ' wideonly' : t.phone ? ' phoneonly' : ''}`} aria-current={t.on ? 'page' : undefined}><span class="i"><Ic name={t.icon} />{t.dot > 0 && <b>{t.dot}</b>}</span>{t.label}{t.dot > 0 && <span class="sr">, {t.dot} waiting</span>}</a>)}
          </nav>
          <main ref={main} tabIndex={-1}>{!deep && sides && <div class="onlyphone">{sides}</div>}{children}</main>
        </>
      ) : children}
      {cut && <p class="cut" role="status"><Ic name="cut" size={18} />No internet</p>}
      <Toasts />
      {leave && <Sheet title="Leave without saving?" onClose={() => setLeave(null)}><p>What you changed on this page will be lost.</p><div class="both"><button class="btn soft" onClick={() => setLeave(null)}>Stay here</button><button class="btn" onClick={() => { const then = leave; setLeave(null); then(); }}>Leave</button></div></Sheet>}
    </div>
  );
}
export const startApp = (live: Live<any>) => { live.start(); };
