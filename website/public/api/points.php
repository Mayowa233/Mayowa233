<?php
/** Points: what a shop earns by selling well, and spends on being seen more than others. */
declare(strict_types=1);
defined('MALETE') or exit;

/** Things a shop does once. */
const POINTS_ONCE = ['early', 'hours', 'photo', 'bank', 'about', 'item', 'five', 'badge'];
/** Things that count for every order. */
const POINTS_EACH = ['match', 'quick', 'done', 'stars'];
/** What each gives, the fewest points a day for a boost, and the smallest order that counts. Managers can change them. */
const POINTS = ['early' => 50, 'hours' => 10, 'photo' => 10, 'bank' => 10, 'about' => 5, 'item' => 10, 'five' => 20, 'badge' => 30, 'match' => 5, 'quick' => 2, 'done' => 5, 'stars' => 5, 'least' => 20, 'from' => 1000];
/** How good a video has to be, and how fast an answer has to come. */
const GREAT = 90;
const QUICK = 10 * 60000;
const BOOST_DAYS = 7;

function points_rules(): array { return array_intersect_key(json(setting('points')), POINTS) + POINTS; }
function points_name(string $what, bool $food): string {
    [$shop, $item, $items] = $food ? ['kitchen', 'dish', 'dishes'] : ['shop', 'item', 'items'];
    return ['early' => 'Joined early', 'hours' => 'Set your opening hours', 'photo' => "Add a picture of your $shop", 'bank' => 'Add your bank account', 'about' => "Write about your $shop", 'item' => "Your first $item on sale", 'five' => "Five $items on sale", 'badge' => 'Get verified',
        'match' => 'Video matches ' . GREAT . '% or more', 'quick' => 'Accept an order in ' . QUICK / 60000 . ' minutes', 'done' => 'Order delivered', 'stars' => 'A 5-star rating', 'team' => 'From the Malete team'][$what] ?? '';
}

// ——— Earning

/** Each gain is its own line and can only be there once, so asking again changes nothing. */
function earn(int $shop, string $what, int $sum): void { if ($sum > 0) q('INSERT IGNORE INTO points (shop_id,what,sum,created) VALUES (?,?,?,?)', [$shop, $what, $sum, now()]); }
function points_of(int $shop): int { return (int) val('SELECT COALESCE(SUM(sum),0) FROM points WHERE shop_id=?', [$shop]); }
/**
 * Whether an order gives points. Selling to yourself, tiny orders, and the same buyer again on the same day don't, or
 * points could be made without really selling anything.
 */
function counts(array $o): bool {
    $from = points_rules()['from'];
    if ($o['test'] || $o['cancelled'] !== '' || order_total($o) < $from) return false;
    if (val('SELECT COUNT(*) FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=? AND (u.id=? OR u.phone=?)', [$o['shop_id'], $o['buyer_id'], $o['buyer_phone']])) return false;
    $day = strtotime('today', intdiv((int) $o['created'], 1000)) * 1000;
    foreach (rows("SELECT bits FROM orders WHERE shop_id=? AND id<? AND created>=? AND (buyer_id=? OR buyer_phone=?) AND test=0 AND paid=1 AND cancelled=''", [$o['shop_id'], $o['id'], $day, $o['buyer_id'], $o['buyer_phone']]) as $x) if (order_total($x) >= $from) return false;
    return true;
}
function earn_for(array $o, string $what): void { if (counts($o)) earn((int) $o['shop_id'], "$what:$o[id]", points_rules()[$what]); }
/** The order didn't work out, so what it earned is gone too. */
function unearn(array $o, string ...$what): void { foreach ($what ?: POINTS_EACH as $w) q('DELETE FROM points WHERE shop_id=? AND what=?', [$o['shop_id'], "$w:$o[id]"]); }

/** When the shop accepts an order: how well the video matches, and how fast the answer was. */
function earn_accepted(array $o): void {
    if ((score_out($o)['score'] ?? 0) >= GREAT) earn_for($o, 'match');
    // The shop hears about an order when the money is there, and someone who asked to wait has answered already.
    $since = max((int) $o['created'], (int) val('SELECT done FROM payments WHERE id=?', [$o['payment_id']]));
    if (!$o['accepted'] && !$o['wait_day'] && now() - $since <= QUICK) earn_for($o, 'quick');
}

