<?php
/** The managers' side of the team pages: the sums, the people, emails to many people at once, and what bikers are owed. */
declare(strict_types=1);
defined('MALETE') or exit;

/** Where the team pages are. vite.config.ts and .htaccess know this address too. */
const ADMIN = '/vis-ghf1';

// ——— The sums

/** Whether a biker made the trip, so they have to be paid for it. Said once more in SQL, in driver_dues(). */
function trip_made(array $o): bool { return $o['way'] === 'delivery' && $o['driver_id'] && ((int) $o['stage'] === 3 || ($o['back'] !== '' && $o['cancelled'] !== '')); }
/** Every naira in some orders: what buyers paid, and where it goes. What we keep is always our fee and the delivery fees, less what bikers get. */
function sums(array $orders): array {
    $t = array_fill_keys(['orders', 'going', 'done', 'cancelled', 'paid', 'back', 'sellers', 'drivers', 'trips', 'fee', 'delivery', 'kept', 'sales', 'market', 'food'], 0);
    foreach ($orders as $o) {
        $total = order_total($o); $pay = trip_made($o) ? (int) $o['pay'] : 0;
        $t['orders']++; $t['paid'] += $total + (int) $o['fee']; $t['drivers'] += $pay;
        if ($o['cancelled'] !== '') {
            $t['cancelled']++;
            $t['back'] += $r = refund_of($o); $t['delivery'] += $total + (int) $o['fee'] - $r;
            if ($pay && ((BACK[$o['back']] ?? '') === 'seller' || $o['done'])) $t['trips'] += $pay;
            continue;
        }
        $gets = order_gets($o); $t[(int) $o['stage'] === 3 ? 'done' : 'going']++;
        $trip = self_brought($o) ? (int) $o['fee'] : 0; $t['sellers'] += $gets + $trip; $t['fee'] += $total - $gets; $t['sales'] += $total; $t[$o['side']] += $total;
        // A large item goes without our bike, so that fee is given back.
        if ($o['way'] === 'delivery') $t['delivery'] += (int) $o['fee'] - $trip; else $t['back'] += (int) $o['fee'];
    }
    $t['kept'] = $t['paid'] - $t['back'] - $t['sellers'] - $t['drivers'] + $t['trips'];
    return $t;
}
function real_orders(int $from, int $to = PHP_INT_MAX): array { return rows('SELECT o.*, s.name shop, s.side FROM orders o JOIN shops s ON s.id=o.shop_id WHERE o.test=0 AND o.paid=1 AND o.created>=? AND o.created<? ORDER BY o.id', [$from, $to]); }
/** The first moment of a period that ends today. 0 days means from the start. */
function period_from(int $days): int {
    if ($days) return strtotime('today -' . ($days - 1) . ' days') * 1000;
    return strtotime('today', intdiv((int) (val('SELECT MIN(created) FROM orders WHERE test=0 AND paid=1') ?: now()), 1000)) * 1000;
}
/** The bars of the chart: days for a month, weeks for a few months, then months. */
function steps(int $from): array {
    $long = (now() - $from) / DAY_MS; $by = $long <= 31 ? 'day' : ($long <= 124 ? 'week' : 'month'); $at = [];
    for ($t = $by === 'month' ? strtotime('first day of this month 00:00', intdiv($from, 1000)) : intdiv($from, 1000); $t * 1000 < now(); $t = strtotime("+1 $by", $t)) $at[] = $t * 1000;
    return [$by, $at];
}
function top_list(array $m): array { usort($m, fn ($a, $b) => $b['sum'] <=> $a['sum']); return array_slice($m, 0, 6); }

