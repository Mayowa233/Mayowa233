<?php
/** What happens to an order, from the moment it's paid for. buyer.php makes them, and so does the team's test order. */
declare(strict_types=1);
defined('MALETE') or exit;

// stage: 0 paid and with the seller, 1 waiting for a biker, 2 with the biker or ready to collect, 3 with the buyer
// The seller answers first. answer_by: when their time runs out. wait_day: the day they said they'd have it, and wait_ok when the buyer agreed to that.
// For a marketplace item the seller records a video first, and sees how well it matches the listing. Then they accept, and a biker is called.
// Food has no video: a biker is called as soon as it's accepted. accepted: when they said yes. film_by: when a video has to be made again.
// way: a bike delivers it, the buyer collects it (pickup), or it's too big for a bike and the two of them agree in their chat (seller)
// by_seller: the shop brings a delivery to the buyer instead of a biker, and gets the fee. Stage 1 is then the shop getting ready to go, and 2 is on the way.
// back: why a biker is bringing it back. report: what a buyer said after getting it. settled and refunded: when money left us.

/** We keep the money this long after the buyer has the item, so there's time to say something is wrong. */
const HOLD = DAY_MS;
/** How long a seller has to answer a new order, while the shop is open. After that it's cancelled, and the buyer has their money back. */
const ANSWER = 3600000;
/** How long a seller has to record an item again, when the biker or the team sent the first video back. */
const FILM = DAY_MS;
/** A seller who has to restock can say how many days it will take. */
const MOST_DAYS = 7;
function side_of(array $o): string { static $s = []; return $s[$o['shop_id']] ??= (string) val('SELECT side FROM shops WHERE id=?', [$o['shop_id']]) ?: 'market'; }
function clock(int $at): string { return date('g:i a', intdiv($at, 1000)); }
/** 9:50 am, 9:50 am tomorrow, 9:50 am on Monday. */
function by_text(int $at): string { $day = date('Y-m-d', intdiv($at, 1000)); return clock($at) . ($day === date('Y-m-d') ? '' : ($day === date('Y-m-d', strtotime('+1 day')) ? ' tomorrow' : ' on ' . date('l', intdiv($at, 1000)))); }
/** Monday, 28 December. */
function day_text(int $at): string { return date('l, j F', intdiv($at, 1000)); }
function in_days(int $n): string { return $n === 1 ? 'in 1 day' : "in $n days"; }
/** Why an item goes back to the shop, and who pays the biker for the trip. A biker can say the first three. The team says the last one, after calling. */
const BACK = ['It’s the wrong item' => 'seller', 'It’s damaged' => 'seller', 'They changed their mind' => 'buyer', 'Nobody answered' => 'buyer'];
const DOOR = ['It’s the wrong item', 'It’s damaged', 'They changed their mind'];
const NEVER_CAME = 'They never came for it';
const NO_DEAL = 'We couldn’t agree on delivery';
/** What a buyer reads when an order ends without them taking it. */
const NOT_TAKEN = ['It’s the wrong item' => 'The buyer said it was the wrong item.', 'It’s damaged' => 'The buyer said it was damaged.', 'They changed their mind' => 'The buyer changed their mind.', 'Nobody answered' => 'Nobody answered when it was delivered.', NEVER_CAME => 'The buyer never came for it.', NO_DEAL => 'The buyer and the seller couldn’t agree on delivery.'];

function order_ref(array $o): string { return 'MM-' . $o['id']; }
/** What the buyer paid for the things, with our fee in the price. */
function order_total(array $o): int { return array_sum(array_map(fn ($l) => $l['price'] * $l['qty'], json($o['bits']))); }
/** What the seller gets for them. Orders from before the fee have one price for both. */
function order_gets(array $o): int { return array_sum(array_map(fn ($l) => ($l['gets'] ?? $l['price']) * $l['qty'], json($o['bits']))); }
/** Brought by the shop, and not by one of our bikers. */
function self_brought(array $o): bool { return $o['way'] === 'delivery' && (int) $o['by_seller'] === 1; }
/** All that the seller gets, with the delivery fee when they bring it. */
function shop_gets(array $o): int { return order_gets($o) + (self_brought($o) ? (int) $o['fee'] : 0); }
function order_what(array $o): string { return implode(', ', array_map(fn ($l) => ($l['qty'] > 1 ? "$l[qty] × " : '') . $l['name'] . ($l['option'] ? " ($l[option])" : ''), json($o['bits']))); }

