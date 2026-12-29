<?php
/** Only for the Malete team: approving items, badges and bikers. */
declare(strict_types=1);
defined('MALETE') or exit;

function did(string $what): void { insert('team_log', ['user_id' => me()['id'], 'did' => mb_substr($what, 0, 300), 'created' => now()]); }
function person(array $r): array { return ['name' => $r['name'], 'email' => $r['email'], 'phone' => phone_text($r['phone']), 'since' => (int) $r['created']]; }

function team_state(): array {
    $me = team(); $boss = (int) $me['team'] === MANAGER;
    $shops = []; $stars = stars(); $on = boosted();
    foreach (rows("SELECT s.*, u.name owner, u.email, u.phone, (SELECT COUNT(*) FROM items i WHERE i.shop_id=s.id AND i.deleted=0 AND i.status='live') live, (SELECT COUNT(*) FROM items i WHERE i.shop_id=s.id AND i.status='refused') refused FROM shops s JOIN users u ON u.id=s.user_id WHERE u.gone=0 ORDER BY s.id DESC LIMIT 1000") as $s) {
        $b = json($s['badge_info']);
        $shops[] = ['id' => (int) $s['id'], 'shop' => $s['name'], 'side' => $s['side'], 'photo' => photo_url($s['photo']), 'kind' => $s['kind'], 'area' => $s['area'], 'badge' => (int) $s['badge'], 'blocked' => (bool) $s['blocked'], 'leaving' => (int) $s['blocked'] === LEAVING, 'live' => (int) $s['live'], 'refused' => (int) $s['refused'], 'owner' => $s['owner'], 'email' => $s['email'], 'phone' => phone_text($s['phone']), 'since' => (int) $s['created']] + rated($stars['shop'][$s['id']] ?? null) + [
            'ask' => in_array((int) $s['badge'], [1, 2], true) ? ['id' => $b['id'], 'address' => $b['address'], 'landmark' => $b['landmark'], 'day' => $b['day'], 'time' => $b['time'], 'files' => array_map('private_url', $b['files'])] : null];
    }
    $drivers = array_map(function ($d) {
        $p = json($d['papers']);
        return ['id' => (int) $d['id'], 'status' => $d['status'], 'note' => $d['note'], 'duty' => (bool) $d['on_duty'], 'vehicle' => $d['vehicle'], 'plate' => $d['plate'], 'area' => $d['area'], 'idKind' => $d['id_kind'], 'backer' => $d['backer'], 'backerPhone' => phone_text($d['backer_phone']), 'sent' => (int) $d['sent'], 'done' => (int) $d['done'],
            'face' => photo_url($p['face']), 'files' => array_filter(['ID' => private_url($p['paper']), 'Licence' => private_url($p['licence']), $d['vehicle'] => private_url($p['ride'])])] + person($d);
    }, rows('SELECT d.*, u.name, u.email, u.phone, (SELECT COUNT(*) FROM orders o WHERE o.driver_id=d.id AND o.stage=3 AND o.test=0) done FROM drivers d JOIN users u ON u.id=d.user_id WHERE u.gone=0 ORDER BY d.sent LIMIT 1000'));
    return ['state' => [
        'me' => ['id' => (int) $me['id'], 'name' => $me['name'], 'manager' => $boss],
        'items' => array_map(fn ($i) => item_out($i) + ['noticed' => noticed($i['ai']), 'shop' => $i['shop'], 'side' => $i['side'], 'shopId' => (int) $i['shop_id'], 'badge' => (int) $i['badge'] === 3, 'owner' => $i['owner'], 'phone' => phone_text($i['phone']), 'again' => $i['sent'] - $i['created'] > 5000],
            rows("SELECT i.*, s.name shop, s.side, s.badge, u.name owner, u.phone FROM items i JOIN shops s ON s.id=i.shop_id JOIN users u ON u.id=s.user_id WHERE i.status='checking' AND i.deleted=0 AND s.blocked=0 ORDER BY i.sent LIMIT 200")),
        'live' => array_map(fn ($i) => ['id' => (int) $i['id'], 'name' => $i['name'], 'price' => with_fee((int) $i['price']), 'large' => (bool) $i['large'], 'photo' => photo_url(first_photo($i)), 'kind' => $i['kind'], 'shop' => $i['shop'], 'shopId' => (int) $i['shop_id'], 'boost' => $on[$i['id']]['power'] ?? 0] + rated($stars['item'][$i['id']] ?? null),
            rows("SELECT i.*, s.name shop FROM items i JOIN shops s ON s.id=i.shop_id WHERE i.status='live' AND i.deleted=0 ORDER BY i.id DESC LIMIT 500")),
        'shops' => $shops, 'drivers' => $drivers,
        'orders' => array_map('team_order', rows(TEAM_ORDER . 'ORDER BY o.id DESC LIMIT 200')),
        'mail' => mail_on(), 'fee' => FEE, 'delivery' => DELIVERY['market'], 'foodDelivery' => DELIVERY['food'], 'help' => (int) val(HELP_WAITING),
    ] + (!$boss ? [] : [
        'team' => array_map(fn ($u) => ['id' => (int) $u['id'], 'manager' => (int) $u['team'] === MANAGER] + person($u), rows('SELECT * FROM users WHERE team>0 ORDER BY id')),
        'log' => array_map(fn ($l) => ['who' => $l['name'], 'did' => $l['did'], 'at' => (int) $l['created']], rows('SELECT l.*, u.name FROM team_log l JOIN users u ON u.id=l.user_id ORDER BY l.id DESC LIMIT 60')),
        'app' => app_out(), 'slips' => array_map(fn ($x) => ['what' => $x['what'], 'spot' => $x['spot'], 'build' => (int) $x['build'], 'phone' => $x['phone'], 'n' => (int) $x['n'], 'last' => (int) $x['last']], rows('SELECT * FROM slips ORDER BY last DESC LIMIT 30')),
        'early' => ['open' => launched(), 'people' => (int) val('SELECT COUNT(*) FROM early')], 'pay' => (int) setting('driver_pay', '0'), 'payBank' => pay_bank(), 'google' => setting('google_client'), 'money' => money(), 'shares' => shares(),
    ])];
}
const TEAM_ORDER = 'SELECT o.*, s.name shop, s.side, (SELECT stars FROM reviews r WHERE r.order_id=o.id) stars, (SELECT words FROM reviews r WHERE r.order_id=o.id) said, u.name driver_name, u.phone driver_phone FROM orders o JOIN shops s ON s.id=o.shop_id LEFT JOIN drivers d ON d.id=o.driver_id LEFT JOIN users u ON u.id=d.user_id WHERE o.paid=1 ';
function team_order(array $o): array {
    return ['phone' => phone_text($o['buyer_phone'])] + order_out($o) + ['shop' => $o['shop'], 'shopId' => (int) $o['shop_id'], 'side' => $o['side'], 'fee' => (int) $o['fee'], 'noticed' => noticed($o['ai']), 'code' => $o['test'] ? $o['code'] : null, 'fullPlace' => $o['place'], 'packedAt' => (int) $o['packed'], 'takenAt' => (int) $o['taken'], 'collectedAt' => (int) $o['collected'], 'doneAt' => (int) $o['done'], 'refundedAt' => (int) $o['refunded'], 'inWallet' => $o['refunded'] && $o['buyer_id'], 'driverPaidAt' => (int) $o['driver_paid'], 'stars' => (int) $o['stars'], 'said' => (string) $o['said'], 'by' => $o['driver_name'] ? ['name' => $o['driver_name'], 'phone' => phone_text($o['driver_phone'])] : null];
}
/** Buyers without an account who are waiting for money. Everyone else gets it in their wallet at once. All of it for a cancelled order, or the delivery fee when the item was too big for a bike. */
const OWED_BACK = "test=0 AND paid=1 AND refunded=0 AND (cancelled<>'' OR (way='seller' AND fee>0))";
/** Money that has to be sent: to sellers after the 2 days, and back to buyers. */
function money(): array {
    $pay = [];
    foreach (shop_dues() as $id => $d) {
        if (!$d['sum']) continue;
        $s = one('SELECT s.name, s.bank, u.phone FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$id]);
        $pay[] = ['id' => $id, 'shop' => $s['name'], 'phone' => phone_text($s['phone']), 'bank' => $s['bank'] ? json($s['bank']) : null, 'sum' => $d['sum'] - $d['less'], 'less' => $d['less'], 'count' => $d['sold']];
    }
    $held = rows("SELECT bits,way,by_seller,fee FROM orders WHERE test=0 AND stage=3 AND cancelled='' AND settled=0 AND (report<>'' OR done>=?)", [now() - HOLD]);
    $drivers = [];
    foreach (driver_dues() as $id => $d) {
        $r = one('SELECT u.name, u.phone, d.bank FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [$id]);
        if ($r) $drivers[] = ['id' => $id, 'name' => $r['name'], 'phone' => phone_text($r['phone']), 'bank' => $r['bank'] ? json($r['bank']) : null, 'sum' => $d['sum'], 'count' => count($d['orders'])];
    }
    $pays = array_map(fn ($p) => payment_out($p) + ['name' => $p['name'], 'phone' => phone_text($p['phone']), 'saidAt' => (int) $p['said'], 'what' => implode('; ', array_map(fn ($o) => shop_name($o) . ': ' . order_what($o), orders_of($p)))],
        rows("SELECT p.*, u.name, u.phone FROM payments p JOIN users u ON u.id=p.user_id WHERE p.sum>0 AND (p.status IN ('waiting','said') OR (p.status='never' AND p.done>?)) ORDER BY p.status='said' DESC, p.id DESC LIMIT 200", [now() - 3 * DAY_MS]));
    $cash = array_map(fn ($c) => ['id' => (int) $c['id'], 'name' => $c['name'], 'phone' => phone_text($c['phone']), 'sum' => (int) $c['sum'], 'bank' => json($c['bank']), 'at' => (int) $c['created']], rows("SELECT c.*, u.name, u.phone FROM cashouts c JOIN users u ON u.id=c.user_id WHERE c.status='waiting' ORDER BY c.id"));
    return ['pays' => $pays, 'cashouts' => $cash, 'wallets' => (int) val('SELECT COALESCE(SUM(sum),0) FROM wallet'), 'pay' => array_values(array_filter($pay, fn ($p) => $p['sum'] > 0)), 'drivers' => $drivers,
        'refund' => array_map(fn ($o) => ['id' => order_ref($o), 'buyer' => $o['buyer'], 'phone' => phone_text($o['buyer_phone']), 'why' => $o['cancelled'] ?: 'For delivery. It was too big for a bike.', 'sum' => $o['cancelled'] ? refund_of($o) : (int) $o['fee']], rows('SELECT * FROM orders WHERE ' . OWED_BACK . ' ORDER BY id')),
        'held' => array_sum(array_map('shop_gets', $held)), 'heldCount' => count($held)];
}
/** A reason is needed whenever the answer isn't yes, because the person has to act on it. */
function reason(): string { $n = text('note', 400, true); check(['note' => mb_strlen($n) < 5 ? 'Say why, so they know what to do' : false]); return $n; }

function team_routes(): array {
    return [
        'GET team/state' => fn () => team_state(),
        'POST team/item' => function () {
            team();
            $i = one("SELECT i.*, s.name shop, u.id uid, u.email FROM items i JOIN shops s ON s.id=i.shop_id JOIN users u ON u.id=s.user_id WHERE i.id=? AND i.deleted=0", [number('id')]) ?? fail('That item has been deleted.', 404);
            $do = pick('do', ['approve', 'fix', 'refuse', 'takedown']);
            if ($do === 'takedown' ? $i['status'] !== 'live' : ($i['status'] !== 'checking' || (int) $i['sent'] !== number_big('sent'))) fail('This item has changed since you opened it. Look at it again.', 409);
            boost_waited($i);
            if ($do === 'approve') {
                update('items', (int) $i['id'], ['status' => 'live', 'passed' => 1, 'note' => '']);
                email($i['email'], "$i[name] is live", "We checked $i[name], and buyers can now see it in $i[shop].\n\nWhen someone orders it, we’ll tell you straight away.\n\nSee your items | /items");
                alert((int) $i['uid'], "$i[name] is live", 'Buyers can see it now.', '/items');
                if (!$i['passed']) tell_followers((int) $i['shop_id'], $i['name'], "/item/$i[id]");
            } else {
                $note = reason(); $fix = $do !== 'refuse';
                update('items', (int) $i['id'], ['status' => $fix ? 'fix' : 'refused', 'passed' => 0, 'note' => $note]);
                email($i['email'], $fix ? "$i[name] needs a fix" : "We can’t list $i[name]", $fix ? "Buyers can’t see $i[name] yet. This needs fixing first:\n\n$note\n\nChange it and send it again.\n\nFix it | /items/$i[id]" : "We looked at $i[name], and we can’t list it.\n\n$note");
                alert((int) $i['uid'], $fix ? "$i[name] needs a fix" : "We can’t list $i[name]", $note, $fix ? "/items/$i[id]" : '/items');
            }
            did(['approve' => 'Approved', 'fix' => 'Asked for a fix to', 'refuse' => 'Refused', 'takedown' => 'Took down'][$do] . " $i[name] from $i[shop]");
            return team_state();
        },
        // A whole menu at once: the seller hears about it once. Anything changed or decided since the page was opened is left out.
        'POST team/menu' => function () {
            team(); $sent = [];
            foreach (array_slice(is_array(input()['dishes'] ?? null) ? input()['dishes'] : [], 0, 200) as $d) if (is_array($d)) $sent[(int) ($d['id'] ?? 0)] = (int) ($d['sent'] ?? 0);
            $s = one('SELECT s.name, u.id uid, u.email FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [number('shop')]) ?? fail('We can’t find that shop.', 404);
            $now = array_filter(rows("SELECT id,name,status,sent FROM items WHERE shop_id=? AND status='checking' AND deleted=0", [number('shop')]), fn ($i) => ($sent[(int) $i['id']] ?? -1) === (int) $i['sent']);
            if (!$now) fail('These have changed since you opened the page. Look at them again.', 409);
            foreach ($now as $i) { boost_waited($i); update('items', (int) $i['id'], ['status' => 'live', 'passed' => 1, 'note' => '']); }
            $n = count($now); $names = array_column($now, 'name');
            $what = $n === 1 ? "$names[0] is" : ($n < 4 ? implode(', ', array_slice($names, 0, -1)) . ' and ' . end($names) . ' are' : "$n dishes are");
            email($s['email'], "$what live", "Now on the menu at $s[name]:\n\n" . implode("\n", $names) . "\n\nSee your menu | /items");
            alert((int) $s['uid'], "$what live", 'Buyers can order now.', '/items');
            tell_followers(number('shop'), $n < 4 ? implode(', ', $names) : "$n new dishes", $n === 1 ? '/item/' . reset($now)['id'] : '/shops/' . number('shop'));
            did("Approved $n " . ($n === 1 ? 'dish' : 'dishes') . " from $s[name]: " . implode(', ', $names));
            return team_state();
        },
        'POST team/badge' => function () {
            team();
            $s = one('SELECT s.*, u.id uid, u.email FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [number('id')]) ?? fail('We can’t find that shop.', 404);
            $do = pick('do', ['book', 'verify', 'back', 'remove']);
            if ((int) $s['badge'] !== ['book' => 1, 'verify' => 2, 'back' => (int) $s['badge'] ?: -1, 'remove' => 3][$do]) fail('This request has changed since you opened it.', 409);
            $b = json($s['badge_info']);
            if ($do === 'book') {
                update('shops', (int) $s['id'], ['badge' => 2]);
                $say = ['Your visit is booked', "Your details look fine. Someone from Malete Marketplace will come to $b[address] on $b[day], " . mb_strtolower($b['time']) . ". They’ll call before they arrive."];
            } elseif ($do === 'verify') {
                update('shops', (int) $s['id'], ['badge' => 3]);
                $say = ["$s[name] is verified", 'We’ve seen your shop, and it matches what you sent. Buyers now see the verified badge beside your name.'];
            } else {
                $note = reason();
                update('shops', (int) $s['id'], ['badge' => 0, 'badge_note' => $note]);
                $say = [$do === 'remove' ? 'Your verified badge was removed' : 'We couldn’t verify your shop yet', "$note\n\nYou can keep selling, and you can ask again."];
            }
            email($s['email'], $say[0], "$say[1]\n\nSee your badge | /verify");
            alert((int) $s['uid'], $say[0], $say[1], '/verify');
            did(['book' => 'Booked a visit to', 'verify' => 'Verified', 'back' => 'Sent back the badge request from', 'remove' => 'Removed the badge from'][$do] . " $s[name]");
            return team_state();
        },
        'POST team/shop' => function () {
            team();
            $s = one('SELECT s.*, u.email FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [number('id')]) ?? fail('We can’t find that shop.', 404);
            $block = yes('blocked'); if ((int) $s['blocked'] === LEAVING) fail('The owner is closing this shop.', 409); $note = $block ? reason() : '';
            update('shops', (int) $s['id'], ['blocked' => (int) $block]);
            email($s['email'], $block ? "$s[name] is paused" : "$s[name] is open again", $block ? "Buyers can’t see your shop for now.\n\n$note\n\nReply to this email to sort it out." : "Buyers can see your shop again.\n\nOpen your shop | /today");
            did(($block ? 'Paused ' : 'Reopened ') . $s['name']);
            return team_state();
        },
        // A shop's picture that shouldn't be there. Ours takes its place.
        'POST team/shop-picture' => function () {
            team();
            $s = one('SELECT s.*, u.email FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [number('id')]) ?? fail('We can’t find that shop.', 404); $note = reason();
            if ($s['photo'] === '') fail('This shop has our drawing already.', 409);
            update('shops', (int) $s['id'], ['photo' => '']);
            email($s['email'], "We took down the picture of $s[name]", "Buyers see our drawing of a shop for now.\n\n$note\n\nYou can add another picture.\n\nChange the picture | /shop");
            did("Took down the picture of $s[name]");
            return team_state();
        },
        'POST team/driver' => function () {
            team();
            $d = one('SELECT d.*, u.id uid, u.name, u.email FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [number('id')]) ?? fail('We can’t find that biker.', 404);
            $do = pick('do', ['approve', 'fix', 'decline', 'pause', 'resume']);
            $from = ['approve' => 'waiting', 'fix' => 'waiting', 'decline' => 'waiting', 'pause' => 'approved', 'resume' => 'paused'];
            if (($from[$do] ?? '') !== $d['status']) fail('This biker has changed since you opened the page.', 409);
            $note = in_array($do, ['approve', 'resume'], true) ? '' : reason();
            update('drivers', (int) $d['id'], ['status' => ['approve' => 'approved', 'fix' => 'fix', 'decline' => 'declined', 'pause' => 'paused', 'resume' => 'approved'][$do], 'note' => $note, 'on_duty' => 0]);
            $name = first_name($d['name']);
            [$title, $body] = [
                'approve' => ['You can start delivering', "Welcome, $name. We’ve checked your details.\n\nTurn on “Ready for deliveries” when you want to work, and turn on alerts so your phone tells you the moment a delivery is ready."],
                'fix' => ['Your application needs a fix', "This needs fixing first:\n\n$note\n\nChange it and send it again."],
                'decline' => ['About your application', "Thank you for applying, $name. We can’t take you on as a biker.\n\n$note"],
                'pause' => ['Your biker account is paused', "$note\n\nReply to this email to sort it out."],
                'resume' => ['You can deliver again', 'Your biker account is open again. Turn on “Ready for deliveries” when you want to work.'],
            ][$do];
            email($d['email'], $title, "$body\n\nOpen your biker page | /drive");
            alert((int) $d['uid'], $title, $note ?: 'Open your biker page to see more.', '/drive');
            did(['approve' => 'Approved', 'fix' => 'Asked for a fix from', 'decline' => 'Declined', 'pause' => 'Paused', 'resume' => 'Reopened'][$do] . " biker $d[name]");
            return team_state();
        },
        'POST team/order' => function () {
            team();
            $o = one('SELECT * FROM orders WHERE id=?', [(int) preg_replace('/\D/', '', text('id'))]) ?? fail('We can’t find that order.', 404);
            $do = pick('do', ['cancel', 'solved', 'report', 'keep', 'refund', 'returned', 'looked', 'refilm', 'back']); $done = (int) $o['stage'] === 3;
            if ($o['cancelled'] || $o['settled'] || $done !== in_array($do, ['report', 'keep', 'refund'], true)) fail('This order has moved on. Open it again to see where it is.', 409);
            if ($do === 'solved') { update('orders', (int) $o['id'], ['problem' => '']); did('Marked the problem with ' . order_ref($o) . ' as solved'); }
            elseif ($do === 'looked') { update('orders', (int) $o['id'], ['ai' => json_encode(['problems' => []] + json($o['ai']), JSON_UNESCAPED_UNICODE)]); did('Looked at the video for ' . order_ref($o) . ' and let it go on'); }
            elseif ($do === 'refilm') {
                // Until it leaves the shop, the seller can still put it right.
                if (side_of($o) === 'food' || (int) $o['stage'] !== ($o['way'] === 'delivery' ? 1 : 2)) fail('This order has moved on. Open it again to see where it is.', 409);
                $why = rtrim(reason(), '. ') . '.';
                if ($o['driver_id']) { $d = (int) val('SELECT user_id FROM drivers WHERE id=?', [$o['driver_id']]); alert($d, 'Don’t collect ' . order_ref($o), 'The seller has to record it again first.', '/drive', 'problem', (int) $o['id']); }
                film_again($o, $why);
                tell_seller($o, 'Record it again', 'We looked at your video for ' . order_ref($o) . '. ' . rtrim($why, '.')); did('Asked for a new video of ' . order_ref($o));
            }
            elseif ($do === 'back') {
                if ($o['way'] !== 'delivery' || self_brought($o) || (int) $o['stage'] !== 2 || $o['back'] !== '') fail('This order has moved on. Open it again to see where it is.', 409);
                update('orders', (int) $o['id'], ['back' => 'Nobody answered', 'problem' => '']);
                alert((int) val('SELECT user_id FROM drivers WHERE id=?', [$o['driver_id']]), 'Take ' . order_ref($o) . ' back', 'We couldn’t reach the buyer. Take it back to the shop.', '/drive', 'problem', (int) $o['id']);
                tell_seller($o, 'An item is coming back', "Nobody answered when we delivered to $o[buyer], so " . order_ref($o) . ' is coming back to you'); did('Sent ' . order_ref($o) . ' back to the shop');
            }
            elseif ($do === 'returned') { if ($o['back'] === '') fail('This one isn’t coming back.'); order_returned($o); did('Marked ' . order_ref($o) . ' as back at the shop'); }
            elseif ($do === 'report') { report_order($o, reason()); did('Held the money for ' . order_ref($o)); }
            elseif ($do === 'keep') {
                if ($o['report'] === '') fail('Nobody has reported this order.');
                update('orders', (int) $o['id'], ['report' => '']);
                tell_seller($o, 'The problem is sorted out', 'You’ll be paid for ' . order_ref($o)); did('Settled ' . order_ref($o) . ' for the seller');
            } else {
                $why = reason();
                if ($do === 'refund') { if (q("UPDATE orders SET cancelled=?, report='' WHERE id=? AND cancelled=''", [mb_substr("The Malete team returned the buyer’s money: $why", 0, 200), $o['id']])->rowCount()) money_back($o, $why); }
                else cancel_order($o, mb_substr("The Malete team cancelled this order: $why", 0, 200));
                tell_seller($o, 'An order was cancelled', order_ref($o) . ' was cancelled by the Malete team: ' . rtrim($why, '. '), kind: 'problem');
                did(($do === 'refund' ? 'Refunded ' : 'Cancelled ') . order_ref($o));
            }
            return team_state();
        },
        // Someone on the team has sent the money. The sum has to be the one they saw.
        'POST team/paid' => function () {
            manager(); $id = number('shop');
            $d = shop_dues($id)[$id] ?? fail('This shop has already been paid.', 409);
            $sum = $d['sum'] - $d['less'];
            if ($sum !== number_big('sum')) fail('The amount has changed. Look at it again.', 409);
            q('UPDATE orders SET settled=? WHERE settled=0 AND id IN (' . implode(',', $d['orders']) . ')', [now()]);
            $s = one('SELECT s.name, u.id uid, u.email FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$id]);
            email($s['email'], 'We sent you ' . naira($sum), 'We sent ' . naira($sum) . " to your bank account for your sales at $s[name].\n\nSee your sales | /sales");
            alert((int) $s['uid'], 'We sent you ' . naira($sum), 'It’s for your sales.', '/sales', 'money');
            did('Paid ' . naira($sum) . " to $s[name]");
            return team_state();
        },
        // A buyer's transfer: it's in the bank, or it isn't. One that comes after the time ran out goes to their wallet, because the order is gone.
        'POST team/payment' => function () {
            manager(); $p = one('SELECT p.*, u.name FROM payments p JOIN users u ON u.id=p.user_id WHERE p.id=?', [number('id')]) ?? fail('We can’t find that payment.', 404); $sum = naira((int) $p['sum']); $ref = payment_ref($p);
            if (pick('do', ['here', 'never']) === 'here') {
                if ($p['status'] === 'never') {
                    if (!q("UPDATE payments SET status='late' WHERE id=? AND status='never'", [$p['id']])->rowCount()) fail('This has already been done.', 409);
                    wallet_add((int) $p['user_id'], (int) $p['sum'], "Your transfer for $ref"); alert((int) $p['user_id'], "$sum is in your wallet", "Your transfer for $ref came after the order had closed. You can order again with it.", '/wallet', 'money');
                } else {
                    if (!payment_in($p)) fail('This has already been done.', 409);
                    alert((int) $p['user_id'], 'We have your money', "Your order $ref is with the shop now.", "/my/$ref");
                }
                did("Confirmed $sum from $p[name] for $ref");
            } else {
                if (!payment_off($p, 'We didn’t get the transfer.')) fail('This has already been done.', 409);
                alert((int) $p['user_id'], 'We didn’t get your transfer', "We couldn’t find $sum for $ref, so the order was closed. If the money left your account, message us.", '/wallet', 'problem');
                did("Said that $sum from $p[name] for $ref never came");
            }
            return team_state();
        },
        // Someone asked for the money in their wallet.
        'POST team/cashout' => function () {
            manager(); $c = one('SELECT c.*, u.name FROM cashouts c JOIN users u ON u.id=c.user_id WHERE c.id=?', [number('id')]) ?? fail('We can’t find that request.', 404); $sum = naira((int) $c['sum']);
            $sent = pick('do', ['sent', 'back']) === 'sent'; $note = $sent ? '' : reason();
            if (!q("UPDATE cashouts SET status=?, note=?, done=? WHERE id=? AND status='waiting'", [$sent ? 'sent' : 'back', $note, now(), $c['id']])->rowCount()) fail('This has already been done.', 409);
            if (!$sent) wallet_add((int) $c['user_id'], (int) $c['sum'], 'Back from your bank request');
            alert((int) $c['user_id'], $sent ? "We sent you $sum" : 'We couldn’t send your money', $sent ? 'It’s in your ' . json($c['bank'])['bank'] . ' account.' : "$note It’s back in your wallet.", '/wallet', $sent ? 'money' : 'problem');
            did(($sent ? "Sent $sum from the wallet of " : "Didn’t send $sum to ") . $c['name']);
            return team_state();
        },
        // Where buyers send their transfers. Without it, nobody can pay by transfer.
        'POST team/pay-bank' => function () {
            manager(); $b = bank_sent(); check(bank_rules()); set_setting('pay_bank', $b ? json_encode($b, JSON_UNESCAPED_UNICODE) : ''); did($b ? 'Changed the account buyers pay into' : 'Removed the account buyers pay into');
            return team_state();
        },
        'POST team/google' => function () {
            manager(); $c = text('client', 120); check(['client' => $c !== '' && !preg_match('/^[\w.-]+\.apps\.googleusercontent\.com$/', $c) ? 'It ends in “.apps.googleusercontent.com”' : false]);
            set_setting('google_client', $c); did($c ? 'Turned on logging in with Google' : 'Turned off logging in with Google');
            return team_state();
        },
        'POST team/refunded' => function () {
            manager(); $o = one('SELECT * FROM orders WHERE id=? AND ' . OWED_BACK, [(int) preg_replace('/\D/', '', text('id'))]) ?? fail('This has already been sent.', 409);
            // When only the delivery fee goes back, the order itself carries on.
            $sum = $o['cancelled'] ? refund_of($o) : (int) $o['fee'];
            if ($sum !== number_big('sum')) fail('The amount has changed. Look at it again.', 409);
            update('orders', (int) $o['id'], $o['cancelled'] ? ['refunded' => now()] : ['fee' => 0]);
            did('Sent ' . naira($sum) . " back to $o[buyer] for " . order_ref($o));
            return team_state();
        },
        // Goes through every step with nobody buying anything, so the team can see it work.
        'POST team/test-order' => function () {
            team();
            $i = one("SELECT * FROM items WHERE id=? AND deleted=0 AND status='live'", [number('item')]) ?? fail('Choose an item that is live.');
            $s = array_values(array_filter(json($i['stock']), fn ($s) => $s['left'] > 0))[0] ?? fail('That item is sold out.');
            $way = $i['large'] ? 'seller' : (pick('way', ['delivery', 'pickup']) ?: 'delivery');
            $id = create_order((int) $i['shop_id'], [['item' => (int) $i['id'], 'label' => $s['label'], 'qty' => 1]], ['buyer_id' => me()['id'], 'buyer' => 'Test buyer', 'buyer_phone' => (string) me()['phone'], 'way' => $way, 'place' => $way === 'pickup' ? '' : 'Test address', 'paid' => 1], true);
            did("Made test order MM-$id");
            return team_state();
        },
        'POST team/pay' => function () { manager(); set_setting('driver_pay', (string) number('pay')); did('Set driver pay to ' . naira(number('pay'))); return team_state(); },
        'POST team/invite' => function () {
            manager(); $e = email_of(); $boss = !yes('helper');
            check(['email' => !$e ? 'Enter their email address' : (val('SELECT team FROM users WHERE email=?', [$e]) ? 'They’re already on the team' : false)]);
            $t = bin2hex(random_bytes(24));
            q('INSERT INTO invites (token,email,until,role) VALUES (?,?,?,?)', [hash('sha256', $t), $e, now() + 7 * DAY_MS, $boss ? MANAGER : HELPER]);
            email($e, 'Join the Malete Marketplace team', me()['name'] . " invited you to help run Malete Marketplace. The link works once, for 7 days.\n\nJoin the team | " . ADMIN . "/join?key=$t");
            did("Invited $e to be a " . ($boss ? 'manager' : 'helper'));
            return ['link' => site() . ADMIN . "/join?key=$t"] + team_state();
        },
        'POST team/remove' => function () {
            $m = manager(); $id = number('id');
            if ($id === (int) $m['id']) fail('You can’t remove yourself.');
            $u = one('SELECT name FROM users WHERE id=? AND team>0', [$id]) ?? fail('They’re not on the team.');
            update('users', $id, ['team' => 0]);
            did("Removed $u[name] from the team");
            return team_state();
        },
        // Someone with an invitation makes an account, or adds the team page to the one they have.
        'POST team/join' => function () {
            limit('join|' . ip(), 30, 60);
            $key = hash('sha256', text('key', 100));
            $v = one('SELECT * FROM invites WHERE token=? AND until>?', [$key, now()]) ?? fail('This invitation has been used or has run out. Ask for a new one.');
            $m = me(false);
            $u = $m ? null : joining(true);
            if (!q('DELETE FROM invites WHERE token=?', [$key])->rowCount()) fail('This invitation has been used.');
            // Only an invitation that was emailed proves the address.
            if ($m) { $id = (int) $m['id']; if ((int) $m['team'] !== MANAGER) update('users', $id, ['team' => (int) $v['role']]); } else { $id = new_user($u, $v['email'] !== '' && $v['email'] === $u['email'], (int) $v['role']); start_session($id); }
            return ['who' => who($id)];
        },
    ];
}
