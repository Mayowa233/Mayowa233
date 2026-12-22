import { useEffect, useState } from 'preact/hooks';

const listeners = new Set<() => void>();
const tell = () => listeners.forEach((l) => l());

/** Says whether the open page has changes that would be lost. */
let dirty: (() => boolean) | null = null;
export const setDirty = (d: typeof dirty) => { dirty = d; };
/** Shows "Leave without saving?" and carries on if the answer is yes. Set by the app. */
let ask: (leave: () => void) => void = (leave) => leave();
export const setAsk = (a: typeof ask) => { ask = a; };

let here = location.pathname + location.search;

export function go(to: string, how: { replace?: boolean; force?: boolean } = {}) {
  if (!how.force && dirty?.()) return ask(() => go(to, { ...how, force: true }));
  dirty = null;
  history[how.replace ? 'replaceState' : 'pushState'](null, '', to);
  here = to;
  scrollTo(0, 0);
  tell();
}

addEventListener('popstate', () => {
  const to = location.pathname + location.search;
  if (dirty?.()) {
    history.pushState(null, '', here);
    return ask(() => go(to, { replace: true, force: true }));
  }
  dirty = null;
  here = to;
  tell();
});
addEventListener('beforeunload', (e) => { if (dirty?.()) e.preventDefault(); });

export function usePath() {
  const [, redraw] = useState({});
  useEffect(() => {
    const l = () => redraw({});
    listeners.add(l);
    return () => void listeners.delete(l);
  }, []);
  return location.pathname.replace(/\/+$/, '') || '/';
}

/** Which addresses belong to the app that is open. Links to anywhere else load as usual. */
let inside: (path: string) => boolean = () => true;
export const setInside = (f: typeof inside) => { inside = f; };

/** Keeps ordinary links inside the app without a reload. */
export function onLink(e: MouseEvent) {
  const a = (e.target as Element).closest?.('a');
  if (!a || e.defaultPrevented || e.button || e.metaKey || e.ctrlKey || e.shiftKey || a.target || a.origin !== location.origin || a.hash || !inside(a.pathname)) return;
  e.preventDefault();
  go(a.pathname + a.search);
}
