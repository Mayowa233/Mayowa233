<?php
declare(strict_types=1);
defined('MALETE') or exit;

const TIMES = ['5 am', '6 am', '7 am', '8 am', '9 am', '10 am', '11 am', '12 pm', '1 pm', '2 pm', '3 pm', '4 pm', '5 pm', '6 pm', '7 pm', '8 pm', '9 pm', '10 pm', '11 pm'];
const IDS = ['National ID (NIN)', 'Voter’s card', 'Driver’s licence', 'International passport'];

function item_out(array $i, bool $team = false): array {
    return ['id' => (string) $i['id'], 'name' => $i['name'], 'kind' => $i['kind'], 'price' => (int) $i['price'], 'was' => (int) $i['was'] ?: null, 'about' => $i['about'], 'large' => (bool) $i['large'], 'used' => (bool) $i['used'], 'sealed' => (bool) $i['sealed'],
        'photos' => array_map('photo_url', json($i['photos'])), 'stock' => json($i['stock']), 'status' => $i['status'], 'passed' => (bool) $i['passed'], 'note' => $i['note'] ?: null, 'sent' => (int) $i['sent']];
}
/** What the AI said about something, if it said anything. */
function noticed(?string $ai): array { return array_column(json($ai)['problems'] ?? [], 'say'); }
function order_out(array $o): array {
    return ['id' => order_ref($o), 'buyer' => $o['buyer'], 'way' => $o['way'], 'place' => $o['way'] === 'pickup' ? 'Collecting from your shop' : $o['place'], 'phone' => $o['way'] === 'seller' ? phone_text($o['buyer_phone']) : null, 'paid' => (bool) $o['paid'], 'stage' => (int) $o['stage'], 'accepted' => (int) $o['accepted'], 'answerBy' => (int) $o['answer_by'], 'waitDay' => (int) $o['wait_day'], 'waitOk' => (bool) $o['wait_ok'], 'packedAt' => (int) $o['packed'], 'collectedAt' => (int) $o['collected'], 'doneAt' => (int) $o['done'],
        'lines' => array_map(fn ($l) => ['photo' => photo_url($l['photo']), 'item' => (string) $l['item'], 'gets' => (int) ($l['gets'] ?? $l['price'])] + $l, json($o['bits'])),
        'cancelled' => $o['cancelled'] ?: null, 'at' => (int) $o['created'], 'note' => $o['note'] ?: null, 'video' => private_url($o['video']), 'filmBy' => (int) $o['film_by'], 'back' => $o['back'] ?: null, 'report' => $o['report'] ?: null, 'dueAt' => (int) $o['stage'] === 3 ? due_at($o) : 0, 'settledAt' => (int) $o['settled'], 'pay' => (int) $o['pay'], 'test' => (bool) $o['test'], 'problem' => $o['problem'] ?: null,
        'driver' => (int) $o['stage'] < 3 ? driver_card($o['driver_id'] ? (int) $o['driver_id'] : null) : null];
}
function shop_out(array $s): array {
    return ['name' => $s['name'], 'side' => $s['side'], 'kind' => $s['kind'], 'photo' => photo_url($s['photo']), 'area' => $s['area'], 'about' => $s['about'], 'open' => (bool) $s['open'], 'pickup' => (bool) $s['pickup'], 'hours' => ['days' => $s['days'], 'opens' => $s['opens'], 'closes' => $s['closes']]];
}

