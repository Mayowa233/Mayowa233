<?php
/** Points: what a shop earns by selling well, and spends on being seen more. */
declare(strict_types=1);
defined('MALETE') or exit;

/** Things a shop does once. */
const POINTS_ONCE = ['hours' => 10, 'photo' => 10, 'bank' => 10, 'about' => 5, 'item' => 10, 'five' => 20, 'badge' => 30];
/** Things that count for every order. */
const POINTS_EACH = ['match' => 5, 'quick' => 2, 'done' => 5, 'stars' => 5];
/** How good a video has to be, and how fast an answer has to come. */
const GREAT = 90;
const QUICK = 10 * 60000;
/** What it costs to be seen more, for each number of days. */
const BOOSTS = [1 => 20, 3 => 50, 7 => 100];

function points_name(string $what, bool $food): string {
    [$shop, $item, $items] = $food ? ['kitchen', 'dish', 'dishes'] : ['shop', 'item', 'items'];
    return ['hours' => 'Set your opening hours', 'photo' => "Add a picture of your $shop", 'bank' => 'Add your bank account', 'about' => "Write about your $shop", 'item' => "Your first $item on sale", 'five' => "Five $items on sale", 'badge' => 'Get verified',
        'match' => 'Video matches ' . GREAT . '% or more', 'quick' => 'Accept an order in ' . QUICK / 60000 . ' minutes', 'done' => 'Order delivered', 'stars' => 'A 5-star rating'][$what] ?? '';
}

/** Each gain is its own line and can only be there once, so asking again changes nothing. */
function earn(int $shop, string $what, int $sum): void { q('INSERT IGNORE INTO points (shop_id,what,sum,created) VALUES (?,?,?,?)', [$shop, $what, $sum, now()]); }
function points_of(int $shop): int { return (int) val('SELECT COALESCE(SUM(sum),0) FROM points WHERE shop_id=?', [$shop]); }
/** Points for one order. Test orders have none. */
function earn_for(array $o, string $what): void { if (!$o['test']) earn((int) $o['shop_id'], "$what:$o[id]", POINTS_EACH[$what]); }
/** The order didn't work out, so what it earned is gone too. */
function unearn(array $o, string ...$what): void { foreach ($what ?: array_keys(POINTS_EACH) as $w) q('DELETE FROM points WHERE shop_id=? AND what=?', [$o['shop_id'], "$w:$o[id]"]); }

/** When the shop accepts an order: how well the video matches, and how fast the answer was. */
function earn_accepted(array $o): void {
    if ((score_out($o)['score'] ?? 0) >= GREAT) earn_for($o, 'match');
    // The shop hears about an order when the money is there, and someone who asked to wait has answered already.
    $since = max((int) $o['created'], (int) val('SELECT done FROM payments WHERE id=?', [$o['payment_id']]));
    if (!$o['accepted'] && !$o['wait_day'] && now() - $since <= QUICK) earn_for($o, 'quick');
}

/** What this shop has done of the things that count once. @return array<string, bool> */
function set_up(array $s, array $items): array {
    $live = count(array_filter($items, fn ($i) => $i['status'] === 'live'));
    return ['hours' => (bool) $s['hours_set'], 'photo' => $s['photo'] !== '', 'bank' => (bool) $s['bank'], 'about' => mb_strlen($s['about']) >= 20, 'item' => $live > 0, 'five' => $live >= 5, 'badge' => (int) $s['badge'] === 3];
}
/** What the seller sees: how many points, what gives more, what it costs to be seen more, and where the points came from. */
function points_out(array $s, array $items): array {
    $id = (int) $s['id']; $food = $s['side'] === 'food';
    $has = array_column(rows("SELECT what FROM points WHERE shop_id=? AND what NOT LIKE '%:%'", [$id]), 'what');
    foreach (set_up($s, $items) as $k => $did) if ($did && !in_array($k, $has, true)) { earn($id, $k, POINTS_ONCE[$k]); $has[] = $k; }
    $names = array_column($items, 'name', 'id');
    return [
        'sum' => points_of($id),
        'once' => array_map(fn ($k) => ['id' => $k, 'name' => points_name($k, $food), 'sum' => POINTS_ONCE[$k], 'done' => in_array($k, $has, true)], array_keys(POINTS_ONCE)),
        'each' => array_map(fn ($k) => ['id' => $k, 'name' => points_name($k, $food), 'sum' => POINTS_EACH[$k]], array_values(array_filter(array_keys(POINTS_EACH), fn ($k) => !$food || $k !== 'match'))),
        'boosts' => array_map(fn ($d) => ['days' => $d, 'cost' => BOOSTS[$d]], array_keys(BOOSTS)),
        'lines' => array_map(function ($p) use ($food, $names) {
            [$what, $of] = explode(':', $p['what']) + ['', ''];
            return ['name' => $what === 'boost' ? 'Boosted ' . ($names[(int) $of] ?? ($food ? 'a dish' : 'an item')) : points_name($what, $food), 'about' => $of !== '' && $what !== 'boost' ? "MM-$of" : '', 'sum' => (int) $p['sum'], 'at' => (int) $p['created']];
        }, rows('SELECT * FROM points WHERE shop_id=? ORDER BY id DESC LIMIT 40', [$id])),
    ];
}

function points_routes(): array {
    return [
        // More days are added to the ones it still has.
        'POST seller/boost' => function () {
            agreed(); $i = my_item(); $days = number('days'); $cost = BOOSTS[$days] ?? fail('Choose for how long.'); $shop = (int) $i['shop_id'];
            if ($i['deleted'] || $i['status'] !== 'live') fail('Buyers can’t see this one yet.', 409);
            together(function () use ($i, $days, $cost, $shop) {
                // Nobody can spend the same points twice, because the second request waits here for the first.
                q('SELECT id FROM shops WHERE id=? FOR UPDATE', [$shop]);
                if (points_of($shop) < $cost) fail('You don’t have enough points for that yet.', 409);
                $until = max(now(), (int) val('SELECT boost FROM items WHERE id=?', [$i['id']])) + $days * DAY_MS;
                insert('points', ['shop_id' => $shop, 'what' => "boost:$i[id]:$until", 'sum' => -$cost, 'created' => now()]);
                update('items', (int) $i['id'], ['boost' => $until]);
            });
            return seller_state();
        },
    ];
}
