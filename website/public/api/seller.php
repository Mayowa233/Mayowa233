<?php
declare(strict_types=1);
defined('MALETE') or exit;

const TIMES = ['7 am', '8 am', '9 am', '10 am', '11 am', '12 pm', '1 pm', '2 pm', '3 pm', '4 pm', '5 pm', '6 pm', '7 pm', '8 pm', '9 pm', '10 pm'];
const IDS = ['National ID (NIN)', 'Voter’s card', 'Driver’s licence', 'International passport'];

/** The code a seller writes on paper for the video. It proves the video was made for us, just now. */
function video_code(): array {
    $code = code4(); $until = now() + 2 * DAY_MS;
    return ['code' => $code, 'proof' => $until . '.' . hash_hmac('sha256', me()['id'] . "|$code|$until", config('secret'))];
}
function video_code_ok(string $code, string $proof): bool {
    [$until, $mac] = explode('.', $proof . '.');
    return (int) $until > now() && hash_equals(hash_hmac('sha256', me()['id'] . "|$code|$until", config('secret')), $mac);
}

function item_out(array $i, bool $team = false): array {
    return ['id' => (string) $i['id'], 'name' => $i['name'], 'kind' => $i['kind'], 'price' => (int) $i['price'], 'was' => (int) $i['was'] ?: null, 'about' => $i['about'], 'used' => (bool) $i['used'], 'sealed' => (bool) $i['sealed'],
        'photos' => array_map('photo_url', json($i['photos'])), 'video' => private_url($i['video']), 'videoCode' => $i['video_code'], 'stock' => json($i['stock']), 'status' => $i['status'], 'passed' => (bool) $i['passed'], 'note' => $i['note'] ?: null, 'sent' => (int) $i['sent']];
}
function order_out(array $o): array {
    return ['id' => order_ref($o), 'buyer' => $o['buyer'], 'way' => $o['way'], 'place' => $o['way'] === 'pickup' ? 'Collecting from your shop' : $o['place'], 'paid' => (bool) $o['paid'], 'stage' => (int) $o['stage'],
        'lines' => array_map(fn ($l) => ['photo' => photo_url($l['photo']), 'item' => (string) $l['item']] + $l, json($o['bits'])),
        'cancelled' => $o['cancelled'] ?: null, 'at' => (int) $o['created'], 'note' => $o['note'] ?: null, 'photo' => photo_url($o['photo']), 'test' => (bool) $o['test'], 'problem' => $o['problem'] ?: null,
        'driver' => (int) $o['stage'] < 3 ? driver_card($o['driver_id'] ? (int) $o['driver_id'] : null) : null];
}
function shop_out(array $s): array {
    return ['name' => $s['name'], 'kind' => $s['kind'], 'area' => $s['area'], 'about' => $s['about'], 'open' => (bool) $s['open'], 'pickup' => (bool) $s['pickup'], 'hours' => ['days' => $s['days'], 'opens' => $s['opens'], 'closes' => $s['closes']]];
}

