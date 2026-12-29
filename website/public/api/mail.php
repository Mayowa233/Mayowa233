<?php
declare(strict_types=1);
defined('MALETE') or exit;

function mail_on(): bool { return (bool) config('mail'); }
/** Puts an email in the queue. It goes out right after the current answer, and again later if that fails. */
function email(string $to, string $subject, string $words): void {
    if (mail_on()) insert('outbox', ['email' => $to, 'subject' => mb_substr($subject, 0, 180), 'words' => $words, 'next' => now()]);
}
/** What the mail plan lets us send in 24 hours, and how much of it is kept for codes and orders. */
function mail_day(): int { return max(20, (int) setting('mail_day', '100')); }
function mail_kept(): int { return max(intdiv(mail_day(), 5), min(50, intdiv(mail_day(), 2))); }
function sent_today(): int { return (int) val('SELECT COUNT(*) FROM mail_sent WHERE created>?', [now() - DAY_MS]); }
/** How many more emails to everyone can go out now. */
function news_room(): int { return max(0, mail_day() - mail_kept() - sent_today()); }
function news_key(int $user): string { return substr(hash_hmac('sha256', "news|$user", config('secret')), 0, 24); }
/** Where someone says that they don't want our news. */
function news_link(int $user): string { return site() . "/api/news?u=$user&k=" . news_key($user); }
function site(): string { return rtrim(config('site', 'https://maletemarketplace.tech'), '/'); }

/** A plain page in the shop's colours. A line that is only an address becomes a button: "Label | /path". */
function email_html(string $subject, string $words, string $stop = ''): string {
    $out = '';
    foreach (preg_split('/\n{2,}/', $words) as $p) {
        if (preg_match('~^([^|\n]+) \| (/\S*|https://\S+)$~u', $p, $m)) {
            $url = htmlspecialchars(str_starts_with($m[2], '/') ? site() . $m[2] : $m[2]);
            $out .= '<p style="margin:26px 0"><a href="' . $url . '" style="display:inline-block;padding:14px 24px;border-radius:14px;background:#8a2a30;color:#fffbf6;font-weight:bold;text-decoration:none">' . htmlspecialchars($m[1]) . '</a></p>';
        } elseif (preg_match('/^\d{3} \d{3}$/', $p)) $out .= '<p style="margin:22px 0;font-size:34px;font-weight:bold;letter-spacing:4px">' . $p . '</p>';
        else $out .= '<p style="margin:0 0 16px">' . nl2br(htmlspecialchars($p)) . '</p>';
    }
    if ($stop !== '') $out .= '<p style="margin:34px 0 0;padding-top:16px;border-top:1px solid #ece0d8;color:#6c534d;font-size:14px">You get this because you ' . (str_contains($stop, 'e=') ? 'asked for early access to' : 'have an account with') . ' Malete Marketplace. <a href="' . htmlspecialchars($stop) . '" style="color:#9c3d14">Stop these emails</a></p>';
    return '<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>' . htmlspecialchars($subject) . '</title><body style="margin:0;background:#fffbf8"><div style="max-width:520px;margin:0 auto;padding:32px 24px;font:17px/1.5 Figtree,Arial,sans-serif;color:#35211e"><p style="margin:0 0 26px;font-weight:bold;color:#8a2a30">Malete Marketplace</p>' . $out . '</div></body></html>';
}
function email_text(string $words): string { return preg_replace_callback('~^([^|\n]+) \| (/\S*|https://\S+)$~mu', fn ($m) => $m[1] . ': ' . (str_starts_with($m[2], '/') ? site() . $m[2] : $m[2]), $words); }

