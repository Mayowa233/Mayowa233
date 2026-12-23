# Malete Marketplace

An Android app for buying from shops and sellers around Malete. Built with Flutter.

## Install it on your phone

1. On your Android phone, open the [latest release](../../releases/latest).
2. Download **malete-marketplace.apk**.
3. Open the file. If Android asks, allow your browser to install apps.

It works on Android 7 and newer.

## What works today

You can look around, search and filter, save items, fill a cart, check out, follow an order,
message a shop, make an account and get help. What you do stays on your phone after you close
the app.

There is no server behind it yet, so:

- The shops, items, reviews, orders and replies are samples.
- No text messages are sent. The code is always **482 915**.
- No real money moves. Don't send anything to the account number shown at checkout.
- Accounts exist only on the phone they were made on.
- Writing a review, reporting a shop, sharing, the terms and the privacy policy haven't been
  designed. Their buttons say so.

## Updating the app

Every push runs the tests, and pushes to the default branch put a new APK on the Releases page.

Android only installs an update that is signed with the same key as the app it replaces. Without a
private key, each build is signed differently, and the old app has to be uninstalled first, which
clears what it saved. To avoid that, add a repository secret called `SIGNING_KEY` under
**Settings → Secrets and variables → Actions**. Its value is `password:key`, where the key is a
Java keystore in base64 with one entry named `malete`. Never commit the key.

## Working on it

```sh
flutter pub get
flutter run
flutter analyze
flutter test
```

| Folder | What is in it |
| --- | --- |
| `lib/data` | The shops, items and help answers |
| `lib/logic` | The cart, orders, chats and accounts, and saving them |
| `lib/pages` | Every screen |
| `lib/widgets` | Buttons, cards, doorways and other shared parts |
| `lib/nav.dart`, `lib/shell.dart` | Moving between screens |
| `test` | Tests that use the app the way a buyer does |

## The website

`website/` is https://maletemarketplace.tech. Sellers open a shop there, drivers apply and deliver at
`/drive`, and the Malete team checks items, shops and drivers at `/team`. The pages are Preact and
TypeScript. The server is plain PHP with MySQL, in `website/public/api`.

| File | What's in it |
| --- | --- |
| `src/seller.tsx`, `src/pages` | The seller's shop |
| `src/drive.tsx`, `src/team.tsx` | The drivers' and the team's pages |
| `src/film.tsx` | Filming an item once it's paid for |
| `public/api/index.php` | Every address the server answers |
| `public/api/orders.php` | Orders and their money, from the shop to the buyer. The app will use it too |
| `public/api/schema.php` | The database tables. They make themselves; only add to the end of the list |
| `public/sw.js`, `public/api/push.php` | Alerts on phones |

### How an order works

1. The buyer pays by bank transfer, and Malete keeps the money. The app isn't connected yet, so for now
   the team makes test orders at `/team/orders`.
2. The seller films the item within 24 hours, or the order is cancelled and refunded.
3. A driver accepts it, compares the item with the video, and collects it.
4. The buyer checks it, then gives the driver their 4-digit code.
5. The seller is paid after 2 days. A problem reported before then holds the money until the team decides.

`/team/money` lists what to send to sellers and back to buyers. Sending it is done by hand until a
payment company is chosen.

### Running it on a computer

You need Node, PHP 8.2 or newer, and MySQL or MariaDB with a user `malete` (password `malete`) that has
all rights on databases starting with `malete`. Set `MALETE_DB_PORT` if it isn't on port 3307.

```sh
cd website
npm install
npm run build   # makes website/dist
npm test        # needs Playwright, and a build
```

`npm run dev` shows changes as you make them, and expects the PHP server on port 8099.

### Putting it online

Everything in `dist`, including `.htaccess`, goes in `public_html`. The settings and uploads stay one
folder above it, so a new version never touches them and visitors can't open them. The settings file is
`malete-config.php`:

```php
return [
    'db_host' => '127.0.0.1', 'db_port' => 3306, 'db_name' => '', 'db_user' => '', 'db_pass' => '',
    'files' => '/full/path/to/malete-files',      // photos, papers and videos
    'secret' => '',                               // long and random
    'site' => 'https://maletemarketplace.tech',
    'first_key_hash' => '',                       // sha256 of the key in the first team member's link
    // Leave this out until the mailbox exists. Without it nobody is asked for an emailed code.
    'mail' => ['host' => 'smtp.hostinger.com', 'port' => 465, 'secure' => true, 'user' => '', 'pass' => '',
        'reply' => 'info@maletemarketplace.tech'],     // where answers to the website's emails go
];
```

A scheduled job opens `/api/me` every five minutes, which resends emails that failed and reminds
drivers about bags that are waiting. Never put the real settings file in this repository.

## Credits

Product photos come from the Material Components web codelabs (MIT), Saleor (BSD-3-Clause) and
PrimeReact (MIT). The typeface is Figtree, with the naira sign from Inter (both SIL Open Font
License). The full texts are in the app, under Settings.
