<?php
declare(strict_types=1);
defined('MALETE') or exit;

const IDS = ['National ID (NIN)', 'Voter’s card', 'Driver’s licence', 'International passport'];

function item_out(array $i, bool $team = false): array {
    return ['id' => (string) $i['id'], 'name' => $i['name'], 'kind' => $i['kind'], 'price' => (int) $i['price'], 'was' => (int) $i['was'] ?: null, 'about' => $i['about'], 'large' => (bool) $i['large'], 'used' => (bool) $i['used'], 'sealed' => (bool) $i['sealed'],
        'photos' => array_map('photo_url', json($i['photos'])), 'pic' => photo_url(first_photo($i)), 'stock' => json($i['stock']), 'status' => $i['status'], 'passed' => (bool) $i['passed'], 'note' => $i['note'] ?: null, 'sent' => (int) $i['sent']];
}
/** What our checks noticed about something. */
function noticed(?string $ai): array { return array_column(json($ai)['problems'] ?? [], 'say'); }
function order_out(array $o): array {
    return ['id' => order_ref($o), 'buyer' => $o['buyer'], 'way' => $o['way'], 'place' => $o['way'] === 'pickup' ? 'Collecting from your shop' : $o['place'], 'phone' => $o['way'] === 'seller' || (self_brought($o) && (int) $o['stage'] < 3) ? phone_text($o['buyer_phone']) : null, 'paid' => (bool) $o['paid'], 'stage' => (int) $o['stage'], 'accepted' => (int) $o['accepted'], 'answerBy' => (int) $o['answer_by'], 'waitDay' => (int) $o['wait_day'], 'waitOk' => (bool) $o['wait_ok'], 'packedAt' => (int) $o['packed'], 'collectedAt' => (int) $o['collected'], 'doneAt' => (int) $o['done'],
        'lines' => array_map(fn ($l) => ['photo' => photo_url($l['photo']), 'item' => (string) $l['item'], 'gets' => (int) ($l['gets'] ?? $l['price'])] + $l, json($o['bits'])),
        'cancelled' => $o['cancelled'] ?: null, 'at' => (int) $o['created'], 'note' => $o['note'] ?: null, 'video' => private_url($o['video']), 'filmBy' => (int) $o['film_by'], 'back' => $o['back'] ?: null, 'report' => $o['report'] ?: null, 'dueAt' => (int) $o['stage'] === 3 ? due_at($o) : 0, 'settledAt' => (int) $o['settled'], 'pay' => (int) $o['pay'], 'self' => self_brought($o), 'trip' => $o['way'] === 'delivery' ? (int) $o['fee'] : 0, 'test' => (bool) $o['test'], 'problem' => $o['problem'] ?: null, 'look' => noticed($o['ai']),
        'driver' => (int) $o['stage'] < 3 ? driver_card($o['driver_id'] ? (int) $o['driver_id'] : null) : null] + score_out($o);
}
function shop_out(array $s): array {
    return ['name' => $s['name'], 'side' => $s['side'], 'kind' => $s['kind'], 'photo' => photo_url($s['photo']), 'area' => $s['area'], 'about' => $s['about'], 'open' => (bool) $s['open'], 'pickup' => (bool) $s['pickup'], 'hours' => hours_out($s)];
}

