<?php
/**
 * Gives out the website's pages. Until launch day there's only the coming soon page, and the few that people and app stores always need.
 * Vendors and bikers without the app get links of their own, /vendors and /bikers. Each opens its pages in that browser, and nothing on the website leads to them.
 */
declare(strict_types=1);
define('MALETE', 1);
ini_set('display_errors', '0');
require __DIR__ . '/lib.php';
require __DIR__ . '/early.php';

/** The two links: what remembers a browser that came in with one, and what WhatsApp shows. */
const DOORS = [
    'seller' => ['malete_vendor', '~^/vendors?/?$~i', 'vendors', 'Open your shop on Malete', 'Set up your shop or kitchen and add what you sell.'],
    'drive' => ['malete_biker', '~^/(bikers?|riders?)/?$~i', 'bikers', 'Deliver with Malete', 'Apply with your ID, and earn on every delivery.'],
];
/** The pages of a shop and of a biker that an address in our emails can lead to, or nothing. */
function led(string $to): string { return preg_match('~^/(today|orders|items|messages|shop|points|verify|sales|settings|login|help|drive)(/[\w-]+){0,2}(\?side=(market|food))?$~D', $to) ? $to : ''; }

$path = (string) parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
$side = preg_match('/(?:^|&)side=(market|food)(?:&|$)/', $_SERVER['QUERY_STRING'] ?? '', $m) ? "?side=$m[1]" : '';
foreach (DOORS as $kind => [$mark, $link, $at, $title, $about]) {
    if (!preg_match($link, $path)) continue;
    // WhatsApp and the others look at a link before people do, and show this with it.
    if (preg_match('~^WhatsApp/|facebookexternalhit|TelegramBot|Twitterbot~i', $_SERVER['HTTP_USER_AGENT'] ?? '')) {
        header('Content-Type: text/html; charset=utf-8'); header('X-Robots-Tag: noindex'); $site = rtrim(config('site', 'https://maletemarketplace.tech'), '/');
        exit("<!doctype html><html lang=\"en\"><head><title>$title</title><meta property=\"og:title\" content=\"$title\"><meta property=\"og:description\" content=\"$about\"><meta property=\"og:site_name\" content=\"Malete Marketplace\"><meta property=\"og:url\" content=\"$site/$at\"><meta property=\"og:image\" content=\"$site/icon-512.png?2\"></head><body></body></html>");
    }
    session_cookie('1', time() + 365 * 86400, $mark);
    header('Cache-Control: no-store'); header('X-Robots-Tag: noindex');
    $to = led(is_string($_GET['to'] ?? null) ? $_GET['to'] : ''); $rides = str_starts_with($to, '/drive');
    // Points are only in the app, so news about them leads to the shop.
    if (str_starts_with($to, '/points')) $to = '/today';
    header('Location: ' . ($kind === 'drive' ? ($rides ? $to : '/drive') : ($to && !$rides ? $to : "/signup$side")), true, 302); exit;
}
$name = preg_match('~^/(privacy|terms|biker-terms|delete-account|drive)(\.html|/|$)~', $path, $m) ? $m[1] : (in_array($path, ['', '/', '/index.html', '/soon.html', '/api/page.php'], true) ? 'index' : 'seller');
// The app shows a few of these pages itself, and they work there the whole time.
$open = from_app() || is_open() || (isset(DOORS[$name]) && isset($_COOKIE[DOORS[$name][0]]));
header('Cache-Control: private, no-cache'); header('Vary: User-Agent, Cookie');
if (!$open && ($name === 'seller' || $name === 'drive')) {
    // Our emails to people who have the app already lead to these, so the first page offers to open them there.
    $to = led($path . (preg_match('/^side=(market|food)$/', $_SERVER['QUERY_STRING'] ?? '') ? "?$_SERVER[QUERY_STRING]" : ''));
    header('Location: /' . ($to ? '?to=' . rawurlencode($to) : ''), true, 302); exit;
}
if (!$open && $name === 'index') $name = 'soon';
if ($name === 'seller' || ($name === 'drive' && !is_open())) header('X-Robots-Tag: noindex');
header('Content-Type: text/html; charset=utf-8');
$page = (string) file_get_contents(dirname(__DIR__) . "/$name.html");
// Nothing leads to a page that isn't open yet.
echo $open ? $page : preg_replace('~<a href="/(login|signup|drive)?">[^<]*</a>~', '', $page);
