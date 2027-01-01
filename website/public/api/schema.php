<?php
declare(strict_types=1);
defined('MALETE') or exit;

/** Each entry is one change to the database. Only ever add to the end. */
function changes(): array {
    $end = ' ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci';
    $id = 'id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY';
    return [
        "CREATE TABLE IF NOT EXISTS users ($id, name VARCHAR(80) NOT NULL, email VARCHAR(190) NOT NULL UNIQUE, phone VARCHAR(11) NOT NULL UNIQUE, pass VARCHAR(255) NOT NULL, email_ok TINYINT NOT NULL DEFAULT 0, team TINYINT NOT NULL DEFAULT 0, blocked TINYINT NOT NULL DEFAULT 0, created BIGINT NOT NULL)$end",
        "CREATE TABLE IF NOT EXISTS sessions (token CHAR(64) PRIMARY KEY, user_id INT UNSIGNED NOT NULL, seen BIGINT NOT NULL, by_code BIGINT NOT NULL DEFAULT 0, KEY (user_id))$end",
        "CREATE TABLE IF NOT EXISTS codes ($id, email VARCHAR(190) NOT NULL, why VARCHAR(10) NOT NULL, code CHAR(64) NOT NULL, tries INT NOT NULL DEFAULT 0, until BIGINT NOT NULL, extra TEXT, UNIQUE KEY (email, why))$end",
        "CREATE TABLE IF NOT EXISTS limits (k CHAR(64) PRIMARY KEY, n INT NOT NULL, until BIGINT NOT NULL)$end",
        "CREATE TABLE IF NOT EXISTS settings (k VARCHAR(40) PRIMARY KEY, v TEXT NOT NULL)$end",
        "CREATE TABLE IF NOT EXISTS files (id CHAR(32) PRIMARY KEY, user_id INT UNSIGNED NOT NULL, kind VARCHAR(8) NOT NULL, mime VARCHAR(40) NOT NULL, size BIGINT NOT NULL, whole TINYINT NOT NULL DEFAULT 1, created BIGINT NOT NULL, KEY (user_id))$end",
        "CREATE TABLE IF NOT EXISTS shops ($id, user_id INT UNSIGNED NOT NULL UNIQUE, name VARCHAR(24) NOT NULL, kind VARCHAR(20) NOT NULL, area VARCHAR(120) NOT NULL, about VARCHAR(300) NOT NULL DEFAULT '', days VARCHAR(30) NOT NULL, opens VARCHAR(8) NOT NULL, closes VARCHAR(8) NOT NULL, open TINYINT NOT NULL DEFAULT 1, pickup TINYINT NOT NULL DEFAULT 1, badge TINYINT NOT NULL DEFAULT 0, badge_info TEXT, badge_note VARCHAR(400) NOT NULL DEFAULT '', bank TEXT, blocked TINYINT NOT NULL DEFAULT 0, created BIGINT NOT NULL)$end",
        "CREATE TABLE IF NOT EXISTS items ($id, shop_id INT UNSIGNED NOT NULL, name VARCHAR(48) NOT NULL, kind VARCHAR(20) NOT NULL, price INT UNSIGNED NOT NULL, was INT UNSIGNED NOT NULL DEFAULT 0, about VARCHAR(600) NOT NULL, used TINYINT NOT NULL, sealed TINYINT NOT NULL, photos TEXT NOT NULL, video CHAR(32) NOT NULL, video_code CHAR(4) NOT NULL, stock TEXT NOT NULL, status VARCHAR(10) NOT NULL, passed TINYINT NOT NULL DEFAULT 0, note VARCHAR(400) NOT NULL DEFAULT '', deleted TINYINT NOT NULL DEFAULT 0, sent BIGINT NOT NULL, created BIGINT NOT NULL, KEY (shop_id, deleted), KEY (status, deleted))$end",
        "CREATE TABLE IF NOT EXISTS orders ($id, shop_id INT UNSIGNED NOT NULL, buyer_id INT UNSIGNED, buyer VARCHAR(80) NOT NULL, buyer_phone VARCHAR(11) NOT NULL, way VARCHAR(8) NOT NULL, place VARCHAR(200) NOT NULL, note VARCHAR(300) NOT NULL DEFAULT '', bits TEXT NOT NULL, fee INT UNSIGNED NOT NULL DEFAULT 0, paid TINYINT NOT NULL DEFAULT 0, stage TINYINT NOT NULL DEFAULT 0, cancelled VARCHAR(200) NOT NULL DEFAULT '', code CHAR(4) NOT NULL, hand_code CHAR(4) NOT NULL, photo CHAR(32) NOT NULL DEFAULT '', driver_id INT UNSIGNED, pay INT UNSIGNED NOT NULL DEFAULT 0, problem VARCHAR(300) NOT NULL DEFAULT '', test TINYINT NOT NULL DEFAULT 0, created BIGINT NOT NULL, packed BIGINT NOT NULL DEFAULT 0, taken BIGINT NOT NULL DEFAULT 0, collected BIGINT NOT NULL DEFAULT 0, done BIGINT NOT NULL DEFAULT 0, KEY (shop_id, created), KEY (driver_id, stage), KEY (way, stage))$end AUTO_INCREMENT=20001",
        "CREATE TABLE IF NOT EXISTS chats ($id, shop_id INT UNSIGNED NOT NULL, buyer_id INT UNSIGNED, buyer VARCHAR(80) NOT NULL, item_id INT UNSIGNED, order_id INT UNSIGNED, unread INT NOT NULL DEFAULT 0, last BIGINT NOT NULL, KEY (shop_id, last))$end",
        "CREATE TABLE IF NOT EXISTS messages ($id, chat_id INT UNSIGNED NOT NULL, by_shop TINYINT NOT NULL, words VARCHAR(1000) NOT NULL, created BIGINT NOT NULL, KEY (chat_id))$end",
        "CREATE TABLE IF NOT EXISTS drivers ($id, user_id INT UNSIGNED NOT NULL UNIQUE, status VARCHAR(10) NOT NULL, note VARCHAR(400) NOT NULL DEFAULT '', on_duty TINYINT NOT NULL DEFAULT 0, by_email TINYINT NOT NULL DEFAULT 1, vehicle VARCHAR(20) NOT NULL, plate VARCHAR(12) NOT NULL DEFAULT '', area VARCHAR(120) NOT NULL, id_kind VARCHAR(40) NOT NULL, papers TEXT NOT NULL, backer VARCHAR(80) NOT NULL, backer_phone VARCHAR(11) NOT NULL, bank TEXT, sent BIGINT NOT NULL, created BIGINT NOT NULL)$end",
        "CREATE TABLE IF NOT EXISTS pushes ($id, user_id INT UNSIGNED NOT NULL, endpoint VARCHAR(700) NOT NULL, hash CHAR(64) NOT NULL UNIQUE, created BIGINT NOT NULL, KEY (user_id))$end",
        "CREATE TABLE IF NOT EXISTS notices ($id, user_id INT UNSIGNED NOT NULL, title VARCHAR(120) NOT NULL, body VARCHAR(300) NOT NULL, url VARCHAR(120) NOT NULL, created BIGINT NOT NULL, KEY (user_id))$end",
        "CREATE TABLE IF NOT EXISTS outbox ($id, email VARCHAR(190) NOT NULL, subject VARCHAR(190) NOT NULL, words TEXT NOT NULL, tries INT NOT NULL DEFAULT 0, next BIGINT NOT NULL, KEY (next))$end",
        "CREATE TABLE IF NOT EXISTS invites (token CHAR(64) PRIMARY KEY, email VARCHAR(190) NOT NULL DEFAULT '', until BIGINT NOT NULL)$end",
        "CREATE TABLE IF NOT EXISTS team_log ($id, user_id INT UNSIGNED NOT NULL, did VARCHAR(300) NOT NULL, created BIGINT NOT NULL)$end",
        // Sellers film an item once it's paid for, not when they list it.
        "ALTER TABLE items MODIFY video CHAR(32) NOT NULL DEFAULT '', MODIFY video_code CHAR(4) NOT NULL DEFAULT ''",
        "ALTER TABLE orders MODIFY hand_code CHAR(4) NOT NULL DEFAULT '', ADD video CHAR(32) NOT NULL DEFAULT '', ADD film_by BIGINT NOT NULL DEFAULT 0, ADD back VARCHAR(30) NOT NULL DEFAULT '', ADD report VARCHAR(300) NOT NULL DEFAULT '', ADD settled BIGINT NOT NULL DEFAULT 0, ADD refunded BIGINT NOT NULL DEFAULT 0, ADD KEY (video), ADD KEY (stage, done)",
        "UPDATE orders SET film_by=UNIX_TIMESTAMP()*1000+86400000 WHERE stage=0",
        "UPDATE orders SET driver_id=NULL, taken=0, stage=0, film_by=UNIX_TIMESTAMP()*1000+86400000 WHERE stage=1 AND cancelled=''",
        // Large items that sellers deliver themselves, what our checks noticed (the columns called ai), and who agreed to the terms.
        'ALTER TABLE items ADD large TINYINT NOT NULL DEFAULT 0, ADD ai TEXT',
        'ALTER TABLE orders ADD ai TEXT',
        'ALTER TABLE messages ADD auto TINYINT NOT NULL DEFAULT 0',
        'ALTER TABLE users ADD terms INT NOT NULL DEFAULT 0, ADD terms_at BIGINT NOT NULL DEFAULT 0',
        "CREATE TABLE IF NOT EXISTS looks (k CHAR(64) PRIMARY KEY, said TEXT NOT NULL, created BIGINT NOT NULL)$end",
        // Kitchens, a picture for each shop, emails to everyone, and paying drivers. In users, team is 1 for a manager and 2 for a helper.
        "ALTER TABLE shops ADD side VARCHAR(8) NOT NULL DEFAULT 'market', ADD photo CHAR(32) NOT NULL DEFAULT ''",
        'ALTER TABLE users ADD news TINYINT NOT NULL DEFAULT 1',
        'ALTER TABLE invites ADD role TINYINT NOT NULL DEFAULT 1',
        'ALTER TABLE orders ADD driver_paid BIGINT NOT NULL DEFAULT 0, ADD KEY (created)',
        "CREATE TABLE IF NOT EXISTS mailouts ($id, user_id INT UNSIGNED NOT NULL, who VARCHAR(20) NOT NULL, subject VARCHAR(120) NOT NULL, words TEXT NOT NULL, must TINYINT NOT NULL DEFAULT 0, people INT UNSIGNED NOT NULL, sent INT UNSIGNED NOT NULL DEFAULT 0, failed INT UNSIGNED NOT NULL DEFAULT 0, stopped BIGINT NOT NULL DEFAULT 0, created BIGINT NOT NULL)$end",
        'ALTER TABLE outbox ADD mailout INT UNSIGNED NOT NULL DEFAULT 0, ADD user_id INT UNSIGNED NOT NULL DEFAULT 0, ADD KEY (mailout, next)',
        "CREATE TABLE IF NOT EXISTS mail_sent ($id, mailout INT UNSIGNED NOT NULL, created BIGINT NOT NULL, KEY (created))$end",
        // The app. People can join with Google and without a phone number, sellers answer an order before it goes on, and money comes back to a wallet.
        'ALTER TABLE users MODIFY phone VARCHAR(11) NULL, ADD google VARCHAR(40) NULL, ADD UNIQUE KEY (google)',
        'ALTER TABLE sessions ADD app TINYINT NOT NULL DEFAULT 0',
        'ALTER TABLE orders ADD answer_by BIGINT NOT NULL DEFAULT 0, ADD accepted BIGINT NOT NULL DEFAULT 0, ADD wait_day BIGINT NOT NULL DEFAULT 0, ADD wait_ok TINYINT NOT NULL DEFAULT 0, ADD payment_id INT UNSIGNED NOT NULL DEFAULT 0, ADD KEY (buyer_id, created), ADD KEY (payment_id)',
        'UPDATE orders SET accepted=created WHERE paid=1',
        "CREATE TABLE IF NOT EXISTS payments ($id, user_id INT UNSIGNED NOT NULL, sum INT UNSIGNED NOT NULL DEFAULT 0, wallet INT UNSIGNED NOT NULL DEFAULT 0, sender VARCHAR(80) NOT NULL DEFAULT '', status VARCHAR(8) NOT NULL, created BIGINT NOT NULL, said BIGINT NOT NULL DEFAULT 0, done BIGINT NOT NULL DEFAULT 0, KEY (status, created), KEY (user_id))$end",
        "CREATE TABLE IF NOT EXISTS wallet ($id, user_id INT UNSIGNED NOT NULL, sum INT NOT NULL, why VARCHAR(160) NOT NULL, order_id INT UNSIGNED NOT NULL DEFAULT 0, created BIGINT NOT NULL, KEY (user_id, id))$end",
        "CREATE TABLE IF NOT EXISTS cashouts ($id, user_id INT UNSIGNED NOT NULL, sum INT UNSIGNED NOT NULL, bank TEXT NOT NULL, status VARCHAR(8) NOT NULL, note VARCHAR(400) NOT NULL DEFAULT '', created BIGINT NOT NULL, done BIGINT NOT NULL DEFAULT 0, KEY (status), KEY (user_id))$end",
        "CREATE TABLE IF NOT EXISTS bells ($id, user_id INT UNSIGNED NOT NULL, kind VARCHAR(10) NOT NULL, title VARCHAR(120) NOT NULL, body VARCHAR(300) NOT NULL, url VARCHAR(120) NOT NULL, order_id INT UNSIGNED NOT NULL DEFAULT 0, seen TINYINT NOT NULL DEFAULT 0, created BIGINT NOT NULL, KEY (user_id, id))$end",
        'ALTER TABLE chats ADD buyer_unread INT NOT NULL DEFAULT 0, ADD KEY (buyer_id, last)',
        "CREATE TABLE IF NOT EXISTS reviews ($id, order_id INT UNSIGNED NOT NULL UNIQUE, shop_id INT UNSIGNED NOT NULL, user_id INT UNSIGNED NOT NULL, name VARCHAR(80) NOT NULL, items VARCHAR(200) NOT NULL, stars TINYINT NOT NULL, words VARCHAR(600) NOT NULL DEFAULT '', created BIGINT NOT NULL, KEY (shop_id))$end",
        // Any days of the week, as digits, and whether the seller chose them. And buyers who want to know when a shop opens.
        "UPDATE shops SET days=CASE days WHEN 'Every day' THEN '1234567' WHEN 'Monday to Friday' THEN '12345' ELSE '123456' END",
        'ALTER TABLE shops ADD hours_set TINYINT NOT NULL DEFAULT 0',
        "CREATE TABLE IF NOT EXISTS reminds (user_id INT UNSIGNED NOT NULL, shop_id INT UNSIGNED NOT NULL, created BIGINT NOT NULL, PRIMARY KEY (user_id, shop_id))$end",
        // What a photo looks like in 16 letters, to find one that another shop uses. The checks are our own now, so nothing about the old ones stays.
        "ALTER TABLE files ADD mark CHAR(16) NULL, ADD KEY (kind, created)",
        "DELETE FROM settings WHERE k IN ('ai','ai_most','ai_trouble')",
        'DROP TABLE IF EXISTS looks',
        // Points a shop has earned or spent, and until when an item is shown more often.
        "CREATE TABLE IF NOT EXISTS points ($id, shop_id INT UNSIGNED NOT NULL, what VARCHAR(60) NOT NULL, sum INT NOT NULL, created BIGINT NOT NULL, UNIQUE KEY (shop_id, what))$end",
        'ALTER TABLE items ADD boost BIGINT NOT NULL DEFAULT 0',
        // Boosts of their own, because an item can have more than one at a time. Why points came or went, and reviews that our team has hidden.
        "CREATE TABLE IF NOT EXISTS boosts ($id, shop_id INT UNSIGNED NOT NULL, item_id INT UNSIGNED NOT NULL, power INT UNSIGNED NOT NULL, created BIGINT NOT NULL, ends BIGINT NOT NULL, KEY (item_id, ends), KEY (ends))$end",
        'ALTER TABLE items DROP boost',
        "ALTER TABLE points ADD note VARCHAR(200) NOT NULL DEFAULT ''",
        'ALTER TABLE reviews ADD hidden TINYINT NOT NULL DEFAULT 0',
        // The answers we gave, for a phone that asks again because it never heard one.
        "CREATE TABLE IF NOT EXISTS answers (k CHAR(64) PRIMARY KEY, user_id INT UNSIGNED NOT NULL DEFAULT 0, route VARCHAR(40) NOT NULL, said MEDIUMBLOB, created BIGINT NOT NULL, KEY (created), KEY (user_id, route))$end",
        // Saved items, followed shops and addresses, so they're there on a new phone. And when an account was closed.
        "CREATE TABLE IF NOT EXISTS saves (user_id INT UNSIGNED NOT NULL, kind CHAR(4) NOT NULL, thing INT UNSIGNED NOT NULL, created BIGINT NOT NULL, PRIMARY KEY (user_id, kind, thing), KEY (kind, thing))$end",
        'ALTER TABLE users ADD places TEXT, ADD closing BIGINT NOT NULL DEFAULT 0, ADD gone BIGINT NOT NULL DEFAULT 0, ADD help_at BIGINT NOT NULL DEFAULT 0, ADD KEY (closing), ADD KEY (help_at)',
        "UPDATE users SET gone=UNIX_TIMESTAMP()*1000 WHERE email LIKE '%@deleted.invalid'",
        "CREATE TABLE IF NOT EXISTS helps ($id, user_id INT UNSIGNED NOT NULL, by_team TINYINT NOT NULL, staff INT UNSIGNED NOT NULL DEFAULT 0, about VARCHAR(80) NOT NULL DEFAULT '', words VARCHAR(1000) NOT NULL, seen TINYINT NOT NULL DEFAULT 0, created BIGINT NOT NULL, KEY (user_id, id))$end",
        // Mistakes in the app, so we hear about phones it doesn't work well on.
        "CREATE TABLE IF NOT EXISTS slips (k CHAR(64) PRIMARY KEY, what VARCHAR(300) NOT NULL, spot VARCHAR(600) NOT NULL, build INT NOT NULL, phone VARCHAR(80) NOT NULL, n INT NOT NULL DEFAULT 1, last BIGINT NOT NULL, KEY (last))$end",
        // The seller brings it themselves, and gets the delivery fee.
        'ALTER TABLE orders ADD by_seller TINYINT NOT NULL DEFAULT 0',
        // People who left their email on the coming soon page, and when each email went to them.
        "CREATE TABLE IF NOT EXISTS early ($id, email VARCHAR(190) NOT NULL UNIQUE, hello BIGINT NOT NULL DEFAULT 0, told BIGINT NOT NULL DEFAULT 0, stopped BIGINT NOT NULL DEFAULT 0, lost TINYINT NOT NULL DEFAULT 0, created BIGINT NOT NULL)$end",
        // The team has accounts of its own, so nothing that happens to a customer's account can open the admin pages. role is 1 for a manager and 2 for a helper.
        "CREATE TABLE IF NOT EXISTS staff ($id, name VARCHAR(80) NOT NULL, email VARCHAR(190) NOT NULL UNIQUE, phone VARCHAR(11) NULL UNIQUE, pass VARCHAR(255) NOT NULL, email_ok TINYINT NOT NULL DEFAULT 0, role TINYINT NOT NULL, blocked TINYINT NOT NULL DEFAULT 0, gone BIGINT NOT NULL DEFAULT 0, created BIGINT NOT NULL)$end",
        "CREATE TABLE IF NOT EXISTS staff_sessions (token CHAR(64) PRIMARY KEY, user_id INT UNSIGNED NOT NULL, seen BIGINT NOT NULL, by_code BIGINT NOT NULL DEFAULT 0, KEY (user_id))$end",
        'INSERT IGNORE INTO staff (id,name,email,phone,pass,email_ok,role,created) SELECT id,name,email,phone,pass,email_ok,team,created FROM users WHERE team>0 AND gone=0',
        'ALTER TABLE users DROP team',
        // In the log, user_id is a biker and staff is someone on the team.
        'ALTER TABLE team_log ADD staff INT UNSIGNED NOT NULL DEFAULT 0, MODIFY user_id INT UNSIGNED NOT NULL DEFAULT 0',
        'UPDATE team_log l JOIN staff t ON t.id=l.user_id SET l.staff=l.user_id, l.user_id=0',
        'ALTER TABLE mailouts CHANGE user_id staff INT UNSIGNED NOT NULL',
        // One browser can be logged in as a customer and as the team, and gets the alerts of both.
        'ALTER TABLE pushes ADD staff TINYINT NOT NULL DEFAULT 0, DROP KEY hash, ADD UNIQUE KEY whose (hash, staff)',
        'ALTER TABLE notices ADD staff TINYINT NOT NULL DEFAULT 0',
        // One account can have a shop in the Marketplace and a kitchen in Food.
        'ALTER TABLE shops DROP INDEX user_id, ADD UNIQUE KEY mine (user_id, side)',
        // How often a biker wants their pay, what they could ask for before they chose again, and when we last told them it's ready.
        "ALTER TABLE drivers ADD pay_every VARCHAR(5) NOT NULL DEFAULT '', ADD pay_from BIGINT NOT NULL DEFAULT 0, ADD pay_told BIGINT NOT NULL DEFAULT 0",
        // When the biker's trip ended, at the buyer's door or back at the shop, and the payout it's in.
        'ALTER TABLE orders ADD trip BIGINT NOT NULL DEFAULT 0, ADD payout INT UNSIGNED NOT NULL DEFAULT 0, ADD KEY (payout)',
        "UPDATE orders SET trip=IF(done>0,done,collected) WHERE stage=3 OR (back<>'' AND cancelled<>'')",
        "CREATE TABLE IF NOT EXISTS payouts ($id, driver_id INT UNSIGNED NOT NULL, sum INT UNSIGNED NOT NULL, n INT UNSIGNED NOT NULL, bank TEXT NOT NULL, status VARCHAR(8) NOT NULL, note VARCHAR(400) NOT NULL DEFAULT '', created BIGINT NOT NULL, done BIGINT NOT NULL DEFAULT 0, KEY (status), KEY (driver_id))$end",
    ];
}

/** Brings the database up to date. A small file remembers that it is, so this costs nothing. */
function ready(): void {
    $dir = config('files');
    $all = changes();
    $mark = "$dir/.schema-" . count($all);
    if (is_file($mark)) return;
    foreach (['', '/photo', '/private', '/video'] as $d) if (!is_dir($dir . $d) && !@mkdir($dir . $d, 0750, true) && !is_dir($dir . $d)) throw new RuntimeException('Cannot make the files folder');
    q("CREATE TABLE IF NOT EXISTS settings (k VARCHAR(40) PRIMARY KEY, v TEXT NOT NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci");
    if (!val("SELECT GET_LOCK('malete-schema', 20)")) throw new RuntimeException('Busy');
    try {
        for ($at = (int) setting('schema', '0'); $at < count($all); $at++) { db()->exec($all[$at]); set_setting('schema', (string) ($at + 1)); }
        $first = config('first_key_hash');
        if ($first && setting('first') === '') { q('INSERT IGNORE INTO invites (token,until) VALUES (?,?)', [$first, now() + 30 * DAY_MS]); set_setting('first', 'made'); }
        @unlink("$dir/.ai-key");
        touch($mark);
    } finally { q("SELECT RELEASE_LOCK('malete-schema')"); }
}
