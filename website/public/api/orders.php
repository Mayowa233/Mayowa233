<?php
/** What happens to an order. The app will make orders with create_order(), as the team's test order does. */
declare(strict_types=1);
defined('MALETE') or exit;

// stage: 0 paid and waiting for the seller to film it, 1 filmed and waiting for a driver, 2 with the driver or ready to collect, 3 with the buyer
// back: why a driver is bringing it back. report: what a buyer said after getting it. settled and refunded: when money left us.

/** We keep the money this long after the buyer has the item, so there's time to say something is wrong. */
const HOLD = 2 * DAY_MS;
const FILM_WITHIN = DAY_MS;
/** Why a buyer sends an item back at the door, and who pays the driver for the trip. */
const BACK = ['It’s the wrong item' => 'seller', 'It’s damaged' => 'seller', 'They changed their mind' => 'buyer'];

function order_ref(array $o): string { return 'MM-' . $o['id']; }
function order_total(array $o): int { return array_sum(array_map(fn ($l) => $l['price'] * $l['qty'], json($o['bits']))); }

/** @param array<array{item: int, label: string, qty: int}> $wants */
function create_order(int $shopId, array $wants, array $o, bool $test = false): int {
    return together(function () use ($shopId, $wants, $o, $test) {
        $lines = [];
        foreach ($wants as $w) {
            $i = one("SELECT * FROM items WHERE id=? AND shop_id=? AND deleted=0 AND status='live' FOR UPDATE", [$w['item'], $shopId]) ?? fail('That item isn’t on sale.');
            $stock = json($i['stock']); $found = false;
            foreach ($stock as &$s) if ($s['label'] === $w['label']) { $found = true; if ($s['left'] < $w['qty']) fail("$i[name] has sold out."); if (!$test) $s['left'] -= $w['qty']; }
            unset($s);
            if (!$found) fail("$i[name] doesn’t come in that size.");
            if (!$test) update('items', (int) $i['id'], ['stock' => json_encode($stock)]);
            $lines[] = ['item' => (int) $i['id'], 'name' => $i['name'], 'photo' => json($i['photos'])[0] ?? '', 'option' => $w['label'] === '' ? '' : "Size $w[label]", 'label' => $w['label'], 'price' => (int) $i['price'], 'qty' => $w['qty']];
        }
        $id = insert('orders', ['shop_id' => $shopId, 'bits' => json_encode($lines, JSON_UNESCAPED_UNICODE), 'code' => code4(), 'test' => (int) $test, 'created' => now()] + $o);
        if (!empty($o['paid'])) order_paid($id);
        return $id;
    });
}

