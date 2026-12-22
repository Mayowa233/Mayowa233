<?php
/** What happens to an order. The app will make orders with create_order(), as the team's test order does. */
declare(strict_types=1);
defined('MALETE') or exit;

// stage: 0 to pack, 1 packed and waiting for a rider, 2 with the rider or ready to collect, 3 with the buyer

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
        $id = insert('orders', ['shop_id' => $shopId, 'bits' => json_encode($lines, JSON_UNESCAPED_UNICODE), 'code' => code4(), 'hand_code' => code4(), 'test' => (int) $test, 'created' => now()] + $o);
        $owner = one('SELECT u.id,u.email,s.name FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$shopId]);
        $what = implode(', ', array_map(fn ($l) => ($l['qty'] > 1 ? "$l[qty] × " : '') . $l['name'] . ($l['option'] ? " ($l[option])" : ''), $lines));
        $t = $test ? 'Test order: ' : '';
        email($owner['email'], "{$t}New order from " . first_name($o['buyer']), "$o[buyer] ordered $what from $owner[name].\n\nPack it, take a photo of what goes in the bag, then tell us it’s ready.\n\nSee the order | /orders/MM-$id");
        alert((int) $owner['id'], "{$t}New order from " . first_name($o['buyer']), $what, "/orders/MM-$id");
        return $id;
    });
}

/** Tells every approved driver who is on duty. */
function call_drivers(array $o): void {
    $shop = one('SELECT name,area FROM shops WHERE id=?', [$o['shop_id']]);
    $t = $o['test'] ? 'Test delivery' : 'Delivery available';
    $pay = $o['pay'] ? ' You earn ' . naira((int) $o['pay']) . '.' : '';
    foreach (rows("SELECT u.id,u.email,d.by_email FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.status='approved' AND d.on_duty=1 AND u.blocked=0 LIMIT 300") as $d) {
        alert((int) $d['id'], $t, "$shop[name] to $o[place].$pay", '/drive');
        if ($d['by_email']) email($d['email'], "$t: $shop[name] to $o[place]", "A bag is ready to collect.\n\nFrom: $shop[name], $shop[area]\nTo: $o[place]$pay\n\nThe first driver to accept gets it.\n\nSee the delivery | /drive");
    }
}

/** The driver a seller or the team should expect. */
function driver_card(?int $id): ?array {
    if (!$id) return null;
    $d = one('SELECT u.name,u.phone,u.id uid,d.vehicle,d.plate,d.papers FROM drivers d JOIN users u ON u.id=d.user_id WHERE d.id=?', [$id]);
    return $d ? ['name' => $d['name'], 'phone' => phone_text($d['phone']), 'vehicle' => $d['vehicle'], 'plate' => $d['plate'], 'face' => photo_url(json($d['papers'])['face'] ?? '')] : null;
}
function finish_order(int $id): void { update('orders', $id, ['stage' => 3, 'paid' => 1, 'done' => now(), 'problem' => '']); }

/** Puts back what a cancelled order had taken. */
function cancel_order(array $o, string $why): void {
    together(function () use ($o, $why) {
        if (!q("UPDATE orders SET cancelled=?, problem='' WHERE id=? AND cancelled='' AND stage<3", [$why, $o['id']])->rowCount()) return;
        if ($o['test']) return;
        foreach (json($o['bits']) as $l) {
            if (!$i = one('SELECT id,stock FROM items WHERE id=? FOR UPDATE', [$l['item']])) continue;
            $stock = json($i['stock']);
            foreach ($stock as &$s) if ($s['label'] === $l['label']) $s['left'] += $l['qty'];
            unset($s);
            update('items', (int) $i['id'], ['stock' => json_encode($stock)]);
        }
    });
}

/** Once a minute, looks for packed bags nobody has accepted, and tells the team once about each. */
function sweep(): void {
    if ((int) val('SELECT COUNT(*) FROM limits WHERE k=? AND until>?', [hash('sha256', 'sweep'), now()])) return;
    limit('sweep', 1000, 1);
    foreach (rows("SELECT * FROM orders WHERE way='delivery' AND stage=1 AND driver_id IS NULL AND cancelled='' AND test=0 AND packed<? AND packed>?", [now() - 15 * 60000, now() - DAY_MS]) as $o) {
        if (!q('INSERT IGNORE INTO limits (k,n,until) VALUES (?,1,?)', [hash('sha256', "late$o[id]"), now() + 2 * DAY_MS])->rowCount()) continue;
        tell_team(order_ref($o) . ' has been packed for 15 minutes and no driver has accepted it.');
        call_drivers($o);
    }
    q('DELETE FROM limits WHERE until<?', [now() - DAY_MS]);
}