function send_outbox(): void {
    if (!mail_on()) return;
    $wire = null;
    $stop = microtime(true) + 90;
    foreach (rows('SELECT * FROM outbox WHERE mailout=0 AND next<=? AND tries<6 ORDER BY id LIMIT 60', [now()]) as $m) {
        if (microtime(true) > $stop) break;
        // Claiming it first means two visitors at once never send the same email twice.
        if (!q('UPDATE outbox SET tries=tries+1, next=? WHERE id=? AND next=?', [now() + 300000 * ($m['tries'] + 1), $m['id'], $m['next']])->rowCount()) continue;
        try {
            $wire ??= new Wire(config('mail'));
            $wire->send($m['email'], $m['subject'], $m['words']);
            q('DELETE FROM outbox WHERE id=?', [$m['id']]);
            insert('mail_sent', ['mailout' => 0, 'created' => now()]);
        } catch (Throwable $e) { error_log('malete mail: ' . $e->getMessage()); $wire = null; }
    }
    if (microtime(true) < $stop) send_early($wire, $stop);
    if (microtime(true) < $stop) send_news($wire, $stop);
    $wire?->bye();
    q('DELETE FROM outbox WHERE mailout=0 AND tries>=6 AND next<?', [now()]);
}
/** They said that nobody has this address, and not that we've sent too many. */
function no_such_address(Throwable $e): bool { return preg_match('/said 55[013]/', $e->getMessage()) && !preg_match('/limit|quota|rate/i', $e->getMessage()); }
/** Emails to many people go out a few at a time once the others have gone, and stop for the day before they use up what the plan allows. */
function send_news(?Wire &$wire, float $stop): void {
    if (!val('SELECT COUNT(*) FROM outbox WHERE mailout>0 AND next<=?', [now()]) || !($room = min(25, news_room())) || !val("SELECT GET_LOCK('malete-news', 0)")) return;
    try {
        foreach (rows('SELECT o.id, o.mailout, m.subject, m.words, m.must, u.id uid, u.name, u.email, u.news, u.blocked FROM outbox o JOIN mailouts m ON m.id=o.mailout LEFT JOIN users u ON u.id=o.user_id WHERE o.mailout>0 AND o.next<=? ORDER BY o.id LIMIT ' . $room, [now()]) as $m) {
            if (microtime(true) > $stop) break;
            // Taking it out first means that nobody ever gets it twice.
            if (!q('DELETE FROM outbox WHERE id=?', [$m['id']])->rowCount()) continue;
            if (!$m['uid'] || $m['blocked'] || (!$m['must'] && !$m['news'])) { q('UPDATE mailouts SET people=people-1 WHERE id=?', [$m['mailout']]); continue; }
            try {
                $wire ??= new Wire(config('mail'));
                $wire->send($m['email'], $m['subject'], for_person($m['words'], $m['name']), $m['must'] ? '' : news_link((int) $m['uid']));
                insert('mail_sent', ['mailout' => $m['mailout'], 'created' => now()]);
                q('UPDATE mailouts SET sent=sent+1 WHERE id=?', [$m['mailout']]);
            } catch (Throwable $e) {
                error_log('malete news: ' . $e->getMessage()); $wire = null;
                // An address that doesn't exist is given up on. For anything else, everyone who is left waits half an hour.
                if (no_such_address($e)) { q('UPDATE mailouts SET failed=failed+1 WHERE id=?', [$m['mailout']]); continue; }
                insert('outbox', ['email' => $m['email'], 'subject' => '', 'words' => '', 'mailout' => $m['mailout'], 'user_id' => $m['uid'], 'next' => now()]);
                q('UPDATE outbox SET next=? WHERE mailout>0', [now() + 30 * 60000]);
                break;
            }
        }
    } finally { q("SELECT RELEASE_LOCK('malete-news')"); }
}
/** The page behind "Stop these emails". Mail programs can also press it for someone, which arrives as a POST. */
function news_page(bool $post): never {
    // Someone who only left their email on the coming soon page has no account.
    $early = isset($_GET['e']); $id = (int) ($_GET[$early ? 'e' : 'u'] ?? 0); $ok = hash_equals($early ? early_key($id) : news_key($id), (string) ($_GET['k'] ?? ''));
    if ($ok && $post) q($early ? 'UPDATE early SET stopped=? WHERE id=? AND stopped=0' : 'UPDATE users SET news=0 WHERE id=?', $early ? [now(), $id] : [$id]);
    $still = $early ? 'You won’t hear from us when the app is out.' : 'You’ll still get emails about your orders and your account.';
    [$h, $p] = !$ok ? ['This link doesn’t work', 'Open it from the email again.'] : ($post ? ['We’ve stopped them', $early ? 'You won’t get any more emails from us.' : $still] : ['Stop news from Malete Marketplace?', $still]);
    http_response_code($ok ? 200 : 404); header('Content-Type: text/html; charset=utf-8'); header('X-Robots-Tag: noindex');
    exit('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>' . $h . '</title><body style="margin:0;background:#fffbf8"><main style="max-width:460px;margin:0 auto;padding:60px 24px;font:17px/1.5 system-ui,sans-serif;color:#35211e"><p style="font-weight:bold;color:#8a2a30">Malete Marketplace</p><h1 style="font-size:30px;line-height:1.15">' . $h . '</h1><p>' . $p . '</p>'
        . ($ok && !$post ? '<form method="post"><button style="min-height:52px;padding:0 24px;border:0;border-radius:14px;background:#8a2a30;color:#fffbf6;font:bold 17px system-ui,sans-serif">Yes, stop them</button></form>' : '') . '</main></body></html>');
}

