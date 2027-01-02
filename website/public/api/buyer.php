<?php
/** The buyer's side, which is all in the app: what's on sale, paying, following an order, and the wallet. */
declare(strict_types=1);
defined('MALETE') or exit;

// ——— What's on sale

/** The stars given to each shop and each item: how many, and their sum. */
function stars(): array {
    $out = ['shop' => [], 'item' => []];
    $add = function (string $k, int $id, int $n) use (&$out) { $out[$k][$id] ??= [0, 0]; $out[$k][$id][0]++; $out[$k][$id][1] += $n; };
    foreach (rows('SELECT shop_id,items,stars FROM reviews WHERE hidden=0') as $r) { $add('shop', (int) $r['shop_id'], (int) $r['stars']); foreach (explode(',', $r['items']) as $i) $add('item', (int) $i, (int) $r['stars']); }
    return $out;
}
function rated(?array $s): array { return ['count' => $s[0] ?? 0, 'rating' => $s && $s[0] ? round($s[1] / $s[0], 1) : 0]; }
function pay_bank(): ?array { return json(setting('pay_bank')) ?: null; }
function front(): array {
    $stars = stars();
    // The newest ones, and everything that's boosted, however old it is.
    $items = rows("SELECT i.* FROM items i JOIN shops s ON s.id=i.shop_id LEFT JOIN (SELECT DISTINCT item_id FROM boosts WHERE ends>?) b ON b.item_id=i.id WHERE i.status='live' AND i.deleted=0 AND s.blocked=0 ORDER BY b.item_id IS NULL, i.id DESC LIMIT 1500", [now()]);
    usort($items, fn ($a, $b) => $b['id'] <=> $a['id']); $on = boosted();
    $shops = rows("SELECT * FROM shops s WHERE blocked=0 AND EXISTS (SELECT 1 FROM items i WHERE i.shop_id=s.id AND i.status='live' AND i.deleted=0) ORDER BY id DESC");
    return [
        'shops' => array_map(fn ($s) => ['id' => (int) $s['id']] + hours_now($s) + ['badge' => (int) $s['badge'] === 3, 'since' => (int) $s['created']] + shop_out($s) + rated($stars['shop'][$s['id']] ?? null), $shops),
        'items' => array_map(fn ($i) => ['id' => (int) $i['id'], 'shop' => (int) $i['shop_id'], 'name' => $i['name'], 'kind' => $i['kind'], 'price' => with_fee((int) $i['price']), 'was' => $i['was'] ? with_fee((int) $i['was']) : 0, 'about' => $i['about'], 'large' => (bool) $i['large'], 'used' => (bool) $i['used'], 'sealed' => (bool) $i['sealed'],
            'photos' => array_map('photo_url', json($i['photos']) ?: [first_photo($i)]), 'stock' => json($i['stock']), 'at' => (int) $i['created']] + rated($stars['item'][$i['id']] ?? null) + (isset($on[$i['id']]) ? ['boost' => $on[$i['id']]['power']] : []), $items),
        'app' => app_out(), 'delivery' => DELIVERY['market'], 'foodDelivery' => DELIVERY['food'], 'roads' => array_values(array_filter(explode(',', setting('roads')))), 'transfer' => (bool) pay_bank(), 'early' => !pay_bank() && !launched(), 'google' => setting('google_client') ?: null];
}

/** Where the app is published. It sends people on to the newest build. */
const APP_AT = 'https://github.com/Mayowa233/Mayowa233/releases/latest';
/** What phones hear about: the app a manager last pushed, never one that's only been published. The download is always the
 * newest. A build older than "least" has to be changed first. */
function app_out(): ?array {
    $a = json(setting('app')) + ['build' => 0, 'pushed' => 0, 'least' => 0, 'url' => '']; $to = max((int) $a['pushed'], (int) $a['least']);
    return $to && $a['url'] !== '' ? ['build' => $to, 'least' => (int) $a['least'], 'url' => (string) $a['url']] : null;
}
/** Every few minutes, looks for a newer app where they're published, so it can be pushed from the admin. */
function newer_app(): void {
    if (!($at = config('app_at', APP_AT)) || !once_in('app', 5)) return;
    $c = curl_init($at); curl_setopt_array($c, [CURLOPT_NOBODY => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 6, CURLOPT_FOLLOWLOCATION => false]);
    curl_exec($c); $to = (string) curl_getinfo($c, CURLINFO_REDIRECT_URL);
    if (preg_match('~^(https://\S+)/tag/build-(\d+)$~', $to, $m) && (int) $m[2] > (int) (json(setting('app'))['build'] ?? 0)) set_setting('app', json_encode(['build' => (int) $m[2], 'url' => "$m[1]/download/build-$m[2]/malete-marketplace.apk"] + json(setting('app'))));
}