function sums_out(int $days): array {
    $from = period_from($days); $orders = real_orders($from); [$by, $at] = steps($from);
    $bars = array_map(fn ($t) => ['at' => $t], $at); $in = array_fill(0, count($at), []); $shops = $items = [];
    foreach ($orders as $o) {
        for ($i = count($at) - 1; $i > 0 && $o['created'] < $at[$i]; $i--);
        $in[$i][] = $o;
        if ($o['cancelled'] !== '') continue;
        $shops[$o['shop_id']] ??= ['id' => (int) $o['shop_id'], 'name' => $o['shop'], 'sum' => 0, 'count' => 0];
        $shops[$o['shop_id']]['sum'] += order_total($o); $shops[$o['shop_id']]['count']++;
        foreach (json($o['bits']) as $l) {
            $items[$l['item']] ??= ['id' => (int) $l['item'], 'name' => $l['name'], 'photo' => photo_url($l['photo']), 'shop' => $o['shop'], 'sum' => 0, 'count' => 0];
            $items[$l['item']]['sum'] += $l['price'] * $l['qty']; $items[$l['item']]['count'] += $l['qty'];
        }
    }
    foreach ($in as $i => $some) { $t = sums($some); $bars[$i] += ['sales' => $t['sales'], 'market' => $t['market'], 'food' => $t['food'], 'orders' => $t['orders'] - $t['cancelled'], 'kept' => $t['kept']]; }
    $new = fn (string $table, int $a, int $b) => (int) val("SELECT COUNT(*) FROM $table WHERE created>=? AND created<?", [$a, $b]);
    // The same number of days before, up to the same time of day, so today isn't compared with a whole day.
    $was = $from - $days * DAY_MS; $then = now() - $days * DAY_MS;
    return ['days' => $days, 'from' => $from, 'by' => $by, 'bars' => $bars, 'now' => sums($orders) + ['people' => $new('users', $from, now() + 1), 'shops' => $new('shops', $from, now() + 1)],
        'before' => $days ? sums(real_orders($was, $then)) + ['people' => $new('users', $was, $then), 'shops' => $new('shops', $was, $then)] : null,
        'topShops' => top_list($shops), 'topItems' => top_list($items),
        'all' => ['people' => (int) val('SELECT COUNT(*) FROM users WHERE gone=0'), 'shops' => (int) val('SELECT COUNT(*) FROM shops s JOIN users u ON u.id=s.user_id WHERE u.gone=0'), 'kitchens' => (int) val("SELECT COUNT(*) FROM shops s JOIN users u ON u.id=s.user_id WHERE u.gone=0 AND s.side='food'"), 'drivers' => (int) val("SELECT COUNT(*) FROM drivers WHERE status='approved'"), 'items' => (int) val("SELECT COUNT(*) FROM items WHERE status='live' AND deleted=0"), 'boosted' => count(boosted())] + rated(array_map('intval', array_values(one('SELECT COUNT(*) n, COALESCE(SUM(stars),0) s FROM reviews WHERE hidden=0'))))];
}
// ——— Reviews

const REVIEWS_PAGE = 30;
/** What buyers said, the newest first. The hidden ones are here too, so they can be shown again. */
function reviews_out(): array {
    team(); $q = mb_substr(trim((string) ($_GET['q'] ?? '')), 0, 60); $page = max(0, (int) ($_GET['page'] ?? 0)); $show = (string) ($_GET['show'] ?? ''); $args = [];
    $where = ['low' => 'r.stars<=2', 'words' => "r.words<>''", 'hidden' => 'r.hidden=1'][$show] ?? '1=1';
    if ($q !== '') { $like = '%' . addcslashes($q, '%_\\') . '%'; $where .= ' AND (s.name LIKE ? OR r.name LIKE ? OR r.words LIKE ? OR o.bits LIKE ?)'; $args = [$like, $like, $like, $like]; }
    $from = "FROM reviews r JOIN shops s ON s.id=r.shop_id JOIN orders o ON o.id=r.order_id WHERE $where"; $by = array_fill(0, 5, 0);
    foreach (rows('SELECT stars, COUNT(*) n FROM reviews WHERE hidden=0 GROUP BY stars') as $r) $by[5 - (int) $r['stars']] = (int) $r['n'];
    return ['reviews' => array_map(fn ($r) => ['id' => (int) $r['id'], 'order' => "MM-$r[order_id]", 'shop' => $r['shop'], 'shopId' => (int) $r['shop_id'], 'buyer' => $r['name'], 'what' => order_what($r), 'stars' => (int) $r['stars'], 'words' => $r['words'], 'hidden' => (bool) $r['hidden'], 'at' => (int) $r['created']],
        rows("SELECT r.*, s.name shop, o.bits $from ORDER BY r.id DESC LIMIT " . REVIEWS_PAGE . ' OFFSET ' . $page * REVIEWS_PAGE, $args)), 'count' => (int) val("SELECT COUNT(*) $from", $args), 'page' => $page, 'each' => REVIEWS_PAGE,
        // How many gave 5 stars, 4 stars, and so on.
        'by' => $by];
}
function days_asked(): int { $d = (int) ($_GET['days'] ?? 30); return in_array($d, [1, 7, 30, 90, 365, 0], true) ? $d : 30; }