/** The shop they're working on, and the one they have on the other side. */
function seller_state(): array {
    $all = shops_of((int) me()['id']) ?: fail('Set up your shop first.', 409); $side = side_said();
    $on = array_values(array_filter($all, fn ($s) => !$s['blocked'])) ?: usable($all[0]);
    if ($side !== '' && count($on) > 1 && $on[0]['side'] !== $side) $on = array_reverse($on);
    return ['state' => shop_state($on[0]), 'also' => isset($on[1]) ? shop_state($on[1]) : null];
}
function shop_state(array $s): array {
    $m = me(); $id = $s['id'];
    $start = strtotime('today') * 1000 - 6 * DAY_MS;
    $days = array_fill(0, 7, 0);
    foreach (rows("SELECT bits,done,way,by_seller,fee FROM orders WHERE shop_id=? AND test=0 AND stage=3 AND cancelled='' AND done>=?", [$id, $start]) as $o) $days[min(6, intdiv($o['done'] - $start, DAY_MS))] += shop_gets($o);
    $chats = rows('SELECT * FROM chats WHERE shop_id=? ORDER BY last DESC LIMIT 100', [$id]);
    $words = [];
    if ($chats) foreach (rows('SELECT * FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY chat_id ORDER BY id DESC) n FROM messages WHERE chat_id IN (' . implode(',', array_map(fn ($c) => (int) $c['id'], $chats)) . ')) t WHERE n<=60 ORDER BY id') as $w)
        $words[$w['chat_id']][] = ['me' => (bool) $w['by_shop'], 'text' => $w['words'], 'auto' => (bool) $w['auto'], 'at' => (int) $w['created']];
    $badge = json($s['badge_info']); $items = rows('SELECT * FROM items WHERE shop_id=? AND deleted=0 ORDER BY id DESC', [$id]); $stars = stars()['item']; $on = boosted();
    return [
        'user' => who((int) $m['id'])['user'], 'help' => help_unread((int) $m['id']), 'followers' => (int) val("SELECT COUNT(*) FROM saves WHERE kind='shop' AND thing=?", [$id]), 'shop' => shop_out($s) + ['now' => hours_now($s)],
        'items' => array_map(fn ($i) => item_out($i) + rated($stars[$i['id']] ?? null) + ['boost' => isset($on[$i['id']]) ? array_intersect_key($on[$i['id']], ['power' => 1, 'until' => 1, 'then' => 1]) : null], $items), 'points' => points_out($s, $items),
        'orders' => array_map('order_out', rows('SELECT * FROM orders WHERE shop_id=? AND paid=1 ORDER BY id DESC LIMIT 300', [$id])),
        'chats' => array_map(fn ($c) => ['id' => (string) $c['id'], 'buyer' => $c['buyer'], 'item' => $c['item_id'] ? (string) $c['item_id'] : null, 'order' => $c['order_id'] ? "MM-$c[order_id]" : null, 'unread' => (int) $c['unread'], 'messages' => $words[$c['id']] ?? []], $chats),
        'days' => $days, 'fee' => FEE, 'most' => MOST_DAYS, 'bank' => $s['bank'] ? json($s['bank']) : null,
        'check' => ['stage' => (int) $s['badge'], 'note' => $s['badge_note'], 'address' => $badge['address'] ?? '', 'landmark' => $badge['landmark'] ?? '', 'id' => $badge['id'] ?? '', 'day' => $badge['day'] ?? '', 'time' => $badge['time'] ?? ''],
    ];
}
/** A shop stays on its side, because everything listed belongs to it. Someone who wants to sell on the other side opens one there. */
function shop_sent(string $side, ?array $old): array {
    $kinds = KINDS[$side];
    $s = ['name' => text('name', 24), 'side' => $side, 'kind' => pick('kind', $kinds) ?: $kinds[0], 'area' => text('area', 120), 'about' => text('about', 300, true)];
    check(['name' => mb_strlen($s['name']) < 2 ? 'Enter your shop’s name' : false, 'area' => mb_strlen($s['area']) < 3 ? 'Tell buyers where to find you' : false]);
    return $s + hours_sent($old, $side === 'food');
}
/** Theirs, on whichever side it is. */
function owned(string $what, int $id, string $say): array {
    if (!shops_of((int) me()['id'])) my_shop();
    $x = one("SELECT x.* FROM $what x JOIN shops s ON s.id=x.shop_id WHERE x.id=? AND s.user_id=?", [$id, me()['id']]) ?? fail($say, 404);
    usable(one('SELECT * FROM shops WHERE id=?', [$x['shop_id']]));
    return $x;
}
function my_item(): array { return owned('items', number('id'), 'We can’t find that item. It may have been deleted.'); }
function my_order(): array { $o = owned('orders', (int) preg_replace('/\D/', '', text('id')), 'We can’t find that order.'); return $o['paid'] ? $o : fail('We can’t find that order.', 404); }
function my_chat(): array { return owned('chats', number('id'), 'We can’t find that conversation.'); }
/** Whole numbers for each size, with nothing listed twice. */
function stock_sent(): array {
    $out = [];
    foreach (array_slice(is_array(input()['stock'] ?? null) ? input()['stock'] : [], 0, 20) as $s) {
        $label = mb_substr(trim((string) ($s['label'] ?? '')), 0, 12);
        $out[$label] = ['label' => $label, 'left' => max(0, min(999, (int) ($s['left'] ?? 0)))];
    }
    return array_values($out) ?: [['label' => '', 'left' => 0]];
}

