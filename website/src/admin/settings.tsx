/** The team, what bikers earn, who shares the profit, and logging out. */
import { useState } from 'preact/hooks';
import { NewPassword } from '../account';
import { Alerts } from '../alerts';
import { useBusy, type Bad } from '../api';
import type { IconName } from '../icons';
import { Field, Head, Ic, Pick, Sheet } from '../ui';
import { count, lower, naira, toast, when } from '../words';
import { act, boss, Certain, Chip, Facts, HOME, leave, live, now, Table, useLoad, type Mate, type Sure } from './parts';

const whole = (t: string, most: number) => t.replace(/\D/g, '').replace(/^0+/, '').slice(0, most);
const LogOut = () => <button class="link red" onClick={leave}><Ic name="out" size={20} />Log out</button>;

export function Settings() {
  const { mail, me } = now();
  return (
    <><Head title="Settings" /><div class="page board settings">
      {!mail && <div class="fix"><Ic name="msg" /><div><b>Email isn’t set up yet</b><p>Sellers and bikers can use the website, but nobody gets emails or sign-up codes until it is.</p></div></div>}
      <div class="halves">
        <div class="pile">{boss() && <><TheApp /><Shares /><MailDay /></>}
          <section class="box"><Alerts title="Alerts on this phone" url={HOME}>Your phone tells you when an item, a shop or a biker needs checking.</Alerts>
            <h2>You</h2><p class="how">{me.name}, {live.who?.user.email}</p><LogOut /></section>
          <section class="box"><NewPassword /></section></div>
        {boss() && <div class="pile"><PayBank /><Prices /><Google /><Slips /></div>}
      </div>
    </div></>
  );
}
function Prices() {
  const { pay, fee, delivery, foodDelivery: food } = now(), [amount, setAmount] = useState(pay ? String(pay) : ''), [busy, run] = useBusy(), left = food - Number(amount || 0), more = delivery - Number(amount || 0);
  return (
    <section class="box"><h2>Prices</h2>
      <table class="ledger"><tbody><tr><th scope="row">Our fee<small>Added to every seller’s price</small></th><td>{fee}%</td></tr><tr><th scope="row">Marketplace delivery<small>What the buyer pays for each order</small></th><td>{naira(delivery)}</td></tr><tr><th scope="row">Food delivery</th><td>{naira(food)}</td></tr></tbody></table>
      <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('pay', { pay: Number(amount) || 0 }); toast('Saved. New deliveries use it.'); }); }}>
        <Field label="What a biker earns for each delivery" hint={!amount ? 'Leave it empty and bikers won’t see an amount.' : left < 0 ? `That’s ${naira(-left)} more than a buyer pays for food delivery, so we’d lose money on those.` : `We keep ${naira(more)} of each Marketplace delivery and ${naira(left)} of each food delivery. Deliveries already waiting keep the old amount.`}>{(p) => <span class="money"><b>₦</b><input class="input" inputMode="numeric" value={amount && Number(amount).toLocaleString('en-NG')} onInput={(e) => setAmount(whole(e.currentTarget.value, 6))} {...p} /></span>}</Field>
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
/** People hear about a new app only when it's pushed from here. */
function TheApp() {
  const { app } = now(), [least, setLeast] = useState(app?.least ? String(app.least) : ''), [bad, setBad] = useState<Bad>({}), [busy, run] = useBusy(setBad), [sure, setSure] = useState<Sure | null>(null);
  if (!app) return <section class="box"><h2>App update</h2><p class="how">There’s no app yet.</p></section>;
  const fresh = app.build > app.pushed;
  return (
    <section class="box"><h2>App update</h2>
      <Facts rows={[['Newest', <>Build {app.build}, <a href={app.url}>download</a></>], ['Last pushed', app.pushed ? `Build ${app.pushed}, ${lower(when(app.at))}` : 'None yet']]} />
      <button class="btn" disabled={!fresh} onClick={() => setSure({ title: `Push build ${app.build}?`, text: 'Everyone with an older app will be asked to update.', yes: 'Push update', done: 'Update pushed', send: () => act('push', {}) })}>{fresh ? 'Push update' : 'Pushed'}</button>
      <form noValidate onSubmit={(e) => { e.preventDefault(); run(async () => { await act('app', { least: Number(least) || 0 }); toast('Saved'); }); }}>
        <Field label="Oldest build people can still use" optional inputMode="numeric" value={least} error={bad.least} onInput={(e) => { setLeast(whole(e.currentTarget.value, 5)); setBad({}); }} hint="Anyone with an older one has to update before it opens." />
        <button class="btn soft" disabled={busy || Number(least || 0) === app.least}>Save</button></form>
      {sure && <Certain ask={sure} onClose={() => setSure(null)} />}</section>
  );
}
function Slips() {
  const { slips } = now();
  return slips.length ? <section class="box"><h2>Problems on people’s phones</h2><ul class="log">{slips.map((x, i) => <li key={i}>{x.what}<small>{x.phone || 'Unknown phone'}, build {x.build}, {count(x.n, 'time')}, {lower(when(x.last))}</small></li>)}</ul></section> : null;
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
