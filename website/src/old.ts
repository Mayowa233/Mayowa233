/** Small gaps in older phones' browsers, filled in. Every page loads this first.
    Checked on Chrome 70, from 2018. The build rewrites newer grammar by itself (see vite.config.ts). */
type Any = any;

for (const kind of [Array, String] as Any[]) {
  if (!kind.prototype.at) Object.defineProperty(kind.prototype, 'at', { configurable: true, writable: true, value(this: Any, n: number) { return this[n < 0 ? this.length + n : n]; } });
}
if (!Object.fromEntries) (Object as Any).fromEntries = (pairs: Iterable<[string, unknown]>) => { const o: Any = {}; for (const [k, v] of pairs) o[k] = v; return o; };
if (!window.queueMicrotask) window.queueMicrotask = (f) => void Promise.resolve().then(f);
if (!('structuredClone' in window)) (window as Any).structuredClone = (v: unknown) => JSON.parse(JSON.stringify(v));

const root = document.documentElement;

// iPhones before 2022 have no <dialog>.
if (!('HTMLDialogElement' in window) || !HTMLDialogElement.prototype.showModal) {
  root.classList.add('nodialog');
  Object.assign(HTMLElement.prototype, {
    showModal(this: HTMLElement) { this.setAttribute('open', ''); this.querySelector<HTMLElement>('button, input')?.focus(); },
    close(this: HTMLElement) { this.removeAttribute('open'); this.dispatchEvent(new Event('close')); },
  });
}

// Before 2020, "gap" worked in grids but not in rows.
const row = document.createElement('div');
row.style.cssText = 'display:flex;flex-direction:column;row-gap:1px;position:absolute';
row.append(document.createElement('i'), document.createElement('i'));
root.append(row);
if (row.scrollHeight !== 1) root.classList.add('nogap');
row.remove();
