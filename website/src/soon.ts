/** The coming soon page: takes an email and says thank you. */
import './old';
import { likely } from './typo';

const $ = <T extends HTMLElement>(q: string) => document.querySelector<T>(q)!;
const form = $<HTMLFormElement>('#join'), box = $<HTMLInputElement>('#email'), send = $<HTMLButtonElement>('#send'), wrong = $('#wrong'), done = $('#done');
const KEY = 'malete-early';
let offered = '';

function say(text: string, better = '') {
  wrong.textContent = text; wrong.hidden = !text; box.classList.toggle('bad', !!text);
  box.toggleAttribute('aria-invalid', !!text);
  if (!better) return;
  const b = document.createElement('button'); b.type = 'button'; b.textContent = better;
  b.onclick = () => { box.value = better; say(''); form.requestSubmit ? form.requestSubmit() : go(); };
  wrong.append(b, '?');
}
function thank(email: string, focus = false) {
  $('#done-to').textContent = `We’ll write to ${email}.`;
  form.hidden = true; done.hidden = false; if (focus) done.focus();
}
async function go() {
  const email = box.value.trim();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email)) { say(email ? 'Check your email, something is missing or wrong' : 'Enter your email'); box.focus(); return; }
  const better = likely(email);
  if (better && offered !== email) { offered = email; say('Did you mean ', better); return; }
  say(''); send.disabled = true;
  try {
    const r = await fetch('/api/early', { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Malete': '1' }, body: JSON.stringify({ email, note: new FormData(form).get('note') }) });
    const a = await r.json();
    if (!r.ok) { say(a.error); box.focus(); return; }
    try { localStorage.setItem(KEY, email); } catch { /* Private browsing. */ }
    thank(email, true);
  } catch { say('That didn’t go through. Check your connection and try again.'); } finally { send.disabled = false; }
}
form.addEventListener('submit', (e) => { e.preventDefault(); if (!send.disabled) go(); });
$('#more').addEventListener('click', () => { box.value = ''; done.hidden = true; form.hidden = false; box.focus(); });
box.addEventListener('input', () => { if (!wrong.hidden) say(''); });

// Someone who joined on this phone before.
try { const had = localStorage.getItem(KEY); if (had) thank(had); } catch { /* Private browsing. */ }
// A link from one of our emails, for someone who has the app.
const to = new URLSearchParams(location.search).get('to');
if (to && /^\/[\w/-]+(\?side=\w+)?$/.test(to)) {
  $('#app').hidden = false; $<HTMLAnchorElement>('#open').href = `malete:/${to === '/login' ? '/' : to}`;
  // A shop's pages work in the browser too, and an iPhone has only those.
  const web = $<HTMLAnchorElement>('#web');
  if (!to.startsWith('/drive')) { web.href = `/vendors?to=${encodeURIComponent(to)}`; web.hidden = false; }
  if (!/Android/i.test(navigator.userAgent)) {
    $('#open').remove();
    if (web.hidden) $('#app b').textContent = 'Open Malete on your phone';
    else { web.className = 'btn'; web.textContent = 'Continue'; $('#app b').textContent = 'Go to your shop'; }
  }
}
// On a slow network the button can be pressed before this file is here.
const early = new URLSearchParams(location.search).get('email');
if (early && !form.hidden) { box.value = early; history.replaceState(null, '', '/'); go(); }
