const header = document.querySelector<HTMLElement>('.top')!;
const burger = header.querySelector<HTMLButtonElement>('.burger')!;
const nav = header.querySelector<HTMLElement>('nav')!;
const sub = header.querySelector<HTMLElement>('.has-sub')!;
const subBtn = sub.querySelector<HTMLButtonElement>('.subbtn')!;
const small = matchMedia('(max-width: 1080px)');

function menu(open: boolean) {
  burger.setAttribute('aria-expanded', String(open));
  document.documentElement.classList.toggle('menu-open', open);
  document.querySelectorAll('main, footer, .road, .fab').forEach((el) => el.toggleAttribute('inert', open));
}
function subMenu(open: boolean) { subBtn.setAttribute('aria-expanded', String(open)); sub.classList.toggle('show', open); }

burger.addEventListener('click', () => menu(burger.getAttribute('aria-expanded') !== 'true'));
subBtn.addEventListener('click', () => subMenu(subBtn.getAttribute('aria-expanded') !== 'true'));
sub.addEventListener('pointerenter', (e) => { if (e.pointerType === 'mouse' && !small.matches) subMenu(true); });
sub.addEventListener('pointerleave', (e) => { if (e.pointerType === 'mouse' && !small.matches) subMenu(false); });
sub.addEventListener('focusout', (e) => { if (!small.matches && !sub.contains(e.relatedTarget as Node)) subMenu(false); });
addEventListener('keydown', (e) => {
  if (e.key !== 'Escape') return;
  if (sub.classList.contains('show')) { subMenu(false); subBtn.focus(); }
  else if (burger.getAttribute('aria-expanded') === 'true') { menu(false); burger.focus(); }
});
document.addEventListener('click', (e) => { if (!sub.contains(e.target as Node)) subMenu(false); });
small.addEventListener('change', () => { menu(false); subMenu(false); });
nav.addEventListener('click', (e) => { if ((e.target as HTMLElement).closest('a')) menu(false); });
addEventListener('pageshow', (e) => { if (e.persisted) { menu(false); subMenu(false); } });