/** The addresses that really are our website. Some networks can't always find us by name, and the app tries these. */
function check_roads(): void {
    $host = (string) parse_url(site(), PHP_URL_HOST); $good = [];
    if (!str_starts_with(site(), 'https://') || !once_in('roads', 6 * 60)) return;
    $all = array_unique(array_merge(...array_map(fn ($n) => gethostbynamel($n) ?: [], [$host, "www.$host", "ftp.$host"])));
    foreach (array_slice($all, 0, 8) as $ip) {
        $c = curl_init("https://$host/api/me"); curl_setopt_array($c, [CURLOPT_RESOLVE => ["$host:443:$ip"], CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 6, CURLOPT_FOLLOWLOCATION => false]);
        $say = curl_exec($c); if ((int) curl_getinfo($c, CURLINFO_RESPONSE_CODE) === 200 && is_array(json_decode((string) $say, true))) $good[] = $ip;
    }
    if ($good) set_setting('roads', implode(',', $good));
}

// ——— What they keep

function saved(int $user, string $kind): array { return array_map('intval', array_column(rows('SELECT thing FROM saves WHERE user_id=? AND kind=? ORDER BY created, thing', [$user, $kind]), 'thing')); }
function kept(int $user): array { return ['items' => saved($user, 'item'), 'shops' => saved($user, 'shop'), 'places' => json(val('SELECT places FROM users WHERE id=?', [$user]) ?: null)]; }
/** People who follow a shop hear about something new in it, at most once a day for each shop. */
function tell_followers(int $shop, string $what, string $url): void {
    $s = one('SELECT * FROM shops WHERE id=? AND blocked=0', [$shop]); $who = $s ? rows("SELECT user_id FROM saves WHERE kind='shop' AND thing=? AND user_id<>? LIMIT 2000", [$shop, $s['user_id']]) : [];
    if (!$who || !once_in("new|$shop", 24 * 60)) return;
    foreach ($who as $w) alert((int) $w['user_id'], "New from $s[name]", $what, $url, 'message');
}

// ——— The wallet

function wallet_of(int $user): int { return (int) val('SELECT COALESCE(SUM(sum),0) FROM wallet WHERE user_id=?', [$user]); }
/** Every naira in or out is its own line, so the balance is always their sum. */
function wallet_add(int $user, int $sum, string $why, int $order = 0): void { insert('wallet', ['user_id' => $user, 'sum' => $sum, 'why' => $why, 'order_id' => $order, 'created' => now()]); }
/** Nobody can spend the same money twice, because the second request waits here for the first. */
function lock_wallet(int $user): int { q('SELECT id FROM users WHERE id=? FOR UPDATE', [$user]); return wallet_of($user); }
function wallet_out(int $user): array {
    return ['sum' => wallet_of($user), 'lines' => array_map(fn ($w) => ['id' => (int) $w['id'], 'sum' => (int) $w['sum'], 'why' => $w['why'], 'at' => (int) $w['created']], rows('SELECT * FROM wallet WHERE user_id=? ORDER BY id DESC LIMIT 100', [$user])),
        'cashouts' => array_map(fn ($c) => ['id' => (int) $c['id'], 'sum' => (int) $c['sum'], 'bank' => json($c['bank']), 'status' => $c['status'], 'note' => $c['note'], 'at' => (int) $c['created'], 'done' => (int) $c['done']], rows('SELECT * FROM cashouts WHERE user_id=? ORDER BY id DESC LIMIT 20', [$user]))];
}

// ——— Paying

