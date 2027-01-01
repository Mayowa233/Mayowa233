<?php
/** Deleting an account, whether its owner buys, sells or delivers. */
declare(strict_types=1);
defined('MALETE') or exit;

/** In shops, blocked is 1 when the team paused it, and this when its owner is leaving. */
const LEAVING = 2;

/** What has to be finished first, because someone else is waiting for it. */
function unfinished(int $id): array {
    $say = [];
    $refs = fn (array $r) => implode(', ', array_map('order_ref', $r));
    if ($r = rows("SELECT id FROM orders WHERE buyer_id=? AND paid=1 AND test=0 AND stage<3 AND cancelled=''", [$id])) $say[] = $refs($r) . (count($r) === 1 ? ' is still on its way to you.' : ' are still on their way to you.');
    if ($r = rows("SELECT id FROM orders WHERE buyer_id=? AND test=0 AND stage=3 AND cancelled='' AND report<>'' AND settled=0", [$id])) $say[] = 'We’re still sorting out the problem you reported with ' . $refs($r) . '.';
    if ((int) val("SELECT COUNT(*) FROM payments WHERE user_id=? AND status='said'", [$id])) $say[] = 'We’re still checking a transfer you sent.';
    if ($r = rows("SELECT o.id FROM orders o JOIN shops s ON s.id=o.shop_id WHERE s.user_id=? AND o.paid=1 AND o.test=0 AND o.stage<3 AND o.cancelled=''", [$id])) $say[] = 'Your shop still has to finish ' . $refs($r) . '.';
    if ($r = rows("SELECT o.id FROM orders o JOIN drivers d ON d.id=o.driver_id WHERE d.user_id=? AND o.stage IN (1,2) AND o.cancelled=''", [$id])) $say[] = 'You still have to deliver ' . $refs($r) . '.';
    return $say;
}
/** What we still have to send them: for sales, for deliveries, and from their wallet. */
function owed_to(int $id): int {
    $sum = (int) val("SELECT COALESCE(SUM(sum),0) FROM cashouts WHERE user_id=? AND status='waiting'", [$id]);
    foreach (array_column(shops_of($id), 'id') as $shop) {
        $sold = 0; foreach (rows("SELECT * FROM orders WHERE shop_id=? AND test=0 AND paid=1 AND stage=3 AND cancelled='' AND settled=0", [$shop]) as $o) $sold += shop_gets($o);
        $sum += max(0, $sold - (shop_dues((int) $shop)[(int) $shop]['less'] ?? 0));
    }
    if ($d = (int) val('SELECT id FROM drivers WHERE user_id=?', [$id])) $sum += driver_dues($d)[$d]['sum'] ?? 0;
    return $sum;
}
/** Their shop or biker account needs somewhere for that money to go. */
function bank_missing(int $id): bool {
    $d = one('SELECT id,bank FROM drivers WHERE user_id=?', [$id]);
    return val("SELECT COUNT(*) FROM orders o JOIN shops s ON s.id=o.shop_id WHERE s.user_id=? AND s.bank IS NULL AND o.test=0 AND o.stage=3 AND o.cancelled='' AND o.settled=0", [$id]) || ($d && !$d['bank'] && driver_dues((int) $d['id']));
}
function closing_out(): array {
    $m = me(); $id = (int) $m['id'];
    return ['unfinished' => unfinished($id), 'wallet' => max(0, wallet_of($id)), 'owed' => owed_to($id), 'bank' => !bank_missing($id), 'password' => asks_password($m), 'closing' => (int) $m['closing'],
        'shop' => listed(shop_names($id)), 'biker' => (bool) val('SELECT COUNT(*) FROM drivers WHERE user_id=?', [$id])];
}
function shop_names(int $id): array { return array_values(array_unique(array_column(shops_of($id), 'name'))); }
/** Someone who joined with Google has no password, and someone who just used an emailed code may have forgotten it. */
function asks_password(array $m): bool { return $m['pass'] !== '' && now() - $m['by_code'] > 30 * 60000; }