/** Shops that opened before the launch, and the ones whose owner was on the early list. */
function was_early(array $s): bool {
    $open = launched();
    return !$open || (int) $s['created'] < $open || val('SELECT COUNT(*) FROM early e JOIN users u ON u.email=e.email WHERE u.id=?', [$s['user_id']]);
}
/** What this shop has done of the things that count once. @return array<string, bool> */
function set_up(array $s, array $items): array {
    $live = count(array_filter($items, fn ($i) => $i['status'] === 'live'));
    return ['early' => was_early($s), 'hours' => (bool) $s['hours_set'], 'photo' => $s['photo'] !== '', 'bank' => (bool) $s['bank'], 'about' => mb_strlen($s['about']) >= 20, 'item' => $live > 0, 'five' => $live >= 5, 'badge' => (int) $s['badge'] === 3];
}

// ——— Boosting

/**
 * Everything that's boosted now and that buyers can see. An item can have more than one boost at once, and their points a
 * day add up. The app shows it as often as it has points a day. @return array<int, array>
 */
function boosted(): array {
    $out = [];
    foreach (rows("SELECT b.item_id, b.power, b.ends, i.name, i.kind, i.photos, i.shop_id, s.side, s.name shop FROM boosts b JOIN items i ON i.id=b.item_id JOIN shops s ON s.id=i.shop_id WHERE b.ends>? AND i.status='live' AND i.deleted=0 AND s.blocked=0 ORDER BY b.ends", [now()]) as $b) {
        $out[(int) $b['item_id']] ??= ['id' => (int) $b['item_id'], 'name' => $b['name'], 'kind' => $b['kind'], 'side' => $b['side'], 'photo' => photo_url(first_photo($b)), 'shop' => $b['shop'], 'shopId' => (int) $b['shop_id'], 'power' => 0, 'until' => (int) $b['ends'], 'then' => 0, 'ends' => 0];
        $o = &$out[(int) $b['item_id']];
        $o['power'] += (int) $b['power']; $o['ends'] = (int) $b['ends'];
        // What's left once the first one ends.
        if ((int) $b['ends'] > $o['until']) $o['then'] += (int) $b['power'];
        unset($o);
    }
    uasort($out, fn ($a, $b) => $b['power'] <=> $a['power']);
    return $out;
}
/** The time an item spends waiting for our team isn't taken off its boosts. */
function boost_waited(array $i): void { if ($i['status'] === 'checking') q('UPDATE boosts SET ends=ends+? WHERE item_id=? AND ends>?', [now() - (int) $i['sent'], $i['id'], $i['sent']]); }

/** Tells a seller when the last boost on something is over, so they can go on with it. */
function boosts_over(): void {
    foreach (rows("SELECT b.item_id, MAX(b.ends) ends, i.name, i.shop_id, s.user_id, s.side FROM boosts b JOIN items i ON i.id=b.item_id JOIN shops s ON s.id=i.shop_id WHERE i.status='live' AND i.deleted=0 AND s.blocked=0 GROUP BY b.item_id HAVING ends<=? AND ends>?", [now(), now() - DAY_MS]) as $b) {
        if (!once("boost$b[item_id]|$b[ends]")) continue;
        $has = max(0, points_of((int) $b['shop_id']));
        alert((int) $b['user_id'], "The boost of $b[name] has ended", 'You have ' . $has . ($has === 1 ? ' point.' : ' points.'), page_of($b, '/points'), 'points');
    }
}

