<?php
/** One account for a person, whether they buy, sell or deliver. The team's accounts are in staff.php, and log in the same way through a door of their own. */
declare(strict_types=1);
defined('MALETE') or exit;

function who(int $id): array {
    $u = one('SELECT * FROM users WHERE id=?', [$id]);
    return ['user' => ['name' => $u['name'], 'email' => $u['email'], 'phone' => phone_text($u['phone'])],
        // Which sides they sell on, and which of those we've paused.
        'shop' => (bool) ($all = shops_of($id)), 'shops' => array_column($all, 'side'), 'paused' => array_column(array_filter($all, fn ($s) => $s['blocked']), 'side'), 'driver' => val('SELECT status FROM drivers WHERE user_id=?', [$id]) ?: null, 'agreed' => $u['terms'] >= TERMS,
        'news' => (bool) $u['news'], 'password' => $u['pass'] !== '', 'closing' => (int) $u['closing'], 'help' => help_unread($id)];
}
function email_of(): string { $e = mb_strtolower(text('email', 190)); return filter_var($e, FILTER_VALIDATE_EMAIL) ? $e : ''; }
function password_wrong(string $pw, string $phone = ''): string|false {
    if (mb_strlen($pw) < 8) return 'Use at least 8 characters';
    if (mb_strlen($pw) > 200) return 'That’s too long. Use fewer than 200 characters';
    if (preg_match('/^(.)\1+$/u', $pw) || preg_match('/^(password|qwerty|12345678|abcdefgh)\d*$/i', $pw) || ($phone !== '' && preg_replace('/\D/', '', $pw) === $phone)) return 'That’s easy to guess. Try a few words together.';
    return false;
}
function raw_password(string $k = 'password'): string { $v = input()[$k] ?? ''; return is_string($v) ? $v : ''; }
function code_hash(string $code, string $email): string { return hash_hmac('sha256', "$email|$code", config('secret')); }

function send_code(string $email, string $why, array $extra = []): void {
    limit("code|$email", 6, 60, 'We’ve sent a few codes already. Check your spam folder, or try again in an hour.');
    limit('codes|' . ip(), 60, 60);
    $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
    q('INSERT INTO codes (email,why,code,until,extra) VALUES (?,?,?,?,?) ON DUPLICATE KEY UPDATE code=VALUES(code), tries=0, until=VALUES(until), extra=VALUES(extra)', [$email, $why, code_hash($code, $email), now() + 20 * 60000, json_encode($extra)]);
    $nice = substr($code, 0, 3) . ' ' . substr($code, 3);
    email($email, "$nice is your Malete Marketplace code", "Here is your code. It works for 20 minutes.\n\n$nice\n\nIf you didn’t ask for it, ignore this email. Never give the code to anyone, even someone who says they’re from Malete Marketplace.");
}
/** Gives back what was kept with the code, once. */
function use_code(string $email, string $why): array {
    limit('try|' . ip(), 100, 30);
    $c = one('SELECT * FROM codes WHERE email=? AND why=?', [$email, $why]);
    if (!$c || $c['until'] < now()) fail('That code has run out. Ask for a new one.');
    if (!q('UPDATE codes SET tries=tries+1 WHERE id=? AND tries<6', [$c['id']])->rowCount()) fail('Too many wrong tries. Ask for a new code.');
    if (!hash_equals($c['code'], code_hash(preg_replace('/\D/', '', text('code')), $email))) check(['code' => 'That’s not the right code. Check the email.']);
    q('DELETE FROM codes WHERE id=?', [$c['id']]);
    return json($c['extra']);
}
function new_user(array $u, bool $emailOk): int {
    try {
        return insert('users', ['name' => $u['name'], 'email' => $u['email'], 'phone' => $u['phone'], 'pass' => $u['pass'], 'email_ok' => (int) $emailOk, 'created' => now()] + (empty($u['terms']) ? [] : ['terms' => $u['terms'], 'terms_at' => now()]));
    } catch (PDOException $e) {
        if ($e->getCode() === '23000') fail('There’s already an account with this email or phone number. Log in instead.');
        throw $e;
    }
}
/** Selling and delivering need a number to call. Someone who joined to buy, or with Google, gives theirs when they start. */
function need_phone(): void {
    $m = me(); if (($m['phone'] ?? '') !== '') return;
    $p = phone(text('phone', 30));
    check(['phone' => !$p ? 'Enter an 11-digit number that starts with 070, 080, 081, 090 or 091' : (val('SELECT COUNT(*) FROM users WHERE phone=?', [$p]) ? 'Another account uses this number' : false)]);
    update('users', (int) $m['id'], ['phone' => $p]);
}
/** The boxes everyone fills in to join. Buyers give a phone number with their first order, and the team has no terms to agree to. */
function joining(bool $team = false): array {
    $buyer = !$team && yes('buyer'); $table = $team ? 'staff' : 'users';
    $u = ['name' => text('name', 80), 'email' => email_of(), 'phone' => phone(text('phone', 30))];
    check([
        'name' => mb_strlen($u['name']) < 2 ? 'Enter your full name' : false,
        'email' => !$u['email'] ? 'Enter an email address like name@example.com' : (val("SELECT COUNT(*) FROM $table WHERE email=?", [$u['email']]) ? 'There’s already an account with this email. Log in instead.' : false),
        'phone' => $buyer ? false : (!$u['phone'] ? 'Enter an 11-digit number that starts with 070, 080, 081, 090 or 091' : (val("SELECT COUNT(*) FROM $table WHERE phone=?", [$u['phone']]) ? 'There’s already an account with this number. Log in instead.' : false)),
        'pw' => password_wrong(raw_password(), $u['phone']),
        'agree' => !$team && !yes('agree') ? 'Tick this box to carry on' : false,
    ]);
    return ['phone' => $buyer ? null : $u['phone']] + $u + ['terms' => $team ? 0 : TERMS, 'pass' => password_hash(raw_password(), PASSWORD_DEFAULT)];
}

