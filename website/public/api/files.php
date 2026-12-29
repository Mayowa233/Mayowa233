<?php
/** Photos and videos. Pictures of items are public. IDs and papers are only for their owner and the team. A biker can watch the video of an order they could take, or have taken. */
declare(strict_types=1);
defined('MALETE') or exit;

const VIDEO_MAX = 157286400; // 150 MB
const PIECE_MAX = 4194304;
const VIDEO_TYPES = ['video/mp4' => 'mp4', 'video/webm' => 'webm', 'video/quicktime' => 'mov', 'video/3gpp' => '3gp', 'video/x-matroska' => 'webm'];

function file_path(string $id, string $kind): string { return config('files') . "/$kind/" . substr($id, 0, 2) . "/$id"; }
function make_room(string $path): void { $d = dirname($path); if (!is_dir($d) && !@mkdir($d, 0750, true) && !is_dir($d)) throw new RuntimeException('Cannot save files'); }

/** Draws the picture again at a sensible size, which also removes where it was taken. */
function save_picture(string $from, string $to, int $max, int $quality): void {
    $info = @getimagesize($from);
    if (!$info || $info[0] < 1 || $info[0] * $info[1] > 50_000_000 || !in_array($info[2], [IMAGETYPE_JPEG, IMAGETYPE_PNG, IMAGETYPE_WEBP], true)) fail('That photo couldn’t be opened. Use a JPG or PNG.');
    $img = @imagecreatefromstring(file_get_contents($from)) ?: fail('That photo couldn’t be opened. Use a JPG or PNG.');
    $turn = $info[2] === IMAGETYPE_JPEG ? (@exif_read_data($from)['Orientation'] ?? 1) : 1;
    if ($deg = [3 => 180, 6 => 270, 8 => 90][$turn] ?? 0) $img = imagerotate($img, $deg, 0);
    $w = imagesx($img); $h = imagesy($img); $k = min(1, $max / max($w, $h));
    $nw = max(1, (int) round($w * $k)); $nh = max(1, (int) round($h * $k));
    $new = imagecreatetruecolor($nw, $nh);
    imagefill($new, 0, 0, imagecolorallocate($new, 255, 255, 255));
    imagecopyresampled($new, $img, 0, 0, 0, 0, $nw, $nh, $w, $h);
    imageinterlace($new, true);
    if (!imagejpeg($new, $to, $quality)) throw new RuntimeException('Cannot save the photo');
}

/** Checks that the files belong to this person, and gives back their ids. */
function own_files(array $urls, string $kind, int $max): array {
    $ids = [];
    foreach (array_slice($urls, 0, $max) as $u) if (is_string($u) && preg_match('~([a-f0-9]{32})~', $u, $m)) $ids[] = $m[1];
    $ids = array_values(array_unique($ids));
    if (!$ids) return [];
    $mine = array_column(rows('SELECT id FROM files WHERE user_id=? AND kind=? AND whole=1 AND id IN (' . implode(',', array_fill(0, count($ids), '?')) . ')', [me()['id'], $kind, ...$ids]), 'id');
    return array_values(array_filter($ids, fn ($i) => in_array($i, $mine, true)));
}
/** Ids that start with dish- are our own drawings, for food without a photo. */
function photo_url(string $id): string { return $id === '' ? '' : (str_starts_with($id, 'dish-') ? "/img/$id.webp" : "/media/$id.jpg"); }
/** What stands for an item in a list: its first photo, or the drawing for its part of the menu. Only food can be without a photo. */
function first_photo(array $i): string { return json($i['photos'])[0] ?? (in_array($i['kind'], KINDS['food'], true) ? 'dish-' . strtolower($i['kind']) : ''); }
function private_url(string $id): string { return $id === '' ? '' : "/private/$id"; }