/** What the seller sees: how many points, what gives more, what others in the same kind have, and where the points came from. */
function points_out(array $s, array $items): array {
    $id = (int) $s['id']; $food = $s['side'] === 'food'; $rules = points_rules();
    $has = array_column(rows("SELECT what FROM points WHERE shop_id=? AND what NOT LIKE '%:%'", [$id]), 'what');
    foreach (set_up($s, $items) as $k => $did) if ($did && $rules[$k] && !in_array($k, $has, true)) { earn($id, $k, $rules[$k]); $has[] = $k; }
    $names = array_column($items, 'name', 'id'); $board = [];
    foreach (boosted() as $b) if ($b['side'] === $s['side']) $board[$b['kind']][] = $b['power'];
    $list = fn (array $all) => array_values(array_filter(array_map(fn ($k) => ['id' => $k, 'name' => points_name($k, $food), 'sum' => $rules[$k], 'done' => in_array($k, $has, true)], $all), fn ($t) => $t['sum'] && (!$food || $t['id'] !== 'match') && ($t['id'] !== 'early' || $t['done'])));
    return [
        // They're saved up until the launch, and can be used from then on.
        'sum' => points_of($id), 'locked' => !launched(), 'least' => $rules['least'], 'from' => $rules['from'],
        'once' => $list(POINTS_ONCE), 'each' => $list(POINTS_EACH),
        // The points a day of everything boosted in each kind, the most first, and how many shops there are on this side.
        'board' => (object) $board, 'shops' => (int) val("SELECT COUNT(DISTINCT s.id) FROM shops s JOIN items i ON i.shop_id=s.id WHERE s.side=? AND s.blocked=0 AND i.status='live' AND i.deleted=0", [$s['side']]),
        'lines' => array_map(function ($p) use ($food, $names) {
            [$what, $of] = explode(':', $p['what']) + ['', '']; $item = $names[(int) $of] ?? ($food ? 'a dish' : 'an item');
            return ['name' => ['boost' => "Boosted $item", 'back' => "Boost of $item ended"][$what] ?? points_name($what, $food), 'about' => $p['note'] !== '' ? $p['note'] : (in_array($what, POINTS_EACH, true) ? "MM-$of" : ''), 'sum' => (int) $p['sum'], 'at' => (int) $p['created']];
        }, rows('SELECT * FROM points WHERE shop_id=? ORDER BY id DESC LIMIT 40', [$id])),
    ];
}

// ——— What the team sees

const POINT_LINES = 60;
function team_points(): array {
    team(); $place = [];
    $on = array_map(function ($b) use (&$place) { $k = "$b[side] $b[kind]"; $place[$k][] = $b['power']; return $b + ['place' => array_search($b['power'], $place[$k], true) + 1]; }, array_values(boosted()));
    return ['points' => [
        'on' => $on, 'rules' => points_rules(),
        'shops' => array_map(fn ($s) => ['id' => (int) $s['id'], 'shop' => $s['name'], 'side' => $s['side'], 'photo' => photo_url($s['photo']), 'has' => (int) $s['has'], 'earned' => (int) $s['earned'], 'spent' => (int) $s['spent']],
            rows("SELECT s.id, s.name, s.side, s.photo, SUM(p.sum) has, SUM(IF(p.sum>0 AND p.what NOT LIKE 'back:%', p.sum, 0)) earned, -SUM(IF(p.what LIKE 'boost:%' OR p.what LIKE 'back:%', p.sum, 0)) spent FROM points p JOIN shops s ON s.id=p.shop_id GROUP BY s.id ORDER BY earned DESC, s.id LIMIT 300")),
        'lines' => array_map(function ($p) {
            [$what, $of] = explode(':', $p['what']) + ['', ''];
            return ['id' => (int) $p['id'], 'shop' => $p['shop'], 'shopId' => (int) $p['shop_id'], 'name' => ['boost' => 'Boosted ' . ($p['item'] ?? 'an item'), 'back' => 'Boost of ' . ($p['item'] ?? 'an item') . ' ended'][$what] ?? points_name($what, $p['side'] === 'food'), 'about' => $p['note'], 'order' => in_array($what, POINTS_EACH, true) ? "MM-$of" : '', 'sum' => (int) $p['sum'], 'at' => (int) $p['created']];
        }, rows("SELECT p.*, s.name shop, s.side, i.name item FROM points p JOIN shops s ON s.id=p.shop_id LEFT JOIN items i ON (p.what LIKE 'boost:%' OR p.what LIKE 'back:%') AND i.id=SUBSTRING_INDEX(SUBSTRING_INDEX(p.what,':',2),':',-1) ORDER BY p.id DESC LIMIT " . POINT_LINES)),
    ]];
}
/** Nobody can spend the same points twice, because the second request waits here for the first. */
function lock_points(int $shop): int { q('SELECT id FROM shops WHERE id=? FOR UPDATE', [$shop]); return points_of($shop); }
function owner_of(int $shop): array { return one('SELECT s.id, s.name, s.side, u.id uid, u.email FROM shops s JOIN users u ON u.id=s.user_id WHERE s.id=?', [$shop]) ?? fail('We can’t find that shop.', 404); }

