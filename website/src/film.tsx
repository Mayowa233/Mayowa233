/** The video of an item. A seller films it beside a paper with our code, so we know it's theirs and it's new. */
import { useEffect, useRef, useState } from 'preact/hooks';
import { get, sendVideo, type Problem } from './api';
import { Ic, Sheet } from './ui';

export const SHORTEST = 10, LONGEST = 30;
export interface Filmed { video: string; videoCode: string; videoProof: string }
interface How { sealed: boolean; used: boolean }

const steps = ({ sealed, used }: How, code: string): [number, string][] => (sealed
  ? [[0, `Show the paper with ${code} beside the box`], [6, 'Turn the box to show every side'], [15, 'Get close to the seal or tape'], [21, 'Get close to the label with the model or serial number']]
  : [[0, `Show the paper with ${code} beside it`], [6, 'Turn it slowly to show every side'], [14, used ? 'Get close to every mark or damage' : 'Get close to the label, size or model'], [21, 'If it switches on, switch it on. If it opens, open it.']]);

export function Film({ how, old, needsNew, error, onDone }: { how: How; old: string; needsNew: boolean; error?: string; onDone: (f: Filmed | null) => void }) {
  const [code, setCode] = useState({ code: '', proof: '' }), [show, setShow] = useState(old), [again, setAgain] = useState(!old);
  const [part, setPart] = useState(-1), [camera, setCamera] = useState(false), [bad, setBad] = useState(''), [held, setHeld] = useState<Blob | null>(null);
  const file = useRef<HTMLInputElement>(null), stop = useRef<AbortController | null>(null);
  const asking = again || needsNew;
  const newCode = () => get('seller/video-code').then(setCode, (e: Problem) => setBad(e.message));
  useEffect(() => { if (asking && !code.code) newCode(); }, [asking]);
  useEffect(() => () => stop.current?.abort(), []);

  const send = async (video: Blob) => {
    setBad('');
    setHeld(video);
    setShow(URL.createObjectURL(video));
    setPart(0);
    onDone(null);
    const a = (stop.current = new AbortController());
    try {
      const url = await sendVideo(video, setPart, a.signal);
      setHeld(null);
      onDone({ video: url, videoCode: code.code, videoProof: code.proof });
    } catch (e) { if (!a.signal.aborted) setBad((e as Problem).message); }
    setPart(-1);
  };
  const choose = async (f?: File) => {
    file.current!.value = '';
    if (!f) return;
    const secs = await length(f);
    if (secs === 0) return setBad('That video couldn’t be opened. Record it here instead.');
    if (secs < SHORTEST - .5) return setBad(`That video is ${Math.round(secs)} seconds long. It needs at least ${SHORTEST}, so we can see every side.`);
    if (secs > LONGEST + 1.5 && Number.isFinite(secs)) return setBad(`That video is ${Math.round(secs)} seconds long. Keep it to ${LONGEST} or less.`);
    await send(f);
  };
  const startOver = () => { stop.current?.abort(); setShow(''); setHeld(null); setPart(-1); setBad(''); setAgain(true); onDone(null); if (!code.code) newCode(); };
  const wrong = bad || error;

  return (
    <fieldset class={`field film${wrong ? ' wrong' : ''}`}><legend>Video</legend>
      {show && !(needsNew && show === old) ? (
        <div class="shot">
          <video src={show} controls playsInline preload="metadata" aria-label="Your video of the item" />
          {part >= 0 && <div class="sending"><progress max={1} value={part} aria-label="Sending the video" /><span>Sending {Math.round(part * 100)}%. You can fill in the rest while it sends.</span></div>}
          <div>{held && part < 0 && <button type="button" class="btn small" onClick={() => send(held)}>Try sending again</button>}<button type="button" class="link" onClick={startOver}>{part >= 0 ? 'Stop and start again' : 'Make a new video'}</button></div>
        </div>
      ) : (
        <div class="brief">
          <div class="note" aria-label={`Code ${code.code.split('').join(' ')}`}><small>Write this on paper</small><b>{code.code || '····'}</b></div>
          <div>
            <p>{how.sealed ? <><b>Don’t open it.</b> Put the paper beside the box and film every side, the seal, and the label with the model or serial number.</> : <>Put the paper beside the item. Film every side, then the label or size{how.used ? ', and every mark or damage' : ''}.</>}</p>
            <p><b>About 20 seconds is best.</b> {SHORTEST} is the shortest and {LONGEST} the longest.</p>
          </div>
          <div class="ways"><button type="button" class="btn" disabled={!code.code} onClick={() => setCamera(true)}><Ic name="film" />Record now</button><label class="btn soft"><input ref={file} type="file" accept="video/*" disabled={!code.code} onChange={(e) => choose(e.currentTarget.files?.[0])} />Choose a video</label></div>
        </div>
      )}
      {wrong ? <p class="error" role="alert">{wrong}</p> : <p class="hint">Only the Malete team sees it. We compare it with your photos, and with what buyers say they received.</p>}
      {camera && <Camera how={how} code={code.code} onClose={() => setCamera(false)} onVideo={(b) => { setCamera(false); send(b); }} />}
    </fieldset>
  );
}

