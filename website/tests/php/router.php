<?php
// Stands in for the web server's .htaccess rules when testing with "php -S".
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$root = $_SERVER['DOCUMENT_ROOT'];
if (preg_match('~^/(api|media|private)(/|$)~', $path)) { require "$root/api/index.php"; return true; }
$ours = preg_match('~^/((index|soon|seller|drive|privacy|terms|biker-terms|delete-account)\.html)?$~', $path);
if (!$ours && is_file($root . $path)) return false;
// The same rules about what may run on a page.
if (preg_match('/Content-Security-Policy "([^"]+)"/', (string) @file_get_contents("$root/.htaccess"), $m)) header("Content-Security-Policy: $m[1]");
if (!$ours && str_contains($path, '.')) { http_response_code(404); return true; }
if (!preg_match('~^/vis-ghf1(/|$)~', $path)) { require "$root/api/page.php"; return true; }
header('Content-Type: text/html; charset=utf-8');
readfile("$root/vis-ghf1.html");
return true;
