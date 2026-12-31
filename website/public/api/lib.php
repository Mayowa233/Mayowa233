<?php
declare(strict_types=1);
defined('MALETE') or exit;

/** A shop sells in the Marketplace or cooks for Food, and each side has its own kinds. src/art.ts has the same lists. */
const KINDS = ['market' => ['Shoes', 'Clothes', 'Bags', 'Gadgets', 'Drinks', 'Home', 'Accessories'], 'food' => ['Rice', 'Swallow', 'Grills', 'Snacks', 'Breakfast', 'Drinks']];
const DAY_MS = 86400000;
/** Added to the seller's price, in percent. Buyers see the price with it, and it's what Malete keeps. */
const FEE = 12;
/** What a buyer pays to have one order brought to them. */
const DELIVERY = ['market' => 1200, 'food' => 1000];
function with_fee(int $price): int { return $price + intdiv($price * FEE + 50, 100); }
/** Goes up when the terms change in a way people have to agree to again. */
const TERMS = 2;

/** Settings and passwords live outside the public folder. */
function config(string $key, mixed $or = null): mixed {
    static $c = null;
    if ($c === null) {
        $file = getenv('MALETE_CONFIG') ?: dirname(__DIR__, 2) . '/malete-config.php';
        if (!is_file($file)) throw new RuntimeException('No config file');
        $c = require $file;
    }
    return $c[$key] ?? $or;
}

// ——— Stopping early with something the person can act on

final class Halt extends Exception {
    public function __construct(public array $say, int $status) { parent::__construct('', $status); }
}
function fail(string $error, int $status = 400): never { throw new Halt(['error' => $error], $status); }
/** @param array<string, string|false|null> $rules a message for each box that is wrong */
function check(array $rules): void {
    $bad = array_filter($rules);
    if ($bad) throw new Halt(['error' => reset($bad), 'fields' => $bad], 422);
}

