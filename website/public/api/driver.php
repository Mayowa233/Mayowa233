<?php
declare(strict_types=1);
defined('MALETE') or exit;

const VEHICLES = ['Motorbike', 'Tricycle', 'Car', 'Van', 'Bicycle'];

function driver_state(): array {
    $m = me(); $d = one('SELECT * FROM drivers WHERE user_id=?', [$m['id']]);
    $out = ['user' => who((int) $m['id'])['user'], 'help' => help_unread((int) $m['id']), 'driver' => null, 'free' => [], 'mine' => [], 'past' => [], 'money' => null, 'pay' => (int) setting('driver_pay', '0')];
    if (!$d) return ['state' => $out];
    $p = json($d['papers']);
    $out['driver'] = ['status' => $d['status'], 'note' => $d['note'], 'duty' => (bool) $d['on_duty'], 'byEmail' => (bool) $d['by_email'], 'vehicle' => $d['vehicle'], 'plate' => $d['plate'], 'area' => $d['area'], 'idKind' => $d['id_kind'], 'backer' => $d['backer'], 'backerPhone' => phone_text($d['backer_phone']),
        'face' => photo_url($p['face'] ?? ''), 'paper' => private_url($p['paper'] ?? ''), 'licence' => private_url($p['licence'] ?? ''), 'ride' => private_url($p['ride'] ?? ''), 'bank' => $d['bank'] ? json($d['bank']) : null];
    if (!in_array($d['status'], ['approved', 'paused'], true)) return ['state' => $out];
    $works = $d['status'] === 'approved'; $cut = pay_cut($d); $out['money'] = biker_money($d);
    $sql = 'SELECT o.*, s.name shop, s.side, s.area, u.phone shop_phone FROM orders o JOIN shops s ON s.id=o.shop_id JOIN users u ON u.id=s.user_id WHERE ';
    if ($works && $d['on_duty']) $out['free'] = array_map(fn ($o) => job_out($o, false), rows("$sql o.way='delivery' AND o.by_seller=0 AND o.stage=1 AND o.driver_id IS NULL AND o.cancelled='' ORDER BY o.packed LIMIT 50"));
    if ($works) $out['mine'] = array_map(fn ($o) => job_out($o, true), rows("$sql o.driver_id=? AND o.stage IN (1,2) AND o.cancelled='' ORDER BY o.taken", [$d['id']]));
    $out['past'] = array_map(fn ($o) => ['id' => order_ref($o), 'shop' => $o['shop'], 'place' => $o['place'], 'at' => (int) ($o['trip'] ?: $o['collected']), 'back' => $o['back'] !== '', 'pay' => (int) $o['pay'], 'paid' => (bool) $o['driver_paid'], 'asked' => $o['payout'] && !$o['driver_paid'], 'ready' => !$o['payout'] && !$o['driver_paid'] && $o['trip'] < $cut, 'test' => (bool) $o['test']], rows("$sql o.driver_id=? AND (o.stage=3 OR (o.back<>'' AND o.cancelled<>'')) ORDER BY o.trip DESC, o.id DESC LIMIT 200", [$d['id']]));
    return ['state' => $out];
}
/** A biker sees the video and its score before they accept. The buyer's name, number and code stay hidden until then. */
function job_out(array $o, bool $mine): array {
    $lines = json($o['bits']);
    $j = ['id' => order_ref($o), 'shop' => $o['shop'], 'area' => $o['area'], 'place' => $o['place'], 'pay' => (int) $o['pay'], 'count' => array_sum(array_column($lines, 'qty')), 'side' => $o['side'], 'photo' => photo_url($lines[0]['photo'] ?? ''), 'packed' => (int) $o['packed'], 'test' => (bool) $o['test'], 'stage' => (int) $o['stage'],
        'video' => private_url($o['video']), 'score' => score_out($o)['score'], 'look' => noticed($o['ai']), 'lines' => array_map(fn ($l) => ['photo' => photo_url($l['photo']), 'name' => $l['name'], 'option' => $l['option'], 'qty' => $l['qty']], $lines)];
    return !$mine ? $j : $j + ['shopPhone' => phone_text($o['shop_phone']), 'buyer' => $o['buyer'], 'buyerPhone' => phone_text($o['buyer_phone']), 'note' => $o['note'], 'back' => $o['back'],
        'problem' => $o['problem'], 'here' => (bool) val('SELECT COUNT(*) FROM limits WHERE k=?', [hash('sha256', "here$o[id]|$o[stage]")])];
}
function my_job(int $stage): array {
    $d = my_driver();
    return one("SELECT * FROM orders WHERE id=? AND driver_id=? AND stage=? AND cancelled=''", [(int) preg_replace('/\D/', '', text('id')), $d['id'], $stage]) ?? fail('This delivery has moved on. Pull down to refresh.', 409);
}