/** Who shares what we keep, and how much of it. */
function shares(): array { return json(setting('shares')); }

/** Trips that bikers haven't been paid for. */
function driver_dues(int $driver = 0): array {
    $out = [];
    foreach (rows("SELECT id,driver_id,pay FROM orders WHERE test=0 AND paid=1 AND way='delivery' AND pay>0 AND driver_paid=0 AND driver_id IS NOT NULL AND (stage=3 OR (back<>'' AND cancelled<>''))" . ($driver ? " AND driver_id=$driver" : '') . ' ORDER BY id') as $o) {
        $out[(int) $o['driver_id']]['sum'] = ($out[(int) $o['driver_id']]['sum'] ?? 0) + (int) $o['pay'];
        $out[(int) $o['driver_id']]['orders'][] = (int) $o['id'];
    }
    return $out;
}

// ——— People

/** Who an email or a list can be about. */
const GROUPS = [
    'everyone' => 'u.gone=0',
    'customers' => 'u.gone=0 AND u.team=0 AND NOT EXISTS (SELECT 1 FROM shops s WHERE s.user_id=u.id) AND NOT EXISTS (SELECT 1 FROM drivers d WHERE d.user_id=u.id)',
    'shops' => 'u.gone=0 AND EXISTS (SELECT 1 FROM shops s WHERE s.user_id=u.id)',
    'market' => "u.gone=0 AND EXISTS (SELECT 1 FROM shops s WHERE s.user_id=u.id AND s.side='market')",
    'food' => "u.gone=0 AND EXISTS (SELECT 1 FROM shops s WHERE s.user_id=u.id AND s.side='food')",
    'drivers' => "u.gone=0 AND EXISTS (SELECT 1 FROM drivers d WHERE d.user_id=u.id AND d.status='approved')",
];
const PERSON = 'SELECT u.*, s.id shop_id, s.name shop, s.side, s.blocked shop_blocked, d.id driver_id, d.status driver FROM users u LEFT JOIN shops s ON s.user_id=u.id LEFT JOIN drivers d ON d.user_id=u.id WHERE ';
function person_row(array $u, array $orders): array {
    $mine = array_filter($orders, fn ($o) => $o['buyer_id'] === $u['id'] && $o['cancelled'] === '');
    return ['id' => (int) $u['id'], 'closing' => (int) $u['closing'], 'gone' => (int) $u['gone']] + person($u) + ['shop' => $u['shop'], 'shopId' => (int) $u['shop_id'], 'side' => $u['side'], 'driver' => $u['driver'], 'driverId' => (int) $u['driver_id'], 'team' => (int) $u['team'], 'blocked' => (bool) $u['blocked'], 'news' => (bool) $u['news'], 'proved' => (bool) $u['email_ok'],
        'orders' => count($mine), 'spent' => array_sum(array_map(fn ($o) => order_total($o) + (int) $o['fee'], $mine))];
}
function bought_by(array $ids): array { return $ids ? rows('SELECT o.*, s.name shop FROM orders o JOIN shops s ON s.id=o.shop_id WHERE o.test=0 AND o.paid=1 AND o.buyer_id IN (' . implode(',', array_map('intval', $ids)) . ') ORDER BY o.id DESC') : []; }
const PEOPLE_PAGE = 40;
function people_out(): array {
    manager();
    $who = (string) ($_GET['who'] ?? ''); $q = mb_substr(trim((string) ($_GET['q'] ?? '')), 0, 60); $page = max(0, (int) ($_GET['page'] ?? 0));
    $where = $who === 'paused' ? 'u.blocked=1 AND u.gone=0' : (GROUPS[$who] ?? GROUPS['everyone']); $args = [];
    if ($q !== '') {
        $like = '%' . addcslashes($q, '%_\\') . '%'; $digits = preg_replace('/\D/', '', $q);
        $where .= ' AND (u.name LIKE ? OR u.email LIKE ? OR EXISTS (SELECT 1 FROM shops x WHERE x.user_id=u.id AND x.name LIKE ?)' . (strlen($digits) > 3 ? ' OR u.phone LIKE ?' : '') . ')';
        $args = [$like, $like, $like, ...(strlen($digits) > 3 ? ["%$digits%"] : [])];
    }
    $list = rows(PERSON . "$where ORDER BY u.id DESC LIMIT " . PEOPLE_PAGE . ' OFFSET ' . $page * PEOPLE_PAGE, $args); $orders = bought_by(array_column($list, 'id'));
    return ['people' => array_map(fn ($u) => person_row($u, $orders), $list), 'count' => (int) val("SELECT COUNT(*) FROM users u WHERE $where", $args), 'page' => $page, 'each' => PEOPLE_PAGE];
}
function person_out(int $id): array {
    manager();
    $u = one(PERSON . 'u.id=?', [$id]) ?? fail('We can’t find that person.', 404); $orders = bought_by([$id]);
    return ['person' => person_row($u, $orders) + ['wallet' => wallet_out($id), 'agreed' => (int) $u['terms_at'], 'bought' => array_map(fn ($o) => ['id' => order_ref($o), 'shop' => $o['shop'], 'what' => order_what($o), 'sum' => order_total($o) + (int) $o['fee'], 'at' => (int) $o['created'], 'stage' => (int) $o['stage'], 'cancelled' => $o['cancelled'] !== ''], array_slice($orders, 0, 30))]];
}

