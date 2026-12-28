import { useEffect, useRef, useState } from 'preact/hooks';
import { setDirty } from './router';

/** A form that remembers whether it was changed. */
export function useDraft<T>(start: T) {
  const [d, setD] = useState(start), [saved, setSaved] = useState(() => JSON.stringify(start)), now = useRef('');
  now.current = JSON.stringify(d);
  const base = useRef(saved);
  base.current = saved;
  useEffect(() => { setDirty(() => now.current !== base.current); return () => setDirty(null); }, []);
  return { d, set: (more: Partial<T>) => setD((o) => ({ ...o, ...more })), changed: now.current !== saved, saved: () => { base.current = now.current; setSaved(now.current); } };
}

/** What's typed is kept for this tab, because a phone short of memory closes the page while its camera or their email is open. */
const KEY = 'malete-form-';
export const keep = (name: string, v: object | null) => { try { if (v) sessionStorage.setItem(KEY + name, JSON.stringify({ at: Date.now(), v })); else sessionStorage.removeItem(KEY + name); } catch { /* Private browsing. */ } };
export function kept<T extends object>(name: string, start: T, minutes = 720): T {
  try { const k = JSON.parse(sessionStorage.getItem(KEY + name) || 'null'); return k && Date.now() - k.at < minutes * 6e4 ? { ...start, ...k.v } : start; } catch { return start; }
}
/** Someone logged out, so nothing they typed is left for the next person. */
export const forgetForms = () => { try { for (const k of Object.keys(sessionStorage)) if (k.startsWith(KEY)) sessionStorage.removeItem(k); } catch { /* Private browsing. */ } };
/** Keeps `v` under this name from the first change until the page is left. */
export function useKeep(name: string, v: object, on = true) {
  const first = useRef(JSON.stringify(v));
  useEffect(() => { if (on && JSON.stringify(v) !== first.current) { first.current = ''; keep(name, v); } }, [JSON.stringify(v), on]);
  useEffect(() => () => keep(name, null), [name]);
}
