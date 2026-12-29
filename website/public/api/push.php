<?php
/** Alerts that reach a phone when the website is closed. The alert itself carries no words: the phone asks us for them. */
declare(strict_types=1);
defined('MALETE') or exit;

function b64(string $b): string { return rtrim(strtr(base64_encode($b), '+/', '-_'), '='); }
/** @return array{0: OpenSSLAsymmetricKey, 1: string} our signing key, and the public half phones need */
function push_key(): array {
    static $k = null;
    if ($k) return $k;
    $pem = setting('push_key');
    if ($pem === '') {
        $new = openssl_pkey_new(['curve_name' => 'prime256v1', 'private_key_type' => OPENSSL_KEYTYPE_EC]);
        openssl_pkey_export($new, $pem);
        q('INSERT IGNORE INTO settings (k,v) VALUES (?,?)', ['push_key', $pem]);
        $pem = setting('push_key');
    }
    $key = openssl_pkey_get_private($pem);
    $ec = openssl_pkey_get_details($key)['ec'];
    return $k = [$key, b64("\x04" . str_pad($ec['x'], 32, "\0", STR_PAD_LEFT) . str_pad($ec['y'], 32, "\0", STR_PAD_LEFT))];
}
/** Proves to the phone's alert service that this is us. */
function push_token(string $endpoint): string {
    $u = parse_url($endpoint);
    $say = b64('{"typ":"JWT","alg":"ES256"}') . '.' . b64(json_encode(['aud' => "$u[scheme]://$u[host]", 'exp' => time() + 36000, 'sub' => site()], JSON_UNESCAPED_SLASHES));
    openssl_sign($say, $der, push_key()[0], OPENSSL_ALGO_SHA256);
    // Two numbers wrapped in ASN.1, unwrapped to 32 bytes each.
    $at = 2; $raw = '';
    for ($i = 0; $i < 2; $i++) { $len = ord($der[$at + 1]); $raw .= str_pad(ltrim(substr($der, $at + 2, $len), "\0"), 32, "\0", STR_PAD_LEFT); $at += 2 + $len; }
    return "$say." . b64($raw);
}
/** Only the real alert services, so nobody can make this server call an address of their choice. */
function push_host_ok(string $endpoint): bool {
    $u = parse_url($endpoint);
    return ($u['scheme'] ?? '') === 'https' && !isset($u['port'], $u['user']) && preg_match('/^(fcm\.googleapis\.com|(.+\.)?push\.services\.mozilla\.com|(.+\.)?push\.apple\.com|(.+\.)?notify\.windows\.com)$/', $u['host'] ?? '') === 1;
}

/**
 * Tells one person something, on every phone where they turned alerts on. The app plays a sound for each kind:
 * market and food (a new order), pickup, door, hurry and problem ring even on silent. message, order and money don't.
 */
function alert(int $user, string $title, string $body, string $url, string $kind = 'order', int $order = 0): void {
    global $waiting;
    if (val('SELECT COUNT(*) FROM sessions WHERE user_id=? AND app=1', [$user]))
        insert('bells', ['user_id' => $user, 'kind' => $kind, 'title' => mb_substr($title, 0, 120), 'body' => mb_substr($body, 0, 300), 'url' => $url, 'order_id' => $order, 'created' => now()]);
    if (!val('SELECT COUNT(*) FROM pushes WHERE user_id=?', [$user])) return;
    insert('notices', ['user_id' => $user, 'title' => mb_substr($title, 0, 120), 'body' => mb_substr($body, 0, 300), 'url' => $url, 'created' => now()]);
    $waiting[$user] = true;
}
function send_pushes(): void {
    global $waiting;
    if (!$waiting) return;
    $all = rows('SELECT * FROM pushes WHERE user_id IN (' . implode(',', array_map('intval', array_keys($waiting))) . ')');
    $waiting = [];
    foreach (array_chunk($all, 30) as $some) {
        $multi = curl_multi_init(); $calls = [];
        foreach ($some as $p) {
            $c = curl_init($p['endpoint']);
            curl_setopt_array($c, [CURLOPT_POST => true, CURLOPT_POSTFIELDS => '', CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 10,
                CURLOPT_HTTPHEADER => ['TTL: 900', 'Urgency: high', 'Content-Length: 0', 'Authorization: vapid t=' . push_token($p['endpoint']) . ', k=' . push_key()[1]]]);
            curl_multi_add_handle($multi, $c); $calls[$p['id']] = $c;
        }
        do { $go = curl_multi_exec($multi, $busy); if ($busy) curl_multi_select($multi, 1); } while ($busy && $go === CURLM_OK);
        foreach ($calls as $id => $c) {
            $said = curl_getinfo($c, CURLINFO_RESPONSE_CODE);
            if ($said === 404 || $said === 410) q('DELETE FROM pushes WHERE id=?', [$id]);
            elseif ($said >= 300 || $said === 0) error_log("malete push: $said " . substr((string) curl_multi_getcontent($c), 0, 200));
            curl_multi_remove_handle($multi, $c);
        }
        curl_multi_close($multi);
    }
}