function driver_routes(): array {
    return [
        'GET driver/state' => fn () => driver_state(),
        'POST driver/apply' => function () {
            staying(); $m = me(); $old = one('SELECT * FROM drivers WHERE user_id=?', [$m['id']]);
            if ($old && $old['status'] !== 'fix') fail('We already have your application.');
            $v = pick('vehicle', VEHICLES); $motor = $v !== '' && $v !== 'Bicycle';
            $d = ['vehicle' => $v, 'plate' => $motor ? mb_strtoupper(text('plate', 12)) : '', 'area' => text('area', 120), 'id_kind' => pick('idKind', IDS), 'backer' => text('backer', 80), 'backer_phone' => phone(text('backerPhone', 30)), 'pay_every' => pick('every', array_keys(EVERY))];
            $p = ['face' => own_files([text('face')], 'photo', 1)[0] ?? ''];
            foreach (['paper', 'licence', 'ride'] as $k) $p[$k] = own_files([text($k)], 'private', 1)[0] ?? '';
            check(['vehicle' => !$v ? 'Choose what you’ll deliver with' : false, 'plate' => $motor && strlen($d['plate']) < 5 ? 'Enter the plate number' : false, 'area' => mb_strlen($d['area']) < 3 ? 'Tell us where you’ll be working' : false, 'every' => isset(input()['every']) && !$d['pay_every'] ? 'Choose daily, weekly or monthly' : false,
                'face' => !$p['face'] ? 'Add a clear photo of your face' : false, 'idKind' => !$d['id_kind'] ? 'Choose the ID you’re sending' : false, 'paper' => !$p['paper'] ? 'Add a photo of your ID' : false,
                'licence' => $motor && !$p['licence'] ? 'Add a photo of your licence' : false, 'ride' => !$p['ride'] ? 'Add a photo of what you’ll ride or drive' : false,
                'backer' => mb_strlen($d['backer']) < 2 ? 'Enter their full name' : false, 'backerPhone' => !$d['backer_phone'] ? 'Enter an 11-digit number' : ($d['backer_phone'] === $m['phone'] ? 'This has to be someone else’s number' : false)]);
            // They read the short version of the biker's terms and said yes to it.
            if (yes('agree')) q('UPDATE users SET terms=?, terms_at=? WHERE id=?', [TERMS, now(), $m['id']]); elseif ($old) agreed(); else check(['agree' => 'Agree to the terms to apply']);
            need_phone();
            if (!$d['pay_every']) unset($d['pay_every']);
            $row = $d + ['papers' => json_encode($p), 'status' => 'waiting', 'note' => '', 'sent' => now()];
            if ($old) update('drivers', (int) $old['id'], $row); else insert('drivers', $row + ['user_id' => $m['id'], 'created' => now()]);
            tell_team("$m[name] applied to deliver.");
            email($m['email'], 'We have your application', "Thank you, " . first_name($m['name']) . ". We’re checking your details, and we’ll email you when you can start.\n\nSee your application | /drive");
            return driver_state();
        },
        'POST driver/duty' => function () { update('drivers', (int) my_driver()['id'], ['on_duty' => (int) yes('on')]); return driver_state(); },
        'POST driver/by-email' => function () { update('drivers', (int) my_driver()['id'], ['by_email' => (int) yes('on')]); return driver_state(); },
        'POST driver/take' => function () {
            agreed(); $d = my_driver();
            if ((int) val("SELECT COUNT(*) FROM orders WHERE driver_id=? AND stage IN (1,2) AND cancelled=''", [$d['id']]) >= 3) fail('You have 3 deliveries already. Finish one first.');
            $id = (int) preg_replace('/\D/', '', text('id'));
            // It may be theirs already, and the phone never heard.
            if (val("SELECT COUNT(*) FROM orders WHERE id=? AND driver_id=? AND stage IN (1,2) AND cancelled=''", [$id, $d['id']])) return driver_state();
            // Whoever's request arrives first changes the row. Everyone after finds nothing to change.
            if (!q("UPDATE orders SET driver_id=?, taken=? WHERE id=? AND way='delivery' AND by_seller=0 AND stage=1 AND driver_id IS NULL AND cancelled=''", [$d['id'], now(), $id])->rowCount()) throw new Halt(['error' => val('SELECT by_seller FROM orders WHERE id=?', [$id]) ? 'The shop is taking this one themselves.' : 'Another biker got this one first.'] + driver_state(), 409);
            $s = one('SELECT u.id,u.email FROM orders o JOIN shops s ON s.id=o.shop_id JOIN users u ON u.id=s.user_id WHERE o.id=?', [$id]);
            alert((int) $s['id'], first_name(me()['name']) . ' is coming for MM-' . $id, trim("$d[vehicle] $d[plate]") . '. Check their photo on the order before you hand it over.', "/orders/MM-$id", 'order', $id);
            $o = one('SELECT * FROM orders WHERE id=?', [$id]);
            tell_buyer($o, 'We found you a biker', first_name(me()['name']) . ' is going to ' . shop_name($o) . ' to collect ' . order_ref($o) . '.');
            return driver_state();
        },
        'POST driver/drop' => function () {
            $o = my_job(1);
            q('UPDATE orders SET driver_id=NULL, taken=0 WHERE id=? AND stage=1', [$o['id']]);
            call_drivers($o);
            return driver_state();
        },
        // At the shop, or at the buyer's door. Said once for each.
        'POST driver/here' => function () {
            $o = my_job(yes('door') ? 2 : 1); $n = first_name(me()['name']);
            if ($o['back'] !== '' || !once("here$o[id]|$o[stage]")) return driver_state();
            if ((int) $o['stage'] === 1) tell_seller($o, "$n is at your shop", "Hand over " . order_ref($o) . ' once you’ve checked their photo', kind: 'door', email: false);
            else tell_buyer($o, "$n is at your door", (side_of($o) === 'food' ? 'Take your food' : 'Check your order') . ", then give $n your code.", 'door');
            return driver_state();
        },
        // The biker has compared the item with the seller's video.
        'POST driver/collect' => function () {
            $o = my_job(1);
            q('UPDATE orders SET stage=2, collected=? WHERE id=? AND stage=1', [now(), $o['id']]);
            $s = one('SELECT u.id FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$o['shop_id']]);
            alert((int) $s['id'], first_name(me()['name']) . ' has collected ' . order_ref($o), 'It’s on its way to the buyer.', '/orders/' . order_ref($o));
            tell_buyer($o, 'It’s on its way', first_name(me()['name']) . ' has ' . order_ref($o) . '. Have your code ready.');
            return driver_state();
        },
        // The seller has to film the right item, and another biker is called when they have.
        'POST driver/mismatch' => function () {
            $o = my_job(1); if (side_of($o) === 'food') fail(MOVED);
            film_again($o, 'The biker said the item doesn’t match your video.');
            did('Said ' . order_ref($o) . ' doesn’t match its video', (int) me()['id']);
            tell_seller($o, 'The biker couldn’t take it', 'The item for ' . order_ref($o) . ' doesn’t match your video. Record the right item, and we’ll send a biker again', kind: 'problem');
            tell_team(me()['name'] . ' said the item for ' . order_ref($o) . ' doesn’t match the seller’s video.', true);
            return driver_state();
        },
        'POST driver/too-big' => function () {
            $o = my_job(1); if (side_of($o) === 'food') fail(MOVED);
            too_big($o);
            did('Said ' . order_ref($o) . ' is too big for a bike', (int) me()['id']);
            return driver_state();
        },
        // The buyer looked at it and didn't want it, so it goes back to the shop.
        'POST driver/back' => function () {
            $o = my_job(2); $why = pick('why', DOOR) ?: fail('Choose why they don’t want it.');
            update('orders', (int) $o['id'], ['back' => $why, 'problem' => '']);
            tell_seller($o, 'An item is coming back', "$o[buyer] didn’t take " . order_ref($o) . '. ' . ['It’s the wrong item' => 'They said it’s the wrong item', 'It’s damaged' => 'They said it’s damaged', 'They changed their mind' => 'They changed their mind'][$why], kind: 'problem');
            return driver_state();
        },
        'POST driver/done' => function () {
            $o = my_job(2);
            if ($o['back'] !== '') fail('This one is going back to the shop.');
            limit("done$o[id]", 8, 60, 'Too many wrong codes. Use “I can’t deliver this” to tell us what’s happening.');
            $code = preg_replace('/\D/', '', text('code'));
            check(['code' => $code === '' ? 'Ask the buyer for their 4-digit code' : (!hash_equals($o['code'], $code) ? 'That’s not the code for this order. Ask the buyer to check it.' : false)]);
            finish_order((int) $o['id']);
            $s = one('SELECT u.id FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$o['shop_id']]);
            alert((int) $s['id'], order_ref($o) . ' was delivered', "$o[buyer] has it.", '/orders/' . order_ref($o));
            return driver_state();
        },
        'POST driver/problem' => function () {
            $o = my_job(2); $t = text('what', 300, true);
            check(['what' => mb_strlen($t) < 5 ? 'Tell us what happened' : false]);
            update('orders', (int) $o['id'], ['problem' => $t]);
            tell_team(me()['name'] . ' has a problem with ' . order_ref($o) . ": $t", true);
            return driver_state();
        },
    ];
}