/** @param array<array{item: int, label: string, qty: int}> $wants */
function create_order(int $shopId, array $wants, array $o, bool $test = false): int {
    return together(function () use ($shopId, $wants, $o, $test) {
        $lines = []; $large = [];
        foreach ($wants as $w) {
            $i = one("SELECT * FROM items WHERE id=? AND shop_id=? AND deleted=0 AND status='live' FOR UPDATE", [$w['item'], $shopId]) ?? fail('That item isn’t on sale.');
            $stock = json($i['stock']); $found = false;
            foreach ($stock as &$s) if ($s['label'] === $w['label']) { $found = true; if ($s['left'] < $w['qty']) fail("$i[name] has sold out."); if (!$test) $s['left'] -= $w['qty']; }
            unset($s);
            if (!$found) fail("$i[name] doesn’t come in that size.");
            if (!$test) update('items', (int) $i['id'], ['stock' => json_encode($stock)]);
            $large[] = (bool) $i['large'];
            $lines[] = ['item' => (int) $i['id'], 'name' => $i['name'], 'photo' => first_photo($i), 'option' => $w['label'] === '' ? '' : "Size $w[label]", 'label' => $w['label'], 'price' => with_fee((int) $i['price']), 'gets' => (int) $i['price'], 'qty' => $w['qty']];
        }
        if (count(array_unique($large)) > 1) fail('Large items are ordered on their own, because the seller delivers them.');
        if ($large[0]) $o['way'] = 'seller'; elseif ($o['way'] === 'seller') $o['way'] = 'delivery';
        $o['fee'] = $o['way'] === 'delivery' ? DELIVERY[side_of(['shop_id' => $shopId])] ?? DELIVERY['market'] : 0;
        $id = insert('orders', ['shop_id' => $shopId, 'bits' => json_encode($lines, JSON_UNESCAPED_UNICODE), 'code' => code4(), 'test' => (int) $test, 'created' => now()] + $o);
        if (!empty($o['paid'])) order_paid($id);
        return $id;
    });
}

