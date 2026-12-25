/** The team, what bikers earn, who shares the profit, the AI, and logging out. */
import { useState } from 'preact/hooks';
import { Alerts } from '../alerts';
import { useBusy, type Bad } from '../api';
import type { IconName } from '../icons';
import { Field, Head, Ic, Password, Pick, Sheet, Switch } from '../ui';
import { count, lower, naira, toast, when } from '../words';
import { act, boss, Chip, HOME, leave, live, now, Table, useLoad, type Mate } from './parts';

const whole = (t: string, most: number) => t.replace(/\D/g, '').replace(/^0+/, '').slice(0, most);
const LogOut = () => <button class="link red" onClick={leave}><Ic name="out" size={20} />Log out</button>;

export function Settings() {
  const { mail, me } = now();
  return (
    <><Head title="Settings" /><div class="page board settings">
      {!mail && <div class="fix"><Ic name="msg" /><div><b>Email isn’t set up yet</b><p>Sellers and bikers can use the website, but nobody gets emails or sign-up codes until it is.</p></div></div>}
      <div class="halves">
        {boss() && <div class="pile"><Shares /><MailDay /></div>}
        <div class="pile">{boss() && <><PayBank /><Prices /><AIBox /><Google /></>}
        <section class="box"><Alerts title="Alerts on this phone" url={HOME}>Your phone tells you when an item, a shop or a biker needs checking.</Alerts>
          <h2>You</h2><p class="how">{me.name}, {live.who?.user.email}</p><LogOut /></section></div>
      </div>
    </div></>
  );
}
function Prices() {
  const { pay, fee, delivery } = now(), [amount, setAmount] = useState(pay ? String(pay) : ''), [busy, run] = useBusy(), left = delivery - Number(amount || 0);
  return (
    <section class="box"><h2>Prices</h2>
      <table class="ledger"><tbody><tr><th scope="row">Our fee<small>Added to every seller’s price</small></th><td>{fee}%</td></tr><tr><th scope="row">Delivery<small>What the buyer pays for each order</small></th><td>{naira(delivery)}</td></tr></tbody></table>
      <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('pay', { pay: Number(amount) || 0 }); toast('Saved. New deliveries use it.'); }); }}>
        <Field label="What a biker earns for each delivery" hint={!amount ? 'Leave it empty and bikers won’t see an amount.' : left < 0 ? `That’s ${naira(-left)} more than the buyer pays, so we’d lose money on every delivery.` : `We keep ${naira(left)} of each delivery. Deliveries already waiting keep the old amount.`}>{(p) => <span class="money"><b>₦</b><input class="input" inputMode="numeric" value={amount && Number(amount).toLocaleString('en-NG')} onInput={(e) => setAmount(whole(e.currentTarget.value, 6))} {...p} /></span>}</Field>
        <button class="btn soft" disabled={busy || Number(amount || 0) === pay}>Save</button>
      </form></section>
  );
}
/** The account buyers send their money to. */
function PayBank() {
  const b = now().payBank, [d, setD] = useState({ bank: b?.bank ?? '', number: b?.number ?? '', holder: b?.name ?? '' }), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad), same = d.bank === (b?.bank ?? '') && d.number === (b?.number ?? '') && d.holder === (b?.name ?? '');
  const box = (k: keyof typeof d) => ({ value: d[k], error: bad[k], onInput: (e: { currentTarget: HTMLInputElement }) => { setD({ ...d, [k]: e.currentTarget.value }); setBad({}); } });
  return (
    <section class="box"><h2>Where buyers pay</h2><p class="how">{b ? 'Buyers send their transfers to this account.' : 'Buyers can’t pay by transfer until you add the account. Use the company’s own account.'}</p>
      <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('pay-bank', d); toast(d.number ? 'Saved. Buyers see it now.' : 'Removed'); }); }}>
        <Field label="Bank" {...box('bank')} /><Field label="Account number" inputMode="numeric" maxLength={12} autocomplete="off" {...box('number')} /><Field label="Name on the account" {...box('holder')} />
        <button class="btn soft" disabled={busy || same}>Save</button></form></section>
  );
}
const Copy = ({ children: t }: { children: string }) => <button type="button" class="copy" onClick={() => navigator.clipboard.writeText(t).then(() => toast('Copied'), () => toast('Press and hold it to copy'))}>{t}</button>;
/** Google makes the two names itself, in the business's own Google account. */
const GoogleSteps = () => (
  <ol class="setup">
    <li>Open <a href="https://console.cloud.google.com/auth/clients" target="_blank" rel="noopener">Google Auth Platform</a> with the business’s Google account. Make a project, then press Get started. Audience is External.</li>
    <li>Press Create client and choose Web application. Under Authorized JavaScript origins, add <Copy>https://maletemarketplace.tech</Copy></li>
    <li>Press Create client again and choose Android. Package name <Copy>com.maletemarketplace.malete_marketplace</Copy> SHA-1 <Copy>47:B3:09:1B:2A:9D:3B:A7:B6:5C:7B:9C:E8:08:74:12:54:6C:C4:C3</Copy></li>
    <li>Open Audience and press Publish app.</li>
    <li>Copy the Client ID of the Web application, and paste it here.</li>
  </ol>
);
function Google() {
  const is = now().google, [client, setClient] = useState(is), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad);
  return (
    <section class="box"><h2>Log in with Google</h2>{is ? <p class="how">Google login is on.</p> : <GoogleSteps />}
      <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('google', { client }); toast('Saved'); }); }}>
        <Field label="Web client ID" autocomplete="off" value={client} error={bad.client} onInput={(e) => { setClient(e.currentTarget.value.trim()); setBad({}); }} />
        <button class="btn soft" disabled={busy || client === is}>Save</button></form></section>
  );
}
function Shares() {
  const saved = now().shares, start = () => (saved.length ? saved.map((s) => ({ name: s.name, part: String(s.part) })) : [{ name: '', part: '' }, { name: '', part: '' }]);
  const [list, setList] = useState(start), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad), all = +list.reduce((a, s) => a + (Number(s.part) || 0), 0).toFixed(2);
  const change = (i: number, s: Partial<(typeof list)[0]>) => { setList(list.map((x, k) => (k === i ? { ...x, ...s } : x))); setBad({}); };
  return (
    <section class="box"><h2>Who shares the profit</h2><p class="how">Only managers see this.</p>
      <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { const r = await act('shares', { list: list.map((s) => ({ name: s.name, part: Number(s.part) || 0 })) }); if (!r.state.shares.length) setList([{ name: '', part: '' }]); toast('Saved'); }); }}>
        <ul class="parts">{list.map((s, i) => <li key={i}><input class="input" aria-label={`Name ${i + 1}`} placeholder="Name" maxLength={40} value={s.name} onInput={(e) => change(i, { name: e.currentTarget.value })} /><span class="percent"><input class="input" aria-label={`Share of ${s.name || `person ${i + 1}`}, in percent`} inputMode="decimal" placeholder="0" value={s.part} onInput={(e) => change(i, { part: e.currentTarget.value.replace(/[^\d.]/g, '').slice(0, 5) })} /><b>%</b></span><button type="button" class="icon" aria-label={`Remove ${s.name || `person ${i + 1}`}`} onClick={() => { setList(list.filter((_, k) => k !== i)); setBad({}); }}><Ic name="x" size={20} /></button></li>)}</ul>
        <p class={`adds${all > 100 ? ' over' : ''}`}><button type="button" class="link" onClick={() => setList([...list, { name: '', part: '' }])}><Ic name="plus" size={20} />Add a person</button><span>{all}% shared{all < 100 && `, ${+(100 - all).toFixed(2)}% left`}{all > 100 && `, ${+(all - 100).toFixed(2)}% too much`}</span></p>
        {bad.shares && <p class="error" role="alert">{bad.shares}</p>}
        <button class="btn soft" disabled={busy}>Save</button>
      </form></section>
  );
}
function AIBox() {
  const { ai } = now();
  return <section class="box"><h2>AI checks</h2><p class="how">{ai.trouble ? ai.trouble.say : ai.on ? `On. ${ai.today} of ${ai.most} checks used today.` : ai.key ? 'Turned off.' : 'Claude can look at new items and sellers’ videos before you do. It isn’t set up yet.'}</p><a class="btn soft small" href={`${HOME}/ai`}>{ai.key ? 'Change' : 'Set it up'}</a></section>;
}
function MailDay() {
  const { value, put } = useLoad<{ mail: { day: number; today: number } }>('mail'), [typed, setTyped] = useState<string | null>(null), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad), day = value?.mail.day, text = typed ?? String(day ?? '');
  return (
    <section class="box"><h2>Emails in a day</h2><form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { put(await act('mail-day', { day: Number(text) || 0 })); setTyped(null); toast('Saved'); }); }}>
      <Field label="The most your mailbox can send" inputMode="numeric" value={text} error={bad.day} onInput={(e) => { setTyped(whole(e.currentTarget.value, 6)); setBad({}); }} hint="Hostinger’s free mailbox sends 100 a day. When you move to a bigger plan, change it here." />
      <button class="btn soft" disabled={busy || !day || Number(text) === day}>Save</button></form></section>
  );
}

