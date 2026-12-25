/** The days and times a shop is open. Buyers can only order then. */
import type { Hours, Shop } from './store';
import { Field } from './ui';

const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const night = ['12 am', '1 am', '2 am', '3 am', '4 am'], early = ['5 am', '6 am'], late = ['7 am', '8 am', '9 am', '10 am', '11 am', '12 pm', '1 pm', '2 pm', '3 pm', '4 pm', '5 pm', '6 pm', '7 pm', '8 pm', '9 pm', '10 pm', '11 pm'];
const all = [...night, ...early, ...late], shopTimes = [...early, ...late];
/** Kitchens can cook past midnight. */
const nextDay = (h: Hours) => all.indexOf(h.closes) < all.indexOf(h.opens);

/** What's wrong with them, by box. */
export const hoursWrong = (h: Hours, food: boolean) => ({
  days: !h.on.length && 'Choose at least one day',
  hours: h.opens === h.closes ? 'Closing time can’t be the same as opening time' : !food && nextDay(h) && 'Closing time has to be after opening time',
});

export const HoursFields = ({ value: h, food, onChange, bad }: { value: Hours; food: boolean; onChange: (h: Hours) => void; bad: { days?: string; hours?: string } }) => {
  const time = (label: string, k: 'opens' | 'closes', times: string[], extra: object = {}) => (
    <Field label={label} {...extra}>{(p) => <select class="input" value={h[k]} onChange={(e) => onChange({ ...h, [k]: e.currentTarget.value })} {...p}>{(times.includes(h[k]) ? times : [h[k], ...times]).map((t) => <option key={t}>{t}</option>)}</select>}</Field>
  );
  return (
    <>
      <fieldset class={`field${bad.days ? ' wrong' : ''}`}><legend>Which days do you open?</legend>
        <div class="weekdays">{days.map((d, i) => {
          const on = h.on.includes(i + 1);
          return <label class={`pill${on ? ' on' : ''}`} key={d}><input type="checkbox" checked={on} aria-label={d} onChange={() => onChange({ ...h, on: on ? h.on.filter((x) => x !== i + 1) : [...h.on, i + 1].sort() })} />{d.slice(0, 3)}</label>;
        })}</div>
        {bad.days && <p class="error" role="alert">{bad.days}</p>}
      </fieldset>
      <div class="pair">{time('Opens', 'opens', food ? all : shopTimes)}{time('Closes', 'closes', food ? all : shopTimes, { error: bad.hours, hint: food && nextDay(h) ? 'The next day' : undefined })}</div>
    </>
  );
};

/** Open until 6 pm, or when it opens. */
export function openSays({ open, now, hours }: Shop): string {
  if (!open) return 'Buyers can look, but not order';
  if (now.open) return `Buyers can order until ${hours.closes}`;
  if (!now.opensAt) return '';
  const at = new Date(now.opensAt), day = (n: number) => at.toDateString() === new Date(Date.now() + n * 864e5).toDateString();
  return `Buyers can order from ${hours.opens}${day(0) ? '' : day(1) ? ' tomorrow' : ` on ${at.toLocaleDateString('en-GB', { weekday: 'long' })}`}`;
}