/** How long someone has to say that they've sent a transfer. The things they chose are kept for them until then. */
const PAY_WITHIN = 3600000;
function orders_of(array $payment): array { return rows('SELECT * FROM orders WHERE payment_id=? ORDER BY id', [$payment['id']]); }
function payment_ref(array $p): string { return 'MM-' . val('SELECT MIN(id) FROM orders WHERE payment_id=?', [$p['id']]); }
function payment_out(array $p): array {
    return ['id' => (int) $p['id'], 'ref' => payment_ref($p), 'sum' => (int) $p['sum'], 'wallet' => (int) $p['wallet'], 'status' => $p['status'], 'until' => $p['created'] + PAY_WITHIN, 'sender' => $p['sender'], 'at' => (int) $p['created']];
}
/** The transfer arrived, so the shops hear about their orders. */
function payment_in(array $p): bool {
    return together(function () use ($p) {
        if (!q("UPDATE payments SET status='paid', done=? WHERE id=? AND status IN ('waiting','said')", [now(), $p['id']])->rowCount()) return false;
        foreach (orders_of($p) as $o) if ($o['cancelled'] === '') order_paid((int) $o['id']);
        return true;
    });
}
/** It never arrived, so the shops get their stock back, and anything paid from the wallet goes back there. */
function payment_off(array $p, string $why = 'It wasn’t paid for.'): bool {
    return together(function () use ($p, $why) {
        if (!q("UPDATE payments SET status='never', done=? WHERE id=? AND status IN ('waiting','said')", [now(), $p['id']])->rowCount()) return false;
        foreach (orders_of($p) as $o) cancel_order($o, $why);
        forget_answer((int) $p['user_id'], 'buy');
        if ($p['wallet']) wallet_add((int) $p['user_id'], (int) $p['wallet'], 'Returned for ' . payment_ref($p));
        return true;
    });
}
/** One order for each shop, and one payment for all of them. */
function buy(): array {
    $m = me(); staying(); limit("buy|$m[id]", 30, 60);
    $parts = array_values(array_filter(array_slice(is_array(input()['parts'] ?? null) ? input()['parts'] : [], 0, 10), 'is_array')) ?: fail('There’s nothing to buy yet.');
    $far = (bool) array_filter($parts, fn ($p) => ($p['way'] ?? '') !== 'pickup');
    $name = text('name', 80); $phone = phone(text('phone', 30)); $place = text('place', 200);
    check(['name' => mb_strlen($name) < 2 ? 'Enter your full name' : false, 'phone' => !$phone ? 'Enter an 11-digit number, like 0803 000 0000' : false, 'place' => $far && mb_strlen($place) < 4 ? 'Say where to bring it' : false]);
    $id = together(function () use ($m, $parts, $name, $phone, $place) {
        $have = lock_wallet((int) $m['id']); $total = 0; $ids = []; $old = 0;
        $pay = insert('payments', ['user_id' => $m['id'], 'status' => 'waiting', 'created' => now()]);
        foreach ($parts as $p) {
            $shop = one('SELECT * FROM shops WHERE id=? AND blocked=0', [(int) ($p['shop'] ?? 0)]) ?? fail('This shop has closed.');
            if ($shop['user_id'] === $m['id']) fail('This is your own shop.');
            $h = hours_now($shop); if (!$h['open']) fail("$shop[name] is closed" . ($h['opensAt'] ? '. It opens ' . when_text($h['opensAt']) : ' for now') . '.', 409);
            $way = in_array($p['way'] ?? '', ['delivery', 'pickup', 'seller'], true) ? $p['way'] : 'delivery'; if ($way === 'pickup' && !$shop['pickup']) fail("$shop[name] doesn’t do pickups.");
            $wants = [];
            foreach (array_slice(is_array($p['lines'] ?? null) ? $p['lines'] : [], 0, 30) as $l) $wants[] = ['item' => (int) ($l['item'] ?? 0), 'label' => mb_substr((string) ($l['label'] ?? ''), 0, 12), 'qty' => max(1, min(50, (int) ($l['qty'] ?? 1)))];
            if (!$wants) fail('There’s nothing to buy yet.');
            $note = mb_substr(trim((string) preg_replace('/\p{C}+/u', ' ', is_string($p['note'] ?? null) ? $p['note'] : '')), 0, 300);
            $ids[] = $n = create_order((int) $shop['id'], $wants, ['buyer_id' => $m['id'], 'buyer' => $name, 'buyer_phone' => $phone, 'way' => $way, 'place' => $way === 'pickup' ? '' : $place, 'note' => $note, 'payment_id' => $pay]);
            q('DELETE FROM reminds WHERE user_id=? AND shop_id=?', [$m['id'], $shop['id']]);
            $o = one('SELECT * FROM orders WHERE id=?', [$n]); $total += order_total($o) + (int) $o['fee'];
            // Apps before build 26 add the Marketplace's delivery fee for food too.
            if ($o['way'] === 'delivery') $old += DELIVERY['market'] - (int) $o['fee'];
        }
        if (!in_array(number_big('total'), [$total, $total + $old], true)) fail('A price has changed since you opened this page. Look at it again.', 409);
        $use = yes('wallet') ? min($total, max(0, $have)) : 0; $rest = $total - $use;
        if ($rest && !pay_bank()) fail(launched() ? 'We can’t take transfers yet. Please try again soon.' : 'Orders open on launch day.', 409);
        if ($use) wallet_add((int) $m['id'], -$use, 'Paid for ' . implode(', ', array_map(fn ($i) => "MM-$i", $ids)), $ids[0]);
        update('payments', $pay, ['sum' => $rest, 'wallet' => $use]);
        if (!$rest) payment_in(one('SELECT * FROM payments WHERE id=?', [$pay]));
        return $pay;
    });
    if (($m['phone'] ?? '') === '' && !val('SELECT COUNT(*) FROM users WHERE phone=?', [$phone])) update('users', (int) $m['id'], ['phone' => $phone]);
    return ['payment' => payment_out(one('SELECT * FROM payments WHERE id=?', [$id]))] + buyer_state();
}
function my_payment(): array { return one('SELECT * FROM payments WHERE id=? AND user_id=?', [number('payment'), me()['id']]) ?? fail('We can’t find that payment.', 404); }

