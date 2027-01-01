/** A ring and a buzz while the page is open. Browsers only play sounds after the first tap. */
let ctx: AudioContext | null = null;
const wake = () => {
  try { ctx = ctx || new (window.AudioContext || (window as any).webkitAudioContext)(); if (ctx.state === 'suspended') ctx.resume(); } catch { /* This browser can't. */ }
};
addEventListener('pointerdown', wake); addEventListener('touchend', wake);

export function ring() {
  navigator.vibrate?.([300, 120, 300, 120, 500]);
  if (!ctx || ctx.state !== 'running') return;
  const now = ctx.currentTime;
  for (let round = 0; round < 3; round += 1) [784, 988, 1175].forEach((note, i) => {
    const at = now + round * .9 + i * .16, o = ctx!.createOscillator(), g = ctx!.createGain();
    o.type = 'triangle'; o.frequency.value = note;
    g.gain.setValueAtTime(0, at); g.gain.linearRampToValueAtTime(.5, at + .02); g.gain.exponentialRampToValueAtTime(.001, at + .42);
    o.connect(g); g.connect(ctx!.destination); o.start(at); o.stop(at + .45);
  });
}
