/** Changing the picture that buyers see for a shop. */
import { sendPhoto, useBusy } from './api';
import { now, setPicture, toast } from './store';
import { Ic } from './ui';

export function PictureButton({ class: name = 'btn soft small' }: { class?: string }) {
  const [busy, run] = useBusy(), has = !!now().shop.photo;
  const choose = (box: HTMLInputElement) => {
    const f = box.files?.[0];
    if (f) run(async () => { await setPicture(await sendPhoto(f)); toast('Buyers now see this picture'); }).then(() => { box.value = ''; });
  };
  return <label class={`${name} filed`} aria-disabled={busy}><input type="file" accept="image/*" disabled={busy} onChange={(e) => choose(e.currentTarget)} /><Ic name="cam" size={20} />{busy ? 'Adding…' : has ? 'Change picture' : 'Add your own picture'}</label>;
}
export function DrawingButton() {
  const [busy, run] = useBusy();
  if (!now().shop.photo) return null;
  return <button type="button" class="link" disabled={busy} onClick={() => run(async () => { const was = now().shop.photo; await setPicture(''); toast('We’re using our drawing again', () => { setPicture(was).catch((e) => toast(e.message)); }); })}>Use our drawing instead</button>;
}