/** Sends the answer, then does the slow things (emails, alerts) once the person has it. */
function answer(array $say, int $status = 200): never {
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('X-Content-Type-Options: nosniff');
    echo json_encode($say, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
    remember($say, $status);
    if (function_exists('litespeed_finish_request')) litespeed_finish_request();
    elseif (function_exists('fastcgi_finish_request')) fastcgi_finish_request();
    try { sweep(); send_pushes(); send_outbox(); } catch (Throwable $e) { error_log('malete after: ' . $e->getMessage()); }
    exit;
}

// ——— Database

function db(): PDO {
    static $db = null;
    return $db ??= new PDO('mysql:host=' . config('db_host', '127.0.0.1') . ';port=' . config('db_port', 3306) . ';dbname=' . config('db_name') . ';charset=utf8mb4',
        config('db_user'), config('db_pass'), [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC, PDO::ATTR_EMULATE_PREPARES => false]);
}
function q(string $sql, array $args = []): PDOStatement { $s = db()->prepare($sql); $s->execute($args); return $s; }
function one(string $sql, array $args = []): ?array { return q($sql, $args)->fetch() ?: null; }
function rows(string $sql, array $args = []): array { return q($sql, $args)->fetchAll(); }
function val(string $sql, array $args = []): mixed { return q($sql, $args)->fetchColumn(); }
function insert(string $table, array $row): int {
    $names = array_keys($row);
    q("INSERT INTO $table (`" . implode('`,`', $names) . '`) VALUES (' . implode(',', array_fill(0, count($row), '?')) . ')', array_values($row));
    return (int) db()->lastInsertId();
}
function update(string $table, int $id, array $row): void {
    q("UPDATE $table SET " . implode(',', array_map(fn ($n) => "`$n`=?", array_keys($row))) . ' WHERE id=?', [...array_values($row), $id]);
}
/** Runs all of it or none of it. */
function together(callable $do): mixed {
    if (db()->inTransaction()) return $do();
    db()->beginTransaction();
    try { $r = $do(); db()->commit(); return $r; } catch (Throwable $e) { db()->rollBack(); throw $e; }
}
function setting(string $k, string $or = ''): string { $v = val('SELECT v FROM settings WHERE k=?', [$k]); return $v === false ? $or : (string) $v; }
function set_setting(string $k, string $v): void { q('INSERT INTO settings (k,v) VALUES (?,?) ON DUPLICATE KEY UPDATE v=VALUES(v)', [$k, $v]); }

// ——— What was sent to us

function input(): array {
    static $in = null;
    if ($in === null) $in = json_decode(file_get_contents('php://input') ?: '[]', true);
    return is_array($in) ? $in : [];
}
/** One line of text, cut to a length. */
function text(string $k, int $max = 100, bool $lines = false): string {
    $v = input()[$k] ?? '';
    if (!is_scalar($v)) return '';
    $v = preg_replace($lines ? '/[^\P{C}\n]/u' : '/\p{C}+/u', $lines ? '' : ' ', (string) $v) ?? '';
    return mb_substr(trim($v), 0, $max);
}
function number(string $k): int { $v = input()[$k] ?? 0; return is_numeric($v) ? max(0, min(99999999, (int) $v)) : 0; }
/** For times and file sizes, which are too big for number(). */
function number_big(string $k): int { $v = input()[$k] ?? 0; return is_numeric($v) ? (int) $v : 0; }
function yes(string $k): bool { return (input()[$k] ?? false) === true; }
function pick(string $k, array $from): string { $v = text($k); return in_array($v, $from, true) ? $v : ''; }
function phone(string $t): string {
    $d = preg_replace('/\D/', '', $t);
    if (strlen($d) === 13 && str_starts_with($d, '234')) $d = '0' . substr($d, 3);
    return preg_match('/^0[789]\d{9}$/', $d) ? $d : '';
}
function phone_text(?string $d): string { return ($d ?? '') === '' ? '' : substr($d, 0, 4) . ' ' . substr($d, 4, 3) . ' ' . substr($d, 7); }
function now(): int { return (int) (microtime(true) * 1000); }
function json(?string $t, array $or = []): array { $v = json_decode($t ?? '', true); return is_array($v) ? $v : $or; }
function naira(int $n): string { return '₦' . number_format($n); }
function code4(): string { return str_pad((string) random_int(0, 9999), 4, '0', STR_PAD_LEFT); }
function first_name(string $n): string { return explode(' ', trim($n))[0]; }

/** Counts how often something happened in the last $minutes. */
function tally(string $name, int $minutes): int {
    $k = hash('sha256', $name);
    q('INSERT INTO limits (k,n,until) VALUES (?,1,?) ON DUPLICATE KEY UPDATE n=IF(until<?,1,n+1), until=IF(until<?,VALUES(until),until)', [$k, now() + $minutes * 60000, now(), now()]);
    return (int) val('SELECT n FROM limits WHERE k=?', [$k]);
}
/** Stops guessing: at most $max tries for each name in $minutes. */
function limit(string $name, int $max, int $minutes, string $say = 'That’s a lot of tries. Wait a few minutes, then try again.'): void {
    if (tally($name, $minutes) > $max) fail($say, 429);
}
function clear_limit(string $name): void { q('DELETE FROM limits WHERE k=?', [hash('sha256', $name)]); }
/** Who is really asking. Behind Cloudflare everyone comes from a few of its addresses, and it says who they are. Only its own word counts. */
function ip(): string {
    $from = $_SERVER['REMOTE_ADDR'] ?? ''; $says = $_SERVER['HTTP_CF_CONNECTING_IP'] ?? '';
    if (!filter_var($says, FILTER_VALIDATE_IP)) return $from;
    foreach (json(setting('cloud')) as $r) if (in_range($from, (string) $r)) return $says;
    return $from;
}
function in_range(string $ip, string $range): bool {
    [$net, $bits] = explode('/', $range) + [1 => '']; $a = @inet_pton($ip); $b = @inet_pton($net);
    if ($a === false || $b === false || strlen($a) !== strlen($b) || !ctype_digit($bits) || (int) $bits < 8 || (int) $bits > strlen($a) * 8) return false;
    $whole = intdiv((int) $bits, 8); $rest = (int) $bits % 8;
    return substr($a, 0, $whole) === substr($b, 0, $whole) && (!$rest || (ord($a[$whole]) ^ ord($b[$whole])) >> (8 - $rest) === 0);
}
/** Once a day, asks Cloudflare which addresses are its own. */
function check_cloud(): void {
    if (!($at = config('cloud_at', 'https://api.cloudflare.com/client/v4/ips')) || !once_in('cloud', 24 * 60)) return;
    $c = curl_init($at); curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 6, CURLOPT_FOLLOWLOCATION => false]);
    $r = json((string) curl_exec($c))['result'] ?? []; $all = array_values(array_filter([...(array) ($r['ipv4_cidrs'] ?? []), ...(array) ($r['ipv6_cidrs'] ?? [])], fn ($x) => is_string($x) && preg_match('~^[0-9a-f.:]+/\d+$~', $x)));
    if (count($all) > 5) set_setting('cloud', json_encode($all, JSON_UNESCAPED_SLASHES));
}