// ——— Following an order

function my_buy(): array { return one('SELECT * FROM orders WHERE id=? AND buyer_id=?', [(int) preg_replace('/\D/', '', text('id')), me()['id']]) ?? fail('We can’t find that order.', 404); }
/** Until the shop accepts. */
function can_cancel(array $o): bool { return $o['paid'] && $o['cancelled'] === '' && !(int) $o['stage'] && !$o['accepted']; }
function buy_out(array $o): array {
    return ['id' => order_ref($o), 'shop' => (int) $o['shop_id'], 'shopName' => $o['shop'], 'side' => $o['side'], 'area' => $o['area'], 'shopPhone' => $o['way'] === 'delivery' && !self_brought($o) ? null : phone_text($o['shop_phone']), 'way' => $o['way'], 'name' => $o['buyer'], 'phone' => phone_text($o['buyer_phone']), 'place' => $o['place'], 'note' => $o['note'],
        'lines' => array_map(fn ($l) => ['item' => (int) $l['item'], 'name' => $l['name'], 'photo' => photo_url($l['photo']), 'label' => $l['label'] ?? '', 'price' => (int) $l['price'], 'qty' => (int) $l['qty']], json($o['bits'])), 'fee' => (int) $o['fee'], 'total' => order_total($o) + (int) $o['fee'],
        'paid' => (bool) $o['paid'], 'payment' => (int) $o['payment_id'], 'stage' => (int) $o['stage'], 'accepted' => (int) $o['accepted'], 'answerBy' => (int) $o['answer_by'], 'waitDay' => (int) $o['wait_day'], 'waitOk' => (bool) $o['wait_ok'], 'code' => $o['paid'] && $o['cancelled'] === '' ? $o['code'] : '', 'canCancel' => can_cancel($o),
        'cancelled' => $o['cancelled'] ?: null, 'back' => $o['refunded'] ? refund_of($o) : 0, 'coming' => $o['back'] !== '', 'at' => (int) $o['created'], 'packed' => (int) $o['packed'], 'taken' => (int) $o['taken'], 'collected' => (int) $o['collected'], 'done' => (int) $o['done'], 'dueAt' => (int) $o['done'] ? due_at($o) : 0, 'report' => $o['report'] ?: null, 'stars' => (int) $o['stars'], 'test' => (bool) $o['test'],
        'self' => self_brought($o), 'driver' => bringer($o)];
}
function buyer_state(): array {
    $m = me(); $id = (int) $m['id'];
    $chats = rows('SELECT c.*, s.name shop FROM chats c JOIN shops s ON s.id=c.shop_id WHERE c.buyer_id=? ORDER BY c.last DESC LIMIT 60', [$id]); $words = [];
    if ($chats) foreach (rows('SELECT * FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY chat_id ORDER BY id DESC) n FROM messages WHERE chat_id IN (' . implode(',', array_column($chats, 'id')) . ')) t WHERE n<=60 ORDER BY id') as $w)
        $words[$w['chat_id']][] = ['me' => !$w['by_shop'], 'text' => $w['words'], 'auto' => (bool) $w['auto'], 'at' => (int) $w['created']];
    return ['mine' => who($id) + [
        'wallet' => wallet_out($id),
        // Orders that were never paid for aren't shown once their time has run out.
        'orders' => array_map('buy_out', rows("SELECT o.*, s.name shop, s.side, s.area, u.phone shop_phone, COALESCE(r.stars,0) stars FROM orders o JOIN shops s ON s.id=o.shop_id JOIN users u ON u.id=s.user_id LEFT JOIN reviews r ON r.order_id=o.id WHERE o.buyer_id=? AND (o.paid=1 OR o.cancelled='') ORDER BY o.id DESC LIMIT 100", [$id])),
        'payments' => array_map('payment_out', rows("SELECT * FROM payments WHERE user_id=? AND status IN ('waiting','said') ORDER BY id DESC", [$id])), 'bank' => pay_bank(),
        'chats' => array_map(fn ($c) => ['id' => (string) $c['id'], 'shop' => (int) $c['shop_id'], 'shopName' => $c['shop'], 'item' => $c['item_id'] ? (int) $c['item_id'] : null, 'order' => $c['order_id'] ? "MM-$c[order_id]" : null, 'unread' => (int) $c['buyer_unread'], 'messages' => $words[$c['id']] ?? []], $chats),
        'bells' => array_map('bell_out', rows('SELECT * FROM bells WHERE user_id=? ORDER BY id DESC LIMIT 60', [$id])),
        'kept' => kept($id), 'reminds' => array_map('strval', array_column(rows('SELECT shop_id FROM reminds WHERE user_id=?', [$id]), 'shop_id')),
    ]];
}

