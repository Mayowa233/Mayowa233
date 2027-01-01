<?php
/** How bikers get what they earned. Each of them chooses daily, weekly or monthly, and can ask for it once that day, week or month has ended. */
declare(strict_types=1);
defined('MALETE') or exit;

const EVERY = ['day' => 'Daily', 'week' => 'Weekly', 'month' => 'Monthly'];
/** A finished trip that a biker earned something for. The same as trip_made(), in SQL. */
const TRIP = "test=0 AND paid=1 AND way='delivery' AND pay>0 AND driver_id IS NOT NULL AND (stage=3 OR (back<>'' AND cancelled<>''))";

/** When the day, week or month around a time began, and when the next one does. A week starts on Monday. All of it by the clock in Nigeria. */
function period(string $every, int $at): array {
    $day = strtotime('today', $at);
    $from = match ($every) { 'week' => strtotime('-' . ((int) date('N', $day) - 1) . ' days', $day), 'month' => mktime(0, 0, 0, (int) date('n', $day), 1, (int) date('Y', $day)), default => $day };
    return [$from * 1000, strtotime(['week' => '+7 days', 'month' => '+1 month'][$every] ?? '+1 day', $from) * 1000];
}
/** Trips that ended before this can be asked for. What could be asked for once stays that way, even if they choose again. */
function pay_cut(array $d): int { return $d['pay_every'] === '' ? 0 : max(period($d['pay_every'], shop_time())[0], (int) $d['pay_from']); }

/** What bikers haven't been paid, and for which trips. $only is 'free' for trips that nobody has asked us to pay yet. */
function driver_dues(int $driver = 0, string $only = '', int $before = PHP_INT_MAX): array {
    $out = [];
    foreach (rows('SELECT id,driver_id,pay FROM orders WHERE ' . TRIP . ' AND driver_paid=0 AND trip<?' . ($only === 'free' ? ' AND payout=0' : '') . ($driver ? " AND driver_id=$driver" : '') . ' ORDER BY id', [$before]) as $o) {
        $d = &$out[(int) $o['driver_id']]; $d ??= ['sum' => 0, 'orders' => []];
        $d['sum'] += (int) $o['pay']; $d['orders'][] = (int) $o['id'];
        unset($d);
    }
    return $out;
}
/** Puts trips together in one payout, so each of them can only ever be paid once. */
function new_payout(int $driver, array $due, string $status = 'waiting', string $bank = '{}'): int {
    $id = insert('payouts', ['driver_id' => $driver, 'sum' => $due['sum'], 'n' => count($due['orders']), 'bank' => $bank, 'status' => $status, 'created' => now(), 'done' => $status === 'sent' ? now() : 0]);
    $took = q('UPDATE orders SET payout=?, driver_paid=? WHERE payout=0 AND driver_paid=0 AND id IN (' . implode(',', $due['orders']) . ')', [$id, $status === 'sent' ? now() : 0])->rowCount();
    if ($took !== count($due['orders'])) fail('The amount has changed. Look at it again.', 409);
    return $id;
}
/** Nobody else can change what this biker is owed until we're done. */
function hold_driver(int $id): array { return one('SELECT * FROM drivers WHERE id=? FOR UPDATE', [$id]) ?? fail('We can’t find that biker.', 404); }
/** Someone who is leaving gets everything they earned, without waiting for the end of their week or month. */
function last_payout(int $user): void {
    if ($id = (int) val('SELECT id FROM drivers WHERE user_id=?', [$user])) together(function () use ($id) { hold_driver($id); if ($due = driver_dues($id, 'free')[$id] ?? null) new_payout($id, $due); });
}