// ——— Doing something only once

/**
 * On a weak network our answer can get lost after the work is done. The phone then asks again with the same id,
 * and hears the first answer instead of ordering, paying or writing twice.
 */
function only_once(string $route, string $id): void {
    global $once;
    if (!preg_match('/^[\w-]{20,64}$/', $id)) return;
    $team = str_starts_with($route, 'team/'); $m = $team ? staff(false) : me(false); $k = hash('sha256', ($m['id'] ?? 'new') . "|$route|$id");
    // Cut off halfway, the answer that let them in can leave their pass behind and nothing else.
    if ($m && ($a = one('SELECT said FROM answers WHERE k=? AND user_id=? AND said IS NOT NULL', [hash('sha256', "new|$route|$id"), $m['id']]))) answer(json(gzuncompress($a['said'])));
    for ($i = 0; $i < 120; $i++) {
        if (q('INSERT IGNORE INTO answers (k,user_id,route,created) VALUES (?,?,?,?)', [$k, $m['id'] ?? 0, mb_substr($route, 0, 40), now()])->rowCount()) { $once = $k; return; }
        $a = one('SELECT * FROM answers WHERE k=?', [$k]);
        if ($a && $a['said'] !== null) {
            // They joined or logged in, and the phone never got its pass.
            if (!$m && $a['user_id'] && now() - $a['created'] < 5 * 60000) $team ? start_staff((int) $a['user_id']) : start_session((int) $a['user_id']);
            answer(json(gzuncompress($a['said'])));
        }
        // The first one stopped halfway, so this one takes over.
        if ($a && $a['created'] < now() - 60000 && q('UPDATE answers SET created=? WHERE k=? AND created=? AND said IS NULL', [now(), $k, $a['created']])->rowCount()) { $once = $k; return; }
        usleep(150000);
    }
    fail('This is taking longer than usual. Try again in a minute.', 503);
}
function remember(array $say, int $status): void {
    global $once, $joined;
    if (empty($once)) return;
    $k = $once; $once = null;
    try {
        // Nothing was done, so they can try again.
        if ($status >= 400) q('DELETE FROM answers WHERE k=?', [$k]);
        else q('UPDATE answers SET said=?, user_id=GREATEST(user_id,?) WHERE k=?', [gzcompress(json_encode($say, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE), 6), (int) $joined, $k]);
    } catch (Throwable $e) { error_log('malete once: ' . $e->getMessage()); }
}
/** They stopped it, so doing the same again is a new one. */
function forget_answer(int $user, string $route): void { q('DELETE FROM answers WHERE user_id=? AND route=? AND said IS NOT NULL', [$user, $route]); }

// ——— Who is asking

const COOKIE = 'malete';
/** A browser is logged out this long after its last visit. The app stays logged in until someone logs out. */
const STAY_DAYS = 60;