function file_routes(): array {
    return [
        'POST upload/photo' => function () {
            $me = me();
            limit('photos' . $me['id'], 300, 60);
            $f = $_FILES['file'] ?? null;
            if (!$f || is_array($f['error']) || $f['error'] !== UPLOAD_ERR_OK || !is_uploaded_file($f['tmp_name'])) fail('The photo didn’t arrive. Check your connection and try again.');
            if ($f['size'] > 25 * 1048576) fail('That photo is too big. Use one under 25 MB.');
            $kind = ($_POST['kind'] ?? '') === 'private' ? 'private' : 'photo';
            $id = bin2hex(random_bytes(16)); $path = file_path($id, $kind);
            make_room($path);
            save_picture($f['tmp_name'], $path, $kind === 'private' ? 1800 : 1100, 82);
            if ($kind === 'photo') save_picture($path, "$path-s", 440, 80);
            insert('files', ['id' => $id, 'user_id' => $me['id'], 'kind' => $kind, 'mime' => 'image/jpeg', 'size' => filesize($path), 'created' => now(), 'mark' => $kind === 'photo' ? photo_mark($id) : '']);
            return ['url' => $kind === 'photo' ? photo_url($id) : private_url($id)];
        },
        // A video comes in small pieces, so a weak network only repeats the last one.
        'POST upload/video' => function () {
            $me = me();
            limit('videos' . $me['id'], 40, 60);
            $size = number_big('size');
            if ($size < 1000) fail('That video is empty. Record it again.');
            if ($size > VIDEO_MAX) fail('That video is too big. Record it again and keep it short.');
            $id = bin2hex(random_bytes(16));
            make_room(file_path($id, 'video'));
            touch(file_path($id, 'video'));
            insert('files', ['id' => $id, 'user_id' => $me['id'], 'kind' => 'video', 'mime' => '', 'size' => $size, 'whole' => 0, 'created' => now()]);
            foreach (rows("SELECT id FROM files WHERE kind='video' AND whole=0 AND created<? LIMIT 20", [now() - DAY_MS]) as $old) { @unlink(file_path($old['id'], 'video')); q('DELETE FROM files WHERE id=?', [$old['id']]); }
            return ['id' => $id];
        },
        'POST upload/piece' => function () {
            $f = one("SELECT * FROM files WHERE id=? AND user_id=? AND kind='video'", [(string) ($_GET['id'] ?? ''), me()['id']]) ?? fail('This upload has ended. Add the video again.', 410);
            // All of it is here. The last answer got lost on the way, so say it again.
            if ($f['whole']) return ['has' => (int) $f['size'], 'url' => private_url($f['id'])];
            $path = file_path($f['id'], 'video');
            $h = fopen($path, 'c+b');
            flock($h, LOCK_EX);
            $has = fstat($h)['size'];
            // Another piece than the one we're waiting for. The phone hears where to go on, unless there's nothing left to send.
            if ((int) ($_GET['at'] ?? -1) !== $has && $has < $f['size']) return ['has' => $has];
            $in = fopen('php://input', 'rb');
            fseek($h, $has);
            $got = $has < $f['size'] ? (int) stream_copy_to_stream($in, $h, min(PIECE_MAX, $f['size'] - $has)) : 0;
            fflush($h); flock($h, LOCK_UN); fclose($h);
            if ($has + $got < $f['size']) return ['has' => $has + $got];
            $mime = (new finfo(FILEINFO_MIME_TYPE))->file($path);
            if ($mime === 'application/octet-stream' && substr((string) file_get_contents($path, false, null, 4, 4), 0, 4) === 'ftyp') $mime = 'video/mp4';
            if (!isset(VIDEO_TYPES[$mime])) { unlink($path); q('DELETE FROM files WHERE id=?', [$f['id']]); fail('That file isn’t a video we can open. Record it again.'); }
            q('UPDATE files SET whole=1, mime=? WHERE id=?', [$mime === 'video/x-matroska' ? 'video/webm' : $mime, $f['id']]);
            return ['has' => $f['size'], 'url' => private_url($f['id'])];
        },
    ];
}

