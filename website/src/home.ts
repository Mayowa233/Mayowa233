import './old';
import { drawing, rider, wear, type Side } from './art';
import { badgePath } from './icons';
import { fitSign } from './sign';

const $ = <T extends Element>(q: string) => document.querySelector<T>(q)!;
const name = $<HTMLInputElement>('#shop-name'), sign = $<HTMLElement>('#sign'), front = $<HTMLImageElement>('#front');
let side: Side = 'market';

$('#ride').innerHTML = rider;
$('#badge-shape').setAttribute('d', badgePath);

function paint() {
  const text = name.value.trim() || (side === 'food' ? 'Your kitchen' : 'Your shop');
  sign.textContent = text;
  fitSign(sign.parentElement!);
  $('.badge .name span').textContent = text;
}
/** The whole page turns to that side's colours, so it's clear what they're opening. */
function choose() {
  side = $<HTMLInputElement>('#sides input:checked').value as Side;
  const food = side === 'food';
  document.querySelectorAll('.side').forEach((l) => l.classList.toggle('on', !!l.querySelector<HTMLInputElement>('input')!.checked));
  front.src = drawing[side];
  $('#ask').textContent = food ? 'What is your kitchen called?' : 'What is your shop called?';
  name.placeholder = food ? 'Your kitchen name' : 'Your shop name';
  $('#open').textContent = food ? 'Open my kitchen' : 'Open my shop';
  wear(side);
  paint();
}
name.addEventListener('input', paint);
document.fonts?.ready.then(paint);
document.fonts?.addEventListener('loadingdone', paint);
addEventListener('resize', paint);
$('#sides').addEventListener('change', choose);
// Coming back to this page can bring an earlier choice with it.
addEventListener('pageshow', choose);
choose();
