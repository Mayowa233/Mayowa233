// "Try your name" page.
import { fit, get, set } from './brand';
const root = document.querySelector<HTMLElement>('.studio')!;
const name = root.querySelector<HTMLInputElement>('#st-name')!, sub = root.querySelector<HTMLInputElement>('#st-sub')!;
const tabs = [...root.querySelectorAll<HTMLButtonElement>('[role=tab]')];
name.value = get().name; sub.value = get().sub;
let t = 0; const later = (f: () => void) => { clearTimeout(t); t = window.setTimeout(f, 380); };
// Both boxes share one timer, so each update sends both.
const words = () => ({ name: name.value.trim(), sub: sub.value.trim() });
name.addEventListener('input', () => later(() => { set({ ...words(), logo: undefined }); logoOff(); }));
sub.addEventListener('input', () => later(() => set(words())));

function open(i: number, focus = false) {
  tabs.forEach((b, j) => {
    b.setAttribute('aria-selected', String(i === j)); b.tabIndex = i === j ? 0 : -1;
    document.getElementById(b.getAttribute('aria-controls')!)!.hidden = i !== j;
  });
  document.querySelectorAll<HTMLElement>(`#${tabs[i].getAttribute('aria-controls')} .art`).forEach(fit);
  const bar = tabs[i].parentElement!; bar.scrollLeft = tabs[i].offsetLeft - (bar.clientWidth - tabs[i].offsetWidth) / 2;
  if (focus) tabs[i].focus();
  document.dispatchEvent(new CustomEvent('brand', { detail: get() }));
}
// Keep focus in the name box while tabs are tapped, or the preview resizes and the tab moves away mid-tap.
tabs[0].parentElement!.addEventListener('mousedown', (e) => e.preventDefault());
tabs.forEach((b, i) => {
  b.addEventListener('click', () => open(i));
  b.addEventListener('keydown', (e) => {
    const d = { ArrowRight: 1, ArrowDown: 1, ArrowLeft: -1, ArrowUp: -1 }[e.key]; if (!d) return;
    e.preventDefault(); open((i + d + tabs.length) % tabs.length, true);
  });
});
const start = tabs.findIndex((b) => b.dataset.on === new URLSearchParams(location.search).get('on')); open(start < 0 ? 0 : start);

const press = (sel: string, on: (b: HTMLButtonElement) => boolean) => root.querySelectorAll<HTMLButtonElement>(sel).forEach((b) => b.setAttribute('aria-pressed', String(on(b))));
const sync = () => { press('[data-bg]', (b) => b.dataset.bg === get().bg && b.dataset.fg === get().fg); press('[data-font]', (b) => b.dataset.font === get().font); };
root.querySelectorAll<HTMLButtonElement>('[data-bg]').forEach((b) => b.addEventListener('click', () => { set({ bg: b.dataset.bg!, fg: b.dataset.fg! }); sync(); }));
root.querySelectorAll<HTMLButtonElement>('[data-font]').forEach((b) => b.addEventListener('click', () => { set({ font: b.dataset.font! }); sync(); }));
sync();

const file = root.querySelector<HTMLInputElement>('#st-logo')!, off = root.querySelector<HTMLButtonElement>('#st-logo-off')!, msg = root.querySelector<HTMLElement>('#st-logo-msg')!;
const logoOff = () => { off.hidden = !get().logo; if (!get().logo) file.value = ''; };
file.addEventListener('change', () => {
  const f = file.files?.[0]; if (!f) return; msg.textContent = '';
  const url = URL.createObjectURL(f), i = new Image();
  i.onload = () => {
    const k = Math.min(1, 700 / Math.max(i.naturalWidth || 700, i.naturalHeight || 700)), c = document.createElement('canvas');
    c.width = (i.naturalWidth || 700) * k; c.height = (i.naturalHeight || 700) * k; c.getContext('2d')!.drawImage(i, 0, 0, c.width, c.height);
    set({ logo: c.toDataURL('image/png') }); URL.revokeObjectURL(url); logoOff();
  };
  i.onerror = () => { msg.textContent = 'That file could not be opened as a picture. Try a PNG, JPG or SVG.'; URL.revokeObjectURL(url); };
  i.src = url;
});
off.addEventListener('click', () => { set({ logo: undefined }); logoOff(); name.focus(); });
logoOff();
