<?php
/** Questions to the Malete team. Everyone has one conversation with us, wherever they write from. */
declare(strict_types=1);
defined('MALETE') or exit;

function help_line(array $h, bool $team = false): array { return ['me' => $team === (bool) $h['by_team'], 'about' => $h['about'], 'text' => $h['words'], 'at' => (int) $h['created']] + ($team ? ['who' => $h['who'] ?? ''] : []); }
function help_out(int $id): array { return ['help' => array_map('help_line', array_reverse(rows('SELECT * FROM helps WHERE user_id=? ORDER BY id DESC LIMIT 100', [$id])))]; }
function help_unread(int $id): int { return (int) val('SELECT COUNT(*) FROM helps WHERE user_id=? AND by_team=1 AND seen=0', [$id]); }
/** Who has written and hasn't had an answer yet. */
const HELP_WAITING = 'SELECT COUNT(*) FROM users WHERE help_at>0 AND gone=0';

function help_people(): array {
    team(); $all = ($_GET['show'] ?? '') === 'all';
    $list = rows('SELECT u.id,u.name,u.email,u.phone,u.help_at,(SELECT GROUP_CONCAT(s.name ORDER BY s.id SEPARATOR " and ") FROM shops s WHERE s.user_id=u.id) shop,d.status driver,(SELECT MAX(id) FROM helps h WHERE h.user_id=u.id) newest FROM users u LEFT JOIN drivers d ON d.user_id=u.id
        WHERE u.gone=0 AND ' . ($all ? 'EXISTS (SELECT 1 FROM helps h WHERE h.user_id=u.id) ORDER BY newest DESC' : 'u.help_at>0 ORDER BY u.help_at') . ' LIMIT 200');
    $last = $list ? array_column(rows('SELECT * FROM helps WHERE id IN (' . implode(',', array_filter(array_map('intval', array_column($list, 'newest'))) ?: [0]) . ')'), null, 'user_id') : [];
    return ['asks' => array_map(fn ($u) => ['id' => (int) $u['id'], 'name' => $u['name'], 'email' => $u['email'], 'phone' => phone_text($u['phone']), 'shop' => $u['shop'], 'biker' => $u['driver'] === 'approved', 'since' => (int) $u['help_at'],
        'about' => $last[$u['id']]['about'] ?? '', 'text' => $last[$u['id']]['words'] ?? '', 'ours' => (bool) ($last[$u['id']]['by_team'] ?? 0), 'at' => (int) ($last[$u['id']]['created'] ?? 0)], $list), 'waiting' => (int) val(HELP_WAITING)];
}
function help_with(int $id): array {
    team(); $u = one('SELECT id,name,help_at FROM users WHERE id=? AND gone=0', [$id]) ?? fail('We can’t find that person.', 404);
    return ['id' => $id, 'name' => $u['name'], 'since' => (int) $u['help_at'], 'lines' => array_map(fn ($h) => help_line($h, true), array_reverse(rows('SELECT h.*, u.name who FROM helps h LEFT JOIN staff u ON u.id=h.staff WHERE h.user_id=? ORDER BY h.id DESC LIMIT 200', [$id])))];
}

function help_routes(): array {
    return [
        'GET help' => fn () => help_out((int) me()['id']),
        'POST help/send' => function () {
            $m = me(); $id = (int) $m['id']; limit("help$id", 40, 60); $t = text('text', 1000, true); if ($t === '') fail('Write a message first.');
            insert('helps', ['user_id' => $id, 'by_team' => 0, 'about' => text('about', 80), 'words' => $t, 'seen' => 1, 'created' => now()]);
            // The team hears about it once, however many messages it takes someone to explain.
            if (q('UPDATE users SET help_at=? WHERE id=? AND help_at=0', [now(), $id])->rowCount()) tell_team(first_name($m['name']) . ' needs help: ' . mb_substr($t, 0, 140), true);
            return help_out($id);
        },
        'POST help/read' => function () { q('UPDATE helps SET seen=1 WHERE user_id=? AND by_team=1 AND seen=0', [me()['id']]); return ['who' => who((int) me()['id'])]; },
        'GET team/help' => fn () => help_people(),
        'GET team/help-one' => fn () => help_with((int) ($_GET['id'] ?? 0)),
        'POST team/help' => function () {
            $m = team(); $id = number('id'); $u = one('SELECT * FROM users WHERE id=? AND gone=0', [$id]) ?? fail('We can’t find that person.', 404);
            $t = text('text', 1000, true); check(['text' => $t === '' ? 'Write an answer first' : false]);
            insert('helps', ['user_id' => $id, 'by_team' => 1, 'staff' => $m['id'], 'words' => $t, 'created' => now()]); update('users', $id, ['help_at' => 0]);
            alert($id, 'Malete Marketplace', $t, '/help', 'message');
            email($u['email'], 'We’ve answered your message', "$t\n\nYou can answer in the Malete app, under Help.");
            did("Answered $u[name]"); return help_with($id);
        },
        // Nothing more to say, such as after a thank you.
        'POST team/help-done' => function () { team(); update('users', number('id'), ['help_at' => 0]); return help_with(number('id')); },
    ];
}
