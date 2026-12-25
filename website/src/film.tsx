/** The short video a seller films once an order is paid for. It only comes from the camera, so it's always new. */
import { useEffect, useRef, useState } from 'preact/hooks';
import { sendVideo, useBusy, type Problem } from './api';
import { Ic, Sheet } from './ui';

/** Seconds for each thing in the order. The camera stops by itself. */
const EACH = 10, MOST = 30;
export interface Thing { name: string; sealed: boolean; food?: boolean }
const phone = () => matchMedia('(pointer: coarse)').matches;

/** What to show, and from which second. */
const steps = (things: Thing[], long: number): [number, string][] => things.flatMap((t, i): [number, string][] => {
  const each = long / things.length, at = i * each, one = things.length > 1 ? `${t.name}: s` : 'S';
  if (t.food) return [[at, `${one}how all of it, with the pack open`], [at + each * .4, 'Get close, so we can see what’s in it'], [at + each * .75, 'Now close the pack']];
  return [[at, `${one}how the front`], [at + each * .3, t.sealed ? 'Turn it. Don’t open it.' : 'Turn it slowly to show every side'], [at + each * .7, t.sealed ? 'Get close to the seal and the label' : 'Get close to the size or label']];
});

/** Pictures from the video, for the AI to compare with the listing: more of them when there's more to show. */
const shots = (things: Thing[]) => Math.min(9, Math.max(5, things.length * 3));
function grab(v: HTMLVideoElement): string {
  const k = Math.min(1, 800 / Math.max(v.videoWidth, v.videoHeight)), c = document.createElement('canvas');
  c.width = Math.round(v.videoWidth * k); c.height = Math.round(v.videoHeight * k);
  c.getContext('2d')!.drawImage(v, 0, 0, c.width, c.height);
  return c.toDataURL('image/jpeg', .72);
}
/** The same from a finished video. If the phone can't, there are none, and the order goes on without them. */
async function framesOf(video: Blob, many: number): Promise<string[]> {
  const v = document.createElement('video'), out: string[] = [], url = URL.createObjectURL(video);
  const wait = (name: string) => new Promise((yes, no) => { v.addEventListener(name, yes, { once: true }); v.addEventListener('error', no, { once: true }); setTimeout(no, 6000); });
  v.muted = true; v.playsInline = true; v.preload = 'auto';
  try {
    const open = wait('loadeddata');
    v.src = url;
    await open;
    const long = Number.isFinite(v.duration) ? v.duration : EACH;
    for (let i = 0; i < many; i += 1) { const there = wait('seeked'); v.currentTime = (long * (i + .5)) / many; await there; out.push(grab(v)); }
  } catch { /* Whatever we have is enough. */ } finally { URL.revokeObjectURL(url); }
  return out;
}

/** One button to film, then one to say it's the right thing. It starts sending while the seller is still looking at it. The answer can be things the AI noticed, and then the seller films again or sends it anyway. */
export function Film({ things, label, ai, onSend }: { things: Thing[]; label: string; ai: boolean; onSend: (video: string, frames: string[], sure: boolean) => Promise<string[]> }) {
  const long = Math.min(MOST, EACH * things.length), frames = useRef<Promise<string[]>>(Promise.resolve([])), sure = useRef(false), [saw, setSaw] = useState<string[]>([]);
  const [open, setOpen] = useState(false), [show, setShow] = useState(''), [held, setHeld] = useState<Blob | null>(null), [part, setPart] = useState(0), [url, setUrl] = useState(''), [want, setWant] = useState(false), [bad, setBad] = useState('');
  const stop = useRef<AbortController | null>(null), [busy, run] = useBusy((b) => { setBad(b.video ?? 'Film it again.'); });
  useEffect(() => () => stop.current?.abort(), []);
  useEffect(() => { if (want && url) run(async () => { const list = await onSend(url, sure.current ? [] : await frames.current, sure.current); if (list.length) { setSaw(list); setWant(false); } }).then((ok) => { if (!ok) setWant(false); }); }, [want, url]);
  const send = async (video: Blob, taken?: string[]) => {
    frames.current = !ai ? Promise.resolve([]) : taken?.length ? Promise.resolve(taken) : framesOf(video, shots(things));
    sure.current = false; setSaw([]);
    setBad(''); setUrl(''); setPart(0); setWant(false); setHeld(video); setShow(URL.createObjectURL(video));
    await upload(video);
  };
  const upload = async (video: Blob) => {
    stop.current?.abort();
    const a = (stop.current = new AbortController());
    setBad('');
    try { const u = await sendVideo(video, setPart, a.signal); if (!a.signal.aborted) setUrl(u); } catch (e) { if (!a.signal.aborted) { setBad((e as Problem).message); setWant(false); } }
  };
  const again = () => { stop.current?.abort(); setShow(''); setHeld(null); setBad(''); setSaw([]); setWant(false); setOpen(true); };
  const go = () => { if (bad && !url && held) upload(held); setWant(true); };
  return (
    <div class="film">
      {show ? (
        <>
          <video src={show} controls autoplay muted playsInline aria-label="The video you just filmed" />
          {saw.length > 0 ? (
            <>
              <div class="fix" role="alert"><Ic name="ask" /><div><b>Our AI noticed something</b>{saw.map((t) => <p key={t}>{t}</p>)}<p>It can be wrong. If you send it anyway, the driver and the Malete team will look closely.</p></div></div>
              <button type="button" class="btn go" disabled={busy || want} onClick={again}>Film it again</button>
              <button type="button" class="btn soft go" disabled={busy || want} onClick={() => { sure.current = true; go(); }}>{want ? 'Sending…' : 'It’s right, send it anyway'}</button>
            </>
          ) : (
            <>
              <p class="right"><b>Is this what they bought?</b> {things.map((t) => t.name).join(', ')}</p>
              <button type="button" class="btn go" disabled={busy || want} onClick={go}>{want ? (url ? (ai ? 'Checking it…' : 'Sending…') : `Sending ${Math.round(part * 100)}%`) : bad && !url ? 'Try sending again' : 'Yes, send it'}</button>
              {want && url && ai && <p class="hint" role="status">Our AI is comparing it with your listing. This takes a few seconds.</p>}
              <button type="button" class="link" disabled={busy} onClick={again}>Film it again</button>
            </>
          )}
        </>
      ) : <button type="button" class="btn go" onClick={() => setOpen(true)}><Ic name="film" />{label}</button>}
      {bad && <p class="error" role="alert">{bad}</p>}
      {open && <Camera things={things} long={long} onClose={() => setOpen(false)} onVideo={(b, taken) => { setOpen(false); send(b, taken); }} />}
    </div>
  );
}