// ——— Google

/** Checks that Google really wrote this, for us, just now. Google changes its keys, so they're fetched again when one is new. */
function google_says(string $token): array {
    $client = setting('google_client') ?: fail('Logging in with Google isn’t set up yet. Use your email.');
    $part = explode('.', $token); $un = fn (string $s) => (string) base64_decode(strtr($s, '-_', '+/'));
    $bad = fn () => fail('Google couldn’t log you in. Try again, or use your email.');
    if (count($part) !== 3 || strlen($token) > 4000) $bad();
    $head = json($un($part[0])); $say = json($un($part[1])); $kid = (string) ($head['kid'] ?? '');
    $keys = json(setting('google_keys'));
    if (!isset($keys[$kid])) {
        limit('googlekeys', 30, 60);
        $c = curl_init(config('google_keys', 'https://www.googleapis.com/oauth2/v1/certs')); curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 10]);
        $keys = json((string) curl_exec($c)); if ($keys) set_setting('google_keys', json_encode($keys));
    }
    if (($head['alg'] ?? '') !== 'RS256' || !isset($keys[$kid]) || openssl_verify("$part[0].$part[1]", $un($part[2]), $keys[$kid], OPENSSL_ALGO_SHA256) !== 1) $bad();
    if (!in_array($say['iss'] ?? '', ['https://accounts.google.com', 'accounts.google.com'], true) || ($say['aud'] ?? '') !== $client || ($say['exp'] ?? 0) < time() || empty($say['email_verified']) || empty($say['sub'])) $bad();
    return $say;
}
/** Logs someone in with Google, and makes their account the first time. */
function google_in(): array {
    limit('google|' . ip(), 60, 15); $g = google_says(raw_password('token')); $email = mb_strtolower((string) $g['email']);
    $u = one('SELECT * FROM users WHERE google=?', [$g['sub']]) ?? one('SELECT * FROM users WHERE email=?', [$email]); $new = !$u;
    if ($u && $u['blocked']) fail('This account is paused. Reply to our last email so we can sort it out.', 403);
    if ($new) $id = insert('users', ['name' => mb_substr(trim((string) ($g['name'] ?? '')) ?: explode('@', $email)[0], 0, 80), 'email' => $email, 'pass' => '', 'google' => $g['sub'], 'email_ok' => 1, 'terms' => TERMS, 'terms_at' => now(), 'created' => now()]);
    else {
        $id = (int) $u['id'];
        // Whoever typed this address before it was checked may not be the person who owns it.
        if (!$u['email_ok']) { update('users', $id, ['pass' => '', 'email_ok' => 1]); q('DELETE FROM sessions WHERE user_id=?', [$id]); }
        if (!$u['google']) update('users', $id, ['google' => $g['sub']]);
    }
    start_session($id, true);
    return ['who' => who($id), 'new' => $new];
}

