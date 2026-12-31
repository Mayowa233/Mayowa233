<?php
// Settings for tests only. The real ones are on the server, outside the public folder.
$dir = getenv('MALETE_DIR');
return ['db_host' => '127.0.0.1', 'db_port' => (int) (getenv('MALETE_DB_PORT') ?: 3307), 'db_name' => getenv('MALETE_DB') ?: 'malete_test', 'db_user' => 'malete', 'db_pass' => 'malete',
    'files' => "$dir/files", 'secret' => 'only-for-tests', 'site' => getenv('MALETE_SITE'), 'debug' => true, 'mail' => ['file' => "$dir/mail.txt"], 'google_keys' => getenv('MALETE_GOOGLE') ?: null, 'match_url' => getenv('MALETE_MATCH') ?: null, 'play_at' => getenv('MALETE_PLAY') ?: null, 'match_key' => 'only-for-tests', 'first_key_hash' => hash('sha256', 'first-key'), 'app_at' => getenv('MALETE_APP') ?: '', 'cloud_at' => getenv('MALETE_CLOUD') ?: ''];