/** How long a video is, or 0 if it can't be opened. */
const length = (f: File) => new Promise<number>((yes) => {
  const v = document.createElement('video'), url = URL.createObjectURL(f), end = (n: number) => { URL.revokeObjectURL(url); yes(n); };
  v.preload = 'metadata';
  v.onloadedmetadata = () => end(v.duration || 0);
  v.onerror = () => end(0);
  v.src = url;
});

/** Records with the phone's camera, small enough for a weak network, and says what to show next. */
function Camera({ how, code, onVideo, onClose }: { how: How; code: string; onVideo: (b: Blob) => void; onClose: () => void }) {
  const view = useRef<HTMLVideoElement>(null), box = useRef<HTMLDialogElement>(null), rec = useRef<MediaRecorder | null>(null), keep = useRef(false);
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
      } catch (e) { if (!gone) setNo((e as Error).name === 'NotAllowedError' ? 'Allow the camera for this website, or choose a video you already have.' : 'The camera didn’t open. Film it with your phone’s camera, then choose the video.'); }
    })();
    return () => { gone = true; if (rec.current?.state === 'recording') rec.current.stop(); stream?.getTracks().forEach((t) => t.stop()); };
  }, []);
  useEffect(() => {
    if (secs < 0) return;
    if (secs >= LONGEST) { finish(); return; }
    const t = setTimeout(() => setSecs((s) => s + 1), 1000);
    return () => clearTimeout(t);
  }, [secs]);
  const start = () => {
    const parts: Blob[] = [], kind = ['video/mp4;codecs=avc1.42E01E', 'video/mp4', 'video/webm;codecs=vp8', 'video/webm'].find((t) => MediaRecorder.isTypeSupported(t));
    const r = (rec.current = new MediaRecorder(view.current!.srcObject as MediaStream, { mimeType: kind, videoBitsPerSecond: 1_600_000 }));
    r.ondataavailable = (e) => { if (e.data.size) parts.push(e.data); };
    r.onstop = () => { if (keep.current) onVideo(new Blob(parts, { type: r.mimeType })); };
    r.start(1000);
    setSecs(0);
  };
  const finish = () => { keep.current = true; if (rec.current?.state === 'recording') rec.current.stop(); };
  if (no) return <Sheet title="We can’t open the camera" onClose={onClose}><p>{no}</p><button class="btn" type="button" onClick={onClose}>Go back</button></Sheet>;
  const say = steps(how, code).filter(([at]) => at <= Math.max(0, secs)).at(-1)![1];
  return (
    <dialog ref={box} class="camera" aria-label="Record the video" onClose={onClose}>
      <video ref={view} muted playsInline />
      <button type="button" class="icon" aria-label="Close the camera" onClick={() => box.current!.close()}><Ic name="x" /></button>
      <p class="say" role="status">{say}</p>
      <div class="foot">
        <div class="bar" style={{ '--part': Math.max(0, secs) / LONGEST }}><i /></div>
        <p>{secs < 0 ? `Write ${code} on paper first. Then press record.` : secs < SHORTEST ? `${secs} seconds. Keep going for ${SHORTEST - secs} more.` : `${secs} seconds. Finish when you’ve shown everything.`}</p>
        {secs < 0 ? <button type="button" class="shoot" aria-label="Start recording" disabled={!ready} onClick={start} /> : <button type="button" class="shoot on" aria-label="Finish recording" disabled={secs < SHORTEST} onClick={finish} />}
      </div>
    </dialog>
  );
}