/** The buyer's money has arrived. Sellers never see an order before this. */
function order_paid(int $id): void {
    $o = one('SELECT * FROM orders WHERE id=?', [$id]);
    update('orders', $id, ['paid' => 1, 'film_by' => now() + FILM_WITHIN]);
    $lines = json($o['bits']);
    $what = implode(', ', array_map(fn ($l) => ($l['qty'] > 1 ? "$l[qty] × " : '') . $l['name'] . ($l['option'] ? " ($l[option])" : ''), $lines));
    $title = ($o['test'] ? 'Test order: ' : '') . 'Your item is paid for. Film it now.';
    tell_seller($o, $title, "$o[buyer] paid " . naira(order_total($o)) . " for $what", "\n\nFilm it for 10 seconds, and we’ll send a driver. If you don’t film it within 24 hours, we have to cancel the order and return the money.\n\nFilm it now");
}
/** Tells a seller by phone and by email about one of their orders. */
function tell_seller(array $o, string $title, string $words, string $more = "\n\nSee the order"): void {
    $u = one('SELECT u.id,u.email FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$o['shop_id']]);
    alert((int) $u['id'], $title, "$words.", '/orders/' . order_ref($o));
    email($u['email'], $title, "$words.$more | /orders/" . order_ref($o));
}
/** What the seller gets for an order. */
function due_at(array $o): int { return (int) $o['done'] + HOLD; }

/** A buyer says something is wrong after getting it. Their money stays with us until the team decides. */
function report_order(array $o, string $what): void {
    if ((int) $o['stage'] !== 3 || $o['cancelled'] || $o['settled'] || now() > due_at($o)) fail('The 2 days to report a problem have passed.');
    update('orders', (int) $o['id'], ['report' => $what]);
    tell_seller($o, 'A buyer reported a problem', order_ref($o) . ": $what We’re holding the money while we sort it out");
    tell_team(order_ref($o) . " has a problem after delivery: $what");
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

/** The shop has an item back that its buyer didn't take. */
function order_returned(array $o): void {
    $why = ['It’s the wrong item' => 'The buyer said it was the wrong item.', 'It’s damaged' => 'The buyer said it was damaged.', 'They changed their mind' => 'The buyer changed their mind.'][$o['back']];
    cancel_order($o, $why, $o['back'] !== 'It’s damaged');
    if (!$o['test']) tell_team(order_ref($o) . " is back at the shop. $why The buyer needs a refund.");
}

/** True only the first time it's asked about something. */
function once(string $what): bool { return (bool) q('INSERT IGNORE INTO limits (k,n,until) VALUES (?,1,?)', [hash('sha256', $what), now() + 4 * DAY_MS])->rowCount(); }

/** Once a minute, looks for orders that are stuck. */
function sweep(): void {
    if ((int) val('SELECT COUNT(*) FROM limits WHERE k=? AND until>?', [hash('sha256', 'sweep'), now()])) return;
    limit('sweep', 1000, 1);
    foreach (rows("SELECT * FROM orders WHERE stage=0 AND paid=1 AND cancelled='' AND film_by<?", [now() + FILM_WITHIN / 2]) as $o) {
        if ($o['film_by'] > now()) {
            if (once("film$o[id]|$o[film_by]")) tell_seller($o, "$o[buyer] is still waiting", 'Film ' . order_ref($o) . ' before ' . date('g:i a', intdiv((int) $o['film_by'], 1000)) . ', or we have to cancel it and return the money');
            continue;
        }
        cancel_order($o, 'The shop didn’t film it within 24 hours.');
        tell_seller($o, 'An order was cancelled', order_ref($o) . ' wasn’t filmed within 24 hours, so we’re returning the money');
        if (!$o['test']) tell_team(order_ref($o) . ' wasn’t filmed in time and was cancelled. The buyer needs a refund.');
    }
    foreach (rows("SELECT * FROM orders WHERE way='delivery' AND stage=1 AND driver_id IS NULL AND cancelled='' AND test=0 AND packed<? AND packed>?", [now() - 15 * 60000, now() - DAY_MS]) as $o) {
        if (!once("late$o[id]|$o[packed]")) continue;
        tell_team(order_ref($o) . ' has been ready for 15 minutes and no driver has accepted it.');
        call_drivers($o);
    }
    q('DELETE FROM limits WHERE until<?', [now() - DAY_MS]);
}

// ——— Money

/** What a buyer gets back. Someone who changed their mind at the door still pays for the trip. */
function refund_of(array $o): int { return order_total($o) + ((BACK[$o['back']] ?? '') === 'buyer' ? 0 : (int) $o['fee']); }
/** What a shop is due now: delivered orders past the 2 days, less trips we paid for because the item was wrong. */
function shop_dues(int $shop = 0): array {
    $out = [];
    $only = $shop ? " AND shop_id=$shop" : '';
    foreach (rows("SELECT * FROM orders WHERE test=0 AND settled=0 AND ((stage=3 AND cancelled='' AND report='' AND done<?) OR (cancelled<>'' AND back IN ('It’s the wrong item','It’s damaged')))$only ORDER BY id", [now() - HOLD]) as $o) {
        $d = &$out[(int) $o['shop_id']];
        $d ??= ['sum' => 0, 'less' => 0, 'sold' => 0, 'orders' => []];
        if ($o['cancelled']) $d['less'] += (int) $o['pay']; else { $d['sum'] += order_total($o); $d['sold']++; }
        $d['orders'][] = (int) $o['id'];
        unset($d);
    }
    return $out;
}