function seller_state(): array {
    $m = me(); $s = my_shop(); $id = $s['id'];
    $start = strtotime('today') * 1000 - 6 * DAY_MS;
    $days = array_fill(0, 7, 0);
    foreach (rows("SELECT bits,done FROM orders WHERE shop_id=? AND test=0 AND stage=3 AND cancelled='' AND done>=?", [$id, $start]) as $o) $days[min(6, intdiv($o['done'] - $start, DAY_MS))] += order_total($o);
    $chats = rows('SELECT * FROM chats WHERE shop_id=? ORDER BY last DESC LIMIT 100', [$id]);
    $words = [];
    if ($chats) foreach (rows('SELECT * FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY chat_id ORDER BY id DESC) n FROM messages WHERE chat_id IN (' . implode(',', array_map(fn ($c) => (int) $c['id'], $chats)) . ')) t WHERE n<=60 ORDER BY id') as $w)
        $words[$w['chat_id']][] = ['me' => (bool) $w['by_shop'], 'text' => $w['words'], 'at' => (int) $w['created']];
    $badge = json($s['badge_info']);
    return ['state' => [
        'user' => who((int) $m['id'])['user'], 'shop' => shop_out($s),
        'items' => array_map('item_out', rows('SELECT * FROM items WHERE shop_id=? AND deleted=0 ORDER BY id DESC', [$id])),
        'orders' => array_map('order_out', rows('SELECT * FROM orders WHERE shop_id=? ORDER BY id DESC LIMIT 300', [$id])),
        'chats' => array_map(fn ($c) => ['id' => (string) $c['id'], 'buyer' => $c['buyer'], 'item' => $c['item_id'] ? (string) $c['item_id'] : null, 'order' => $c['order_id'] ? "MM-$c[order_id]" : null, 'unread' => (int) $c['unread'], 'messages' => $words[$c['id']] ?? []], $chats),
        'days' => $days, 'bank' => $s['bank'] ? json($s['bank']) : null,
        'check' => ['stage' => (int) $s['badge'], 'note' => $s['badge_note'], 'address' => $badge['address'] ?? '', 'landmark' => $badge['landmark'] ?? '', 'id' => $badge['id'] ?? '', 'day' => $badge['day'] ?? '', 'time' => $badge['time'] ?? ''],
    ]];
}
function shop_sent(): array {
    $h = ['days' => pick('days', ['Every day', 'Monday to Saturday', 'Monday to Friday']) ?: 'Monday to Saturday', 'opens' => pick('opens', TIMES) ?: '9 am', 'closes' => pick('closes', TIMES) ?: '6 pm'];
    $s = ['name' => text('name', 24), 'kind' => pick('kind', KINDS) ?: 'Clothes', 'area' => text('area', 120), 'about' => text('about', 300, true)] + $h;
    check(['name' => mb_strlen($s['name']) < 2 ? 'Enter your shop’s name' : false, 'area' => mb_strlen($s['area']) < 3 ? 'Tell buyers where to find you' : false,
        'hours' => array_search($h['closes'], TIMES, true) <= array_search($h['opens'], TIMES, true) ? 'Closing time has to be after opening time' : false]);
    return $s;
}
function my_item(): array { return one('SELECT * FROM items WHERE id=? AND shop_id=?', [number('id'), my_shop()['id']]) ?? fail('We can’t find that item. It may have been deleted.', 404); }
function my_order(): array { return one('SELECT * FROM orders WHERE id=? AND shop_id=?', [(int) preg_replace('/\D/', '', text('id')), my_shop()['id']]) ?? fail('We can’t find that order.', 404); }
/** Whole numbers for each size, with nothing listed twice. */
function stock_sent(): array {
    $out = [];
    foreach (array_slice(is_array(input()['stock'] ?? null) ? input()['stock'] : [], 0, 20) as $s) {
        $label = mb_substr(trim((string) ($s['label'] ?? '')), 0, 12);
        $out[$label] = ['label' => $label, 'left' => max(0, min(999, (int) ($s['left'] ?? 0)))];
    }
    return array_values($out) ?: [['label' => '', 'left' => 0]];
}

