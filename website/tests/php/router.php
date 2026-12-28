<?php
// Stands in for the web server's .htaccess rules when testing with "php -S".
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$root = $_SERVER['DOCUMENT_ROOT'];
if (preg_match('~^/(api|media|private)(/|$)~', $path)) { require "$root/api/index.php"; return true; }
if ($path !== '/' && is_file($root . $path)) return false;
$page = preg_match('~^/vis-ghf1(/|$)~', $path) ? 'vis-ghf1' : (preg_match('~^/drive(/|$)~', $path) ? 'drive' : ($path === '/' ? 'index' : (in_array($path, ['/privacy', '/terms', '/delete-account'], true) ? substr($path, 1) : 'seller')));
header('Content-Type: text/html; charset=utf-8');
// The same rules about what may run on a page.
if (preg_match('/Content-Security-Policy "([^"]+)"/', (string) @file_get_contents("$root/.htaccess"), $m)) header("Content-Security-Policy: $m[1]");
readfile("$root/$page.html");
return true;
