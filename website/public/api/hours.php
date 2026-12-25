<?php
/** When shops and kitchens are open. Buyers can only order while they are. */
declare(strict_types=1);
defined('MALETE') or exit;

const TIMES = ['12 am', '1 am', '2 am', '3 am', '4 am', '5 am', '6 am', '7 am', '8 am', '9 am', '10 am', '11 am', '12 pm', '1 pm', '2 pm', '3 pm', '4 pm', '5 pm', '6 pm', '7 pm', '8 pm', '9 pm', '10 pm', '11 pm'];
const WEEK = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/** The time by the shops' clocks. Tests can move it, so they don't depend on when they run. */
function shop_time(): int { static $shift = null; return time() + ($shift ??= config('debug') ? (int) setting('shift', '0') : 0); }

/** Monday, Tuesday and Friday. */
function listed(array $words): string { $last = array_pop($words); return $words ? implode(', ', $words) . " and $last" : (string) $last; }
/** A shop keeps its days as digits, and 1 is Monday. "123456" is read as Monday to Saturday. */
function days_text(string $on): string {
    if ($on === '1234567') return 'Every day';
    $say = []; $run = [];
    foreach ([...str_split($on), '9'] as $d) {
        if ($run && (int) $d !== end($run) + 1) {
            $names = array_map(fn ($n) => WEEK[$n - 1], $run);
            $say = [...$say, ...(count($names) > 2 ? ["$names[0] to " . end($names)] : $names)]; $run = [];
        }
        $run[] = (int) $d;
    }
    return listed($say);
}
function hours_out(array $s): array { return ['days' => days_text($s['days']), 'on' => array_map('intval', str_split($s['days'])), 'opens' => $s['opens'], 'closes' => $s['closes'], 'set' => (bool) $s['hours_set']]; }

/** When it opens and closes on each of the next days. A kitchen that closes after midnight is still open from the day before. */
function open_times(array $s): iterable {
    for ($d = -1; $d < 9; $d++) {
        $day = strtotime("$d days", strtotime('today', shop_time()));
        if (!str_contains($s['days'], date('N', $day))) continue;
        $from = strtotime($s['opens'], $day); $to = strtotime($s['closes'], $day);
        yield [$from, $to > $from ? $to : $to + 86400];
    }
}
/** Whether it's open now, and when that changes. Someone who closed their shop themselves hasn't said when it opens. */
function hours_now(array $s): array {
    $now = shop_time();
    if ($s['open']) foreach (open_times($s) as [$from, $to]) if ($now < $to) return ['open' => $now >= $from, 'opensAt' => $now >= $from ? 0 : $from * 1000, 'closesAt' => $now >= $from ? $to * 1000 : 0];
    return ['open' => false, 'opensAt' => 0, 'closesAt' => 0];
}
function open_now(array $s): bool { return hours_now($s)['open']; }
/** at 9 am, tomorrow at 9 am, on Monday at 9 am. */
function when_text(int $ms, ?int $now = null): string {
    $at = intdiv($ms, 1000); $now ??= shop_time(); $time = 'at ' . str_replace(':00', '', date('g:i a', $at));
    return match (date('Y-m-d', $at)) { date('Y-m-d', $now) => $time, date('Y-m-d', strtotime('+1 day', $now)) => "tomorrow $time", default => 'on ' . date('l', $at) . " $time" };
}

/**
 * Until when a new order can be answered: an hour from now. In a shop, only the time it's open counts, so an order that
 * comes just before closing can be answered in the morning. Food can't wait for that.
 */
function answer_until(array $s): int {
    $left = intdiv(ANSWER, 1000); $now = shop_time();
    if ($s['side'] !== 'food') foreach (open_times($s) as [$from, $to]) {
        $from = max($from, $now);
        if ($to - $from >= $left) return now() + ($from + $left - $now) * 1000;
        $left -= max(0, $to - $from);
    }
    return now() + ANSWER;
}

/** The days and times a seller chose, or what the shop had. */
function hours_sent(?array $old, bool $food): array {
    $in = input(); $on = is_array($in['on'] ?? null) ? array_values(array_unique(array_filter(array_map('intval', array_slice($in['on'], 0, 7)), fn ($d) => $d >= 1 && $d <= 7))) : null;
    if ($on !== null) sort($on);
    $h = ['days' => $on === null ? ($old['days'] ?? '123456') : implode('', $on), 'opens' => pick('opens', TIMES) ?: ($old['opens'] ?? '9 am'), 'closes' => pick('closes', TIMES) ?: ($old['closes'] ?? '6 pm')];
    $from = array_search($h['opens'], TIMES, true); $to = array_search($h['closes'], TIMES, true);
    check(['days' => $h['days'] === '' ? 'Choose at least one day' : false, 'hours' => $from === $to ? 'Closing time can’t be the same as opening time' : (!$food && $to < $from ? 'Closing time has to be after opening time' : false)]);
    return $h + ['hours_set' => (int) ($on !== null || !empty($old['hours_set']))];
}