/** Videos are kept for 30 days after an order ends, and one that was recorded again for 2 days. Photos from before we kept their marks get one. */
function old_videos(): void {
    $gone = [...array_column(rows("SELECT video FROM orders WHERE video<>'' AND (cancelled<>'' OR (stage=3 AND report='')) AND GREATEST(created,packed,done)<? LIMIT 20", [now() - 30 * DAY_MS]), 'video'),
        ...array_column(rows("SELECT id FROM files WHERE kind='video' AND whole=1 AND created<? AND NOT EXISTS (SELECT 1 FROM orders o WHERE o.video=files.id) AND NOT EXISTS (SELECT 1 FROM items i WHERE i.video=files.id) LIMIT 20", [now() - 2 * DAY_MS]), 'id')];
    foreach ($gone as $id) {
        @unlink(file_path($id, 'video')); @unlink(frames_file($id));
        q('DELETE FROM files WHERE id=?', [$id]); q("UPDATE orders SET video='' WHERE video=?", [$id]);
    }
    foreach (rows("SELECT id FROM files WHERE kind='photo' AND mark IS NULL LIMIT 20") as $f) q('UPDATE files SET mark=? WHERE id=?', [photo_mark($f['id']), $f['id']]);
}

function show_photo(string $id, bool $small): never {
    $path = file_path($id, 'photo') . ($small ? '-s' : '');
    if (!is_file($path)) { http_response_code(404); exit; }
    header('Cache-Control: public, max-age=31536000, immutable');
    send_file($path, 'image/jpeg');
}
function show_private(string $id): never {
    $f = one('SELECT * FROM files WHERE id=? AND whole=1', [$id]);
    $m = me(false);
    $may = $f && (staff(false) || $m && ((int) $f['user_id'] === (int) $m['id']
        || ($f['kind'] === 'video' && val("SELECT o.id FROM orders o JOIN drivers d ON d.id=o.driver_id OR (o.driver_id IS NULL AND o.stage=1 AND o.way='delivery' AND o.by_seller=0 AND d.on_duty=1) WHERE o.video=? AND d.user_id=? AND d.status='approved' AND o.stage IN (1,2) AND o.cancelled=''", [$id, $m['id']]))));
    if (!$may) { http_response_code(404); exit; }
    header('Cache-Control: private, no-store');
    send_file(file_path($id, $f['kind']), $f['mime']);
}
/** Sends a file, or the part of it that was asked for: iPhones play videos only that way. */
function send_file(string $path, string $mime): never {
    if (!is_file($path)) { http_response_code(404); exit; }
    $size = filesize($path); $from = 0; $to = $size - 1;
    header("Content-Type: $mime");
    header('X-Content-Type-Options: nosniff');
    header("Content-Security-Policy: default-src 'none'; media-src 'self'; img-src 'self'");
    header('Accept-Ranges: bytes');
    if (preg_match('/^bytes=(\d*)-(\d*)$/', $_SERVER['HTTP_RANGE'] ?? '', $r) && ($r[1] !== '' || $r[2] !== '')) {
        if ($r[1] === '') $from = max(0, $size - (int) $r[2]);
        else { $from = (int) $r[1]; if ($r[2] !== '') $to = min($to, (int) $r[2]); }
        if ($from > $to) { http_response_code(416); header("Content-Range: bytes */$size"); exit; }
        http_response_code(206);
        header("Content-Range: bytes $from-$to/$size");
    }
    header('Content-Length: ' . ($to - $from + 1));
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'HEAD') exit;
    while (ob_get_level()) ob_end_clean();
    $h = fopen($path, 'rb');
    fseek($h, $from);
    for ($rest = $to - $from + 1; $rest > 0 && !feof($h) && !connection_aborted(); $rest -= 262144) { echo fread($h, min(262144, $rest)); flush(); }
    exit;
}
