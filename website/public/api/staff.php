<?php
/** The accounts of the Malete team. They have nothing to do with the accounts in users, even when someone uses the same email for both. */
declare(strict_types=1);
defined('MALETE') or exit;

const STAFF_COOKIE = 'malete_team';

function start_staff(int $id, bool $byCode = false): void {
    global $joined; $joined = $id;
    $token = bin2hex(random_bytes(32));
    insert('staff_sessions', ['token' => hash('sha256', $token), 'user_id' => $id, 'seen' => now(), 'by_code' => $byCode ? now() : 0]);
    q('DELETE FROM staff_sessions WHERE seen<?', [now() - STAY_DAYS * DAY_MS]);
    session_cookie($token, time() + STAY_DAYS * 86400, STAFF_COOKIE);
}
/** Who on the team is asking. */
function staff(bool $must = true): ?array {
    static $me = false;
    if ($me === false) {
        $token = $_COOKIE[STAFF_COOKIE] ?? '';
        $me = is_string($token) && $token !== '' ? one('SELECT t.*, s.token, s.seen, s.by_code FROM staff_sessions s JOIN staff t ON t.id=s.user_id WHERE s.token=? AND s.seen>? AND t.blocked=0', [hash('sha256', $token), now() - STAY_DAYS * DAY_MS]) : null;
        if ($me && now() - $me['seen'] > 36e5) {
            q('UPDATE staff_sessions SET seen=? WHERE token=?', [now(), $me['token']]);
            session_cookie($token, time() + STAY_DAYS * 86400, STAFF_COOKIE);
        }
    }
    if (!$me && $must) fail('Log in again to carry on.', 401);
    return $me;
}
function staff_who(int $id): array {
    $t = one('SELECT * FROM staff WHERE id=?', [$id]);
    return ['user' => ['name' => $t['name'], 'email' => $t['email'], 'phone' => phone_text($t['phone'])], 'team' => true, 'manager' => (int) $t['role'] === MANAGER];
}
/** Someone else on the team, never the one asking. */
function mate(string $not): array {
    $m = manager(); $id = number('id'); if ($id === (int) $m['id']) fail($not);
    return one('SELECT * FROM staff WHERE id=? AND gone=0', [$id]) ?? fail('They’re not on the team.');
}

function staff_routes(): array {
    return door_routes(true) + [
        'POST team/invite' => function () {
            $m = manager(); $e = email_of(); $boss = !yes('helper');
            check(['email' => !$e ? 'Enter their email address' : (val('SELECT COUNT(*) FROM staff WHERE email=?', [$e]) ? 'They’re already on the team' : false)]);
            $t = bin2hex(random_bytes(24));
            q('INSERT INTO invites (token,email,until,role) VALUES (?,?,?,?)', [hash('sha256', $t), $e, now() + 7 * DAY_MS, $boss ? MANAGER : HELPER]);
            email($e, 'Join the Malete Marketplace team', "$m[name] invited you to help run Malete Marketplace. The link works once, for 7 days.\n\nJoin the team | " . ADMIN . "/join?key=$t");
            did("Invited $e to be a " . ($boss ? 'manager' : 'helper'));
            return ['link' => site() . ADMIN . "/join?key=$t"] + team_state();
        },
        'POST team/join' => function () {
            limit('join|' . ip(), 30, 60);
            $key = hash('sha256', text('key', 100));
            $v = one('SELECT * FROM invites WHERE token=? AND until>?', [$key, now()]) ?? fail('This invitation has been used or has run out. Ask for a new one.');
            $u = joining(true);
            if (!q('DELETE FROM invites WHERE token=?', [$key])->rowCount()) fail('This invitation has been used.');
            // Only an invitation that was emailed proves the address.
            $id = insert('staff', ['name' => $u['name'], 'email' => $u['email'], 'phone' => $u['phone'], 'pass' => $u['pass'], 'email_ok' => (int) ($v['email'] === $u['email']), 'role' => (int) $v['role'], 'created' => now()]);
            start_staff($id);
            return ['who' => staff_who($id)];
        },
        'POST team/role' => function () {
            $t = mate('Someone else has to change what you can do.'); $boss = yes('manager');
            update('staff', (int) $t['id'], ['role' => $boss ? MANAGER : HELPER]); did("Made $t[name] a " . ($boss ? 'manager' : 'helper'));
            return team_state();
        },
        // Their name stays, for the list of what the team has done. Nothing that could log in does, so they can be invited again.
        'POST team/remove' => function () {
            $t = mate('You can’t remove yourself.'); $id = (int) $t['id'];
            q("UPDATE staff SET email=CONCAT('off-',id,'@deleted.invalid'), phone=NULL, pass='', email_ok=0, blocked=1, gone=? WHERE id=?", [now(), $id]);
            q('DELETE FROM staff_sessions WHERE user_id=?', [$id]);
            foreach (['pushes', 'notices'] as $table) q("DELETE FROM $table WHERE staff=1 AND user_id=?", [$id]);
            did("Removed $t[name] from the team");
            return team_state();
        },
    ];
}
