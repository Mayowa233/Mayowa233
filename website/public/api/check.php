<?php
/**
 * Our own checks of new items, and of the videos sellers record. Rules look at what a seller wrote and at the photos.
 * The videos are compared with the listing by our matching program (see /match), which runs next to this website.
 * They only give advice: a seller can always carry on, and the biker and the team decide. Without the program, everything still works.
 */
declare(strict_types=1);
defined('MALETE') or exit;

// ——— The matching program

/** Where the program is, and the secret it shares with us. Next to this website, it's a site of its own that starts with "match.", and it keeps the secret in its folder. */
function match_at(): ?array {
    if (config('match_url')) return [config('match_url'), (string) config('match_key', '')];
    $host = 'match.' . parse_url((string) config('site'), PHP_URL_HOST); $key = dirname((string) config('files'), 2) . "/$host/key";
    return @is_readable($key) ? ["https://$host", trim((string) file_get_contents($key))] : null;
}
/** Asks the matching program, and gives back what it said. Null when it's off, busy for too long or not there. */
function matcher(string $at, array $what, int $wait): ?array {
    if (!($to = match_at())) return null;
    $c = curl_init("$to[0]/$at");
    curl_setopt_array($c, [CURLOPT_POST => true, CURLOPT_POSTFIELDS => json_encode($what), CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => $wait, CURLOPT_CONNECTTIMEOUT => 5,
        CURLOPT_HTTPHEADER => ['Content-Type: application/json', 'Expect:', "X-Key: $to[1]"]]);
    $said = json_decode((string) curl_exec($c), true); $code = curl_getinfo($c, CURLINFO_RESPONSE_CODE);
    if ($code === 200 && is_array($said)) return $said;
    error_log("malete match: $at said $code " . curl_error($c));
    return null;
}
/** The small copy of a photo, which is all the program needs. */
function photo_bytes(string $id): string { $f = file_path($id, 'photo'); return $id !== '' && is_file("$f-s") ? base64_encode((string) file_get_contents("$f-s")) : ''; }

// ——— The video of a paid order

/** Under this, it's probably the wrong item. */
const LOW = 50;
/** How long a seller waits for a score when many videos are being checked. */
const SCORE_WITHIN = 150000;

/** Pictures the seller's phone took from the video. Anything that isn't a small JPEG is left out. */
function frames_sent(): array {
    $out = [];
    foreach (array_slice(is_array(input()['frames'] ?? null) ? input()['frames'] : [], 0, 15) as $f) {
        $b = is_string($f) && strlen($f) < 700_000 ? base64_decode(preg_replace('~^data:image/jpeg;base64,~', '', $f), true) : false;
        $size = $b ? @getimagesizefromstring($b) : false;
        if ($size && $size[2] === IMAGETYPE_JPEG && max($size[0], $size[1]) <= 1600) $out[] = base64_encode($b);
    }
    return $out;
}
/** They're kept next to the video until it has a score, so a phone only sends them once. */
function frames_file(string $video): string { return file_path($video, 'video') . '-f'; }

/** Works on the score of an order's video for a few seconds. Afterwards the order has a score, or has none, or is still waiting for its turn. */
function score_video(array $o): void {
    $had = json($o['ai']); $file = frames_file($o['video']);
    if (!isset($had['since'])) return;
    $frames = is_file($file) ? json((string) file_get_contents($file)) : [];
    $items = array_map(function ($l) {
        $i = one('SELECT photos FROM items WHERE id=?', [$l['item']]);
        return ['name' => $l['name'], 'photos' => array_values(array_filter(array_map('photo_bytes', array_slice(array_unique([$l['photo'], ...json($i['photos'] ?? '')]), 0, 4))))];
    }, json($o['bits']));
    $said = $frames ? matcher('match', ['id' => $o['video'], 'items' => $items, 'frames' => $frames], 12) : null;
    if (($said['wait'] ?? false) && now() - $had['since'] < SCORE_WITHIN) return;
    $new = isset($said['score']) ? ['score' => max(0, min(100, (int) $said['score'])), 'problems' => video_problems($said, json($o['bits']))] : ['score' => null, 'problems' => []];
    @unlink($file);
    q('UPDATE orders SET ai=? WHERE id=? AND video=?', [json_encode($new, JSON_UNESCAPED_UNICODE), $o['id'], $o['video']]);
}
/** What's worth looking at again, in words for the seller, the biker and the team. */
function video_problems(array $said, array $lines): array {
    $out = [];
    foreach ($lines as $n => $l) if (($said['items'][$n]['score'] ?? 100) < LOW) $out[] = ['kind' => 'different_item', 'say' => "This doesn’t look like $l[name]."];
    foreach (['dark' => 'The video is dark.', 'blurry' => 'The video is blurry.', 'unseen' => 'The item is hard to see.'] as $k => $say) if (in_array($k, $said['notes'] ?? [], true)) $out[] = ['kind' => $k, 'say' => $say];
    return $out;
}
/** The score of an order's video for the pages: a number, null when there isn't one, and whether it's still being worked out. */
function score_out(array $o): array { $a = json($o['ai']); return ['score' => $a['score'] ?? null, 'checking' => isset($a['since'])]; }