function payout_out(array $p): array { return ['id' => (int) $p['id'], 'sum' => (int) $p['sum'], 'count' => (int) $p['n'], 'status' => $p['status'], 'note' => $p['note'], 'at' => (int) $p['created'], 'done' => (int) $p['done']]; }
/** Everything a biker sees about their money. The sums are all made here, so the app and the website say the same. */
function biker_money(array $d): array {
    $now = shop_time(); $cut = pay_cut($d); [$week] = period('week', $now); [$month] = period('month', $now); [$day] = period('day', $now);
    $free = 'driver_paid=0 AND payout=0';
    $s = array_map('intval', one("SELECT COALESCE(SUM(IF($free AND trip<?,pay,0)),0) ready, COALESCE(SUM($free AND trip<?),0) readyCount, COALESCE(SUM(IF($free AND trip>=?,pay,0)),0) coming,
        COALESCE(SUM(IF(trip>=?,pay,0)),0) today, COALESCE(SUM(IF(trip>=?,pay,0)),0) week, COALESCE(SUM(IF(trip>=?,pay,0)),0) month, COALESCE(SUM(pay),0) earned FROM orders WHERE " . TRIP . ' AND driver_id=?', [$cut, $cut, $cut, $day, $week, $month, $d['id']]));
    return ['every' => $d['pay_every'], 'opens' => period($d['pay_every'], $now)[1]] + $s + ['payouts' => array_map('payout_out', rows('SELECT * FROM payouts WHERE driver_id=? ORDER BY id DESC LIMIT 30', [$d['id']]))];
}
/** Someone whose account is paused can't deliver, but what they earned is still theirs. */
function my_earnings(): array { $d = my_driver(false); return in_array($d['status'], ['approved', 'paused'], true) ? $d : fail('You can take deliveries once we approve you.', 403); }

/** In the morning after a day, week or month ends, tells bikers that they can ask for it. */
function payouts_open(): void {
    if ((int) date('G', shop_time()) < 7) return;
    foreach (rows("SELECT d.* FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.pay_every<>'' AND d.status IN ('approved','paused') AND u.gone=0 AND u.closing=0") as $d) {
        [$from] = period($d['pay_every'], shop_time());
        if ((int) $d['pay_told'] >= $from || !q('UPDATE drivers SET pay_told=? WHERE id=? AND pay_told<?', [$from, $d['id'], $from])->rowCount()) continue;
        if (val("SELECT COUNT(*) FROM payouts WHERE driver_id=? AND status='waiting'", [$d['id']]) || !$due = driver_dues((int) $d['id'], 'free', pay_cut($d))[(int) $d['id']] ?? null) continue;
        alert((int) $d['user_id'], naira($due['sum']) . ' is ready', 'You can request your payout now.', '/drive/done', 'money');
    }
}

/** What the team sees: requests to send, and what bikers have earned but not asked for. */
function payouts_waiting(): array {
    return array_map(fn ($p) => payout_out($p) + ['driver' => (int) $p['driver_id'], 'name' => $p['name'], 'phone' => phone_text($p['phone']), 'bank' => $p['account'] ? json($p['account']) : null, 'every' => $p['pay_every']],
        rows("SELECT p.*, d.bank account, d.pay_every, u.name, u.phone FROM payouts p JOIN drivers d ON d.id=p.driver_id JOIN users u ON u.id=d.user_id WHERE p.status='waiting' ORDER BY p.id"));
}
function payouts_later(): array {
    $out = [];
    foreach (driver_dues(0, 'free') as $id => $due) {
        $d = one('SELECT d.*, u.name, u.phone FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [$id]);
        if ($d) $out[] = ['id' => $id, 'name' => $d['name'], 'phone' => phone_text($d['phone']), 'bank' => $d['bank'] ? json($d['bank']) : null, 'sum' => $due['sum'], 'count' => count($due['orders']), 'every' => $d['pay_every']];
    }
    return $out;
}
/** It's on its way to their bank. */
function tell_paid(int $driver, int $sum, int $n): string {
    $u = one('SELECT u.id,u.name,u.email FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [$driver]); $say = naira($sum);
    email($u['email'], "We sent you $say", "We sent $say to your bank account for $n " . ($n === 1 ? 'delivery' : 'deliveries') . ".\n\nSee your earnings | /drive/done");
    alert((int) $u['id'], "We sent you $say", 'It’s for your deliveries.', '/drive/done', 'money');
    return $u['name'];
}

function payout_routes(): array {
    return [
        'POST driver/every' => function () {
            $d = my_earnings(); $every = pick('every', array_keys(EVERY)) ?: fail('Choose daily, weekly or monthly.');
            if ($every !== $d['pay_every']) update('drivers', (int) $d['id'], ['pay_every' => $every, 'pay_from' => pay_cut($d)]);
            return driver_state();
        },
        'POST driver/payout' => function () {
            $id = (int) my_earnings()['id']; limit("payout$id", 20, 60);
            $due = together(function () use ($id) {
                $d = hold_driver($id);
                // They tapped twice, or asked on another phone.
                if (val("SELECT COUNT(*) FROM payouts WHERE driver_id=? AND status='waiting'", [$id])) return null;
                if ($d['pay_every'] === '') fail('Choose daily, weekly or monthly.', 409);
                $due = driver_dues($id, 'free', pay_cut($d))[$id] ?? fail('There’s nothing to request yet.', 409);
                if (!$d['bank']) fail('Add your bank account first.', 409);
                new_payout($id, $due);
                return $due;
            });
            if ($due) tell_team(me()['name'] . ' asked for ' . naira($due['sum']) . ' for ' . count($due['orders']) . (count($due['orders']) === 1 ? ' delivery.' : ' deliveries.'));
            return driver_state();
        },
        'POST team/payout' => function () {
            manager(); $p = one('SELECT p.*, d.bank account, u.id uid, u.name, u.email FROM payouts p JOIN drivers d ON d.id=p.driver_id JOIN users u ON u.id=d.user_id WHERE p.id=?', [number('id')]) ?? fail('We can’t find that request.', 404);
            $do = pick('do', ['sent', 'back']) ?: fail('Choose what happened.'); $sent = $do === 'sent'; $note = $sent ? '' : reason(); $say = naira((int) $p['sum']);
            together(function () use ($p, $sent, $do, $note) {
                hold_driver((int) $p['driver_id']);
                if (!q("UPDATE payouts SET status=?, note=?, bank=?, done=? WHERE id=? AND status='waiting'", [$do, $note, $sent ? (string) $p['account'] : '{}', now(), $p['id']])->rowCount()) fail('This has already been done.', 409);
                q($sent ? 'UPDATE orders SET driver_paid=? WHERE payout=? AND driver_paid=0' : 'UPDATE orders SET payout=? WHERE payout=? AND driver_paid=0', [$sent ? now() : 0, $p['id']]);
            });
            if ($sent) tell_paid((int) $p['driver_id'], (int) $p['sum'], (int) $p['n']);
            else {
                email($p['email'], 'We couldn’t send your payout', "We couldn’t send the $say you asked for.\n\n$note\n\nYou can request it again.\n\nSee your earnings | /drive/done");
                alert((int) $p['uid'], 'We couldn’t send your payout', $note, '/drive/done', 'problem');
            }
            did(($sent ? "Paid $say to biker " : "Didn’t send $say to biker ") . $p['name']);
            return team_state();
        },
        // Without a request, for someone who can't ask for it.
        'POST team/driver-paid' => function () {
            manager(); $id = number('driver');
            $due = together(function () use ($id) {
                $d = hold_driver($id); $due = driver_dues($id, 'free')[$id] ?? fail('This biker has already been paid, or has asked for it.', 409);
                if ($due['sum'] !== number_big('sum')) fail('The amount has changed. Look at it again.', 409);
                new_payout($id, $due, 'sent', (string) ($d['bank'] ?? '{}'));
                return $due;
            });
            did('Paid ' . naira($due['sum']) . ' to biker ' . tell_paid($id, $due['sum'], count($due['orders'])));
            return team_state();
        },
    ];
}
