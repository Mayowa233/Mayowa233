<?php
/** Gives out the website's pages. Until launch day there's only the coming soon page, and the few that people and app stores always need. */
declare(strict_types=1);
define('MALETE', 1);
ini_set('display_errors', '0');
require __DIR__ . '/lib.php';
require __DIR__ . '/early.php';

$path = (string) parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
$name = preg_match('~^/(privacy|terms|delete-account|drive)(\.html|/|$)~', $path, $m) ? $m[1] : (in_array($path, ['', '/', '/index.html', '/soon.html', '/api/page.php'], true) ? 'index' : 'seller');
// The app shows a few of these pages itself, and they work there the whole time.
$open = from_app() || is_open();
header('Cache-Control: private, no-cache'); header('Vary: User-Agent');
if (!$open && ($name === 'seller' || $name === 'drive')) {
    // Our emails to people who have the app already lead to these, so the first page offers to open them there.
    $to = preg_match('~^/(today|orders|items|messages|shop|points|verify|sales|settings|login|help|drive)(/[\w-]+){0,2}$~', $path) ? $path . (preg_match('/^side=(market|food)$/', $_SERVER['QUERY_STRING'] ?? '') ? "?$_SERVER[QUERY_STRING]" : '') : '';
    header('Location: /' . ($to ? '?to=' . rawurlencode($to) : ''), true, 302); exit;
}
if (!$open && $name === 'index') $name = 'soon';
if ($name === 'seller') header('X-Robots-Tag: noindex');
header('Content-Type: text/html; charset=utf-8');
$page = (string) file_get_contents(dirname(__DIR__) . "/$name.html");
// Nothing leads to a page that isn't open yet.
echo $open ? $page : preg_replace('~<a href="/(login|signup|drive)?">[^<]*</a>~', '', $page);