export function Team() {
  const { team, log, me } = now(), [email, setEmail] = useState(''), [role, setRole] = useState('Helper'), [link, setLink] = useState(''), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad), [out, setOut] = useState<Mate | null>(null);
  return (
    <><Head title="Team" /><div class="page board"><div class="halves">
      <section class="box"><h2>People on the team</h2>
        <Table name="People on the team" first="Name" rows={team} id={(t) => t.id} main={(t) => ({ title: `${t.name}${t.id === me.id ? ' (you)' : ''}`, sub: t.email })}
          cols={[{ head: 'What they can do', end: true, cell: (t) => (t.id === me.id ? <Chip tone="good">Manager</Chip> : <span class="mate"><select class="input" aria-label={`What ${t.name} can do`} value={t.manager ? 'Manager' : 'Helper'} disabled={busy} onChange={(e) => { const manager = e.currentTarget.value === 'Manager'; run(async () => { await act('role', { id: t.id, manager }); toast(`${t.name} is a ${manager ? 'manager' : 'helper'} now`); }); }}><option>Manager</option><option>Helper</option></select><button class="link red" onClick={() => setOut(t)}>Remove</button></span>) }]} />
        <dl class="roles"><div><dt>Managers</dt><dd>Do everything: money, emails, customers, settings and the team.</dd></div><div><dt>Helpers</dt><dd>Check items, shops and bikers, and follow orders. They don’t see money or customers’ accounts.</dd></div></dl></section>
      <section class="box"><h2>Invite someone</h2>
        <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { setLink((await act('invite', { email, helper: role === 'Helper' })).link); setEmail(''); }); }}>
          <Field label="Their email" type="email" value={email} onInput={(e) => { setEmail(e.currentTarget.value); setBad({}); }} error={bad.email} />
          <Pick label="They will be a" name="role" options={['Helper', 'Manager']} value={role} onPick={setRole} />
          <button class="btn soft" disabled={busy || !email.trim()}>Make an invitation</button></form>
        {link && <div class="aside"><Ic name="lock" size={20} /><div><b>Send them this link.</b> It works once, for 7 days.<br /><code>{link}</code><br /><button class="link" onClick={() => navigator.clipboard.writeText(link).then(() => toast('Link copied'), () => toast('Press and hold the link to copy it'))}>Copy the link</button></div></div>}</section>
      <section class="box"><h2>What the team has done</h2>{log.length ? <ul class="log">{log.map((l, i) => <li key={i}>{l.did}<small>{l.who}, {lower(when(l.at))}</small></li>)}</ul> : <p class="how">Every approval and refusal is written here, with who did it.</p>}</section>
      {out && <Sheet title={`Remove ${out.name}?`} onClose={() => setOut(null)}><p>They won’t be able to open this page any more.</p><div class="both"><button class="btn soft" onClick={() => setOut(null)}>Keep them</button><button class="btn red" disabled={busy} onClick={() => run(async () => { await act('remove', { id: out.id }); setOut(null); })}>Remove</button></div></Sheet>}
    </div></div></>
  );
}