function buyer_routes(): array {
    return [
        // Everything on sale. A phone that already has it only hears that nothing has changed.
        'GET front' => function () {
            $all = front(); $tag = '"' . md5(json_encode($all)) . '"';
            header("ETag: $tag");
            // Whoever packs it smaller on the way puts W/ in front.
            if (preg_replace('~^W/~', '', $_SERVER['HTTP_IF_NONE_MATCH'] ?? '') === $tag) { http_response_code(304); exit; }
            return $all;
        },
        'GET reviews' => function () {
            $item = (int) ($_GET['item'] ?? 0); $shop = (int) ($_GET['shop'] ?? 0);
            $r = $item ? rows("SELECT * FROM reviews WHERE FIND_IN_SET(?, items) AND hidden=0 ORDER BY id DESC LIMIT 60", [$item]) : rows('SELECT * FROM reviews WHERE shop_id=? AND hidden=0 ORDER BY id DESC LIMIT 60', [$shop]);
            return ['reviews' => array_map(fn ($r) => ['name' => first_name($r['name']), 'stars' => (int) $r['stars'], 'words' => $r['words'], 'at' => (int) $r['created']], $r)];
        },
        'POST google' => fn () => google_in(),
        'GET buyer/state' => fn () => buyer_state(),
        'POST buy' => fn () => buy(),
        // Tells them when a closed shop opens.
        'POST buyer/remind' => function () {
            $m = me(); $shop = (int) (val('SELECT id FROM shops WHERE id=? AND blocked=0', [number('shop')]) ?: fail('We can’t find that shop.', 404));
            if (yes('on')) q('INSERT IGNORE INTO reminds (user_id,shop_id,created) VALUES (?,?,?)', [$m['id'], $shop, now()]); else q('DELETE FROM reminds WHERE user_id=? AND shop_id=?', [$m['id'], $shop]);
            return buyer_state();
        },
        'POST buy/sent' => function () {
            $p = my_payment(); $from = text('sender', 80);
            check(['sender' => mb_strlen($from) < 2 ? 'Enter the name on the account you sent it from' : false]);
            if (!q("UPDATE payments SET status='said', sender=?, said=? WHERE id=? AND status='waiting'", [$from, now(), $p['id']])->rowCount() && $p['status'] !== 'said') fail($p['status'] === 'paid' ? 'We have your money already.' : 'The time to pay has run out. If you’ve sent the money, message us with your order number.', 409);
            if ($p['status'] === 'waiting') tell_team("$from says they sent " . naira((int) $p['sum']) . ' for ' . payment_ref($p) . '. Check the bank, then confirm it.', true);
            return buyer_state();
        },
        'POST buy/off' => function () { $p = my_payment(); if ($p['status'] !== 'waiting' || !payment_off($p, 'You didn’t pay for it.')) fail('This payment has moved on.', 409); return buyer_state(); },
        'POST buy/cancel' => function () {
            $o = my_buy();
            if ($o['accepted'] && $o['cancelled'] === '') fail('The shop has accepted this order, so it can’t be cancelled now.', 409);
            if (!can_cancel($o) || !cancel_order($o, 'The buyer cancelled it.', true, ' AND accepted=0', true)) fail('This order can’t be cancelled now.', 409);
            forget_answer((int) $o['buyer_id'], 'buy');
            tell_seller($o, 'An order was cancelled', "$o[buyer] cancelled " . order_ref($o) . ', so you don’t need to send it', kind: 'problem');
            return buyer_state();
        },
        // The shop will have it in a few days, and the buyer is fine with that.
        'POST buy/wait' => function () {
            $o = my_buy(); if (!can_cancel($o) || !$o['wait_day']) fail(MOVED, 409);
            if (!$o['wait_ok']) { update('orders', (int) $o['id'], ['wait_ok' => 1]); tell_seller($o, "$o[buyer] will wait", 'They’re happy to wait for ' . order_ref($o) . ' until ' . day_text((int) $o['wait_day']) . '. You can accept it any time before that', email: false); }
            return buyer_state();
        },
        'POST buy/report' => function () {
            $o = my_buy(); $what = text('what', 300, true); check(['what' => mb_strlen($what) < 5 ? 'Tell us what’s wrong with it' : false]);
            report_order($o, $what); return buyer_state();
        },
        'POST buy/rate' => function () {
            $o = my_buy(); $n = number('stars'); if ((int) $o['stage'] !== 3 || $o['test']) fail('You can rate an order once you have it.');
            check(['stars' => $n < 1 || $n > 5 ? 'Choose from 1 to 5 stars' : false]);
            q('INSERT INTO reviews (order_id,shop_id,user_id,name,items,stars,words,created) VALUES (?,?,?,?,?,?,?,?) ON DUPLICATE KEY UPDATE stars=VALUES(stars), words=VALUES(words)',
                [$o['id'], $o['shop_id'], $o['buyer_id'], $o['buyer'], implode(',', array_unique(array_column(json($o['bits']), 'item'))), $n, hide_accounts(text('words', 600, true))[0], now()]);
            if ($n === 5 && !val('SELECT hidden FROM reviews WHERE order_id=?', [$o['id']])) earn_for($o, 'stars'); else unearn($o, 'stars');
            return buyer_state();
        },

        'POST buyer/chat' => function () {
            $m = me(); $order = (int) preg_replace('/\D/', '', text('order')); $o = $order ? one('SELECT * FROM orders WHERE id=? AND buyer_id=? AND paid=1', [$order, $m['id']]) : null;
            if ($order && !$o) fail('We can’t find that order.', 404);
            $shop = $o ? (int) $o['shop_id'] : (int) (val('SELECT id FROM shops WHERE id=? AND blocked=0', [number('shop')]) ?: fail('We can’t find that shop.', 404));
            $item = number('item') && val('SELECT COUNT(*) FROM items WHERE id=? AND shop_id=?', [number('item'), $shop]) ? number('item') : null;
            // One conversation about each order, and one for everything else.
            $id = $o ? chat_of($o) : (int) (val('SELECT id FROM chats WHERE shop_id=? AND buyer_id=? AND order_id IS NULL', [$shop, $m['id']]) ?: insert('chats', ['shop_id' => $shop, 'buyer_id' => $m['id'], 'buyer' => $m['name'], 'last' => now()]));
            if ($item) update('chats', $id, ['item_id' => $item]);
            return ['chat' => (string) $id] + buyer_state();
        },
        'POST buyer/chat/send' => function () {
            $m = me(); $c = one('SELECT * FROM chats WHERE id=? AND buyer_id=?', [number('id'), $m['id']]) ?? fail('We can’t find that conversation.', 404);
            limit("say$m[id]", 120, 10); $t = text('text', 1000, true); if ($t === '') fail('Write a message first.');
            [$t, $hid] = hide_accounts($t);
            insert('messages', ['chat_id' => $c['id'], 'by_shop' => 0, 'words' => $t, 'created' => now()]);
            q('UPDATE chats SET last=?, unread=unread+1, buyer_unread=0 WHERE id=?', [now(), $c['id']]);
            alert((int) val('SELECT user_id FROM shops WHERE id=?', [$c['shop_id']]), first_name($c['buyer']), $t, "/chats/$c[id]", 'message');
            return ['hid' => $hid] + buyer_state();
        },
        'POST buyer/chat/read' => function () { q('UPDATE chats SET buyer_unread=0 WHERE id=? AND buyer_id=?', [number('id'), me()['id']]); return buyer_state(); },

        // Money in the wallet can be spent here, or sent to a bank. Someone on the team sends it.
        'POST wallet/cashout' => function () {
            $m = me(); limit("cashout$m[id]", 10, 60); $sum = number('sum'); $bank = bank_sent();
            check((bank_rules() ?: ['bank' => $bank ? false : 'Enter the bank’s name']) + ['sum' => $sum < 100 ? 'Enter at least ₦100' : false]);
            together(function () use ($m, $sum, $bank) {
                if (lock_wallet((int) $m['id']) < $sum) check(['sum' => 'You don’t have that much in your wallet']);
                insert('cashouts', ['user_id' => $m['id'], 'sum' => $sum, 'bank' => json_encode($bank, JSON_UNESCAPED_UNICODE), 'status' => 'waiting', 'created' => now()]);
                wallet_add((int) $m['id'], -$sum, "Sent to $bank[bank]");
            });
            tell_team("$m[name] asked for " . naira($sum) . ' from their wallet.');
            return buyer_state();
        },
        'POST me/edit' => function () {
            $m = me(); $name = text('name', 80); $phone = phone(text('phone', 30));
            check(['name' => mb_strlen($name) < 2 ? 'Enter your full name' : false, 'phone' => text('phone') === '' && !$m['phone'] ? false : (!$phone ? 'Enter an 11-digit number, like 0803 000 0000' : (val('SELECT COUNT(*) FROM users WHERE phone=? AND id<>?', [$phone, $m['id']]) ? 'Another account uses this number' : false))]);
            update('users', (int) $m['id'], ['name' => $name] + ($phone ? ['phone' => $phone] : []));
            return ['who' => who((int) $m['id'])];
        },
        // What they've saved, the shops they follow and where they live, all at once. The phone sends it after a change.
        'POST me/saved' => function () {
            $m = me(); $id = (int) $m['id']; limit("saved$id", 240, 60);
            $ids = fn (string $k) => array_slice(array_values(array_unique(array_filter(array_map('intval', is_array(input()[$k] ?? null) ? array_filter(input()[$k], 'is_scalar') : [])))), 0, 300);
            $places = [];
            foreach (array_slice(is_array(input()['places'] ?? null) ? input()['places'] : [], 0, 10) as $p) if (is_array($p)) {
                $w = fn (string $k, int $max) => mb_substr(trim((string) preg_replace('/\p{C}+/u', ' ', is_string($p[$k] ?? null) ? $p[$k] : '')), 0, $max);
                if ($w('address', 200) !== '') $places[] = ['label' => $w('label', 30), 'address' => $w('address', 200), 'landmark' => $w('landmark', 120), 'who' => $w('who', 80), 'phone' => $w('phone', 30), 'main' => ($p['main'] ?? false) === true];
            }
            together(function () use ($id, $ids, $places) {
                q('SELECT id FROM users WHERE id=? FOR UPDATE', [$id]);
                foreach (['item' => 'items', 'shop' => 'shops'] as $kind => $k) {
                    $want = $ids($k); $have = saved($id, $kind); $table = $kind === 'item' ? 'items' : 'shops';
                    foreach (array_diff($have, $want) as $x) q('DELETE FROM saves WHERE user_id=? AND kind=? AND thing=?', [$id, $kind, $x]);
                    foreach (array_diff($want, $have) as $x) q("INSERT IGNORE INTO saves (user_id,kind,thing,created) SELECT ?,?,id,? FROM $table WHERE id=?", [$id, $kind, now(), $x]);
                }
                update('users', $id, ['places' => json_encode($places, JSON_UNESCAPED_UNICODE)]);
            });
            return ['kept' => kept($id)];
        },
        // News and offers by email. The ones about their orders and their account always come.
        'POST me/news' => function () { update('users', (int) me()['id'], ['news' => (int) yes('on')]); return ['who' => who((int) me()['id'])]; },
        // The app stopped working somewhere. Nothing about the person comes with it.
        'POST slip' => function () {
            limit('slip|' . ip(), 20, 60); $what = text('what', 300); $spot = text('spot', 600); if ($what === '') return;
            q('INSERT INTO slips (k,what,spot,build,phone,last) VALUES (?,?,?,?,?,?) ON DUPLICATE KEY UPDATE n=n+1, last=VALUES(last), phone=VALUES(phone)', [hash('sha256', number('build') . "|$what|$spot"), $what, $spot, number('build'), text('phone', 80), now()]);
        },
    ];
}