// ——— Emails to many people

function mailout_out(array $m): array {
    return ['id' => (int) $m['id'], 'who' => $m['who'], 'subject' => $m['subject'], 'words' => $m['words'], 'must' => (bool) $m['must'], 'people' => (int) $m['people'], 'sent' => (int) $m['sent'], 'failed' => (int) $m['failed'], 'left' => $m['stopped'] ? 0 : (int) $m['waiting'], 'stopped' => (int) $m['stopped'], 'by' => $m['name'], 'at' => (int) $m['created']];
}
function mail_state(): array {
    manager(); $groups = [];
    foreach (GROUPS as $k => $w) $groups[$k] = array_map('intval', one('SELECT COUNT(*) every, COALESCE(SUM(u.news),0) news FROM users u WHERE u.blocked=0 AND u.email_ok=1 AND ' . $w));
    return ['groups' => $groups, 'on' => mail_on(), 'day' => mail_day(), 'today' => sent_today(), 'room' => news_room(), 'most' => mail_day() - mail_kept(),
        'sends' => array_map('mailout_out', rows('SELECT m.*, u.name, (SELECT COUNT(*) FROM outbox o WHERE o.mailout=m.id) waiting FROM mailouts m JOIN users u ON u.id=m.user_id ORDER BY m.id DESC LIMIT 50'))];
}
/** What was typed, checked and with its button at the end. */
function mail_typed(): array {
    $subject = text('subject', 110); $words = str_replace("\r", '', text('words', 5000, true)); $button = str_replace('|', ' ', text('button', 40)); $link = text('link', 300);
    if (preg_match('~^(www\.)?[\w-]+(\.[\w-]+)+(/\S*)?$~', $link)) $link = "https://$link";
    check(['subject' => mb_strlen($subject) < 3 ? 'Write a subject' : false, 'words' => mb_strlen($words) < 10 ? 'Write your message' : false,
        'button' => $link !== '' && $button === '' ? 'Say what the button is for' : false, 'link' => $button !== '' && !preg_match('~^(/\S*|https://\S+)$~', $link) ? 'Paste the page the button opens' : false]);
    return [$subject, $words . ($button !== '' ? "\n\n$button | $link" : '')];
}
/** The same words for everyone, with their own name in them. */
function for_person(string $words, string $name): string { return str_ireplace('{name}', first_name($name), $words); }