function seller_routes(): array {
    return [
        'GET seller/state' => fn () => seller_state(),
        'POST seller/shop' => function () {
            $m = me(); $s = shop_sent(); $old = one('SELECT * FROM shops WHERE user_id=?', [$m['id']]);
            if (!$old) {
                insert('shops', $s + ['user_id' => $m['id'], 'created' => now()]);
                email($m['email'], "$s[name] is open", "Welcome to Malete Marketplace. Your shop, $s[name], is ready.\n\nAdd your first item next: a few photos, a price and a short video. We check it, and we’ll email you when buyers can see it.\n\nAdd an item | /items/new");
            } else {
                my_shop();
                // A badge belongs to the shop we visited, under the name we saw.
                $lost = $old['badge'] == 3 && $old['name'] !== $s['name'] ? ['badge' => 0, 'badge_note' => 'You changed your shop’s name, so we need to check it again.'] : [];
                update('shops', (int) $old['id'], $s + ['pickup' => (int) yes('pickup')] + $lost);
            }
            return seller_state();
        },
        'POST seller/open' => function () { update('shops', (int) my_shop()['id'], ['open' => (int) yes('open')]); return seller_state(); },

        'GET seller/video-code' => fn () => video_code(),
        'POST seller/item' => function () {
            $shop = my_shop();
            $old = number('id') ? my_item() : null;
            if ($old && ($old['deleted'] || $old['status'] === 'refused')) fail('This item can’t be changed any more.');
            $i = ['name' => text('name', 48), 'kind' => pick('kind', KINDS), 'about' => text('about', 600, true), 'used' => (int) yes('used'), 'sealed' => (int) (yes('sealed') && !yes('used')), 'price' => number('price'), 'was' => number('was')];
            $photos = own_files(is_array(input()['photos'] ?? null) ? input()['photos'] : [], 'photo', 6);
            $video = own_files([text('video')], 'video', 1)[0] ?? '';
            $fresh = !$old || $video !== $old['video'];
            $before = $old ? json($old['photos']) : [];
            check([
                'photos' => !$photos ? 'Add at least one photo' : false,
                'name' => mb_strlen($i['name']) < 3 ? 'Give it a name buyers would search for' : false,
                'kind' => !$i['kind'] ? 'Choose what kind of item it is' : false,
                'about' => mb_strlen($i['about']) < 20 ? 'Say a little more, like what it’s made of and how it fits' : false,
                'price' => $i['price'] < 50 ? 'Set a price' : false,
                'was' => $i['was'] && $i['was'] <= $i['price'] ? 'The old price has to be higher than the price now' : false,
                'video' => $video === '' ? 'Add a video of the item' : ($fresh && !video_code_ok(text('videoCode'), text('videoProof', 200)) ? 'This code has run out. Record the video again with the new one.'
                    : (!$fresh && $old['passed'] && array_diff($photos, $before) ? 'You added new photos, so we need a new video that matches them.' : false)),
            ]);
            $same = $old && $old['passed'] && in_array($old['status'], ['live', 'hidden'], true) && !$fresh && $before === $photos;
            foreach (['name', 'kind', 'about', 'used', 'sealed'] as $k) $same = $same && (string) $old[$k] === (string) $i[$k];
            $row = $i + ['photos' => json_encode($photos), 'video' => $video, 'stock' => json_encode(stock_sent(), JSON_UNESCAPED_UNICODE)];
            if ($fresh) $row['video_code'] = text('videoCode', 4);
            if (!$same) $row += ['status' => 'checking', 'passed' => 0, 'note' => '', 'sent' => now()];
            if ($old) update('items', (int) $old['id'], $row);
            else { limit('items' . $shop['id'], 60, 1440, 'You’ve added a lot today. Come back tomorrow for more.'); insert('items', $row + ['shop_id' => $shop['id'], 'created' => now()]); }
            if (!$same) tell_team("$shop[name] sent $i[name] to be checked.");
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

        'POST seller/order/pack' => function () {
            $o = my_order();
            $photo = own_files([text('photo')], 'photo', 1)[0] ?? '';
            check(['photo' => $photo === '' ? 'Take a photo of what’s going in the bag' : false]);
            $way = $o['way'] === 'pickup' ? 2 : 1;
            $pay = $o['way'] === 'delivery' ? (int) setting('driver_pay', '0') : 0;
            if (!q("UPDATE orders SET stage=?, photo=?, packed=?, pay=? WHERE id=? AND stage=0 AND cancelled=''", [$way, $photo, now(), $pay, $o['id']])->rowCount()) fail('This order has already moved on. Open it again to see where it is.');
            if ($way === 1) call_drivers(one('SELECT * FROM orders WHERE id=?', [$o['id']]));
            return seller_state();
        },
        // The driver shows a code to collect a bag, and the buyer shows one to collect an order.
        'POST seller/order/hand' => function () {
            $o = my_order();
            limit("hand$o[id]", 8, 60, 'Too many wrong codes. Call the Malete team before you hand anything over.');
            $driver = $o['way'] === 'delivery';
            if ($o['cancelled'] || (int) $o['stage'] !== ($driver ? 1 : 2)) fail('This order has already moved on. Open it again to see where it is.');
            if ($driver && !$o['driver_id']) fail('No driver has accepted this yet.');
            $code = preg_replace('/\D/', '', text('code'));
            check(['code' => $code === '' ? ($driver ? 'Ask the driver for their 4-digit code' : 'Ask the buyer for their 4-digit code')
                : (!hash_equals($o[$driver ? 'hand_code' : 'code'], $code) ? ($driver ? 'That’s not this driver’s code. Don’t hand over the bag until it matches.' : 'That’s not the code for this order. Ask the buyer to open it in the app.') : false)]);
            if ($driver) q('UPDATE orders SET stage=2, collected=? WHERE id=? AND stage=1', [now(), $o['id']]);
            else finish_order((int) $o['id']);
            clear_limit("hand$o[id]");
            return seller_state();
        },
        'POST seller/order/cancel' => function () {
            $o = my_order();
            $why = pick('why', ['It’s sold out', 'It’s damaged', 'The shop is closed']) ?: fail('Choose why you can’t fill it.');
            if ($o['cancelled'] || $o['stage'] > 1) fail('It’s too late to cancel this order.');
            if ($o['driver_id']) {
                $d = one('SELECT u.id,u.email FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [$o['driver_id']]);
                alert((int) $d['id'], 'Delivery cancelled', 'The shop cancelled ' . order_ref($o) . '. You don’t need to go.', '/drive');
                email($d['email'], 'Delivery cancelled', 'The shop cancelled ' . order_ref($o) . '. You don’t need to go.');
            }
            cancel_order($o, 'The shop cancelled this order: ' . mb_strtolower(mb_substr($why, 0, 1)) . mb_substr($why, 1) . '.');
            if ($why === 'It’s sold out' && !$o['test']) foreach (json($o['bits']) as $l) {
                $i = one('SELECT id,stock FROM items WHERE id=?', [$l['item']]);
                if ($i) update('items', (int) $i['id'], ['stock' => json_encode(array_map(fn ($s) => $s['label'] === $l['label'] ? ['left' => 0] + $s : $s, json($i['stock'])))]);
            }
            return seller_state();
        },

        'POST seller/chat/start' => function () {
            $o = my_order();
            $c = val('SELECT id FROM chats WHERE shop_id=? AND order_id=?', [$o['shop_id'], $o['id']]) ?: insert('chats', ['shop_id' => $o['shop_id'], 'buyer_id' => $o['buyer_id'], 'buyer' => $o['buyer'], 'order_id' => $o['id'], 'last' => now()]);
            return ['chat' => (string) $c] + seller_state();
        },
        'POST seller/chat/send' => function () {
            $c = one('SELECT * FROM chats WHERE id=? AND shop_id=?', [number('id'), my_shop()['id']]) ?? fail('We can’t find that conversation.', 404);
            limit('chat' . $c['shop_id'], 120, 10);
            $t = text('text', 1000, true);
            if ($t === '') fail('Write a message first.');
            // Account numbers are hidden, but a phone number isn't.
            $hid = false;
            $t = preg_replace_callback('/(?:\d[\s-]?){10,}/', function ($m) use (&$hid) { if (phone($m[0])) return $m[0]; $hid = true; return '•••••••••• '; }, $t);
            insert('messages', ['chat_id' => $c['id'], 'by_shop' => 1, 'words' => trim($t), 'created' => now()]);
            update('chats', (int) $c['id'], ['last' => now(), 'unread' => 0]);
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
