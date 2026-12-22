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
