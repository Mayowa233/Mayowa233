<?php
/** Every address under /api, /media and /private comes here. */
declare(strict_types=1);
define('MALETE', 1);
ini_set('display_errors', '0');
date_default_timezone_set('Africa/Lagos');
foreach (['lib', 'schema', 'mail', 'early', 'push', 'files', 'account', 'staff', 'check', 'hours', 'points', 'orders', 'close', 'help', 'buyer', 'seller', 'payouts', 'driver', 'team', 'admin'] as $part) require __DIR__ . "/$part.php";

$path = trim((string) parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH), '/');
$post = ($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'POST';

try {
    ready();
    if (preg_match('~^media/([a-f0-9]{32})(-s)?\.jpg$~', $path, $m)) show_photo($m[1], !empty($m[2]));
    if (preg_match('~^private/([a-f0-9]{32})$~', $path, $m)) show_private($m[1]);
    $route = preg_replace('~^api/~', '', $path);
    header('Cache-Control: no-store');
    if ($route === 'news') news_page($post);
    // Other websites can't add this header, so they can't act as someone who is logged in here.
    if ($post && ($_SERVER['HTTP_X_MALETE'] ?? '') !== '1') fail('Open the website again and retry.', 403);
    $run = routes()[($post ? 'POST ' : 'GET ') . $route] ?? fail('There is nothing at this address.', 404);
    if ($post) only_once($route, (string) ($_SERVER['HTTP_X_ONCE'] ?? ''));
    answer($run() ?? ['ok' => true]);
} catch (Halt $h) {
    answer($h->say, $h->getCode());
} catch (Throwable $e) {
    error_log('malete: ' . $e->getMessage() . ' at ' . basename($e->getFile()) . ':' . $e->getLine());
    if (config('debug')) answer(['error' => $e->getMessage() . ' ' . basename($e->getFile()) . ':' . $e->getLine()], 500);
    answer(['error' => 'Something went wrong on our side. Please try again in a minute.'], 500);
}

function routes(): array {
    return account_routes() + early_routes() + file_routes() + push_routes() + close_routes() + help_routes() + buyer_routes() + seller_routes() + points_routes() + driver_routes() + payout_routes() + staff_routes() + team_routes() + admin_routes();
}
