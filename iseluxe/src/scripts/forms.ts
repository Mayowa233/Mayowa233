// Every form on the site becomes a typed-out WhatsApp message.
import { get } from './brand';
const NUMBER = document.body.dataset.waNumber!;
type Ctl = HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement;

const shown = (el: Element) => !el.closest('[hidden]') && !(el as HTMLInputElement).disabled;
function day(v: string) {
  const [y, m, d] = v.split('-').map(Number);
  return new Date(y, m - 1, d).toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' });
}
function today() { const d = new Date(); return [d.getFullYear(), d.getMonth() + 1, d.getDate()].map((n) => String(n).padStart(2, '0')).join('-'); }

export function compose(form: HTMLFormElement) {
  const lines: string[] = [`*${form.dataset.wa}*`, ''];
  const seen = new Set<Element>();
  form.querySelectorAll<HTMLElement>('[data-label],[data-group],[data-items]').forEach((el) => {
    if (seen.has(el) || !shown(el)) return;
    if (el.dataset.items !== undefined) {
      const rows = [...el.querySelectorAll('.item')].map((r) => {
        const [what, qty, note] = [...r.querySelectorAll('input')].map((i) => i.value.trim());
        return what ? `• ${qty || '1'} × ${what}${note ? ` (${note})` : ''}` : '';
      }).filter(Boolean);
      if (rows.length) lines.push(`*Items:*`, ...rows);
      return;
    }
    if (el.dataset.group) {
      const v = [...el.querySelectorAll<HTMLInputElement>('input:checked')].map((i) => i.value).join(', ');
      if (v) lines.push(`*${el.dataset.group}:* ${v}`); return;
    }
    const c = el as Ctl; const v = c.value.trim(); if (!v) return;
    lines.push(`*${{ 'Your name': 'Name', 'Phone number': 'Phone' }[el.dataset.label!] || el.dataset.label}:* ${c.type === 'date' ? day(v) : v}`);
  });
  if (form.dataset.withBrand !== undefined) {
    const b = get(); const picked = document.querySelector<HTMLElement>('[data-on][aria-selected=true]');
    if (picked) lines.push(`*Shown on:* ${picked.textContent!.trim()}`);
    lines.push(b.logo ? '*Artwork:* my own logo (I will attach it here)' : `*Name on it:* ${b.name || 'Not typed yet'}`);
    if (b.sub) lines.push(`*Second line:* ${b.sub}`);
    if (!b.logo) lines.push(`*Colours:* ${b.fg} lettering on ${b.bg}`);
  }
  return lines.join('\n').trim();
}
const link = (text: string) => `https://wa.me/${NUMBER}?text=${encodeURIComponent(text)}`;

function problem(c: Ctl): string {
  const v = c.value.trim();
  if (c.required && !v) return c.tagName === 'SELECT' ? 'Choose one so we know where to start.' : 'Please fill this in.';
  if (!v) return '';
  if (c.type === 'tel') { const n = v.replace(/\D/g, '').length; if (n < 10 || n > 15 || /[^\d\s+()-]/.test(v)) return 'Check the phone number, for example 0803 123 4567.'; }
  if (c.type === 'email' && !/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(v)) return 'Check the email address.';
  if (c.type === 'date' && v < today()) return 'Choose today or a later date.';
  if (c.type === 'number' && !(+v >= 1)) return 'Enter 1 or more.';
  return '';
}
function mark(host: Element, first: Element, msg: string, id: string) {
  const eid = `${id}-e`; let e = document.getElementById(eid);
  const ids = (first.getAttribute('aria-describedby') || '').split(' ').filter((x) => x && x !== eid);
  if (!msg) { e?.remove(); first.removeAttribute('aria-invalid'); }
  else {
    if (!e) { e = document.createElement('span'); e.className = 'err'; e.id = eid; host.append(e); }
    e.textContent = msg; first.setAttribute('aria-invalid', 'true'); ids.push(eid);
  }
  ids.length ? first.setAttribute('aria-describedby', ids.join(' ')) : first.removeAttribute('aria-describedby');
}
function check(form: HTMLFormElement) {
  let bad: HTMLElement | null = null;
  form.querySelectorAll<HTMLElement>('input,textarea,select,[data-required]').forEach((el) => {
    if (el.dataset.required !== undefined) {
      if (!shown(el)) return;
      const f = el.querySelector<HTMLInputElement>('input')!; const msg = el.querySelector('input:checked') ? '' : 'Pick one.';
      mark(el, f, msg, f.name); if (msg && !bad) bad = f; return;
    }
    const c = el as Ctl; if (['radio', 'checkbox', 'file'].includes(c.type)) return;
    const msg = shown(c) ? problem(c) : ''; mark(c.closest('.field') || c.closest('form')!, c, msg, c.id); if (msg && !bad) bad = c;
  });
  (bad as HTMLElement | null)?.focus();
  return !bad;
}