/** Records with the phone's camera, small enough for a weak network, and says what to show next. */
function Camera({ things, long, onVideo, onClose }: { things: Thing[]; long: number; onVideo: (b: Blob, frames?: string[]) => void; onClose: () => void }) {
  const taken = useRef<string[]>([]), view = useRef<HTMLVideoElement>(null), box = useRef<HTMLDialogElement>(null), rec = useRef<MediaRecorder | null>(null), keep = useRef(false);
  const [no, setNo] = useState(''), [ready, setReady] = useState(false), [secs, setSecs] = useState(-1);
  useEffect(() => {
    let gone = false, stream: MediaStream | undefined;
    box.current!.showModal();
    (async () => {
      try {
        if (!navigator.mediaDevices || !window.MediaRecorder) throw new Error('none');
        stream = await navigator.mediaDevices.getUserMedia({ audio: false, video: { facingMode: { ideal: 'environment' }, width: { ideal: 1280 }, height: { ideal: 720 }, frameRate: { ideal: 24, max: 30 } } });
        if (gone) return stream.getTracks().forEach((t) => t.stop());
        view.current!.srcObject = stream;
        await view.current!.play();
        setReady(true);
      } catch (e) { if (!gone) setNo((e as Error).name === 'NotAllowedError' ? 'This website isn’t allowed to use your camera.' : 'The camera didn’t open here.'); }
    })();
    return () => { gone = true; if (rec.current?.state === 'recording') rec.current.stop(); stream?.getTracks().forEach((t) => t.stop()); };
  }, []);
  useEffect(() => {
    if (secs < 0) return;
    const many = shots(things);
    if (Array.from({ length: many }, (_, i) => Math.floor((long * (i + .5)) / many)).includes(secs)) try { taken.current.push(grab(view.current!)); } catch { /* One picture fewer. */ }
    if (secs >= long) { keep.current = true; if (rec.current?.state === 'recording') rec.current.stop(); return; }
    const t = setTimeout(() => setSecs((s) => s + 1), 1000);
    return () => clearTimeout(t);
  }, [secs]);
  const start = () => {
    const parts: Blob[] = [], kind = ['video/mp4;codecs=avc1.42E01E', 'video/mp4', 'video/webm;codecs=vp8', 'video/webm'].find((t) => MediaRecorder.isTypeSupported(t));
    const r = (rec.current = new MediaRecorder(view.current!.srcObject as MediaStream, { mimeType: kind, videoBitsPerSecond: 1_600_000 }));
    r.ondataavailable = (e) => { if (e.data.size) parts.push(e.data); };
    r.onstop = () => { if (keep.current) onVideo(new Blob(parts, { type: r.mimeType }), taken.current); };
    r.start(1000);
    setSecs(0);
  };
  if (no) return <NoCamera why={no} onVideo={onVideo} onClose={onClose} />;
  const say = steps(things, long).filter(([at]) => at <= Math.max(0, secs)).at(-1)![1];
  return (
    <dialog ref={box} class="camera" aria-label="Film the item" onClose={onClose}>
      <video ref={view} muted playsInline />
      <button type="button" class="icon" aria-label="Close the camera" onClick={() => box.current!.close()}><Ic name="x" /></button>
      <p class="say" role="status">{secs < 0 ? 'Point your camera at the item' : say}</p>
      <div class="foot">
        {secs < 0 ? <><p>Press the red button. It stops by itself after {long} seconds.</p><button type="button" class="shoot" aria-label="Start filming" disabled={!ready} onClick={start} /></>
          : <><div class="bar" style={{ '--part': Math.min(1, (secs + 1) / long) }}><i /></div><p class="left">{Math.max(0, long - secs)}</p></>}
      </div>
    </dialog>
  );
}

/** Some browsers inside other apps have no camera, so the phone's own camera app films it instead. */
function NoCamera({ why, onVideo, onClose }: { why: string; onVideo: (b: Blob) => void; onClose: () => void }) {
  const [bad, setBad] = useState('');
  const choose = (f?: File) => {
    if (!f) return;
    if (f.lastModified && Date.now() - f.lastModified > 15 * 6e4) return setBad('That video isn’t new. Film the item now.');
    onVideo(f);
  };
  return (
    <Sheet title="We can’t open the camera" onClose={onClose}>
      {phone() ? <><p>{why} Use your phone’s own camera instead, and keep it to about 10 seconds.</p>
        <label class="btn filmwith"><input type="file" accept="video/*" capture="environment" onChange={(e) => { choose(e.currentTarget.files?.[0]); e.currentTarget.value = ''; }} /><Ic name="film" />Open my camera</label></>
        : <p>{why} Open this order on your phone to film it.</p>}
      {bad && <p class="error" role="alert">{bad}</p>}
    </Sheet>
  );
}
