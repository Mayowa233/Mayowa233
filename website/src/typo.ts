/** Finds the address someone most likely meant, when the part after the @ is one slip away from a common one. */
const common = ['gmail.com', 'yahoo.com', 'outlook.com', 'hotmail.com', 'icloud.com'];
/** Real ones that look like a slip. */
const real = ['ymail.com', 'mail.com', 'email.com', 'gmx.com', 'yahoo.co.uk', 'live.com'];

function apart(a: string, b: string): number {
  let row = Array.from({ length: b.length + 1 }, (_, i) => i), before = row;
  for (let i = 1; i <= a.length; i += 1) {
    const next = [i];
    for (let j = 1; j <= b.length; j += 1) {
      next[j] = Math.min(row[j] + 1, next[j - 1] + 1, row[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
      if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) next[j] = Math.min(next[j], before[j - 2] + 1);
    }
    before = row; row = next;
  }
  return row[b.length];
}
export function likely(email: string): string {
  const at = email.lastIndexOf('@'), place = email.slice(at + 1).toLowerCase();
  if (at < 1 || common.includes(place) || real.includes(place)) return '';
  const best = common.map((c) => [apart(place, c), c] as const).sort((a, b) => a[0] - b[0])[0];
  return best[0] <= 2 ? `${email.slice(0, at)}@${best[1]}` : '';
}