/**
 * Coming in and going out. Customers and the team each have a door of their own, with their own accounts, passwords, codes and
 * cookie, so nothing from one side opens the other.
 */
function door_routes(bool $team): array {
    [$at, $table, $sessions, $why] = $team ? ['team/', 'staff', 'staff_sessions', 'team'] : ['', 'users', 'sessions', 'login'];
    $here = fn (bool $must = true) => $team ? staff($must) : me($must);
    $say = fn (int $id) => ['who' => $team ? staff_who($id) : who($id)];
    $open = fn (int $id, bool $byCode = false) => $team ? start_staff($id, $byCode) : start_session($id, $byCode);
    return [
        "GET {$at}me" => fn () => (($m = $here(false)) ? $say((int) $m['id']) : ['who' => null]) + ['mail' => mail_on(), 'google' => $team ? '' : setting('google_client')],
        "POST {$at}login" => function () use ($table, $why, $say, $open) {
            $login = mb_strtolower(text('login', 190)); $phone = phone($login);
            check(['login' => $login === '' ? 'Enter your email' : false, 'pw' => raw_password() === '' ? 'Enter your password' : false]);
            limit("$why|$login", 10, 15); limit('logins|' . ip(), 120, 15);
            $u = $phone ? one("SELECT * FROM $table WHERE phone=?", [$phone]) : one("SELECT * FROM $table WHERE email=?", [$login]);
            // The same work is done when nobody has this email, so the time taken gives nothing away.
            $ok = password_verify(raw_password(), $u['pass'] ?? '$2y$10$CzBUPbsLH.N6xPX8UJ4ZQuxeeUVx0hX/b9e7/Ydi6jWa2rgI/zU5K');
            if (!$u || !$ok) check(['pw' => 'That email or password is wrong. Try again, or ask for a code.']);
            if ($u['blocked']) fail('This account is paused. Reply to our last email so we can sort it out.', 403);
            clear_limit("$why|$login");
            if (!$u['email_ok'] && mail_on()) { send_code($u['email'], $why); return ['sent' => true, 'email' => $u['email']]; }
            $open((int) $u['id']);
            return $say((int) $u['id']);
        },
        "POST {$at}login/send" => function () use ($table, $why) {
            $e = email_of();
            check(['login' => !$e ? 'Enter your email address first, then we can send you a code' : false]);
            if (!mail_on()) fail('We can’t send emails right now. Log in with your password.');
            if (one("SELECT id FROM $table WHERE email=? AND blocked=0", [$e])) send_code($e, $why);
            return ['sent' => true];
        },
        "POST {$at}login/code" => function () use ($table, $why, $say, $open) {
            $e = email_of();
            use_code($e, $why);
            $u = one("SELECT * FROM $table WHERE email=? AND blocked=0", [$e]) ?? fail('We can’t find that account.');
            update($table, (int) $u['id'], ['email_ok' => 1]);
            clear_limit("$why|$e");
            $open((int) $u['id'], true);
            return $say((int) $u['id']);
        },
        "POST {$at}logout" => function () use ($team, $sessions, $here) {
            if ($m = $here(false)) q("DELETE FROM $sessions WHERE token=?", [$m['token']]);
            session_cookie('', 1, $team ? STAFF_COOKIE : COOKIE);
        },
        "POST {$at}password" => function () use ($team, $table, $sessions, $here) {
            $m = $here();
            limit(($team ? 'teampw|' : 'pw|') . $m['id'], 10, 15);
            // Someone who just used an emailed code may have forgotten the old one.
            $recent = now() - $m['by_code'] < 30 * 60000 || $m['pass'] === '';
            check(['old' => !$recent && !password_verify(raw_password('old'), $m['pass']) ? 'That’s not your password now. Log out and use an emailed code if you’ve forgotten it.' : false, 'pw' => password_wrong(raw_password(), (string) $m['phone'])]);
            update($table, (int) $m['id'], ['pass' => password_hash(raw_password(), PASSWORD_DEFAULT)]);
            q("DELETE FROM $sessions WHERE user_id=? AND token<>?", [$m['id'], $m['token']]);
            email($m['email'], 'Your password was changed', 'The password of your Malete ' . ($team ? 'admin' : 'Marketplace') . " account was just changed, and every other phone was logged out.\n\nIf this wasn’t you, log in with a code from your email and change it back.");
        },
    ];
}
function account_routes(): array {
    return door_routes(false) + [
        'POST signup' => function () {
            limit('signup|' . ip(), 60, 60);
            $u = joining();
            if (!mail_on()) { $id = new_user($u, false); start_session($id); return ['who' => who($id)]; }
            send_code($u['email'], 'signup', $u);
            return ['sent' => true];
        },
        // A phone short of memory may have closed the page while they read the email, and we never keep the password there.
        'POST signup/again' => function () {
            limit('signup|' . ip(), 60, 60);
            $c = one("SELECT email,extra FROM codes WHERE email=? AND why='signup' AND until>?", [email_of(), now() - 60 * 60000]) ?? fail('That took too long. Go back and fill in the form again.', 410);
            send_code($c['email'], 'signup', json($c['extra']));
            return ['sent' => true];
        },
        'POST signup/code' => function () {
            $id = new_user(use_code(email_of(), 'signup'), true);
            start_session($id, true);
            return ['who' => who($id)];
        },
        // For people who joined before the terms, or before they changed.
        'POST agree' => function () {
            $m = me();
            q('UPDATE users SET terms=?, terms_at=? WHERE id=? AND terms<?', [TERMS, now(), $m['id'], TERMS]);
            return ['who' => who((int) $m['id'])];
        },
        'POST account' => function () {
            $m = me(); $name = text('name', 80); $phone = phone(text('phone', 30));
            check(['name' => mb_strlen($name) < 2 ? 'Enter your full name' : false,
                'phone' => !$phone ? 'Enter an 11-digit number' : (val('SELECT COUNT(*) FROM users WHERE phone=? AND id<>?', [$phone, $m['id']]) ? 'Another account uses this number' : false)] + bank_rules());
            update('users', (int) $m['id'], ['name' => $name, 'phone' => $phone]);
            $bank = bank_sent() ? json_encode(bank_sent(), JSON_UNESCAPED_UNICODE) : null;
            $table = text('for') === 'driver' ? 'drivers' : 'shops'; $was = val("SELECT bank FROM $table WHERE user_id=?", [$m['id']]) ?: null;
            q("UPDATE $table SET bank=? WHERE user_id=?", [$bank, $m['id']]);
            // Someone else using this account would change where the money goes first.
            if ($was && json($was) != json($bank)) email($m['email'], 'Your bank account was changed', 'We’ll now pay you into ' . ($bank ? bank_sent()['bank'] . ', the account that ends in ' . substr(bank_sent()['number'], -4) : 'no account, until you add one') . ".\n\nIf this wasn’t you, change your password now and reply to this email.");
        },
    ];
}
function bank_sent(): ?array {
    $b = ['bank' => text('bank', 60), 'number' => preg_replace('/\D/', '', text('number', 20)), 'name' => text('holder', 80)];
    return implode('', $b) === '' ? null : $b;
}
function bank_rules(): array {
    if (!$b = bank_sent()) return [];
    return ['bank' => mb_strlen($b['bank']) < 2 ? 'Enter the bank’s name' : false, 'number' => strlen($b['number']) !== 10 ? 'An account number has 10 digits' : false, 'holder' => mb_strlen($b['name']) < 2 ? 'Enter the name on the account' : false];
}
/** Lets the team know something is waiting, without an email for every single thing. When someone can't wait half an hour, $now always sends it. */
function tell_team(string $what, bool $now = false): void {
    foreach (rows('SELECT id,email FROM staff WHERE blocked=0') as $t) {
        alert((int) $t['id'], 'Something to check', $what, ADMIN, staff: true);
        $k = 'teammail' . $t['id'];
        if ($now) { email($t['email'], 'Please look at this now', "$what\n\nOpen the team page | " . ADMIN); continue; }
        if ((int) val('SELECT COUNT(*) FROM limits WHERE k=? AND until>?', [hash('sha256', $k), now()])) continue;
        limit($k, 1000, 30);
        email($t['email'], 'Something is waiting for you to check', "$what\n\nThere may be more by the time you look. We won’t email again for half an hour.\n\nOpen the team page | " . ADMIN);
    }
}