/** Removes who someone was, their pictures and their papers. What was sold and paid stays, without a name on it. */
function erase(int $id): void {
    $u = one('SELECT * FROM users WHERE id=? AND gone=0', [$id]); if (!$u) return;
    $shops = array_map('intval', array_column(shops_of($id), 'id')); $files = rows('SELECT id,kind FROM files WHERE user_id=?', [$id]);
    together(function () use ($id, $u, $shops) {
        foreach (rows("SELECT * FROM payments WHERE user_id=? AND status='waiting'", [$id]) as $p) payment_off($p, 'You didn’t pay for it.');
        q("UPDATE users SET name='Deleted account', email=CONCAT('deleted-',id,'@deleted.invalid'), phone=NULL, google=NULL, pass='', email_ok=0, news=0, blocked=1, places=NULL, closing=0, gone=? WHERE id=?", [now(), $id]);
        q("UPDATE orders SET buyer='Deleted account', buyer_phone='', place='', note='' WHERE buyer_id=?", [$id]);
        q("UPDATE payments SET sender='' WHERE user_id=?", [$id]); q("UPDATE cashouts SET bank='{}', note='' WHERE user_id=?", [$id]); q("UPDATE payouts p JOIN drivers d ON d.id=p.driver_id SET p.bank='{}', p.note='' WHERE d.user_id=?", [$id]); q("UPDATE reviews SET name='Someone' WHERE user_id=?", [$id]);
        foreach ([0, ...$shops] as $shop) { q('DELETE w FROM messages w JOIN chats c ON c.id=w.chat_id WHERE c.buyer_id=? OR c.shop_id=?', [$id, $shop]); q('DELETE FROM chats WHERE buyer_id=? OR shop_id=?', [$id, $shop]); }
        foreach ($shops as $shop) {
            q("UPDATE shops SET name='Closed shop', photo='', area='', about='', bank=NULL, badge=0, badge_note='', badge_info=NULL, open=0, blocked=1 WHERE id=?", [$shop]);
            q("UPDATE items SET deleted=1, photos='[]', about='', video='' WHERE shop_id=?", [$shop]);
            q('DELETE FROM boosts WHERE shop_id=?', [$shop]); q('DELETE FROM points WHERE shop_id=?', [$shop]); q('DELETE FROM reminds WHERE shop_id=?', [$shop]); q("DELETE FROM saves WHERE kind='shop' AND thing=?", [$shop]);
        }
        q("UPDATE drivers SET status='gone', note='', on_duty=0, by_email=0, plate='', area='', id_kind='', backer='', backer_phone='', bank=NULL, papers='{}' WHERE user_id=?", [$id]);
        foreach (['sessions', 'bells', 'reminds', 'saves', 'helps'] as $t) q("DELETE FROM $t WHERE user_id=?", [$id]);
        // Someone on the team can have the same number.
        foreach (['notices', 'pushes'] as $t) q("DELETE FROM $t WHERE user_id=? AND staff=0", [$id]);
        q("DELETE FROM answers WHERE user_id=? AND route NOT LIKE 'team/%'", [$id]);
        q('DELETE FROM codes WHERE email=?', [$u['email']]); q('DELETE FROM outbox WHERE user_id=? OR email=?', [$id, $u['email']]);
        foreach (rows("SELECT id FROM files WHERE user_id=? AND kind='video'", [$id]) as $f) q("UPDATE orders SET video='' WHERE video=?", [$f['id']]);
        q('DELETE FROM files WHERE user_id=?', [$id]);
    });
    foreach ($files as $f) { $at = file_path($f['id'], $f['kind']); @unlink($at); @unlink("$at-s"); if ($f['kind'] === 'video') @unlink(frames_file($f['id'])); }
    if ($u['email_ok']) email($u['email'], 'Your account is deleted', "Your Malete Marketplace account is gone, with your details, your messages and your pictures. We keep records of finished orders and payments, without your name on them.\n\nYou can join again with this email whenever you like.");
}
/** Deletes it now, or as soon as their money has been sent. Buyers stop seeing the shop at once. True if it's gone. */
function close_account(int $id): bool {
    if (!owed_to($id)) { erase($id); return true; }
    if (bank_missing($id)) fail('Add your bank account first, so we can send you ' . naira(owed_to($id)) . '.', 409);
    update('users', $id, ['closing' => now()]);
    q('UPDATE shops SET blocked=? WHERE user_id=? AND blocked=0', [LEAVING, $id]); q('UPDATE drivers SET on_duty=0 WHERE user_id=?', [$id]); last_payout($id);
    return false;
}
/** Those who were waiting for their money and have it now. */
function closings(): void {
    foreach (rows('SELECT id FROM users WHERE closing>0 LIMIT 50') as $u) { $id = (int) $u['id']; if (!unfinished($id) && !owed_to($id) && wallet_of($id) <= 0) erase($id); }
}

function close_routes(): array {
    return [
        'GET me/delete' => fn () => closing_out(),
        'POST me/delete' => function () {
            $m = me(); $id = (int) $m['id'];
            if ($say = unfinished($id)) fail($say[0], 409);
            if (($w = wallet_of($id)) > 0 && !yes('leave')) fail('There’s still ' . naira($w) . ' in your wallet. Send it to your bank first.', 409);
            if (asks_password($m)) { limit("pw|$id", 10, 15); check(['pw' => raw_password() === '' ? 'Enter your password' : (!password_verify(raw_password(), $m['pass']) ? 'That’s not your password' : false)]); }
            if ($w > 0) wallet_add($id, -$w, 'Given up with the account');
            $was = listed(shop_names($id)); $two = count(shop_names($id)) > 1; $rode = val("SELECT COUNT(*) FROM drivers WHERE user_id=? AND status='approved'", [$id]);
            $gone = close_account($id);
            if ($was || $rode) tell_team(($was ? "$was " . ($two ? 'have' : 'has') . ' closed' : "$m[name] no longer delivers") . ($gone ? '.' : ', and the account goes once we’ve sent ' . naira(owed_to($id)) . '.'));
            if ($gone) { session_cookie('', 1); return ['gone' => true, 'who' => null]; }
            return ['gone' => false, 'who' => who($id)] + closing_out();
        },
        // They changed their mind while we were still sending their money.
        'POST me/keep' => function () {
            $m = me(); $id = (int) $m['id'];
            if ((int) $m['closing']) { update('users', $id, ['closing' => 0]); q('UPDATE shops SET blocked=0 WHERE user_id=? AND blocked=?', [$id, LEAVING]); }
            return ['who' => who($id)];
        },
        // For someone who asked us by email, because they can't log in.
        'POST team/erase' => function () {
            manager(); $id = number('id'); $u = one('SELECT * FROM users WHERE id=? AND gone=0', [$id]) ?? fail('We can’t find that person.', 404);
            if (unfinished($id)) fail('They still have something to finish: ' . lcfirst(unfinished($id)[0]), 409);
            if ($w = wallet_of($id)) fail('They still have ' . naira($w) . ' in their wallet.', 409);
            if ($o = owed_to($id)) fail('Send them the ' . naira($o) . ' they’re owed first.', 409);
            erase($id); did('Deleted an account, because its owner asked');
        },
    ];
}