// ——— A new item

/** Words for things that are nearly always too big for a bike. The second list is what those words are also used for. */
const BIG_THINGS = '/\b(fridges?|refrigerators?|freezers?|sofas?|settees?|couch|couches|armchairs?|wardrobes?|mattress|mattresses|beds?|bunks?|dining (?:table|set)s?|reading tables?|cupboards?|cabinets?|dressers?|washing machines?|(?:gas|electric|standing) cookers?|air ?conditioners?|generators?|water tanks?|bath ?tubs?|bicycles?|motorcycles?|motorbikes?|office chairs?|(?:5\d|6\d|7\d|8\d)[- ]?(?:inch|inches|")(?: \w+)? tvs?)\b/iu';
const NOT_BIG = '/\b(sheets?|spreads?|covers?|lamps?|lights?|magnets?|cases?|mats?|cloths?|runners?|toys?|dolls?|protectors?|organi[sz]ers?|handles?|remotes?|parts?|oils?|plugs?|stickers?|models?|mini|pumps?|locks?|helmets?|bells?|gloves?|deodori[sz]ers?|thermostats?|bulbs?|nets?|pillows?|slippers?|wear)\b/iu';
function sounds_big(string $name): bool { return preg_match(BIG_THINGS, $name) === 1 && preg_match(NOT_BIG, $name) !== 1; }

/** Things nobody can sell here, by what they're called. The second pattern is what makes the same word fine. */
const NOT_ALLOWED = [
    'Weapons can’t be sold here.' => ['/\b(pistols?|rifles?|shot ?guns?|revolvers?|ammunition|ammo|bullets?|hand ?guns?|grenades?|explosives?|fireworks?|knock ?outs?|bangers?|tasers?|pepper spray)\b/iu', '/\b(toys?|water|glue|nail|massage|heat|spray gun|vest|proof|journal|blender|earrings?|speakers?|games?)\b/iu'],
    'Drugs and medicines can’t be sold here.' => ['/\b(tramadol|tramol|codeine|cannabis|marijuana|weed|hemp|cocaine|heroin|rohypnol|refnol|antibiotics?|amoxicillin|ampiclox|paracetamol|diclofenac|antimalarials?|lonart|coartem|abortion|viagra|sildenafil|steroids?|injections?)\b/iu', '/\b(weed ?(?:killer|cutter|whacker|remover)|hemp (?:oil|seed)|seaweed|anti-?weed|toys?|books?)\b/iu'],
    'Cigarettes, vapes and tobacco can’t be sold here.' => ['/\b(cigarettes?|cigars?|vapes?|vaping|shisha|hookahs?|tobacco|e-?cigs?|snuff)\b/iu', '/\b(ash ?trays?|t-?shirts?|books?)\b/iu'],
    'Alcohol can’t be sold here.' => ['/\b(beers?|whisk(?:e)?y|vodka|brandy|cognac|hennessy|liquor|alcoholic|ogogoro|burukutu|tequila|champagne|bottles? of wine)\b/iu', '/\b(root beer|ginger beer|non-?alcoholic|glass(?:es)?|mugs?|cups?|openers?|colou?r|gold|flutes?|bags?|dress(?:es)?|gowns?)\b/iu'],
    'Animals can’t be sold here.' => ['/\b(pupp(?:y|ies)|kittens?|live (?:chickens?|goats?|rams?|fish|birds?|dogs?|cats?)|parrots?|day ?old chicks?)\b/iu', '/\b(toys?|plush|shoes?|heels?|prints?|food|cages?|collars?|shirts?)\b/iu'],
    'Accounts, numbers and money can’t be sold here.' => ['/\b(registered sims?|sim cards?|foreign numbers?|(?:netflix|spotify|whatsapp|instagram|facebook|tiktok|snapchat|gmail|bank|paypal) (?:accounts?|numbers?|logins?)|bitcoin|usdt|crypto|gift ?cards?|dollars? for sale|loans?)\b/iu', '/\b(sim cards? (?:holder|tray|slot|pin|ejector)|holders?|trays?|wallets?|shirts?|books?|dual)\b/iu'],
    'Certificates, IDs and exam papers can’t be sold here.' => ['/\b(fake|original|waec|neco|jamb)? ?(certificates?|expo|runs|id cards?|international passports?|driver.?s licen[cs]es?|exam (?:answers?|questions?))\b/iu', '/\b(holders?|frames?|covers?|cases?|wallets?|folders?|past|books?|textbooks?|bags?|shoes?|lanyards?|printing|markers?|pens?)\b/iu'],
    'Sexual items can’t be sold here.' => ['/\b(sex ?toys?|dildos?|vibrators?|porn|pornography|nudes?|escorts?|hook ?ups?)\b/iu', '/\b(nude (?:colou?r|shade|heels?|lipsticks?|bags?|shoes?|palettes?)|heels?|lipsticks?|lip|bags?|shoes?|palettes?|make ?up|colou?r)\b/iu'],
];
const COPIES = '/\b(1:1|one to one|replicas?|first cop(?:y|ies)|master cop(?:y|ies)|mirror (?:cop(?:y|ies)|grade)|AAA\+?|super clones?|cloned?|fake)\b/iu';

