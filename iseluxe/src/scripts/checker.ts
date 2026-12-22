// Artwork checker: is this picture big enough for the size you want?
const f = document.querySelector<HTMLFormElement>('#checker')!, out = document.querySelector<HTMLElement>('#verdict')!;
const $ = (id: string) => document.getElementById(id) as HTMLInputElement;
const wa = document.querySelector<HTMLAnchorElement>('#verdict-wa')!;
let note = '';
// Pixels per inch that look sharp at normal viewing distance.
const NEED: Record<string, [number, string]> = { hand: [250, 'held in the hand'], wall: [120, 'seen from a metre or two'], street: [40, 'seen from across the street'], road: [15, 'seen from a moving car'] };
function run() {
  const pw = +$('px-w').value, ph = +$('px-h').value, unit = $('unit').value; const u = { mm: 25.4, cm: 2.54, ft: 1 / 12, m: 0.0254 }[unit]!;
  const w = +$('pr-w').value / u, h = +$('pr-h').value / u;
  if (!(pw > 0 && ph > 0 && w > 0 && h > 0)) { out.dataset.v = ''; out.querySelector('b')!.textContent = 'Add a picture and a print size.'; out.querySelector('p')!.textContent = 'You will see straight away if it will print sharp.'; wa.hidden = true; return; }
  const ppi = Math.min(pw / w, ph / h), [need, where] = NEED[$('dist').value];
  const v = ppi >= need ? 'good' : ppi >= need * 0.6 ? 'ok' : 'bad';
  const max = [pw / need, ph / need].map((x) => { const n = x * u; return n >= 100 ? Math.round(n) : +n.toFixed(1); });
  out.dataset.v = v;
  out.querySelector('b')!.textContent = { good: 'Yes, this will print sharp.', ok: 'It will print, but a little soft.', bad: 'Too small for this size.' }[v];
  out.querySelector('p')!.textContent = `You have ${Math.round(ppi)} pixels per inch. Work ${where} needs about ${need}. ` + (v === 'good' ? '' : `It would stay sharp up to about ${max[0]} × ${max[1]} ${unit}. Send us the original file, or ask us to redraw it.`);
  const text = `Hello ISELUXE, please check my artwork.\n\n*Picture:* ${pw} × ${ph} pixels${note ? ` (${note})` : ''}\n*Print size:* ${$('pr-w').value} × ${$('pr-h').value} ${unit}\n*Checker says:* ${out.querySelector('b')!.textContent}`;
  wa.href = `https://wa.me/${document.body.dataset.waNumber}?text=${encodeURIComponent(text)}`; wa.hidden = false;
}
f.addEventListener('input', run); f.addEventListener('submit', (e) => { e.preventDefault(); run(); });
$('pic').addEventListener('change', () => {
  const file = $('pic').files?.[0]; if (!file) return; const i = new Image(), url = URL.createObjectURL(file);
  i.onload = () => { $('px-w').value = String(i.naturalWidth); $('px-h').value = String(i.naturalHeight); note = file.name; URL.revokeObjectURL(url); run(); };
  i.onerror = () => { out.dataset.v = 'bad'; out.querySelector('b')!.textContent = 'That file did not open as a picture.'; out.querySelector('p')!.textContent = 'Type its width and height in pixels, or send us the PDF on WhatsApp.'; };
  i.src = url;
});
run();
