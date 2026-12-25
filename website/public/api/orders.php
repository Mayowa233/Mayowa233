<?php
/** What happens to an order. The app will make orders with create_order(), as the team's test order does. */
declare(strict_types=1);
defined('MALETE') or exit;

// stage: 0 paid and waiting for the seller to film it, 1 filmed and waiting for a driver, 2 with the driver or ready to collect, 3 with the buyer
// way: a bike delivers it, the buyer collects it (pickup), or it's too big for a bike and the two of them agree in their chat (seller)
// back: why a driver is bringing it back. report: what a buyer said after getting it. settled and refunded: when money left us.

/** We keep the money this long after the buyer has the item, so there's time to say something is wrong. */
const HOLD = 2 * DAY_MS;
/** How long a seller has to film an order, in hours. Someone who ordered food is hungry. */
const FILM_WITHIN = ['market' => 24, 'food' => 2];
function film_hours(string $side): int { return FILM_WITHIN[$side] ?? 24; }
function hours(int $n): string { return $n . ' hours'; }
function side_of(array $o): string { static $s = []; return $s[$o['shop_id']] ??= (string) val('SELECT side FROM shops WHERE id=?', [$o['shop_id']]) ?: 'market'; }
function film_time(array $o): int { return now() + film_hours(side_of($o)) * 3600000; }
/** Why an item goes back to the shop, and who pays the driver for the trip. A driver can say the first three. The team says the last one, after calling. */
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
            $lines[] = ['item' => (int) $i['id'], 'name' => $i['name'], 'photo' => json($i['photos'])[0] ?? '', 'option' => $w['label'] === '' ? '' : "Size $w[label]", 'label' => $w['label'], 'price' => with_fee((int) $i['price']), 'gets' => (int) $i['price'], 'qty' => $w['qty']];
        }
        if (count(array_unique($large)) > 1) fail('Large items are ordered on their own, because the seller delivers them.');
        if ($large[0]) $o['way'] = 'seller'; elseif ($o['way'] === 'seller') $o['way'] = 'delivery';
        $o['fee'] = $o['way'] === 'delivery' ? DELIVERY : 0;
        $id = insert('orders', ['shop_id' => $shopId, 'bits' => json_encode($lines, JSON_UNESCAPED_UNICODE), 'code' => code4(), 'test' => (int) $test, 'created' => now()] + $o);
        if (!empty($o['paid'])) order_paid($id);
        return $id;
    });
}

