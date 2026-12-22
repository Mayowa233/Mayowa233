<?php
declare(strict_types=1);
defined('MALETE') or exit;

function mail_on(): bool { return (bool) config('mail'); }
/** Puts an email in the queue. It goes out right after the current answer, and again later if that fails. */
function email(string $to, string $subject, string $words): void {
    if (mail_on()) insert('outbox', ['email' => $to, 'subject' => mb_substr($subject, 0, 180), 'words' => $words, 'next' => now()]);
}
function site(): string { return rtrim(config('site', 'https://maletemarketplace.tech'), '/'); }

/** A plain page in the shop's colours. A line that is only an address becomes a button: "Label | /path". */
function email_html(string $subject, string $words): string {
    $out = '';
    foreach (preg_split('/\n{2,}/', $words) as $p) {
        if (preg_match('~^([^|\n]+) \| (/\S*|https://\S+)$~u', $p, $m)) {
            $url = htmlspecialchars(str_starts_with($m[2], '/') ? site() . $m[2] : $m[2]);
            $out .= '<p style="margin:26px 0"><a href="' . $url . '" style="display:inline-block;padding:14px 24px;border-radius:14px;background:#594c99;color:#fff;font-weight:bold;text-decoration:none">' . htmlspecialchars($m[1]) . '</a></p>';
        } elseif (preg_match('/^\d{3} \d{3}$/', $p)) $out .= '<p style="margin:22px 0;font-size:34px;font-weight:bold;letter-spacing:4px">' . $p . '</p>';
        else $out .= '<p style="margin:0 0 16px">' . nl2br(htmlspecialchars($p)) . '</p>';
    }
    return '<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>' . htmlspecialchars($subject) . '</title><body style="margin:0;background:#f7f6fb"><div style="max-width:520px;margin:0 auto;padding:32px 24px;font:17px/1.5 Figtree,Arial,sans-serif;color:#22202b"><p style="margin:0 0 26px;font-weight:bold;color:#594c99">Malete Marketplace</p>' . $out . '</div></body></html>';
}
function email_text(string $words): string { return preg_replace_callback('~^([^|\n]+) \| (/\S*|https://\S+)$~mu', fn ($m) => $m[1] . ': ' . (str_starts_with($m[2], '/') ? site() . $m[2] : $m[2]), $words); }

function send_outbox(): void {
    if (!mail_on()) return;
    $wire = null;
    $stop = microtime(true) + 90;
    foreach (rows('SELECT * FROM outbox WHERE next<=? AND tries<6 ORDER BY id LIMIT 60', [now()]) as $m) {
        if (microtime(true) > $stop) break;
        // Claiming it first means two visitors at once never send the same email twice.
        if (!q('UPDATE outbox SET tries=tries+1, next=? WHERE id=? AND next=?', [now() + 300000 * ($m['tries'] + 1), $m['id'], $m['next']])->rowCount()) continue;
        try {
            $wire ??= new Wire(config('mail'));
            $wire->send($m['email'], $m['subject'], $m['words']);
            q('DELETE FROM outbox WHERE id=?', [$m['id']]);
        } catch (Throwable $e) { error_log('malete mail: ' . $e->getMessage()); $wire = null; }
    }
    $wire?->bye();
    q('DELETE FROM outbox WHERE tries>=6 AND next<?', [now()]);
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
    public function send(string $to, string $subject, string $words): void {
        if (!filter_var($to, FILTER_VALIDATE_EMAIL)) return;
        if (isset($this->c['file'])) { file_put_contents($this->c['file'], json_encode(['to' => $to, 'subject' => $subject, 'words' => $words], JSON_UNESCAPED_UNICODE) . "\n", FILE_APPEND | LOCK_EX); return; }
        $from = $this->c['user'];
        $cut = 'malete' . bin2hex(random_bytes(8));
        $part = fn (string $type, string $body) => "--$cut\r\nContent-Type: text/$type; charset=utf-8\r\nContent-Transfer-Encoding: base64\r\n\r\n" . chunk_split(base64_encode($body));
        $this->say("MAIL FROM:<$from>", 250); $this->say("RCPT TO:<$to>", 250); $this->say('DATA', 354);
        $this->say(implode("\r\n", ['Date: ' . date('r'), "From: Malete Marketplace <$from>", "To: <$to>", 'Reply-To: <' . ($this->c['reply'] ?? $from) . '>', 'Subject: ' . mb_encode_mimeheader($subject, 'UTF-8', 'B', "\r\n", 9),
            'Message-ID: <' . bin2hex(random_bytes(12)) . '@' . substr(strrchr($from, '@'), 1) . '>', 'MIME-Version: 1.0', 'Auto-Submitted: auto-generated', "Content-Type: multipart/alternative; boundary=\"$cut\"", '', ''])
            . $part('plain', email_text($words)) . $part('html', email_html($subject, $words)) . "--$cut--\r\n.", 250);
    }
    public function bye(): void { if ($this->s) { @fwrite($this->s, "QUIT\r\n"); @fclose($this->s); $this->s = null; } }
}