/** Account numbers are hidden, but a phone number isn't. @return array{0: string, 1: bool} the words, and whether something was hidden */
function hide_accounts(string $t): array {
    $hid = false;
    $t = preg_replace_callback('/(?:\d[\s-]?){10,}/', function ($m) use (&$hid) { if (phone($m[0])) return $m[0]; $hid = true; return '•••••••••• '; }, $t);
    return [trim($t), $hid];
}

function seller_routes(): array {
    return [
        'GET seller/state' => fn () => seller_state(),
        'POST seller/shop' => function () {
            $m = me(); $side = pick('side', array_keys(KINDS)) ?: (side_said() ?: 'market'); $old = shop_on($side); $all = shops_of((int) $m['id']);
            // They read the short version of the terms and said yes to it. Opening a shop always asks.
            staying(); if (yes('agree')) q('UPDATE users SET terms=?, terms_at=? WHERE id=?', [TERMS, now(), $m['id']]); elseif ($old) agreed(); else check(['agree' => 'Agree to the terms to open it']);
            $s = shop_sent($side, $old); if (!$old) need_phone();
            if (!$old) {
                // Their money goes to the same bank account from both.
                insert('shops', $s + ['user_id' => $m['id'], 'bank' => $all[0]['bank'] ?? null, 'created' => now()]);
                email($m['email'], "$s[name] is open", "Welcome to Malete Marketplace. " . ($s['side'] === 'food' ? "Your kitchen, $s[name], is ready.\n\nAdd your first dishes" : "Your shop, $s[name], is ready.\n\nAdd your first item") . ", and we’ll tell you when buyers can see " . ($s['side'] === 'food' ? 'them' : 'it') . ".\n\n" . ($s['side'] === 'food' ? 'Add a dish' : 'Add an item') . ' | ' . page_of($s, '/items/new'));
            } else {
                usable($old);
                // A badge belongs to the shop we visited, under the name we saw.
                $lost = $old['badge'] == 3 && $old['name'] !== $s['name'] ? ['badge' => 0, 'badge_note' => 'You changed your shop’s name, so we need to check it again.'] : [];
                update('shops', (int) $old['id'], $s + ['pickup' => (int) yes('pickup')] + $lost);
            }
            return seller_state() + ['who' => who((int) $m['id'])];
        },
        // The picture buyers see. Without one, we draw the shop with its name on the sign.
        'POST seller/photo' => function () {
            $s = my_shop(); $was = text('photo');
            $id = $was === '' ? '' : (own_files([$was], 'photo', 1)[0] ?? fail('That photo didn’t arrive. Try again.'));
            update('shops', (int) $s['id'], ['photo' => $id]);
            return seller_state();
        },
        'POST seller/hours' => function () { $s = my_shop(); update('shops', (int) $s['id'], hours_sent($s, $s['side'] === 'food')); return seller_state(); },
        // Closed whatever the time is, until the seller opens it again.
        'POST seller/open' => function () { update('shops', (int) my_shop()['id'], ['open' => (int) yes('open')]); return seller_state(); },

        // We look at a new item before it's saved. The answer may be a question first, and "sure" says the seller has answered it.
        'POST seller/item' => function () {
            agreed(); $old = number('id') ? my_item() : null; $shop = $old ? one('SELECT * FROM shops WHERE id=?', [$old['shop_id']]) : my_shop();
            if ($old && ($old['deleted'] || $old['status'] === 'refused')) fail('This item can’t be changed any more.');
            // Food is never used, sealed or too big for a bike. A name and a price are enough for it.
            $food = $shop['side'] === 'food';
            $i = ['name' => text('name', 48), 'kind' => pick('kind', KINDS[$shop['side']]), 'about' => text('about', 600, true), 'used' => (int) (!$food && yes('used')), 'sealed' => (int) (!$food && yes('sealed') && !yes('used')), 'large' => (int) (!$food && yes('large')), 'price' => number('price'), 'was' => number('was')];
            $photos = own_files(is_array(input()['photos'] ?? null) ? input()['photos'] : [], 'photo', 6);
            $before = $old ? json($old['photos']) : [];
            check([
                'photos' => !$food && !$photos ? 'Add at least one photo' : false,
                'name' => mb_strlen($i['name']) < 3 ? 'Give it a name buyers would search for' : false,
                'kind' => !$i['kind'] ? ($food ? 'Choose where buyers will find it' : 'Choose what kind of item it is') : false,
                'about' => !$food && mb_strlen($i['about']) < 10 ? 'Say a little more about it' : false,
                'used' => !$food && !is_bool(input()['used'] ?? null) ? 'Say if it’s new or used' : false,
                'price' => $i['price'] < 50 ? 'Set a price' : false,
                'was' => $i['was'] && $i['was'] <= $i['price'] ? 'The old price has to be higher than the price now' : false,
            ]);
            $same = $old && $old['passed'] && in_array($old['status'], ['live', 'hidden'], true) && $before === $photos && $i['large'] >= $old['large'];
            foreach (['name', 'kind', 'about', 'used', 'sealed'] as $k) $same = $same && (string) $old[$k] === (string) $i[$k];
            $row = $i + ['photos' => json_encode($photos), 'stock' => json_encode(stock_sent(), JSON_UNESCAPED_UNICODE)];
            if (!$same) {
                $look = look_at_item((int) $shop['id'], $i, $photos, $food, $old);
                $big = $look['size'] === 'too_big' && !$i['large']; $said = array_column($look['problems'], 'say');
                if ($big && !yes('sureSize')) return ['ask' => ['about' => 'large', 'list' => []]];
                if ($said && !yes('sure')) return ['ask' => ['about' => 'problems', 'list' => $said]];
                if ($big) array_unshift($look['problems'], ['kind' => 'size', 'say' => 'It sounds too big for a bike, but the seller says a bike can carry it.']);
                $row += ['status' => 'checking', 'passed' => 0, 'note' => '', 'sent' => now(), 'ai' => json_encode($look, JSON_UNESCAPED_UNICODE)];
            }
            if ($old) { if (!$same) boost_waited($old); update('items', (int) $old['id'], $row); }
            else { limit('items' . $shop['id'], $food ? 120 : 60, 1440, 'You’ve added a lot today. Come back tomorrow for more.'); insert('items', $row + ['shop_id' => $shop['id'], 'created' => now()]); }
            // A kitchen sends its whole menu at once, and the team hears about that once.
            if (!$same && $food) { if ((int) val('SELECT COUNT(*) FROM items WHERE shop_id=? AND status=\'checking\' AND deleted=0 AND sent>?', [$shop['id'], now() - 600000]) === 1) tell_team("$shop[name] sent food to be checked."); }
            elseif (!$same) tell_team("$shop[name] sent $i[name] to be checked." . ($look['problems'] ? ' Our check noticed something about it.' : ''));
            return ['how' => $same ? 'saved' : 'checking'] + seller_state();
        },
        'POST seller/item/show' => function () {
            $i = my_item();
            if (!$i['passed'] || !in_array($i['status'], ['live', 'hidden'], true)) fail('We need to check this item first.');
            update('items', (int) $i['id'], ['status' => yes('show') ? 'live' : 'hidden']);
            return seller_state();
        },
        'POST seller/item/stock' => function () { update('items', (int) my_item()['id'], ['stock' => json_encode(stock_sent(), JSON_UNESCAPED_UNICODE)]); return seller_state(); },
        'POST seller/item/remove' => function () { update('items', (int) my_item()['id'], ['deleted' => (int) !yes('undo')]); return seller_state(); },

        // The seller records the item in the app, and sees how well it matches the listing. They can record it again as often as they like before they accept.
        'POST seller/order/film' => function () {
            agreed(); $o = my_order();
            if (side_of($o) === 'food') fail('Food doesn’t need a video.');
            film_order($o, own_files([text('video')], 'video', 1)[0] ?? '', frames_sent());
            return seller_state();
        },
        // The score of the video, when it had to wait for its turn.
        'POST seller/order/score' => function () { score_video(my_order()); return seller_state(); },
        // The seller's answer to a new order: yes, or the day they'll have it.
        'POST seller/order/accept' => function () { agreed(); accept_order(my_order(), yes('self')); return seller_state(); },
        // The seller takes it to the buyer. Until they leave, they can still ask for a biker.
        'POST seller/order/bring' => function () { agreed(); bring_it(my_order()); return seller_state(); },
        'POST seller/order/biker' => function () { send_biker(my_order()); return seller_state(); },
        'POST seller/order/leave' => function () { set_off(my_order()); return seller_state(); },
        'POST seller/order/days' => function () { agreed(); have_it_in(my_order(), number('days')); return seller_state(); },
        // Food that the buyer comes for.
        'POST seller/order/ready' => function () {
            $o = my_order();
            if (side_of($o) !== 'food' || $o['way'] === 'delivery' || !$o['accepted'] || !q("UPDATE orders SET stage=2, packed=? WHERE id=? AND stage=0 AND cancelled=''", [now(), $o['id']])->rowCount()) fail(MOVED, 409);
            tell_buyer($o, 'Your food is ready', shop_name($o) . ' has it ready to collect. Show them your code when you get there.', 'door');
            return seller_state();
        },
        // A buyer didn't take it, and the biker has brought it back.
        'POST seller/order/returned' => function () {
            $o = my_order();
            if ($o['back'] === '' || $o['cancelled'] || (int) $o['stage'] !== 2) fail('This order has already moved on. Open it again to see where it is.');
            order_returned($o);
            return seller_state();
        },
        // The buyer checks the item first, then gives their code. They come to the shop, or the seller takes a large item to them.
        'POST seller/order/hand' => function () {
            $o = my_order();
            limit("hand$o[id]", 8, 60, 'Too many wrong codes. Call the Malete team before you hand anything over.');
            if ($o['cancelled'] || ($o['way'] === 'delivery' && !self_brought($o)) || (int) $o['stage'] !== 2) fail('This order has already moved on. Open it again to see where it is.');
            $code = preg_replace('/\D/', '', text('code'));
            check(['code' => $code === '' ? 'Ask the buyer for their 4-digit code' : (!hash_equals($o['code'], $code) ? 'That’s not the code for this order. Ask the buyer to check it.' : false)]);
            finish_order((int) $o['id']);
            clear_limit("hand$o[id]");
            return seller_state();
        },
        // Without a biker, it's the seller who says that the buyer didn't take it.
        'POST seller/order/untaken' => function () {
            $o = my_order();
            $why = pick('why', [...DOOR, self_brought($o) ? 'Nobody answered' : NEVER_CAME, ...($o['way'] === 'seller' ? [NO_DEAL] : [])]) ?: fail('Choose why they didn’t take it.');
            if ($o['cancelled'] || ($o['way'] === 'delivery' && !self_brought($o)) || (int) $o['stage'] !== 2) fail('This order has already moved on. Open it again to see where it is.');
            cancel_order($o, NOT_TAKEN[$why], $why !== 'It’s damaged');
            if (!$o['test']) tell_team(order_ref($o) . ' ended without the buyer taking it. ' . NOT_TAKEN[$why]);
            return seller_state();
        },
        'POST seller/order/cancel' => function () {
            $o = my_order();
            $why = pick('why', ['It’s sold out', 'It’s damaged', 'The shop is closed', 'We can’t make it now', ...($o['way'] === 'seller' ? [NO_DEAL] : [])]) ?: fail('Choose why you can’t fill it.');
            if ($o['cancelled'] || $o['stage'] > 1) fail('It’s too late to cancel this order.');
            if ($o['driver_id']) {
                $d = one('SELECT u.id,u.email FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [$o['driver_id']]);
                alert((int) $d['id'], 'Delivery cancelled', 'The shop cancelled ' . order_ref($o) . '. You don’t need to go.', '/drive', 'problem', (int) $o['id']);
                email($d['email'], 'Delivery cancelled', 'The shop cancelled ' . order_ref($o) . '. You don’t need to go.');
            }
            cancel_order($o, NOT_TAKEN[$why === NO_DEAL ? $why : ''] ?? 'The shop cancelled this order: ' . mb_strtolower(mb_substr($why, 0, 1)) . mb_substr($why, 1) . '.');
            if ($why === 'It’s sold out' && !$o['test']) foreach (json($o['bits']) as $l) {
                $i = one('SELECT id,stock FROM items WHERE id=?', [$l['item']]);
                if ($i) update('items', (int) $i['id'], ['stock' => json_encode(array_map(fn ($s) => $s['label'] === $l['label'] ? ['left' => 0] + $s : $s, json($i['stock'])))]);
            }
            return seller_state();
        },

        'POST seller/chat/start' => function () {
            return ['chat' => (string) chat_of(my_order())] + seller_state();
        },
        'POST seller/chat/send' => function () {
            $c = my_chat();
            limit('chat' . $c['shop_id'], 120, 10);
            $t = text('text', 1000, true);
            if ($t === '') fail('Write a message first.');
            [$t, $hid] = hide_accounts($t);
            insert('messages', ['chat_id' => $c['id'], 'by_shop' => 1, 'words' => $t, 'created' => now()]);
            q('UPDATE chats SET last=?, unread=0, buyer_unread=buyer_unread+1 WHERE id=?', [now(), $c['id']]);
            if ($c['buyer_id']) alert((int) $c['buyer_id'], shop_name($c), $t, "/chat/$c[id]", 'message');
            return ['hid' => $hid] + seller_state();
        },
        'POST seller/chat/read' => function () { q('UPDATE chats SET unread=0 WHERE id=?', [my_chat()['id']]); return seller_state(); },

        'POST seller/badge' => function () {
            $s = my_shop();
            if ($s['badge'] > 0) fail('We already have your request.');
            $b = ['id' => pick('id', IDS), 'address' => text('address', 200), 'landmark' => text('landmark', 120), 'day' => text('day', 40), 'time' => pick('time', ['Morning', 'Afternoon'])];
            foreach (['front', 'inside', 'paper', 'cac'] as $k) $b['files'][$k] = own_files([text($k)], 'private', 1)[0] ?? '';
            check(['front' => !$b['files']['front'] ? 'Add a photo of the front' : false, 'inside' => !$b['files']['inside'] ? 'Add a photo of the inside' : false, 'idKind' => !$b['id'] ? 'Choose the ID you’re sending' : false,
                'paper' => !$b['files']['paper'] ? 'Add a photo of your ID' : false, 'address' => mb_strlen($b['address']) < 6 ? 'Enter the full address' : false, 'day' => $b['day'] === '' ? 'Choose a day' : false, 'time' => !$b['time'] ? 'Choose a time' : false]);
            update('shops', (int) $s['id'], ['badge' => 1, 'badge_note' => '', 'badge_info' => json_encode($b, JSON_UNESCAPED_UNICODE)]);
            tell_team("$s[name] asked for the verified badge.");
            return seller_state();
        },
        'POST seller/badge/withdraw' => function () { q('UPDATE shops SET badge=0 WHERE id=? AND badge<3', [my_shop()['id']]); return seller_state(); },
    ];
}