/** The buyer's money has arrived. Sellers never see an order before this. */
function order_paid(int $id): void {
    $o = one('SELECT * FROM orders WHERE id=?', [$id]); $food = side_of($o) === 'food';
    $by = answer_until(one('SELECT * FROM shops WHERE id=?', [$o['shop_id']])); $soon = $by - now() <= ANSWER;
    update('orders', $id, ['paid' => 1, 'answer_by' => $by]);
    if ($o['way'] === 'seller') ask_to_deliver($o);
    tell_seller($o, ($o['test'] ? 'Test order: ' : '') . ($food ? 'New food order' : 'New order'), "$o[buyer] paid for " . order_what($o) . '. You get ' . naira(order_gets($o)),
        "\n\n" . ($food ? 'Accept it ' : 'Record it and accept ') . ($soon ? 'within 1 hour' : 'before ' . by_text($by)) . ($food ? '' : ', or choose how many days you need') . ". After that, the order is cancelled.\n\nSee the order", $food ? 'food' : 'market');
}
/** Said to an order that has gone on without the person. */
const MOVED = 'This order has already moved on. Open it again to see where it is.';
/** An order that still waits for the seller's answer. */
function to_answer(array $o): void {
    if ($o['cancelled'] !== '' || (int) $o['stage'] || $o['accepted']) fail(MOVED, 409);
    if ($o['answer_by'] < now()) { no_answer($o); fail('Your time to answer has run out, so this order was cancelled.', 409); }
}
/** The seller will send it. The buyer can't cancel after this. An item with a video is ready to go, so its biker is called now, and food's biker too. Unless the shop brings it, $self. */
function accept_order(array $o, bool $self = false): void {
    $again = (int) $o['accepted'] > 0; $food = side_of($o) === 'food'; $bike = $o['way'] === 'delivery'; $ready = $bike || !$food; $self = $self && $bike;
    if ($food || !$again) to_answer($o);
    elseif ((int) $o['stage'] || $o['cancelled'] !== '') fail(MOVED, 409);
    if (!$food && $o['video'] === '') fail('Record the item first. If you can’t, get the newest Malete app.');
    $new = ['accepted' => (int) $o['accepted'] ?: now(), 'film_by' => 0, 'problem' => ''] + ($ready ? ['stage' => $bike ? 1 : 2, 'packed' => now(), 'pay' => $bike && !$self ? (int) setting('driver_pay', '0') : 0, 'by_seller' => (int) $self] : []);
    if (!q('UPDATE orders SET ' . implode(',', array_map(fn ($k) => "$k=?", array_keys($new))) . " WHERE id=? AND stage=0 AND accepted=? AND video=? AND cancelled=''", [...array_values($new), $o['id'], $o['accepted'], $o['video']])->rowCount()) fail(MOVED, 409);
    earn_accepted($o);
    $shop = shop_name($o); $how = $o['way'] === 'pickup' ? 'It’s ready to collect. Check it before you give them your code.' : 'It’s ready. Agree with them in your chat on how you’ll get it.';
    if (!$ready) tell_buyer($o, "$shop accepted your order", 'They’re making it. We’ll tell you when it’s ready to collect.');
    elseif ($self) tell_buyer($o, "$shop accepted your order", $food ? 'They’re making it, and they’ll bring it to you.' : 'They’ll bring it to you.');
    elseif (!$again) tell_buyer($o, "$shop accepted your order", $bike ? ($food ? 'They’re making it, and we’re finding you a biker.' : 'It’s ready, and we’re finding you a biker.') : $how);
    elseif (!$bike) tell_buyer($o, 'Your order is ready', $how);
    $score = score_out($o)['score'];
    if ($score !== null && $score < LOW) tell_team('The video for ' . order_ref($o) . " is only a $score% match with what was bought, and the seller accepted it. " . implode(' ', noticed($o['ai'])), true);
    if ($bike && !$self) call_drivers(one('SELECT * FROM orders WHERE id=?', [$o['id']]));
}
/** The shop brings it after all, as long as no biker has taken it. */
function bring_it(array $o): void {
    if (self_brought($o) && (int) $o['stage'] === 1) return;
    if (!q("UPDATE orders SET by_seller=1, pay=0 WHERE id=? AND way='delivery' AND stage=1 AND driver_id IS NULL AND cancelled=''", [$o['id']])->rowCount()) fail($o['driver_id'] ? 'A biker is already coming for this one.' : MOVED, 409);
    tell_buyer($o, shop_name($o) . ' will bring your order', 'You’ll hear from us when they leave with ' . order_ref($o) . '.');
}
/** The shop can't bring it after all, so a biker is called. */
function send_biker(array $o): void {
    if (!q("UPDATE orders SET by_seller=0, packed=?, pay=? WHERE id=? AND by_seller=1 AND stage=1 AND cancelled=''", [now(), (int) setting('driver_pay', '0'), $o['id']])->rowCount()) fail(MOVED, 409);
    tell_buyer($o, 'We’re finding you a biker', 'A biker will bring ' . order_ref($o) . ' from ' . shop_name($o) . '.');
    call_drivers(one('SELECT * FROM orders WHERE id=?', [$o['id']]));
}
/** The shop has left with it. */
function set_off(array $o): void {
    if (!q("UPDATE orders SET stage=2, collected=? WHERE id=? AND by_seller=1 AND stage=1 AND cancelled=''", [now(), $o['id']])->rowCount()) { if (self_brought($o) && (int) $o['stage'] === 2) return; fail(MOVED, 409); }
    tell_buyer($o, 'It’s on its way', shop_name($o) . ' is bringing ' . order_ref($o) . '. Have your code ready.', 'door');
}
/** Whoever is bringing it to the buyer. A shop is shown the way a biker is, so every app knows how to show it. Its name has no plain spaces, because apps show only the first word of a biker's. */
function bringer(array $o): ?array {
    if ((int) $o['stage'] === 3) return null;
    if (!self_brought($o)) return driver_card($o['driver_id'] ? (int) $o['driver_id'] : null);
    $s = one('SELECT s.name,s.photo,u.phone FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$o['shop_id']]);
    return ['name' => str_replace(' ', "\u{A0}", $s['name']), 'phone' => phone_text($s['phone']), 'vehicle' => '', 'plate' => '', 'face' => photo_url($s['photo'])];
}
/** The seller has recorded the item. Nobody is told until they accept it. */
function film_order(array $o, string $video, array $frames): void {
    $again = (int) $o['accepted'] > 0;
    if ($again) { if ((int) $o['stage'] || $o['cancelled'] !== '') fail(MOVED, 409); } else to_answer($o);
    if ($video === '' || $o['video'] !== $video) {
        // An older video could show anything.
        $since = $again ? (int) $o['film_by'] - FILM : (int) $o['created'];
        check(['video' => $video === '' ? 'Record the item first' : ((int) val('SELECT created FROM files WHERE id=?', [$video]) < $since - 60000 || val('SELECT id FROM orders WHERE video=?', [$video]) ? 'Record this item now. An older video can’t be used.' : false)]);
        if ($frames) file_put_contents(frames_file($video), json_encode($frames), LOCK_EX);
        if (!q("UPDATE orders SET video=?, ai=? WHERE id=? AND stage=0 AND video=? AND cancelled=''", [$video, json_encode(['since' => now()]), $o['id'], $o['video']])->rowCount()) fail(MOVED, 409);
        // Someone who was recording when the time ran out can still look at the score and accept.
        if (!$again && $o['answer_by'] - now() < 10 * 60000 && once("more|$o[id]")) update('orders', (int) $o['id'], ['answer_by' => now() + 10 * 60000]);
    }
    score_video(one('SELECT * FROM orders WHERE id=?', [$o['id']]));
}
/** The seller will have it in a few days. The buyer can wait or cancel, and the seller can still accept at any time. */
function have_it_in(array $o, int $days): void {
    to_answer($o);
    if (side_of($o) === 'food') fail('Food has to be made today.');
    if ($days < 1 || $days > MOST_DAYS) fail('Choose from 1 to ' . MOST_DAYS . ' days.');
    $day = strtotime("today +$days days") * 1000; $again = (int) $o['wait_day'];
    update('orders', (int) $o['id'], ['wait_day' => $day, 'wait_ok' => 0, 'answer_by' => $day + DAY_MS]);
    tell_buyer($o, 'Your order will be ready ' . in_days($days), shop_name($o) . ($again ? ' needs more time. They’ll' : ' will') . ' have ' . order_what($o) . ' on ' . day_text($day) . '. You can wait for it, or cancel and get your money back.', 'order', true);
}
/** Nobody at the shop answered in time. */
function no_answer(array $o): void {
    $late = (int) $o['wait_day'];
    if (!cancel_order($o, $late ? 'The shop didn’t have it on the day they said.' : 'The shop didn’t answer in time.')) return;
    tell_seller($o, 'An order was cancelled', $late ? 'You didn’t accept ' . order_ref($o) . ' on the day you chose, so the buyer has their money back' : 'You didn’t answer ' . order_ref($o) . ' in time, so the buyer has their money back', kind: 'problem');
}
function shop_name(array $o): string { return (string) val('SELECT name FROM shops WHERE id=?', [$o['shop_id']]); }
/** A large item can't go on a bike, so the buyer's chat opens by asking the seller to deliver it. */
function ask_to_deliver(array $o): void {
    $chat = chat_of($o);
    insert('messages', ['chat_id' => $chat, 'by_shop' => 0, 'auto' => 1, 'created' => now(),
        'words' => 'Hi, I’ve paid for ' . order_what($o) . ". It’s too big for a Malete bike. Can you deliver it to $o[place], and how much would that cost? Or should I come and pick it up?"]);
    q('UPDATE chats SET last=?, unread=unread+1 WHERE id=?', [now(), $chat]);
}
function chat_of(array $o): int {
    return (int) (val('SELECT id FROM chats WHERE shop_id=? AND order_id=?', [$o['shop_id'], $o['id']]) ?: insert('chats', ['shop_id' => $o['shop_id'], 'buyer_id' => $o['buyer_id'], 'buyer' => $o['buyer'], 'order_id' => $o['id'], 'last' => now()]));
}
/** Tells a seller by phone and by email about one of their orders. */
function tell_seller(array $o, string $title, string $words, string $more = "\n\nSee the order", string $kind = 'order', bool $email = true): void {
    $u = one('SELECT u.id,u.email FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$o['shop_id']]);
    alert((int) $u['id'], $title, "$words.", '/orders/' . order_ref($o), $kind, (int) $o['id']);
    if ($email) email($u['email'], $title, "$words.$more | /orders/" . order_ref($o));
}
/** Tells a buyer on their phone, and by email when they have to know even without it. */
function tell_buyer(array $o, string $title, string $words, string $kind = 'order', bool $email = false): void {
    if (!$o['buyer_id'] || !$u = one('SELECT id,email FROM users WHERE id=?', [$o['buyer_id']])) return;
    alert((int) $u['id'], $title, $words, '/my/' . order_ref($o), $kind, (int) $o['id']);
    if ($email && !$o['test']) email($u['email'], $title, $words);
}
/** When the seller can be paid for an order. */
function due_at(array $o): int { return (int) $o['done'] + HOLD; }

/** A buyer says something is wrong after getting it. Their money stays with us until the team decides. */
function report_order(array $o, string $what): void {
    if ((int) $o['stage'] !== 3 || $o['cancelled'] || $o['settled'] || now() > due_at($o)) fail('The day to report a problem has passed.');
    update('orders', (int) $o['id'], ['report' => $what]);
    tell_seller($o, 'A buyer reported a problem', order_ref($o) . ": $what We’re holding the money while we sort it out", kind: 'problem');
    tell_team(order_ref($o) . " has a problem after delivery: $what", true);
}

/** Tells every approved biker who is on duty. Their phones ring until one of them takes it. */
function call_drivers(array $o): void {
    $shop = one('SELECT name,area FROM shops WHERE id=?', [$o['shop_id']]);
    $t = $o['test'] ? 'Test pickup' : 'New order for pickup';
    $pay = $o['pay'] ? ' You earn ' . naira((int) $o['pay']) . '.' : '';
    foreach (rows("SELECT u.id,u.email,d.by_email FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.status='approved' AND d.on_duty=1 AND u.blocked=0 LIMIT 300") as $d) {
        alert((int) $d['id'], $t, "$shop[name] to $o[place].$pay", '/drive', 'pickup', (int) $o['id']);
        if ($d['by_email']) email($d['email'], "$t: $shop[name] to $o[place]", "Something is ready to collect.\n\nFrom: $shop[name], $shop[area]\nTo: $o[place]$pay\n\nThe first biker to accept gets it.\n\nSee the delivery | /drive");
    }
}

/** The biker a seller or the team should expect. */
function driver_card(?int $id): ?array {
    if (!$id) return null;
    $d = one('SELECT u.name,u.phone,u.id uid,d.vehicle,d.plate,d.papers FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [$id]);
    return $d ? ['name' => $d['name'], 'phone' => phone_text($d['phone']), 'vehicle' => $d['vehicle'], 'plate' => $d['plate'], 'face' => photo_url(json($d['papers'])['face'] ?? '')] : null;
}
function finish_order(int $id): void {
    update('orders', $id, ['stage' => 3, 'done' => now(), 'trip' => shop_time() * 1000, 'problem' => '']); $o = one('SELECT * FROM orders WHERE id=?', [$id]);
    earn_for($o, 'done');
    tell_buyer($o, side_of($o) === 'food' ? 'Enjoy your food' : 'You have your order', 'If something is wrong with ' . order_ref($o) . ', tell us within 1 day. The shop is paid after that.');
}

/** The video was wrong, so the seller films the order again and gets another day to do it. */
function film_again(array $o, string $problem): void {
    q("UPDATE orders SET stage=0, driver_id=NULL, by_seller=0, taken=0, packed=0, video='', ai=NULL, film_by=?, problem=? WHERE id=? AND stage IN (1,2)", [now() + FILM, mb_substr($problem, 0, 300), $o['id']]);
    unearn($o, 'match');
}

/** Ends an order, puts back what it had taken from the shop, and gives the buyer their money. False if it had already moved on. */
function cancel_order(array $o, string $why, bool $restock = true, string $only = '', bool $byBuyer = false): bool {
    $done = together(function () use ($o, $why, $restock, $only) {
        if (!q("UPDATE orders SET cancelled=?, trip=IF(back<>'',?,trip), problem='' WHERE id=? AND cancelled='' AND stage<3$only", [$why, shop_time() * 1000, $o['id']])->rowCount()) return false;
        if ($restock && !$o['test']) foreach (json($o['bits']) as $l) {
            if (!$i = one('SELECT id,stock FROM items WHERE id=? FOR UPDATE', [$l['item']])) continue;
            $stock = json($i['stock']);
            foreach ($stock as &$s) if ($s['label'] === $l['label']) $s['left'] += $l['qty'];
            unset($s);
            update('items', (int) $i['id'], ['stock' => json_encode($stock)]);
        }
        return true;
    });
    if ($done) money_back($o, $byBuyer ? '' : $why);
    return $done;
}
/** What the buyer paid goes to their wallet as soon as an order is cancelled. $why is for the buyer, unless they did it themselves. */
function money_back(array $o, string $why): void {
    unearn($o);
    if (!$o['paid'] || !$o['buyer_id']) return;
    $sum = $o['test'] ? 0 : refund_of($o);
    if ($sum && !q('UPDATE orders SET refunded=? WHERE id=? AND refunded=0', [now(), $o['id']])->rowCount()) return;
    if ($sum) wallet_add((int) $o['buyer_id'], $sum, 'Returned for ' . order_ref($o), (int) $o['id']);
    $back = $sum ? ' ' . naira($sum) . ' is in your wallet.' : '';
    if ($why !== '') tell_buyer($o, 'Your order was cancelled', order_ref($o) . ": $why$back", 'problem', true);
    elseif ($sum) tell_buyer($o, naira($sum) . ' is in your wallet', 'You cancelled ' . order_ref($o) . ', so we returned your money.', 'money');
}

/** A biker came, and it doesn't fit on a bike. It carries on as a large item, and the buyer gets the delivery fee back. */
function too_big(array $o): void {
    if (!q("UPDATE orders SET way='seller', stage=2, driver_id=NULL, taken=0, pay=0, problem='' WHERE id=? AND stage=1 AND way='delivery'", [$o['id']])->rowCount()) return;
    $lines = json($o['bits']);
    if (count($lines) === 1) update('items', (int) $lines[0]['item'], ['large' => 1]);
    ask_to_deliver($o);
    tell_seller($o, 'It’s too big for a bike', 'The biker couldn’t carry ' . order_what($o) . ". Agree with $o[buyer] in your chat on whether you’ll deliver it or they’ll pick it up", kind: 'problem');
    $fee = (int) $o['fee']; $back = '';
    if ($fee && $o['buyer_id'] && !$o['test']) { update('orders', (int) $o['id'], ['fee' => 0]); wallet_add((int) $o['buyer_id'], $fee, 'Delivery for ' . order_ref($o), (int) $o['id']); $back = ' ' . naira($fee) . ' for delivery is back in your wallet.'; }
    tell_buyer($o, 'It’s too big for our bikes', 'Agree with ' . shop_name($o) . " in your chat on delivery, or pick it up.$back", 'problem', true);
    if (!$o['test']) tell_team(order_ref($o) . ' was too big for a bike, so the seller is arranging delivery.' . ($fee && !$back ? ' The buyer needs ' . naira($fee) . ' back for delivery.' : ''));
}

/** The shop has an item back that its buyer didn't take. */
function order_returned(array $o): void {
    $why = NOT_TAKEN[$o['back']];
    cancel_order($o, $why, $o['back'] !== 'It’s damaged');
    if (!$o['test']) tell_team(order_ref($o) . " is back at the shop. $why");
}

/** True only the first time it's asked about something. */
function once(string $what): bool { return (bool) q('INSERT IGNORE INTO limits (k,n,until) VALUES (?,1,?)', [hash('sha256', $what), now() + 4 * DAY_MS])->rowCount(); }

/** True once in so many minutes. */
function once_in(string $what, int $minutes): bool { return tally($what, $minutes) === 1; }

/** Once a minute, looks for orders that are stuck. */
function sweep(): void {
    if ((int) val('SELECT COUNT(*) FROM limits WHERE k=? AND until>?', [hash('sha256', 'sweep'), now()])) return;
    limit('sweep', 1000, 1);
    // Not answered yet.
    foreach (rows("SELECT * FROM orders WHERE stage=0 AND paid=1 AND accepted=0 AND cancelled=''") as $o) {
        $id = "$o[id]|$o[answer_by]"; $left = $o['answer_by'] - now(); $food = side_of($o) === 'food';
        if ($left <= 0) { no_answer($o); continue; }
        if ($o['wait_day']) {
            // The day they chose. Told in the morning, and again in the evening.
            $hour = (now() - $o['wait_day']) / 3600000;
            if ($hour >= 18 && once("day2|$id")) tell_seller($o, 'Accept ' . order_ref($o) . ' today', 'You said you’d have it today. Accept it or choose another day before midnight, or we cancel it', kind: 'hurry');
            elseif ($hour >= 8 && $hour < 18 && once("day1|$id")) tell_seller($o, 'Do you have ' . order_ref($o) . ' now?', "$o[buyer] is waiting for " . order_what($o) . '. Record it and accept, or choose another day', kind: 'market');
            continue;
        }
        foreach ([[15, 'hurry', 'You have 15 minutes left'], [30, $food ? 'food' : 'market', "$o[buyer] is still waiting"], [50, $food ? 'food' : 'market', "$o[buyer] is waiting"]] as [$min, $kind, $say])
            if ($left <= $min * 60000) { if (once("ans$min|$id")) tell_seller($o, $say, ($food ? 'Accept ' : 'Record and accept ') . order_ref($o) . ' before ' . by_text((int) $o['answer_by']) . ', or we cancel it and return the money', kind: $kind, email: $min === 15); break; }
    }
    // Sent back to be recorded again, and nobody did.
    foreach (rows("SELECT * FROM orders WHERE stage=0 AND paid=1 AND accepted>0 AND film_by>0 AND cancelled='' AND film_by<?", [now() + FILM / 2]) as $o) {
        if ($o['film_by'] > now()) { if (once("film$o[id]|$o[film_by]")) tell_seller($o, "$o[buyer] is still waiting", 'Record ' . order_ref($o) . ' before ' . clock((int) $o['film_by']) . ', or we have to cancel it and return the money', kind: 'hurry'); continue; }
        if (!cancel_order($o, 'The shop didn’t send it within 24 hours.')) continue;
        tell_seller($o, 'An order was cancelled', order_ref($o) . ' wasn’t recorded within 24 hours, so the buyer has their money back', kind: 'problem');
        if (!$o['test']) tell_team(order_ref($o) . ' was never recorded again, so it was cancelled.');
    }
    foreach (rows("SELECT * FROM payments WHERE status='waiting' AND created<?", [now() - PAY_WITHIN]) as $p) payment_off($p);
    boosts_over();
    foreach (rows('SELECT s.*, r.user_id buyer FROM reminds r JOIN shops s ON s.id=r.shop_id WHERE s.blocked=0') as $s) if (open_now($s) && q('DELETE FROM reminds WHERE user_id=? AND shop_id=?', [$s['buyer'], $s['id']])->rowCount())
        alert((int) $s['buyer'], "$s[name] is open", 'Your things are still in your cart. Finish your order while they’re open.', $s['side'] === 'food' ? '/plate' : '/cart');
    q('DELETE FROM reminds WHERE created<?', [now() - 30 * DAY_MS]);
    foreach (rows("SELECT * FROM orders WHERE way='delivery' AND by_seller=0 AND stage=1 AND driver_id IS NULL AND cancelled='' AND test=0 AND packed<? AND packed>?", [now() - 15 * 60000, now() - DAY_MS]) as $o) {
        if (!once("late$o[id]|$o[packed]")) continue;
        tell_team(order_ref($o) . ' has been ready for 15 minutes and no biker has accepted it.', true);
        call_drivers($o);
    }
    // The shop said they'd bring it. Food can't wait as long as the rest.
    foreach (rows("SELECT * FROM orders WHERE by_seller=1 AND way='delivery' AND stage IN (1,2) AND cancelled='' AND test=0 AND packed>?", [now() - 7 * DAY_MS]) as $o) {
        $hours = (now() - ((int) $o['stage'] === 2 ? $o['collected'] : $o['packed'])) / 3600000; $food = side_of($o) === 'food';
        if ($hours < ($food ? 1 : 5)) continue;
        if (once("bring$o[id]|$o[stage]")) tell_seller($o, "$o[buyer] is still waiting", 'Take ' . order_ref($o) . " to $o[place], then type in their code", kind: 'hurry');
        if ($hours >= ($food ? 2 : 24) && once("brought$o[id]|$o[stage]")) tell_team(shop_name($o) . ' said they’d bring ' . order_ref($o) . ' themselves, and the buyer still doesn’t have it.', true);
    }
    foreach (rows("SELECT * FROM orders WHERE way<>'delivery' AND stage=2 AND cancelled='' AND test=0 AND packed<? AND packed>?", [now() - 7 * DAY_MS, now() - 30 * DAY_MS]) as $o)
        if (once("slow$o[id]")) tell_team(order_ref($o) . ' has been ready for over 7 days, and the buyer still doesn’t have it. Call them both.');
    q('DELETE FROM limits WHERE until<?', [now() - DAY_MS]);
    q('DELETE FROM answers WHERE created<?', [now() - 3600000]);
    q('DELETE FROM slips WHERE last<?', [now() - 30 * DAY_MS]);
    closings();
    payouts_open();
    old_videos();
    q('DELETE FROM mail_sent WHERE created<?', [now() - 2 * DAY_MS]);
    q('DELETE FROM bells WHERE created<?', [now() - 30 * DAY_MS]);
    newer_app();
    check_roads();
    check_cloud();
}

// ——— Money

/** What a buyer gets back. Someone who changed their mind at the door still pays for the trip. */
function refund_of(array $o): int { return order_total($o) + ((BACK[$o['back']] ?? '') === 'buyer' ? 0 : (int) $o['fee']); }
/** What a shop is due now: delivered orders past the day buyers have to report a problem, less trips we paid for because the item was wrong, at the door or later. */
function shop_dues(int $shop = 0): array {
    $out = [];
    $only = $shop ? " AND shop_id=$shop" : '';
    foreach (rows("SELECT * FROM orders WHERE test=0 AND settled=0 AND ((stage=3 AND cancelled='' AND report='' AND done<?) OR (cancelled<>'' AND (back IN ('It’s the wrong item','It’s damaged') OR done>0)))$only ORDER BY id", [now() - HOLD]) as $o) {
        $d = &$out[(int) $o['shop_id']];
        $d ??= ['sum' => 0, 'less' => 0, 'sold' => 0, 'orders' => []];
        if ($o['cancelled']) $d['less'] += (int) $o['pay']; else { $d['sum'] += shop_gets($o); $d['sold']++; }
        $d['orders'][] = (int) $o['id'];
        unset($d);
    }
    return $out;
}