document.querySelectorAll<HTMLFormElement>('form[data-wa]').forEach((form) => {
  form.querySelectorAll<HTMLInputElement>('[data-date]').forEach((d) => (d.min = today()));
  const bubble = document.querySelector<HTMLElement>(`[data-preview="${form.id}"]`);
  const draw = () => {
    if (!bubble) return; // WhatsApp shows *text* in bold, so the preview does too.
    bubble.replaceChildren(...compose(form).split(/(\*[^*\n]+\*)/).map((t) => { if (!/^\*[^*]+\*$/.test(t)) return t; const b = document.createElement('b'); b.textContent = t.slice(1, -1); return b; }));
  };
  form.addEventListener('input', (e) => {
    draw(); const t = e.target as Ctl;
    if (t.getAttribute('aria-invalid')) {
      const g = t.closest<HTMLElement>('[data-required]');
      g ? mark(g, g.querySelector('input')!, '', t.name) : mark(t.closest('.field') || form, t, problem(t), t.id);
    }
  });
  form.addEventListener('change', draw); document.addEventListener('brand', draw); form.addEventListener('redraw', draw); draw();

  form.addEventListener('submit', (e) => {
    e.preventDefault(); if (!check(form)) return;
    const text = compose(form), url = link(text), sent = form.querySelector<HTMLElement>('.sent');
    window.open(url, '_blank', 'noopener');
    if (!sent) return;
    sent.hidden = false; sent.querySelector<HTMLAnchorElement>('[data-again]')!.href = url;
    const copy = sent.querySelector<HTMLButtonElement>('[data-copy]')!; copy.textContent = 'Copy the message';
    copy.onclick = async () => {
      try { await navigator.clipboard.writeText(text); copy.textContent = 'Copied'; }
      catch { copy.textContent = 'Could not copy. Use the button beside this.'; }
    };
    sent.focus({ preventScroll: true }); sent.scrollIntoView({ block: 'nearest' });
  });
});

// Quote page: one form, four kinds of request.
const q = document.querySelector<HTMLFormElement>('#quote');
if (q) {
  const kinds = [...q.querySelectorAll<HTMLInputElement>('input[name=kind]')];
  const show = () => {
    const k = kinds.find((r) => r.checked)!;
    q.dataset.wa = k.dataset.title!;
    q.querySelectorAll<HTMLElement>('[data-kind]').forEach((s) => (s.hidden = s.dataset.kind !== k.value));
    q.dispatchEvent(new Event('redraw'));
  };
  const p = new URLSearchParams(location.search);
  const want = kinds.find((r) => r.value === p.get('type')); if (want) want.checked = true;
  const sv = p.get('service');
  if (sv) q.querySelectorAll<HTMLSelectElement>('select').forEach((s) => { const o = [...s.options].find((x) => x.value === sv); if (o) s.value = o.value; });
  kinds.forEach((r) => r.addEventListener('change', show)); show();
}

// Supply lists: add and remove rows.
document.querySelectorAll<HTMLElement>('[data-items]').forEach((list) => {
  const form = list.closest('form')!, add = list.querySelector<HTMLButtonElement>('[data-add]')!, rows = list.querySelector<HTMLElement>('.rows')!;
  let n = 1;
  const tidy = () => rows.querySelectorAll<HTMLButtonElement>('[data-del]').forEach((b) => (b.hidden = rows.children.length === 1));
  add.addEventListener('click', () => {
    const r = rows.firstElementChild!.cloneNode(true) as HTMLElement; n++;
    r.querySelectorAll('.err').forEach((x) => x.remove());
    r.querySelectorAll('input').forEach((i) => { const id = i.id.replace(/\d+$/, String(n)); r.querySelector(`label[for="${i.id}"]`)!.setAttribute('for', id); i.id = id; i.value = ''; i.required = false; i.removeAttribute('aria-invalid'); i.removeAttribute('aria-describedby'); });
    rows.append(r); tidy(); r.querySelector('input')!.focus();
  });
  rows.addEventListener('click', (e) => {
    const b = (e.target as HTMLElement).closest('[data-del]'); if (!b) return;
    b.closest('.item')!.remove(); rows.querySelector('input')!.required = true; tidy(); add.focus(); form.dispatchEvent(new Event('redraw'));
  });
  tidy();
});