/** What's written that shouldn't be: things nobody can sell, and ways round the app. */
function words_problems(array $i, bool $food): array {
    $name = $i['name']; $all = "$name. $i[about]"; $out = [];
    foreach (NOT_ALLOWED as $say => [$bad, $fine]) if (preg_match($bad, $name) && !preg_match($fine, $name)) { $out[] = ['kind' => 'not_allowed', 'say' => $say]; break; }
    if (!$food && preg_match(COPIES, $all)) $out[] = ['kind' => 'not_allowed', 'say' => 'Copies of a brand can’t be sold here.'];
    $digits = array_filter(preg_match_all('/\+?\d(?:[\s().-]?\d){9,14}/', $all, $m) ? $m[0] : [], fn ($d) => strlen(preg_replace('/\D/', '', $d)) >= 10);
    if (array_filter($digits, fn ($d) => phone($d) !== '')) $out[] = ['kind' => 'contact', 'say' => 'Take out the phone number. Buyers can message you in the app.'];
    elseif ($digits && preg_match('/\b(account|acct|bank|opay|palmpay|moniepoint|kuda|transfer|pay)\b/iu', $all)) $out[] = ['kind' => 'contact', 'say' => 'Take out the account number. Buyers pay in the app.'];
    if (preg_match('~(https?://|www\.|\b[\w-]+\.(?:com|ng|net|org|shop|store|me|ly)\b|\bwa\.me|(?<![\w.])@\w{3,}|\b(?:whats ?app|telegram|instagram|snapchat|tiktok|facebook|ig)\b\s*(?:me|us|:|@|page|handle|number|on|at))~iu', $all)) $out[] = ['kind' => 'contact', 'say' => 'Take out the link or username. Buyers can message you in the app.'];
    return $out;
}
/** A price that looks like a typing mistake: another one is written in the words, or it's far from what it was before. */
function price_problems(array $i, ?array $old): array {
    $said = [];
    if (preg_match_all('/(?:₦|\bN(?:GN)?\s?)(\d[\d,]*(?:\.\d+)?)(k\b)?|\b(\d[\d,]*(?:\.\d+)?)(k\b|\s?naira\b)/iu', "$i[name]. $i[about]", $m, PREG_SET_ORDER))
        foreach ($m as $p) { $n = (float) str_replace(',', '', $p[1] !== '' ? $p[1] : $p[3]); $said[] = (int) round($n * (preg_match('/k$/i', $p[2] ?? '') || preg_match('/^k$/i', $p[4] ?? '') ? 1000 : 1)); }
    $said = array_filter($said, fn ($n) => $n >= 100);
    $is = '₦' . number_format($i['price']);
    if ($said && !in_array($i['price'], $said, true) && !($i['was'] && in_array($i['was'], $said, true))) return [['kind' => 'price', 'say' => 'You wrote ₦' . number_format(min($said)) . " in the description, but the price is $is."]];
    if ($i['was'] >= $i['price'] * 5) return [['kind' => 'price', 'say' => "The price went from ₦" . number_format($i['was']) . " to $is. Check it for a missing zero."]];
    if ($old && $old['price'] && ($i['price'] >= $old['price'] * 8 || $i['price'] * 8 <= $old['price'])) return [['kind' => 'price', 'say' => 'It was ₦' . number_format((int) $old['price']) . " before, and now it’s $is. Check the zeros."]];
    return [];
}