/** The app says what it is, and so do the pages of this website that it opens. */
function from_app(): bool { return str_contains($_SERVER['HTTP_USER_AGENT'] ?? '', 'MaleteApp/'); }
function start_session(int $user, bool $byCode = false): void {
    global $joined; $joined = $user;
    $token = bin2hex(random_bytes(32));
    insert('sessions', ['token' => hash('sha256', $token), 'user_id' => $user, 'seen' => now(), 'by_code' => $byCode ? now() : 0, 'app' => (int) from_app()]);
    q('DELETE FROM sessions WHERE app=0 AND seen<?', [now() - STAY_DAYS * DAY_MS]);
    session_cookie($token, stay());
}
function stay(): int { return time() + (from_app() ? 3650 : STAY_DAYS) * 86400; }
function session_cookie(string $v, int $until, string $name = COOKIE): void {
    setcookie($name, $v, ['expires' => $until, 'path' => '/', 'httponly' => true, 'samesite' => 'Lax', 'secure' => !config('debug')]);
}
function me(bool $must = true): ?array {
    static $me = false;
    if ($me === false) {
        $token = $_COOKIE[COOKIE] ?? '';
        $me = is_string($token) && $token !== '' ? one('SELECT u.*, s.token, s.seen, s.by_code FROM sessions s JOIN users u ON u.id=s.user_id WHERE s.token=? AND (s.app=1 OR s.seen>?)', [hash('sha256', $token), now() - STAY_DAYS * DAY_MS]) : null;
        if ($me && $me['blocked']) $me = null;
        if ($me && now() - $me['seen'] > 36e5) {
            q('UPDATE sessions SET seen=?, app=GREATEST(app,?) WHERE token=?', [now(), (int) from_app(), $me['token']]);
            session_cookie($token, stay());
        }
    }
    if (!$me && $must) fail('Log in again to carry on.', 401);
    return $me;
}
/** Someone can have one shop on each side: a shop in the Marketplace and a kitchen in Food. The oldest comes first. */
function shops_of(int $user): array { return rows('SELECT * FROM shops WHERE user_id=? ORDER BY id', [$user]); }
/** The side they're working on. Apps before build 28 know of one shop only, and say nothing. */
function side_said(): string { $s = $_SERVER['HTTP_X_SIDE'] ?? ''; return isset(KINDS[$s]) ? $s : ''; }
function shop_on(string $side): ?array { return one('SELECT * FROM shops WHERE user_id=? AND side=?', [me()['id'], $side]); }
function usable(array $s): array {
    if ((int) $s['blocked'] === LEAVING) fail('You asked us to delete this shop. To open it again, keep your account.', 403);
    if ($s['blocked']) fail(($s['side'] === 'food' ? 'This kitchen' : 'This shop') . ' is paused. Reply to our last email so we can sort it out.', 403);
    return $s;
}
/** A page of theirs, for the shop it's about. */
function page_of(array $s, string $page): string { return "$page?side=$s[side]"; }
function my_shop(): array {
    $side = side_said();
    return usable(($side !== '' ? shop_on($side) : (shops_of((int) me()['id'])[0] ?? null)) ?? fail($side === 'food' ? 'Set up your kitchen first.' : 'Set up your shop first.', 409));
}
function my_driver(bool $approved = true): array {
    $d = one('SELECT * FROM drivers WHERE user_id=?', [me()['id']]) ?? fail('Send your application first.', 409);
    if ($approved && $d['status'] !== 'approved') fail('You can take deliveries once we approve you.', 403);
    return $d;
}
/** Selling and delivering need a yes to the terms. */
function agreed(): void { staying(); if (me()['terms'] < TERMS) fail('Read our terms and agree to them first. Open this page again to see them.', 409); }
/** Someone whose account is being deleted can't start anything new. */
function staying(): void { if ((int) me()['closing']) fail('You asked us to delete this account. Choose to keep it first.', 409); }
/** Managers also see the money, email everyone and change the settings. */
const MANAGER = 1;
const HELPER = 2;
/** Everyone on the team. Helpers check things and follow orders. */
function team(): array { return staff(); }
function manager(): array { $m = team(); return (int) $m['role'] === MANAGER ? $m : fail('Only managers can do this. Ask one of them.', 403); }