function points_routes(): array {
    return [
        'POST seller/boost' => function () {
            agreed(); if (!launched()) fail('You can use your points from launch day.', 409); $i = my_item(); $power = number('power'); $days = number('days'); $shop = (int) $i['shop_id']; $least = points_rules()['least'];
            if ($i['deleted'] || $i['status'] !== 'live') fail('Buyers can’t see this one yet.', 409);
            check(['power' => $power < $least ? "Use at least $least points a day" : false, 'days' => $days < 1 || $days > BOOST_DAYS ? 'Choose for how long' : false]);
            together(function () use ($i, $power, $days, $shop) {
                if (lock_points($shop) < $power * $days) fail('You don’t have enough points for that yet.', 409);
                $id = insert('boosts', ['shop_id' => $shop, 'item_id' => $i['id'], 'power' => $power, 'created' => now(), 'ends' => now() + $days * DAY_MS]);
                insert('points', ['shop_id' => $shop, 'what' => "boost:$i[id]:$id", 'sum' => -$power * $days, 'note' => "$power a day for " . ($days === 1 ? '1 day' : "$days days"), 'created' => now()]);
            });
            return seller_state();
        },

        'GET team/points' => fn () => team_points(),
        // More or fewer points for a shop, with a reason they can see.
        'POST team/points' => function () {
            manager(); $s = owner_of(number('shop')); $n = number('sum'); $take = yes('take');
            check(['sum' => $n < 1 ? 'Enter how many' : false]); $note = reason();
            together(function () use ($s, $n, $take, $note) {
                $has = lock_points((int) $s['id']); if ($take && $has < $n) fail("$s[name] has " . max(0, $has) . ' points.', 409);
                insert('points', ['shop_id' => $s['id'], 'what' => 'team:' . bin2hex(random_bytes(6)), 'sum' => $take ? -$n : $n, 'note' => mb_substr($note, 0, 200), 'created' => now()]);
            });
            alert((int) $s['uid'], $take ? "$n points were taken off" : "You got $n points", $note, page_of($s, '/points'), 'points');
            did(($take ? "Took $n points from" : "Gave $n points to") . " $s[name]: $note");
            return team_points();
        },
        // Ends a boost early. The points for the time that's left go back to the shop.
        'POST team/boost-stop' => function () {
            manager(); $i = one('SELECT * FROM items WHERE id=?', [number('id')]) ?? fail('We can’t find that item.', 404); $s = owner_of((int) $i['shop_id']); $note = reason();
            $left = together(function () use ($i, $s, $note) {
                lock_points((int) $s['id']); $on = rows('SELECT * FROM boosts WHERE item_id=? AND ends>?', [$i['id'], now()]) ?: fail('It has already ended.', 409);
                $left = array_sum(array_map(fn ($b) => intdiv((int) $b['power'] * ((int) $b['ends'] - now()), DAY_MS), $on));
                $end = now(); q('UPDATE boosts SET ends=? WHERE item_id=? AND ends>?', [$end, $i['id'], $end]); once("boost$i[id]|$end");
                if ($left) insert('points', ['shop_id' => $s['id'], 'what' => "back:$i[id]:" . now(), 'sum' => $left, 'note' => mb_substr($note, 0, 200), 'created' => now()]);
                return $left;
            });
            alert((int) $s['uid'], "The boost of $i[name] ended", $note . ($left ? " You got $left points back." : ''), page_of($s, '/points'), 'points');
            did("Ended the boost of $i[name] from $s[name]: $note");
            return team_points();
        },
        'POST team/points-rules' => function () {
            manager(); $in = is_array(input()['rules'] ?? null) ? input()['rules'] : []; $new = [];
            foreach (POINTS as $k => $n) $new[$k] = is_numeric($in[$k] ?? null) ? (int) $in[$k] : -1;
            check(array_combine(array_keys(POINTS), array_map(fn ($k) => $k === 'least' ? ($new[$k] < 1 || $new[$k] > 1000 ? 'From 1 to 1,000' : false) : ($k === 'from' ? ($new[$k] < 0 || $new[$k] > 1000000 ? 'Up to ₦1,000,000' : false) : ($new[$k] < 0 || $new[$k] > 1000 ? 'From 0 to 1,000' : false)), array_keys(POINTS))));
            set_setting('points', json_encode($new)); did('Changed what gives points');
            return team_points();
        },
    ];
}