/** The buyer's money has arrived. Sellers never see an order before this. */
function order_paid(int $id): void {
    $o = one('SELECT * FROM orders WHERE id=?', [$id]);
    update('orders', $id, ['paid' => 1, 'film_by' => film_time($o)]);
    $food = side_of($o) === 'food'; $long = hours(film_hours(side_of($o)));
    if ($o['way'] === 'seller') ask_to_deliver($o);
    $title = ($o['test'] ? 'Test order: ' : '') . ($food ? 'You have an order. Start cooking.' : 'Your item is paid for. Film it now.');
    $next = ['delivery' => 'and we’ll send a driver', 'pickup' => 'and the buyer can come for it', 'seller' => 'then agree with the buyer on how they’ll get it. We’ve started the chat for you'][$o['way']];
    tell_seller($o, $title, "$o[buyer] paid for " . order_what($o) . '. You get ' . naira(order_gets($o)), ($food ? "\n\nWhen it’s ready, film it for 10 seconds before you close the pack, $next." : "\n\nFilm it for 10 seconds, $next.") . " If you don’t film it within $long, we have to cancel the order and return the money.\n\n" . ($food ? 'See the order' : 'Film it now'));
}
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
function tell_seller(array $o, string $title, string $words, string $more = "\n\nSee the order"): void {
    $u = one('SELECT u.id,u.email FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$o['shop_id']]);
    alert((int) $u['id'], $title, "$words.", '/orders/' . order_ref($o));
    email($u['email'], $title, "$words.$more | /orders/" . order_ref($o));
}
/** When the seller can be paid for an order. */
function due_at(array $o): int { return (int) $o['done'] + HOLD; }

/** A buyer says something is wrong after getting it. Their money stays with us until the team decides. */
function report_order(array $o, string $what): void {
    if ((int) $o['stage'] !== 3 || $o['cancelled'] || $o['settled'] || now() > due_at($o)) fail('The 2 days to report a problem have passed.');
    update('orders', (int) $o['id'], ['report' => $what]);
    tell_seller($o, 'A buyer reported a problem', order_ref($o) . ": $what We’re holding the money while we sort it out");
    tell_team(order_ref($o) . " has a problem after delivery: $what", true);
}

/** Tells every approved driver who is on duty. */
function call_drivers(array $o): void {
    $shop = one('SELECT name,area FROM shops WHERE id=?', [$o['shop_id']]);
    $t = $o['test'] ? 'Test delivery' : 'Delivery available';
    $pay = $o['pay'] ? ' You earn ' . naira((int) $o['pay']) . '.' : '';
    foreach (rows("SELECT u.id,u.email,d.by_email FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.status='approved' AND d.on_duty=1 AND u.blocked=0 LIMIT 300") as $d) {
        alert((int) $d['id'], $t, "$shop[name] to $o[place].$pay", '/drive');
        if ($d['by_email']) email($d['email'], "$t: $shop[name] to $o[place]", "An item is ready to collect.\n\nFrom: $shop[name], $shop[area]\nTo: $o[place]$pay\n\nThe first driver to accept gets it.\n\nSee the delivery | /drive");
    }
}

/** The driver a seller or the team should expect. */
function driver_card(?int $id): ?array {
    if (!$id) return null;
    $d = one('SELECT u.name,u.phone,u.id uid,d.vehicle,d.plate,d.papers FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [$id]);
    return $d ? ['name' => $d['name'], 'phone' => phone_text($d['phone']), 'vehicle' => $d['vehicle'], 'plate' => $d['plate'], 'face' => photo_url(json($d['papers'])['face'] ?? '')] : null;
}
function finish_order(int $id): void { update('orders', $id, ['stage' => 3, 'done' => now(), 'problem' => '']); }

/** The video was wrong, so the seller films the order again and gets another day to do it. */
function film_again(array $o, string $problem): void {
    q("UPDATE orders SET stage=0, driver_id=NULL, taken=0, packed=0, video='', ai=NULL, film_by=?, problem=? WHERE id=? AND stage IN (1,2)", [film_time($o), mb_substr($problem, 0, 300), $o['id']]);
}

/** Puts back what a cancelled order had taken. */
function cancel_order(array $o, string $why, bool $restock = true): void {
    together(function () use ($o, $why, $restock) {
        if (!q("UPDATE orders SET cancelled=?, problem='' WHERE id=? AND cancelled='' AND stage<3", [$why, $o['id']])->rowCount()) return;
        if ($o['test'] || !$restock) return;
        foreach (json($o['bits']) as $l) {
            if (!$i = one('SELECT id,stock FROM items WHERE id=? FOR UPDATE', [$l['item']])) continue;
            $stock = json($i['stock']);
            foreach ($stock as &$s) if ($s['label'] === $l['label']) $s['left'] += $l['qty'];
            unset($s);
            update('items', (int) $i['id'], ['stock' => json_encode($stock)]);
        }
    });
}

/** A driver came, and it doesn't fit on a bike. It carries on as a large item, and the buyer gets the delivery fee back. */
function too_big(array $o): void {
    if (!q("UPDATE orders SET way='seller', stage=2, driver_id=NULL, taken=0, pay=0, problem='' WHERE id=? AND stage=1 AND way='delivery'", [$o['id']])->rowCount()) return;
    $lines = json($o['bits']);
    if (count($lines) === 1) update('items', (int) $lines[0]['item'], ['large' => 1]);
    ask_to_deliver($o);
    tell_seller($o, 'It’s too big for a bike', 'The driver couldn’t carry ' . order_what($o) . ". Agree with $o[buyer] in your chat on whether you’ll deliver it or they’ll pick it up");
    if (!$o['test']) tell_team(order_ref($o) . ' was too big for a bike, so the seller is arranging delivery. The buyer needs ' . naira((int) $o['fee']) . ' back for delivery.');
}

/** The shop has an item back that its buyer didn't take. */
function order_returned(array $o): void {
    $why = NOT_TAKEN[$o['back']];
    cancel_order($o, $why, $o['back'] !== 'It’s damaged');
    if (!$o['test']) tell_team(order_ref($o) . " is back at the shop. $why The buyer needs a refund.");
}

/** True only the first time it's asked about something. */
function once(string $what): bool { return (bool) q('INSERT IGNORE INTO limits (k,n,until) VALUES (?,1,?)', [hash('sha256', $what), now() + 4 * DAY_MS])->rowCount(); }

/** Once a minute, looks for orders that are stuck. */
function sweep(): void {
    if ((int) val('SELECT COUNT(*) FROM limits WHERE k=? AND until>?', [hash('sha256', 'sweep'), now()])) return;
    limit('sweep', 1000, 1);
    foreach (rows("SELECT * FROM orders WHERE stage=0 AND paid=1 AND cancelled='' AND film_by<?", [now() + 12 * 3600000]) as $o) {
        $long = hours($h = film_hours(side_of($o)));
        if ($o['film_by'] > now()) {
            // Half of the time has gone.
            if ($o['film_by'] < now() + $h * 1800000 && once("film$o[id]|$o[film_by]")) tell_seller($o, "$o[buyer] is still waiting", 'Film ' . order_ref($o) . ' before ' . date('g:i a', intdiv((int) $o['film_by'], 1000)) . ', or we have to cancel it and return the money');
            continue;
        }
        cancel_order($o, "The shop didn’t film it within $long.");
        tell_seller($o, 'An order was cancelled', order_ref($o) . " wasn’t filmed within $long, so we’re returning the money");
        if (!$o['test']) tell_team(order_ref($o) . ' wasn’t filmed in time and was cancelled. The buyer needs a refund.');
    }
    foreach (rows("SELECT * FROM orders WHERE way='delivery' AND stage=1 AND driver_id IS NULL AND cancelled='' AND test=0 AND packed<? AND packed>?", [now() - 15 * 60000, now() - DAY_MS]) as $o) {
        if (!once("late$o[id]|$o[packed]")) continue;
        tell_team(order_ref($o) . ' has been ready for 15 minutes and no driver has accepted it.', true);
        call_drivers($o);
    }
    foreach (rows("SELECT * FROM orders WHERE way<>'delivery' AND stage=2 AND cancelled='' AND test=0 AND packed<? AND packed>?", [now() - 7 * DAY_MS, now() - 30 * DAY_MS]) as $o)
        if (once("slow$o[id]")) tell_team(order_ref($o) . ' was filmed over 7 days ago, and the buyer still doesn’t have it. Call them both.');
    q('DELETE FROM limits WHERE until<?', [now() - DAY_MS]);
    q('DELETE FROM looks WHERE created<?', [now() - 7 * DAY_MS]);
    q('DELETE FROM mail_sent WHERE created<?', [now() - 2 * DAY_MS]);
}

// ——— Money

/** What a buyer gets back. Someone who changed their mind at the door still pays for the trip. */
function refund_of(array $o): int { return order_total($o) + ((BACK[$o['back']] ?? '') === 'buyer' ? 0 : (int) $o['fee']); }
/** What a shop is due now: delivered orders past the 2 days, less trips we paid for because the item was wrong, at the door or later. */
function shop_dues(int $shop = 0): array {
    $out = [];
    $only = $shop ? " AND shop_id=$shop" : '';
    foreach (rows("SELECT * FROM orders WHERE test=0 AND settled=0 AND ((stage=3 AND cancelled='' AND report='' AND done<?) OR (cancelled<>'' AND (back IN ('It’s the wrong item','It’s damaged') OR done>0)))$only ORDER BY id", [now() - HOLD]) as $o) {
        $d = &$out[(int) $o['shop_id']];
        $d ??= ['sum' => 0, 'less' => 0, 'sold' => 0, 'orders' => []];
        if ($o['cancelled']) $d['less'] += (int) $o['pay']; else { $d['sum'] += order_gets($o); $d['sold']++; }
        $d['orders'][] = (int) $o['id'];
        unset($d);
    }
    return $out;
}