/** Talks to the mail server. */
final class Wire {
    /** @var resource|null */ private $s = null;
    public function __construct(private array $c) {
        if (isset($c['file'])) return;
        $s = @stream_socket_client(($c['secure'] ?? true ? 'ssl://' : 'tcp://') . $c['host'] . ':' . $c['port'], $n, $why, 15) ?: throw new RuntimeException("mail server: $why");
        stream_set_timeout($s, 20);
        $this->s = $s;
        $this->hear(220);
        $this->say('EHLO ' . (parse_url(site(), PHP_URL_HOST) ?: 'localhost'), 250);
        $this->say('AUTH LOGIN', 334); $this->say(base64_encode($c['user']), 334); $this->say(base64_encode($c['pass']), 235);
    }
    private function hear(int $want): void {
        do { $l = fgets($this->s, 2048); if ($l === false) throw new RuntimeException('mail server stopped answering'); } while (($l[3] ?? ' ') === '-');
        if ((int) $l !== $want) throw new RuntimeException('mail server said ' . trim($l));
    }
    private function say(string $line, int $want): void { fwrite($this->s, "$line\r\n"); $this->hear($want); }
    public function send(string $to, string $subject, string $words, string $stop = ''): void {
        if (!filter_var($to, FILTER_VALIDATE_EMAIL)) return;
        if (isset($this->c['file'])) { file_put_contents($this->c['file'], json_encode(['to' => $to, 'subject' => $subject, 'words' => $words] + ($stop ? ['stop' => $stop] : []), JSON_UNESCAPED_UNICODE) . "\n", FILE_APPEND | LOCK_EX); return; }
        $from = $this->c['user'];
        $cut = 'malete' . bin2hex(random_bytes(8));
        $part = fn (string $type, string $body) => "--$cut\r\nContent-Type: text/$type; charset=utf-8\r\nContent-Transfer-Encoding: base64\r\n\r\n" . chunk_split(base64_encode($body));
        $this->say("MAIL FROM:<$from>", 250); $this->say("RCPT TO:<$to>", 250); $this->say('DATA', 354);
        $this->say(implode("\r\n", ['Date: ' . date('r'), "From: Malete Marketplace <$from>", "To: <$to>", 'Reply-To: <' . ($this->c['reply'] ?? $from) . '>', 'Subject: ' . mb_encode_mimeheader($subject, 'UTF-8', 'B', "\r\n", 9),
            'Message-ID: <' . bin2hex(random_bytes(12)) . '@' . substr(strrchr($from, '@'), 1) . '>', 'MIME-Version: 1.0', 'Auto-Submitted: auto-generated', ...($stop ? ["List-Unsubscribe: <$stop>", 'List-Unsubscribe-Post: List-Unsubscribe=One-Click'] : []), "Content-Type: multipart/alternative; boundary=\"$cut\"", '', ''])
            . $part('plain', email_text($words) . ($stop ? "\n\nStop these emails: $stop" : '')) . $part('html', email_html($subject, $words, $stop)) . "--$cut--\r\n.", 250);
    }
    public function bye(): void { if ($this->s) { @fwrite($this->s, "QUIT\r\n"); @fclose($this->s); $this->s = null; } }
}