/** A photo in 64 dark and light spots, the same however it was saved. Empty when there's nothing in it to go by. */
function photo_mark(string $id): string {
    $img = @imagecreatefromjpeg(file_path($id, 'photo') . '-s');
    if (!$img) return '';
    $s = imagescale($img, 9, 8, IMG_BILINEAR_FIXED); $g = []; $bits = '';
    for ($y = 0; $y < 8; $y++) for ($x = 0; $x < 9; $x++) { $c = imagecolorat($s, $x, $y); $g[$y][$x] = 3 * ($c >> 16 & 255) + 6 * ($c >> 8 & 255) + ($c & 255); }
    $all = array_merge(...$g);
    if (max($all) - min($all) < 300) return '';
    for ($y = 0; $y < 8; $y++) for ($x = 0; $x < 8; $x++) $bits .= $g[$y][$x] > $g[$y][$x + 1] ? '1' : '0';
    return implode('', array_map(fn ($b) => sprintf('%02x', bindec($b)), str_split($bits, 8)));
}
/** How light a photo is, out of 255, and how sharp its sharpest parts are. */
function photo_light(string $id): ?array {
    $img = @imagecreatefromjpeg(file_path($id, 'photo') . '-s');
    if (!$img) return null;
    $w = imagesx($img); $h = imagesy($img); $rows = [];
    for ($y = 0; $y < $h; $y++) { $r = []; for ($x = 0; $x < $w; $x++) { $c = imagecolorat($img, $x, $y); $r[] = (3 * ($c >> 16 & 255) + 6 * ($c >> 8 & 255) + ($c & 255)) / 10; } $rows[] = $r; }
    $sum = 0; $edges = [];
    for ($y = 1; $y < $h - 1; $y++) for ($x = 1; $x < $w - 1; $x++) { $sum += $rows[$y][$x]; $edges[] = (int) abs(4 * $rows[$y][$x] - $rows[$y - 1][$x] - $rows[$y + 1][$x] - $rows[$y][$x - 1] - $rows[$y][$x + 1]); }
    if (!$edges) return null;
    sort($edges);
    return ['light' => $sum / count($edges), 'sharp' => $edges[(int) (count($edges) * .99)], 'big' => max(array_slice(getimagesize(file_path($id, 'photo')) ?: [0, 0], 0, 2))];
}
/** Photos that are too dark, too blurry or too small, and photos another shop already uses. */
function photo_problems(array $photos, int $shop): array {
    $dark = $blurry = $tiny = 0; $out = [];
    foreach ($photos as $p) {
        $l = photo_light($p);
        if (!$l) continue;
        if ($l['big'] < 300) $tiny++; elseif ($l['light'] < DARK) $dark++; elseif ($l['sharp'] < BLURRY) $blurry++;
    }
    $n = count($photos); $which = fn (int $k) => $n === 1 ? 'The photo is' : ($k === $n ? 'The photos are' : ($k === 1 ? 'One photo is' : "$k photos are"));
    foreach ([['too dark. Take it again near a window or outside.', $dark], ['blurry. Hold the phone still and take it again.', $blurry], ['too small to see well.', $tiny]] as [$say, $k]) if ($k) $out[] = ['kind' => 'unclear', 'say' => $which($k) . " $say"];
    foreach ($photos as $p) {
        $mark = val('SELECT mark FROM files WHERE id=?', [$p]) ?: photo_mark($p);
        if ($mark && val("SELECT f.id FROM files f JOIN shops s ON s.user_id=f.user_id WHERE f.kind='photo' AND f.mark<>'' AND s.id<>? AND BIT_COUNT(CONV(f.mark,16,10) ^ CONV(?,16,10))<=3 AND EXISTS (SELECT 1 FROM items i WHERE i.shop_id=s.id AND i.deleted=0 AND i.photos LIKE CONCAT('%',f.id,'%')) LIMIT 1", [$shop, $mark])) { $out[] = ['kind' => 'not_their_photo', 'say' => 'Another shop uses the same photo. Take your own photo of it.']; break; }
    }
    return $out;
}
/** Under these, a photo is too dark or too blurry. Measured on real phone photos. */
const DARK = 38;
const BLURRY = 12;

/** What the checks think of an item: size is too_big or unsure, and the problems are in words for the seller. */
function look_at_item(int $shop, array $i, array $photos, bool $food = false, ?array $old = null): array {
    $out = [...words_problems($i, $food), ...price_problems($i, $old), ...photo_problems($photos, $shop)];
    // What's in the photo, next to what it's called. The program knows common things only, and says nothing about the rest.
    $said = !$photos ? [] : matcher('look', ['name' => $i['name'], 'kind' => $i['kind'], 'photos' => array_values(array_filter(array_map('photo_bytes', array_slice($photos, 0, 3))))], 10);
    if ($said['looks'] ?? '') $out[] = ['kind' => 'different_item', 'say' => "The photo looks like $said[looks]. Check that it shows $i[name]."];
    return ['size' => !$food && sounds_big($i['name']) ? 'too_big' : 'unsure', 'problems' => array_slice($out, 0, 5)];
}