function seller_state(): array {
    $m = me(); $s = my_shop(); $id = $s['id'];
    $start = strtotime('today') * 1000 - 6 * DAY_MS;
    $days = array_fill(0, 7, 0);
    foreach (rows("SELECT bits,done FROM orders WHERE shop_id=? AND test=0 AND stage=3 AND cancelled='' AND done>=?", [$id, $start]) as $o) $days[min(6, intdiv($o['done'] - $start, DAY_MS))] += order_gets($o);
    $chats = rows('SELECT * FROM chats WHERE shop_id=? ORDER BY last DESC LIMIT 100', [$id]);
    $words = [];
    if ($chats) foreach (rows('SELECT * FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY chat_id ORDER BY id DESC) n FROM messages WHERE chat_id IN (' . implode(',', array_map(fn ($c) => (int) $c['id'], $chats)) . ')) t WHERE n<=60 ORDER BY id') as $w)
        $words[$w['chat_id']][] = ['me' => (bool) $w['by_shop'], 'text' => $w['words'], 'auto' => (bool) $w['auto'], 'at' => (int) $w['created']];
    $badge = json($s['badge_info']);
    return ['state' => [
        'user' => who((int) $m['id'])['user'], 'shop' => shop_out($s),
        'items' => array_map('item_out', rows('SELECT * FROM items WHERE shop_id=? AND deleted=0 ORDER BY id DESC', [$id])),
        'orders' => array_map('order_out', rows('SELECT * FROM orders WHERE shop_id=? AND paid=1 ORDER BY id DESC LIMIT 300', [$id])),
        'chats' => array_map(fn ($c) => ['id' => (string) $c['id'], 'buyer' => $c['buyer'], 'item' => $c['item_id'] ? (string) $c['item_id'] : null, 'order' => $c['order_id'] ? "MM-$c[order_id]" : null, 'unread' => (int) $c['unread'], 'messages' => $words[$c['id']] ?? []], $chats),
        'days' => $days, 'fee' => FEE, 'most' => MOST_DAYS, 'ai' => ai_on(), 'bank' => $s['bank'] ? json($s['bank']) : null,
        'check' => ['stage' => (int) $s['badge'], 'note' => $s['badge_note'], 'address' => $badge['address'] ?? '', 'landmark' => $badge['landmark'] ?? '', 'id' => $badge['id'] ?? '', 'day' => $badge['day'] ?? '', 'time' => $badge['time'] ?? ''],
    ]];
}
/** The side is chosen once, because everything listed belongs to it. It can still change while there's nothing listed. */
function shop_sent(?array $old): array {
    $side = !$old || !val('SELECT COUNT(*) FROM items WHERE shop_id=? AND deleted=0', [$old['id']]) ? (pick('side', array_keys(KINDS)) ?: ($old['side'] ?? 'market')) : $old['side'];
    $kinds = KINDS[$side];
    $h = ['days' => pick('days', ['Every day', 'Monday to Saturday', 'Monday to Friday']) ?: 'Monday to Saturday', 'opens' => pick('opens', TIMES) ?: '9 am', 'closes' => pick('closes', TIMES) ?: '6 pm'];
    $s = ['name' => text('name', 24), 'side' => $side, 'kind' => pick('kind', $kinds) ?: $kinds[0], 'area' => text('area', 120), 'about' => text('about', 300, true)] + $h;
    check(['name' => mb_strlen($s['name']) < 2 ? 'Enter your shop’s name' : false, 'area' => mb_strlen($s['area']) < 3 ? 'Tell buyers where to find you' : false,
        'hours' => array_search($h['closes'], TIMES, true) <= array_search($h['opens'], TIMES, true) ? 'Closing time has to be after opening time' : false]);
    return $s;
}
function my_item(): array { return one('SELECT * FROM items WHERE id=? AND shop_id=?', [number('id'), my_shop()['id']]) ?? fail('We can’t find that item. It may have been deleted.', 404); }
function my_order(): array { return one('SELECT * FROM orders WHERE id=? AND shop_id=? AND paid=1', [(int) preg_replace('/\D/', '', text('id')), my_shop()['id']]) ?? fail('We can’t find that order.', 404); }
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
            agreed(); $m = me(); $old = one('SELECT * FROM shops WHERE user_id=?', [$m['id']]); $s = shop_sent($old); if (!$old) need_phone();
            if (!$old) {
                insert('shops', $s + ['user_id' => $m['id'], 'created' => now()]);
                email($m['email'], "$s[name] is open", "Welcome to Malete Marketplace. " . ($s['side'] === 'food' ? "Your kitchen, $s[name], is ready.\n\nAdd your first dish next" : "Your shop, $s[name], is ready.\n\nAdd your first item next") . ": a photo, a price and a few words. We check it, and we’ll email you when buyers can see it.\n\n" . ($s['side'] === 'food' ? 'Add a dish' : 'Add an item') . ' | /items/new');
            } else {
                my_shop();
                // A badge belongs to the shop we visited, under the name we saw.
                $lost = $old['badge'] == 3 && $old['name'] !== $s['name'] ? ['badge' => 0, 'badge_note' => 'You changed your shop’s name, so we need to check it again.'] : [];
                update('shops', (int) $old['id'], $s + ['pickup' => (int) yes('pickup')] + $lost);
            }
            return seller_state();
        },
        // The picture buyers see. Without one, we draw the shop with its name on the sign.
        'POST seller/photo' => function () {
            $s = my_shop(); $was = text('photo');
            $id = $was === '' ? '' : (own_files([$was], 'photo', 1)[0] ?? fail('That photo didn’t arrive. Try again.'));
            update('shops', (int) $s['id'], ['photo' => $id]);
            return seller_state();
        },
        'POST seller/open' => function () { update('shops', (int) my_shop()['id'], ['open' => (int) yes('open')]); return seller_state(); },

        // Claude looks at a new item before it's saved. The answer may be a question first, and "sure" says the seller has answered it.
        'POST seller/item' => function () {
            agreed(); $shop = my_shop();
            $old = number('id') ? my_item() : null;
            if ($old && ($old['deleted'] || $old['status'] === 'refused')) fail('This item can’t be changed any more.');
            // Food is never used, sealed or too big for a bike.
            $food = $shop['side'] === 'food';
            $i = ['name' => text('name', 48), 'kind' => pick('kind', KINDS[$shop['side']]), 'about' => text('about', 600, true), 'used' => (int) (!$food && yes('used')), 'sealed' => (int) (!$food && yes('sealed') && !yes('used')), 'large' => (int) (!$food && yes('large')), 'price' => number('price'), 'was' => number('was')];
            $photos = own_files(is_array(input()['photos'] ?? null) ? input()['photos'] : [], 'photo', 6);
            $before = $old ? json($old['photos']) : [];
            check([
                'photos' => !$photos ? 'Add at least one photo' : false,
                'name' => mb_strlen($i['name']) < 3 ? 'Give it a name buyers would search for' : false,
                'kind' => !$i['kind'] ? ($food ? 'Choose where buyers will find it' : 'Choose what kind of item it is') : false,
                'about' => mb_strlen($i['about']) < 10 ? 'Say a little more about it' : false,
                'used' => !$food && !is_bool(input()['used'] ?? null) ? 'Say if it’s new or used' : false,
                'price' => $i['price'] < 50 ? 'Set a price' : false,
                'was' => $i['was'] && $i['was'] <= $i['price'] ? 'The old price has to be higher than the price now' : false,
            ]);
            $same = $old && $old['passed'] && in_array($old['status'], ['live', 'hidden'], true) && $before === $photos && $i['large'] >= $old['large'];
            foreach (['name', 'kind', 'about', 'used', 'sealed'] as $k) $same = $same && (string) $old[$k] === (string) $i[$k];
            $row = $i + ['photos' => json_encode($photos), 'stock' => json_encode(stock_sent(), JSON_UNESCAPED_UNICODE)];
            if (!$same) {
                $look = look_at_item((int) $shop['id'], $i, $photos, $food);
                $fits = $look['size'] === ($i['large'] ? 'fits' : 'too_big'); $said = array_column($look['problems'], 'say');
                if ($fits && !yes('sureSize')) return ['ask' => ['about' => $i['large'] ? 'small' : 'large', 'ai' => $look['ai'], 'say' => $look['why'], 'list' => []]];
                if ($said && !yes('sure')) return ['ask' => ['about' => 'problems', 'ai' => true, 'say' => '', 'list' => $said]];
                if ($fits) array_unshift($look['problems'], ['kind' => 'size', 'say' => $i['large'] ? 'It looks small enough for a bike, but the seller says it’s too big.' : 'It looks too big for a bike, but the seller says a bike can carry it.']);
                $row += ['status' => 'checking', 'passed' => 0, 'note' => '', 'sent' => now(), 'ai' => json_encode($look, JSON_UNESCAPED_UNICODE)];
            }
            if ($old) update('items', (int) $old['id'], $row);
            else { limit('items' . $shop['id'], 60, 1440, 'You’ve added a lot today. Come back tomorrow for more.'); insert('items', $row + ['shop_id' => $shop['id'], 'created' => now()]); }
            if (!$same) tell_team("$shop[name] sent $i[name] to be checked." . ($look['problems'] ? ' Our check noticed something about it.' : ''));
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

        // Filming says it's ready, and calls the bikers. It's done in the app, and only for marketplace items. Claude compares the video with the listing first, and "sure" sends it anyway.
        'POST seller/order/film' => function () {
            $o = my_order();
            if (side_of($o) === 'food') fail('Food doesn’t need a video.');
            if (!$o['accepted']) { accept_order($o); $o = my_order(); }
            $video = own_files([text('video')], 'video', 1)[0] ?? '';
            check(['video' => $video === '' ? 'Record the item first' : ((int) val('SELECT created FROM files WHERE id=?', [$video]) < (int) $o['accepted'] - 60000 || val('SELECT id FROM orders WHERE video=?', [$video]) ? 'Film this item now. An older video can’t be used.' : false)]);
            $look = $o['stage'] || $o['cancelled'] ? null : look_at_video($o, $video, frames_sent());
            $said = array_column($look['problems'] ?? [], 'say');
            if ($said && !yes('sure')) return ['ask' => $said];
            $way = $o['way'] === 'delivery' ? 1 : 2;
            $pay = $o['way'] === 'delivery' ? (int) setting('driver_pay', '0') : 0;
            if (!q("UPDATE orders SET stage=?, video=?, packed=?, pay=?, ai=?, problem='' WHERE id=? AND stage=0 AND paid=1 AND cancelled=''", [$way, $video, now(), $pay, $look ? json_encode($look, JSON_UNESCAPED_UNICODE) : null, $o['id']])->rowCount()) fail('This order has already moved on. Open it again to see where it is.');
            if ($said) tell_team('The video for ' . order_ref($o) . ' may not match what was bought, and the seller sent it anyway. ' . implode(' ', $said), true);
            if ($way === 1) call_drivers(one('SELECT * FROM orders WHERE id=?', [$o['id']]));
            else tell_buyer($o, 'Your order is ready', shop_name($o) . ($o['way'] === 'pickup' ? ' has it ready to collect. Check it before you give them your code.' : ' has it ready. Agree with them in your chat on how you’ll get it.'), 'order');
            return seller_state();
        },
        // The seller's answer to a new order: yes, or the day they'll have it.
        'POST seller/order/accept' => function () { agreed(); accept_order(my_order()); return seller_state(); },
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
            if ($o['cancelled'] || $o['way'] === 'delivery' || (int) $o['stage'] !== 2) fail('This order has already moved on. Open it again to see where it is.');
            $code = preg_replace('/\D/', '', text('code'));
            check(['code' => $code === '' ? 'Ask the buyer for their 4-digit code' : (!hash_equals($o['code'], $code) ? 'That’s not the code for this order. Ask the buyer to open it in the app.' : false)]);
            finish_order((int) $o['id']);
            clear_limit("hand$o[id]");
            return seller_state();
        },
        // Without a biker, it's the seller who says that the buyer didn't take it.
        'POST seller/order/untaken' => function () {
            $o = my_order();
            $why = pick('why', [...DOOR, NEVER_CAME, ...($o['way'] === 'seller' ? [NO_DEAL] : [])]) ?: fail('Choose why they didn’t take it.');
            if ($o['cancelled'] || $o['way'] === 'delivery' || (int) $o['stage'] !== 2) fail('This order has already moved on. Open it again to see where it is.');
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
            $c = one('SELECT * FROM chats WHERE id=? AND shop_id=?', [number('id'), my_shop()['id']]) ?? fail('We can’t find that conversation.', 404);
            limit('chat' . $c['shop_id'], 120, 10);
            $t = text('text', 1000, true);
            if ($t === '') fail('Write a message first.');
            [$t, $hid] = hide_accounts($t);
            insert('messages', ['chat_id' => $c['id'], 'by_shop' => 1, 'words' => $t, 'created' => now()]);
            q('UPDATE chats SET last=?, unread=0, buyer_unread=buyer_unread+1 WHERE id=?', [now(), $c['id']]);
            if ($c['buyer_id']) alert((int) $c['buyer_id'], shop_name($c), $t, "/chat/$c[id]", 'message');
            return ['hid' => $hid] + seller_state();
        },
        'POST seller/chat/read' => function () { q('UPDATE chats SET unread=0 WHERE id=? AND shop_id=?', [number('id'), my_shop()['id']]); return seller_state(); },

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
