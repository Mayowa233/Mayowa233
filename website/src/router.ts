import { useEffect, useLayoutEffect, useRef, useState } from 'preact/hooks';

const listeners = new Set<() => void>();
const tell = () => listeners.forEach((l) => l());

/** Says whether the open page has changes that would be lost. */
let dirty: (() => boolean) | null = null;
export const setDirty = (d: typeof dirty) => { dirty = d; };
/** Shows "Leave without saving?" and carries on if the answer is yes. Set by the app. */
let ask: (leave: () => void) => void = (leave) => leave();
export const setAsk = (a: typeof ask) => { ask = a; };
/** Pages that would only send this person on, such as logging in once they're in. Back goes past them. Set by the app. */
let fits: (path: string) => boolean = () => true;
export const setFits = (f: typeof fits) => { fits = f; };

const now = () => location.pathname + location.search;
let here = now();
/** The pages before this one, by how far along they were. Only the place in it survives a reload. */
let at: number = history.state?.at ?? 0;
const trail: string[] = [];
trail[at] = here;
/** Things open over the page that Back closes first. Their address ends in #open, which our phone app looks for. */
const steps: (() => void)[] = [];
const add = (to: string, hash = '') => { at += 1; trail.length = at; trail[at] = to; history.pushState({ at }, '', to + hash); };

export function go(to: string, how: { replace?: boolean; force?: boolean } = {}) {
  if (!how.force && dirty?.()) return ask(() => go(to, { ...how, force: true }));
  dirty = null;
  steps.length = 0;
  if (how.replace) { history.replaceState({ at }, '', to); trail[at] = to; } else add(to);
  here = to;
  scrollTo(0, 0);
  tell();
}

const arrive = () => { dirty = null; here = trail[at] = now(); tell(); };
addEventListener('popstate', () => {
  // A link to somewhere on this page.
  if (!history.state && location.hash) return;
  const was = at, to = now(), step = steps.pop();
  at = history.state?.at ?? 0;
  if (step) return step();
  if (at < was && (to === here || !fits(location.pathname))) {
    const mark = at;
    history.back();
    // Nothing came before it.
    setTimeout(() => { if (at === mark && now() === to) arrive(); }, 300);
    return;
  }
  if (dirty?.()) {
    const want = at;
    add(here);
    return ask(() => { dirty = null; steps.length = 0; history.go(want - at); });
  }
  arrive();
});
addEventListener('beforeunload', (e) => { if (dirty?.()) e.preventDefault(); });

/** While something is open over the page, Back closes it and stays on the page. */
export function useStep(on: boolean, close: () => void) {
  const shut = useRef(close);
  shut.current = close;
  // As soon as it's drawn, so a quick Back closes it too.
  useLayoutEffect(() => {
    if (!on) return;
    const mine = () => shut.current();
    steps.push(mine);
    add(here, '#open');
    return () => {
      const i = steps.indexOf(mine);
      if (i < 0) return;
      steps.splice(i, 1);
      if (location.hash === '#open') history.replaceState({ at }, '', here);
    };
  }, [on]);
}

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

/** Keeps ordinary links inside the app without a reload. An arrow back goes to the page before, or to its link if there wasn't one. */
export function onLink(e: MouseEvent) {
  const a = (e.target as Element).closest?.('a');
  if (!a || e.defaultPrevented || e.button || e.metaKey || e.ctrlKey || e.shiftKey || a.target || a.origin !== location.origin || a.hash) return;
  const back = a.hasAttribute('data-back');
  if (back) {
    let to = at - 1;
    while (to >= 0 && trail[to] && (trail[to] === here || !fits(trail[to].split('?')[0]))) to -= 1;
    if (to >= 0 && trail[to]) { e.preventDefault(); history.go(to - at); return; }
    if (!at && document.referrer.startsWith(`${location.origin}/`)) { e.preventDefault(); history.back(); return; }
  }
  if (!inside(a.pathname)) return;
  e.preventDefault();
  go(a.pathname + a.search, { replace: back });
}