function admin_routes(): array {
    return [
        'GET team/sums' => function () { manager(); return ['sums' => sums_out(days_asked())]; },
        'GET team/people' => fn () => people_out(),
        'GET team/person' => fn () => person_out((int) ($_GET['id'] ?? 0)),
        'GET team/reviews' => fn () => reviews_out(),
        // Something rude or untrue. Nobody sees it, and its stars don't count.
        'POST team/review' => function () {
            team(); $r = one('SELECT r.*, s.name shop FROM reviews r JOIN shops s ON s.id=r.shop_id WHERE r.id=?', [number('id')]) ?? fail('We can’t find that review.', 404); $hide = yes('hidden');
            update('reviews', (int) $r['id'], ['hidden' => (int) $hide]); $o = one('SELECT * FROM orders WHERE id=?', [$r['order_id']]);
            if ((int) $r['stars'] === 5) { if ($hide) unearn($o, 'stars'); else earn_for($o, 'stars'); }
            did(($hide ? 'Hid' : 'Showed') . ' the review of ' . first_name($r['name']) . " about $r[shop]");
            return ['hidden' => $hide];
        },
        'GET team/mail' => fn () => ['mail' => mail_state()],
        // What a shop has sold since it opened, for its page.
        'GET team/shop' => function () {
            team(); $id = (int) ($_GET['id'] ?? 0);
            $s = one('SELECT * FROM shops WHERE id=?', [$id]) ?? fail('We can’t find that shop.', 404);
            $o = rows('SELECT o.*, s.side FROM orders o JOIN shops s ON s.id=o.shop_id WHERE o.shop_id=? AND o.test=0 AND o.paid=1 ORDER BY o.id DESC', [$id]); $t = sums($o); $on = boosted(); $stars = stars()['item'];
            return ['shop' => ['about' => $s['about'], 'hours' => days_text($s['days']) . ", $s[opens] to $s[closes]", 'open' => (bool) $s['open'], 'userId' => (int) $s['user_id'], 'orders' => $t['orders'] - $t['cancelled'], 'cancelled' => $t['cancelled'], 'gets' => $t['sellers'], 'fee' => $t['fee'], 'points' => points_of($id),
                'items' => array_map(fn ($i) => ['id' => (int) $i['id'], 'name' => $i['name'], 'price' => (int) $i['price'], 'photo' => photo_url(first_photo($i)), 'status' => $i['status'], 'left' => array_sum(array_column(json($i['stock']), 'left')), 'boost' => $on[$i['id']]['power'] ?? 0] + rated($stars[$i['id']] ?? null), rows('SELECT * FROM items WHERE shop_id=? AND deleted=0 ORDER BY id DESC LIMIT 100', [$id]))]];
        },
        // Older orders than the 200 in team_state(), by number, buyer, phone, shop or what they bought.
        'GET team/orders' => function () {
            team(); $q = mb_substr(trim((string) ($_GET['q'] ?? '')), 0, 60); $like = '%' . addcslashes($q, '%_\\') . '%'; $digits = preg_replace('/\D/', '', $q);
            if (preg_match('/^(MM-?)?\d{1,9}$/i', $q)) return ['orders' => array_map('team_order', rows(TEAM_ORDER . 'AND o.id=?', [$digits]))];
            return ['orders' => $q === '' ? [] : array_map('team_order', rows(TEAM_ORDER . 'AND (o.buyer LIKE ? OR s.name LIKE ? OR o.bits LIKE ? OR (? AND o.buyer_phone LIKE ?)) ORDER BY o.id DESC LIMIT 100', [$like, $like, $like, (int) (strlen($digits) > 3), "%$digits%"]))];
        },
        // Opens in a spreadsheet, one row for each order.
        'GET team/orders.csv' => function () {
            manager(); $days = days_asked(); $orders = real_orders(period_from($days));
            header('Content-Type: text/csv; charset=utf-8'); header('Content-Disposition: attachment; filename="malete-orders-' . date('Y-m-d') . '.csv"');
            $f = fopen('php://output', 'w'); fwrite($f, "\u{FEFF}");
            // A cell that starts like a sum would run in the spreadsheet.
            $row = fn (array $r) => fputcsv($f, array_map(fn ($c) => is_string($c) && preg_match('/^[=+\-@\t]/', $c) ? "'$c" : $c, $r), escape: '');
            $row(['Order', 'Date', 'Shop', 'Side', 'Buyer', 'What', 'How', 'Where it is', 'Buyer paid', 'Given back', 'Seller gets', 'Our fee', 'Delivery', 'Biker gets', 'We keep']);
            foreach ($orders as $o) {
                $t = sums([$o]);
                $row([order_ref($o), date('Y-m-d H:i', intdiv((int) $o['created'], 1000)), $o['shop'], $o['side'] === 'food' ? 'Food' : 'Marketplace', $o['buyer'], order_what($o), self_brought($o) ? 'The shop' : ['delivery' => 'Our biker', 'pickup' => 'Collected', 'seller' => 'Large item'][$o['way']], $o['cancelled'] !== '' ? 'Cancelled' : ['Paid', 'Ready', 'On its way', 'Finished'][(int) $o['stage']], $t['paid'], $t['back'], $t['sellers'], $t['fee'], $t['delivery'], $t['drivers'], $t['kept']]);
            }
            fclose($f); exit;
        },
        'POST team/person' => function () {
            $m = manager(); $id = number('id'); $u = one('SELECT * FROM users WHERE id=?', [$id]) ?? fail('We can’t find that person.', 404); $block = yes('blocked');
            if ($id === (int) $m['id']) fail('You can’t pause yourself.'); if ($u['gone']) fail('This account has been deleted.', 409);
            if ($block && $u['team']) fail('Take them off the team first.');
            $note = $block ? reason() : '';
            update('users', $id, ['blocked' => (int) $block]);
            if ($block) q('DELETE FROM sessions WHERE user_id=?', [$id]);
            email($u['email'], $block ? 'Your account is paused' : 'Your account is open again', $block ? "You can’t log in to Malete Marketplace for now.\n\n$note\n\nReply to this email to sort it out." : "You can log in to Malete Marketplace again.\n\nLog in | /login");
            did(($block ? 'Paused the account of ' : 'Reopened the account of ') . $u['name']);
            return person_out($id);
        },
        'POST team/driver-paid' => function () {
            manager(); $id = number('driver');
            $d = driver_dues($id)[$id] ?? fail('This driver has already been paid.', 409);
            if ($d['sum'] !== number_big('sum')) fail('The amount has changed. Look at it again.', 409);
            q('UPDATE orders SET driver_paid=? WHERE driver_paid=0 AND id IN (' . implode(',', $d['orders']) . ')', [now()]);
            $u = one('SELECT u.id,u.name,u.email FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [$id]);
            email($u['email'], 'We sent you ' . naira($d['sum']), 'We sent ' . naira($d['sum']) . ' to your bank account for ' . count($d['orders']) . (count($d['orders']) === 1 ? ' delivery' : ' deliveries') . ".\n\nSee your deliveries | /drive/done");
            alert((int) $u['id'], 'We sent you ' . naira($d['sum']), 'It’s for your deliveries.', '/drive/done', 'money');
            did('Paid ' . naira($d['sum']) . " to biker $u[name]");
            return team_state();
        },
        'POST team/shares' => function () {
            manager(); $out = []; $all = 0;
            foreach (array_slice(is_array(input()['list'] ?? null) ? input()['list'] : [], 0, 30) as $s) {
                $name = mb_substr(trim((string) preg_replace('/\p{C}+/u', ' ', is_scalar($s['name'] ?? '') ? (string) $s['name'] : '')), 0, 40); $part = is_numeric($s['part'] ?? null) ? round((float) $s['part'], 2) : 0;
                if ($name === '' && !$part) continue;
                check(['shares' => $name === '' ? 'Give each share a name' : ($part <= 0 || $part > 100 ? "Say how much $name gets, from 1 to 100" : false)]);
                $out[] = ['name' => $name, 'part' => $part]; $all += $part;
            }
            check(['shares' => $all > 100.001 ? 'That adds up to more than 100%' : false]);
            set_setting('shares', json_encode($out, JSON_UNESCAPED_UNICODE)); did('Changed who shares the profit');
            return team_state();
        },
        // What the email will look like, exactly as people get it.
        'POST team/mail-look' => function () { $m = manager(); [$subject, $words] = mail_typed(); return ['html' => email_html($subject, for_person($words, $m['name']), yes('must') ? '' : '#')]; },
        'POST team/mail' => function () {
            $m = manager(); [$subject, $words] = mail_typed(); $must = yes('must');
            if (!mail_on()) fail('Email isn’t set up yet, so nothing can be sent.');
            if (yes('test')) { limit("mailtest|$m[id]", 20, 60); email($m['email'], "Test: $subject", for_person($words, $m['name'])); return ['tested' => $m['email']]; }
            $to = number('user'); $who = $to ? 'person' : text('who', 20);
            $where = $to ? 'u.id=' . $to : (GROUPS[$who] ?? null); check(['who' => $where === null ? 'Choose who gets it' : false]);
            $where = 'u.blocked=0 AND u.email_ok=1' . ($must ? '' : ' AND u.news=1') . " AND $where";
            limit("mailout|$m[id]", 20, 60, 'You’ve sent a lot of emails in the last hour. Wait a little.');
            if (one('SELECT id FROM mailouts WHERE subject=? AND words=? AND who=? AND stopped=0 AND created>?' . ($to ? ' AND 1=0' : ''), [$subject, $words, $who, now() - 10 * 60000])) fail('You’ve just sent this. It’s in the list below.', 409);
            $n = (int) val("SELECT COUNT(*) FROM users u WHERE $where");
            if (!$n) fail($to ? 'They turned these emails off, or their address was never checked.' : 'Nobody in this group can get it.');
            together(function () use ($m, $who, $subject, $words, $must, $n, $where) {
                $id = insert('mailouts', ['user_id' => $m['id'], 'who' => $who, 'subject' => $subject, 'words' => $words, 'must' => (int) $must, 'people' => $n, 'created' => now()]);
                q("INSERT INTO outbox (email,subject,words,next,mailout,user_id) SELECT u.email,'','',?,?,u.id FROM users u WHERE $where ORDER BY u.id", [now(), $id]);
            });
            did("Emailed “{$subject}” to " . ($to ? val('SELECT name FROM users WHERE id=?', [$to]) : number_format($n) . ($n === 1 ? ' person' : ' people')));
            return ['mail' => mail_state()];
        },
        'POST team/mail-stop' => function () {
            manager(); $x = one('SELECT * FROM mailouts WHERE id=? AND stopped=0', [number('id')]) ?? fail('It has already stopped.', 409);
            if (!q('DELETE FROM outbox WHERE mailout=?', [$x['id']])->rowCount()) fail('Everyone has it already.', 409);
            update('mailouts', (int) $x['id'], ['stopped' => now()]); did("Stopped sending “{$x['subject']}”");
            return ['mail' => mail_state()];
        },
        'POST team/mail-day' => function () { manager(); $n = number('day'); check(['day' => $n < 20 ? 'Use at least 20' : false]); set_setting('mail_day', (string) min(100000, $n)); did("Set the emails in a day to $n"); return ['mail' => mail_state()]; },
        // An app older than this has to be changed for a newer one before it opens.
        'POST team/app' => function () {
            manager(); $n = number('least'); $a = json(setting('app')); check(['least' => $n > (int) ($a['build'] ?? 0) ? 'There’s no app that new yet' : false]);
            set_setting('app', json_encode(['least' => $n] + $a)); did($n ? "Asked everyone with an app older than build $n to update" : 'Let people keep older apps'); return team_state();
        },
        'POST team/role' => function () {
            $m = manager(); $id = number('id'); if ($id === (int) $m['id']) fail('Someone else has to change what you can do.');
            $u = one('SELECT name FROM users WHERE id=? AND team>0', [$id]) ?? fail('They’re not on the team.'); $boss = yes('manager');
            update('users', $id, ['team' => $boss ? MANAGER : HELPER]); did("Made $u[name] a " . ($boss ? 'manager' : 'helper'));
            return team_state();
        },
    ];
}
