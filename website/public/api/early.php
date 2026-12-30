<?php
/** Before launch the website is one page where people leave their email. Launching opens the rest of it and tells everyone who asked. */
declare(strict_types=1);
defined('MALETE') or exit;

/** The app's own address in the Play Store. android/app/build.gradle.kts has the same name. */
const PLAY = 'https://play.google.com/store/apps/details?id=com.maletemarketplace.malete_marketplace';
const EARLY_SUBJECT = 'Malete Marketplace is on Google Play';
const EARLY_WORDS = "Hello,\n\nMalete Marketplace is out. You can shop, sell and order food around Malete, all in one app.\n\nThank you for joining early.";

/** When the website opened, or 0. */
function launched(): int { return (int) setting('launched', '0'); }
/** The same for a page that is about to be shown. A small file remembers that it opened, so this costs nothing, and the pages open even when the database is away. */
function is_open(): bool {
    $mark = config('files') . '/.open';
    if (is_file($mark)) return true;
    try { if (!launched()) return false; } catch (Throwable) { return false; }
    @touch($mark); return true;
}
function open_up(bool $open): void {
    set_setting('launched', $open ? (string) now() : '0');
    $mark = config('files') . '/.open'; if ($open) @touch($mark); else @unlink($mark);
}

// ——— The list

/** Whether that part of an address gets mail at all. Emails to places that don't exist make Gmail and the others trust ours less. */
function mail_place(string $email): bool {
    $at = substr((string) strrchr($email, '@'), 1);
    if (preg_match('/^(gmail|googlemail|yahoo|ymail|outlook|hotmail|live|icloud)\.com$/', $at) || config('debug') || !function_exists('checkdnsrr')) return true;
    return @checkdnsrr("$at.", 'MX') || @checkdnsrr("$at.", 'A') || !@checkdnsrr('gmail.com.', 'MX');
}
function early_key(int $id): string { return substr(hash_hmac('sha256', "early|$id", config('secret')), 0, 24); }
function early_link(int $id): string { return site() . "/api/news?e=$id&k=" . early_key($id); }

function early_mail(): array { return json(setting('early_mail')) + ['subject' => EARLY_SUBJECT, 'words' => EARLY_WORDS]; }
/** The email with its button, as people get it. Someone who has an account has the app too, so theirs is only the words. */
function early_words(string $words, bool $has = false): string { return $has ? $words : "$words\n\nGet the app | " . PLAY; }
/** Someone on the list who has made an account since. */
const EARLY_IN = 'EXISTS (SELECT 1 FROM users u WHERE u.email=e.email AND u.gone=0)';

/** A short welcome while people wait, and the launch email after that. A few at a time, inside what the mail plan allows, and never the same one twice. */
function send_early(?Wire &$wire, float $stop): void {
    $go = (int) setting('early_go', '0'); $what = $go ? 'told' : 'hello';
    // The first email says it's coming, which is no news to someone who's in already.
    $to = "e.stopped=0 AND e.lost=0 AND e.$what=0" . ($go ? '' : ' AND NOT ' . EARLY_IN);
    if (!val("SELECT COUNT(*) FROM early e WHERE $to") || (int) setting('early_wait', '0') > now() || !($room = min(25, news_room())) || !val("SELECT GET_LOCK('malete-early', 0)")) return;
    try {
        [$subject, $words] = $go ? [early_mail()['subject'], early_mail()['words']]
            : ['You’re on the list', "Thank you for joining Malete Marketplace early.\n\nYou can shop, sell and order food around Malete with it, all in one app. We’ll email you on the day it’s out."];
        foreach (rows('SELECT e.*, ' . EARLY_IN . " has FROM early e WHERE $to ORDER BY e.id LIMIT $room") as $e) {
            if (microtime(true) > $stop) break;
            // Marked first, so nobody ever gets it twice.
            if (!q("UPDATE early SET $what=? WHERE id=? AND $what=0 AND stopped=0", [now(), $e['id']])->rowCount()) continue;
            try {
                $wire ??= new Wire(config('mail'));
                $wire->send($e['email'], $subject, $go ? early_words($words, (bool) $e['has']) : $words, early_link((int) $e['id']));
                insert('mail_sent', ['mailout' => 0, 'created' => now()]);
            } catch (Throwable $x) {
                error_log('malete early: ' . $x->getMessage()); $wire = null;
                if (no_such_address($x)) { update('early', (int) $e['id'], ['lost' => 1]); continue; }
                update('early', (int) $e['id'], [$what => 0]); set_setting('early_wait', (string) (now() + 30 * 60000));
                break;
            }
        }
    } finally { q("SELECT RELEASE_LOCK('malete-early')"); }
}