/** On a phone, the pages that don't fit at the bottom. */
export function More({ pages }: { pages: { href: string; label: string; icon: IconName; dot: number }[] }) {
  return <><Head title="More" /><div class="page"><ul class="rows">{pages.map((p) => <li key={p.href}><a class="row" href={p.href}><span class="blob"><Ic name={p.icon} /></span><span><b>{p.label}</b>{p.dot > 0 && <small>{count(p.dot, 'thing')} to do</small>}</span><Ic name="right" size={20} /></a></li>)}</ul><p class="after"><LogOut /></p></div></>;
}

// ——— The AI

export function AIPage() {
  const { ai } = now(), [key, setKey] = useState(''), [most, setMost] = useState(String(ai.most)), [bad, setBad] = useState<Bad>({}), [said, setSaid] = useState(''), [change, setChange] = useState(false), [busy, run] = useBusy(setBad);
  return (
    <><Head title="AI checks" back={`${HOME}/settings`} /><div class="page narrow">
      <p class="lead">Claude looks at new items and sellers’ videos, and points out anything that seems wrong.</p>
      {ai.trouble && <div class="fix"><Ic name="ask" /><div><b>The last check didn’t work</b><p>{ai.trouble.say} That was {lower(when(ai.trouble.at))}. Sellers can still sell and record as usual.</p></div></div>}
      {said && <div class="aside"><Ic name="chk" size={20} /><div><b>It works.</b> We showed it a photo of slippers listed as a fridge, and it said: “{said}”</div></div>}
      {ai.key && (
        <>
          <Switch on={ai.on} label={ai.on ? 'The AI checks are on' : 'The AI checks are off'} onChange={(on) => run(() => act('ai', { on }))}>{ai.on ? `${ai.today} of ${ai.most} checks used today` : 'Sellers go straight on without them'}</Switch>
          <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('ai', { most: Number(most) || 0 }); toast('Saved'); }); }}>
            <Field label="Most checks in a day" hint="Each check costs about 5 US cents. After this many, sellers go on without one until tomorrow." inputMode="numeric" value={most} onInput={(e) => setMost(e.currentTarget.value.replace(/\D/g, '').slice(0, 4))} />
            <button class="btn soft" disabled={busy || Number(most || 0) === ai.most}>Save</button>
          </form>
        </>
      )}
      {!ai.key || change ? (
        <form noValidate onSubmit={(e) => { e.preventDefault(); setSaid(''); run(async () => { const r = await act('ai', { key }); setKey(''); setChange(false); setSaid(r.said); }); }}>
          <h2>{ai.key ? 'Change the key' : 'Turn it on'}</h2>
          {!ai.key && <ol class="path"><li class="on"><b>Make a key</b><p>Go to <a href="https://platform.claude.com" target="_blank" rel="noopener">platform.claude.com</a>, make an account and add a little credit. Set a monthly spending limit there too.</p></li><li class="on"><b>Copy it</b><p>Open “API keys” and create one. It starts with “sk-ant-”.</p></li><li class="on"><b>Paste it here</b><p>We try it on a photo first. It’s kept on our server, and nobody can see it again.</p></li></ol>}
          <Password label="Claude key" auto="new-password" value={key} onInput={(v) => { setKey(v); setBad({}); }} error={bad.key} />
          <button class="btn" disabled={busy || !key.trim()}>{busy ? 'Trying it…' : 'Try it and save'}</button>
        </form>
      ) : <section><h2>The key</h2><p class="lead">It ends in {ai.key}.</p><div class="outs"><button class="link" onClick={() => setChange(true)}>Change it</button><button class="link red" disabled={busy} onClick={() => run(async () => { await act('ai', { forget: true }); toast('Key removed. The AI checks are off.'); })}>Remove it</button></div></section>}
    </div></>
  );
}
