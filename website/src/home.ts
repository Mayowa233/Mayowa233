import './old';
import { goods, rider } from './art';
import { badgePath } from './icons';

const $ = <T extends Element>(q: string) => document.querySelector<T>(q)!;
const name = $<HTMLInputElement>('#shop-name'), sign = $<HTMLElement>('#sign'), shop = $('#shop');

$('#ride').innerHTML = rider;
$('#badge-shape').setAttribute('d', badgePath);

/** Long names get smaller letters, so they always fit on the board. */
function paint() {
  const text = name.value.trim() || 'Your shop';
  sign.textContent = text;
  sign.style.fontSize = '';
  const board = sign.parentElement!, room = board.clientWidth - parseFloat(getComputedStyle(board).paddingLeft) * 2;
  const wide = sign.scrollWidth;
  if (wide > room) sign.style.fontSize = `${(room / wide) * .98}em`;
  $('.badge .name span').textContent = text;
}
name.addEventListener('input', paint);
document.fonts?.ready.then(paint);
document.fonts?.addEventListener('loadingdone', paint);
addEventListener('resize', paint);
paint();

$('#kinds').addEventListener('change', (e) => {
  const picked = e.target as HTMLInputElement, pictures = goods[picked.value];
  document.querySelectorAll('#kinds .pill').forEach((p) => p.classList.toggle('on', p.contains(picked)));
  ['.d', '.w1', '.w2'].forEach((q, i) => {
    const img = $<HTMLImageElement>(`#shop ${q}`);
    img.classList.remove('swap');
    img.src = `/img/${pictures[i]}.webp`;
    img.decode().catch(() => {}).then(() => {
      void img.offsetWidth;
      img.classList.add('swap');
    });
  });
});

// The door opens as the rider pulls up.
setTimeout(() => shop.classList.add('open'), 900);