// ——— Launch day

/** Whether Google Play has the app yet. Null when it didn't say. */
function on_play(): ?bool {
    $c = curl_init(config('play_at', PLAY) . '&hl=en&gl=NG');
    curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 8, CURLOPT_FOLLOWLOCATION => true, CURLOPT_MAXREDIRS => 3]);
    curl_exec($c); $said = (int) curl_getinfo($c, CURLINFO_RESPONSE_CODE);
    return match ($said) { 200 => true, 404 => false, default => null };
}

const EARLY_PAGE = 50;
function early_out(): array {
    manager();
    $q = mb_substr(trim((string) ($_GET['q'] ?? '')), 0, 60); $page = max(0, (int) ($_GET['page'] ?? 0)); $like = '%' . addcslashes($q, '%_\\') . '%';
    $show = (string) ($_GET['show'] ?? ''); $where = 'e.email LIKE ?' . (['in' => ' AND ' . EARLY_IN, 'out' => ' AND NOT ' . EARLY_IN][$show] ?? '');
    $list = rows('SELECT e.*, u.id uid, u.name, u.created made, (SELECT d.status FROM drivers d WHERE d.user_id=u.id) driver FROM early e LEFT JOIN users u ON u.email=e.email AND u.gone=0 WHERE ' . $where . ' ORDER BY e.id DESC LIMIT ' . EARLY_PAGE . ' OFFSET ' . $page * EARLY_PAGE, [$like]);
    $n = array_map('intval', one('SELECT COUNT(*) people, COALESCE(SUM(created>=?),0) today, COALESCE(SUM(stopped>0),0) stopped, COALESCE(SUM(lost),0) lost, COALESCE(SUM(told>0 AND lost=0),0) told, COALESCE(SUM(told=0 AND stopped=0 AND lost=0),0) waiting, COALESCE(SUM(' . EARLY_IN . '),0) made, COALESCE(SUM(EXISTS (SELECT 1 FROM users u JOIN shops s ON s.user_id=u.id WHERE u.email=e.email AND u.gone=0)),0) sellers FROM early e', [strtotime('today') * 1000]));
    return ['early' => $n + ['open' => launched(), 'go' => (int) setting('early_go', '0'), 'mail' => array_intersect_key(early_mail(), ['subject' => 1, 'words' => 1]), 'on' => mail_on(), 'day' => mail_day(), 'room' => news_room(), 'most' => mail_day() - mail_kept(),
        'count' => (int) val("SELECT COUNT(*) FROM early e WHERE $where", [$like]), 'page' => $page, 'each' => EARLY_PAGE,
        'list' => array_map(fn ($e) => ['id' => (int) $e['id'], 'email' => $e['email'], 'at' => (int) $e['created'], 'stopped' => (bool) $e['stopped'], 'lost' => (bool) $e['lost'], 'told' => (int) $e['told'],
            'person' => $e['uid'] ? ['id' => (int) $e['uid'], 'name' => $e['name'], 'at' => (int) $e['made'], 'shops' => array_map(fn ($s) => ['id' => (int) $s['id'], 'name' => $s['name'], 'side' => $s['side']], shops_of((int) $e['uid'])), 'biker' => (bool) $e['driver']] : null], $list)]];
}
function early_typed(): array {
    $subject = text('subject', 110); $words = str_replace("\r", '', text('words', 3000, true));
    check(['subject' => mb_strlen($subject) < 3 ? 'Write a subject' : false, 'words' => mb_strlen($words) < 10 ? 'Write your message' : false]);
    return ['subject' => $subject, 'words' => $words];
}