function bell_out(array $b): array { return ['id' => (int) $b['id'], 'kind' => $b['kind'], 'title' => $b['title'], 'body' => $b['body'], 'url' => $b['url'], 'order' => (int) $b['order_id'], 'seen' => (bool) $b['seen'], 'at' => (int) $b['created']]; }
function push_routes(): array {
    return [
        'GET push/key' => fn () => ['key' => push_key()[1]],
        'POST push/on' => function () {
            $m = me(); $e = is_string(input()['endpoint'] ?? null) ? input()['endpoint'] : '';
            if (strlen($e) > 700 || !push_host_ok($e)) fail('This browser’s alerts aren’t supported. Try Chrome.');
            q('INSERT INTO pushes (user_id,endpoint,hash,created) VALUES (?,?,?,?) ON DUPLICATE KEY UPDATE user_id=VALUES(user_id)', [$m['id'], $e, hash('sha256', $e), now()]);
        },
        'POST push/off' => fn () => q('DELETE FROM pushes WHERE user_id=? AND hash=?', [me()['id'], hash('sha256', text('endpoint', 700))]) ? null : null,
        'POST push/test' => function () { limit('pushtest' . me()['id'], 10, 60); alert(me()['id'], 'Alerts are working', 'You’ll hear from us like this, even when the website is closed.', text('url', 60) === '/drive' ? '/drive' : '/today'); },
        // The app asks this every few seconds while someone is waiting for something. "ringing" are the orders that still need them,
        // so a phone goes quiet as soon as someone else has taken a delivery.
        'GET ring' => function () {
            $m = me(); $after = max(0, (int) ($_GET['after'] ?? 0)); $last = (int) val('SELECT COALESCE(MAX(id),0) FROM bells WHERE user_id=?', [$m['id']]);
            $new = $last > $after ? array_reverse(rows('SELECT * FROM bells WHERE user_id=? AND id>? AND created>? ORDER BY id DESC LIMIT 20', [$m['id'], $after, now() - ($after ? 60 : 2) * 60000])) : [];
            $shop = one('SELECT * FROM shops WHERE user_id=?', [$m['id']]); $rides = (bool) val("SELECT on_duty FROM drivers WHERE user_id=? AND status='approved'", [$m['id']]);
            $ringing = array_column([...($shop ? rows("SELECT id FROM orders WHERE shop_id=? AND paid=1 AND stage=0 AND accepted=0 AND wait_day=0 AND cancelled=''", [$shop['id']]) : []),
                ...($rides ? rows("SELECT id FROM orders WHERE way='delivery' AND by_seller=0 AND stage=1 AND driver_id IS NULL AND cancelled=''") : [])], 'id');
            // Whether the phone should go on listening with the app closed. The app works it out the same way.
            $busy = $shop && ($shop['open'] || val("SELECT COUNT(*) FROM orders WHERE shop_id=? AND paid=1 AND stage<3 AND cancelled=''", [$shop['id']]));
            // An order that's going on, or an answer from a shop they wrote to in the last 12 hours.
            $waits = val("SELECT COUNT(*) FROM orders WHERE buyer_id=? AND stage<3 AND cancelled='' AND NOT (accepted=0 AND wait_day>?)", [$m['id'], now()])
                || val('SELECT COUNT(*) FROM chats c JOIN messages w ON w.chat_id=c.id WHERE c.buyer_id=? AND c.last>? AND w.by_shop=0 AND w.auto=0 AND w.created>?', [$m['id'], now() - DAY_MS / 2, now() - DAY_MS / 2]);
            $duty = $rides ? 'biker' : ($busy ? 'seller' : ($waits ? 'buyer' : 'none'));
            return ['duty' => $duty, 'last' => $last, 'bells' => array_map('bell_out', $new), 'ringing' => array_map('intval', $ringing), 'every' => $rides ? 8 : ($shop && $shop['open'] ? (open_now($shop) ? 12 : 45) : 25)];
        },
        'POST bells/read' => function () { q('UPDATE bells SET seen=1 WHERE user_id=? AND id<=?', [me()['id'], number_big('last')]); },
        'GET push/latest' => function () {
            $n = one('SELECT title,body,url FROM notices WHERE user_id=? AND created>? ORDER BY id DESC LIMIT 1', [me()['id'], now() - 3600000]);
            q('DELETE FROM notices WHERE created<?', [now() - 2 * DAY_MS]);
            return ['notice' => $n];
        },
    ];
}