function early_routes(): array {
    return [
        'POST early' => function () {
            // Only a program fills in a box that nobody can see.
            if (text('note') !== '') return ['in' => true];
            $email = email_of();
            check(['email' => text('email', 190) === '' ? 'Enter your email' : ($email === '' || !mail_place($email) ? 'Check your email, something is missing or wrong' : false)]);
            // A whole campus can share one address on the internet, so this is high.
            limit('early|' . ip(), 300, 60);
            q('INSERT INTO early (email,created) VALUES (?,?) ON DUPLICATE KEY UPDATE stopped=0', [$email, now()]);
            return ['in' => true];
        },
        'GET team/early' => fn () => early_out(),
        'GET team/early.csv' => function () {
            manager();
            header('Content-Type: text/csv; charset=utf-8'); header('Content-Disposition: attachment; filename="malete-early-access-' . date('Y-m-d') . '.csv"');
            // A spreadsheet would read these as sums.
            $plain = fn (string $t) => preg_match('/^[=+\-@]/', $t) ? "'$t" : $t;
            $f = fopen('php://output', 'w'); fwrite($f, "\u{FEFF}"); fputcsv($f, ['Email', 'Joined', 'Wants emails', 'Has an account', 'Shops'], escape: '');
            foreach (rows("SELECT e.*, u.created made, (SELECT GROUP_CONCAT(s.name ORDER BY s.id SEPARATOR ', ') FROM shops s WHERE s.user_id=u.id) shops FROM early e LEFT JOIN users u ON u.email=e.email AND u.gone=0 ORDER BY e.id") as $e) fputcsv($f, [$plain($e['email']), date('Y-m-d H:i', intdiv((int) $e['created'], 1000)), $e['stopped'] ? 'No' : ($e['lost'] ? 'Address doesn’t exist' : 'Yes'), $e['made'] ? date('Y-m-d H:i', intdiv((int) $e['made'], 1000)) : 'No', $plain((string) $e['shops'])], escape: '');
            fclose($f); exit;
        },
        'POST team/early-off' => function () { manager(); $e = one('SELECT * FROM early WHERE id=?', [number('id')]) ?? fail('It’s already gone.', 404); q('DELETE FROM early WHERE id=?', [$e['id']]); did('Removed an email from the early access list'); return early_out(); },
        'POST team/early-mail' => function () { manager(); set_setting('early_mail', json_encode(early_typed(), JSON_UNESCAPED_UNICODE)); did('Changed the launch email'); return early_out(); },
        'POST team/early-look' => function () { manager(); $m = early_typed(); return ['html' => email_html($m['subject'], early_words($m['words']), '#e=')]; },
        'POST team/early-test' => function () {
            $me = manager(); $m = early_typed(); if (!mail_on()) fail('Email isn’t set up yet, so nothing can be sent.');
            limit("mailtest|$me[id]", 20, 60); email($me['email'], "Test: $m[subject]", early_words($m['words'])); return ['tested' => $me['email']];
        },
        // Opens the website, and lets the launch email go out. Both can wait for the other.
        'POST team/launch' => function () {
            manager(); $mail = yes('mail');
            if ($mail && !mail_on()) fail('Email isn’t set up yet, so nothing can be sent.');
            if ($mail && !yes('anyway') && on_play() === false) return ['play' => false];
            if (!launched()) { open_up(true); did('Launched the website'); }
            if ($mail && !(int) setting('early_go', '0')) { set_setting('early_go', (string) now()); set_setting('early_wait', '0'); did('Sent the launch email to the early access list'); }
            return early_out();
        },
        // Back to the coming soon page. Emails that haven't gone out yet wait for the next launch.
        'POST team/launch-undo' => function () { manager(); if (launched()) { open_up(false); set_setting('early_go', '0'); did('Closed the website again'); } return early_out(); },
    ];
}
