# Malete Marketplace

An Android app for buying from shops and sellers around Malete, and for ordering food from
kitchens nearby. Built with Flutter.

## Install it on your phone

1. On your Android phone, open the [latest release](../../releases/latest).
2. Download **malete-marketplace.apk**.
3. Open the file. If Android asks, allow your browser to install apps.

It works on Android 7 and newer.

## What works today

You can look around, search and filter, save items, fill a cart, check out, follow an order,
message a shop, make an account and get help. What you do stays on your phone after you close
the app.

Each time the app opens there's a short welcome, and then you pick **Marketplace** or **Food**. The bright
button at the top changes sides, and each side stays where you left it. In Food you choose how a dish is made,
pay for it, and follow it from the kitchen to you, or collect it for free. One order is from one kitchen,
and bringing it costs the same ₦1,200 as in the marketplace.

There is no server behind it yet, so:

- The shops, items, kitchens, dishes, prices, reviews, orders and replies are samples.
- A food order moves on when you tap **Show the next step**.
- No text messages are sent. The code is always **482 915**.
- No real money moves. Don't send anything to the account number shown at checkout.
- Accounts exist only on the phone they were made on.
- Writing a review, reporting a shop and sharing haven't been designed. Their buttons say so.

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
| `lib/data` | The shops, items, help answers and the short terms. Kitchens and dishes are in `menu.dart` |
| `lib/logic` | The cart, orders, chats and accounts, and saving them. Food's own rules are in `food.dart` |
| `lib/pages` | Every screen. Food's are `food`, `dish`, `food_order` and `eating`, and `choose` has the two circles |
| `lib/widgets` | Buttons, cards, tiles and other shared parts |
| `lib/nav.dart`, `lib/shell.dart` | Moving between screens, and between the two sides |
| `lib/theme.dart` | The colours. The marketplace is light and Food is dark, in one family of colours: deep pepper red, orange and warm near-white. Food has its own headings. Shared parts ask `context.skin` which side they're on |
| `lib/widgets/pic.dart` | The photos, and the light tile behind each one in a pale shade of its own colour |
| `lib/widgets/plate.dart` | The plates every dish is served on, with a rim in its kitchen's colour, and Food's other shared parts |
| `lib/widgets/board.dart` | The flat surface under chips, small buttons and trays |
| `lib/widgets/icons.dart` | Malete's own icons, drawn in two tones of one colour. To add one, write its layers on a 24 by 24 grid |
| `test` | Tests that use the app the way a buyer does |

## The website

`website/` is https://maletemarketplace.tech. Sellers open a shop there, drivers apply and deliver at
`/drive`, and the Malete team runs everything from the admin pages at `/vis-ghf1`. A shop is in the
Marketplace (light pages) or a kitchen in Food (dark pages), and is asked which when it opens. The pages are Preact and
TypeScript. The server is plain PHP with MySQL, in `website/public/api`.

| File | What's in it |
| --- | --- |
| `src/seller.tsx`, `src/pages` | The seller's shop |
| `src/drive.tsx` | The drivers' pages |
| `src/admin.tsx`, `src/admin` | The admin pages: sales and sums, orders, items, shops, customers, drivers, payments, emails, the team and settings. Managers see everything. Helpers only see orders, items, shops and drivers |
| `src/art.ts`, `src/picture.tsx` | The picture a shop starts with, and changing it |
| `src/film.tsx` | Filming an item once it's paid for |
| `terms.html`, `privacy.html` | What everyone agrees to. `lib/data/terms.dart` has the buyers' short version, so change both. When a change matters, raise `TERMS` in `lib.php` and everyone is asked to agree again |
| `public/api/index.php` | Every address the server answers |
| `public/api/orders.php` | Orders and their money, from the shop to the buyer. The app will use it too |
| `public/api/ai.php` | The AI checks: what Claude is shown, what it's asked, and what comes back |
| `public/api/schema.php` | The database tables. They make themselves; only add to the end of the list |
| `public/sw.js`, `public/api/push.php` | Alerts on phones |

### How an order works

1. The buyer sees the seller's price plus Malete's 12% fee, and pays ₦1,200 for a bike to each shop's
   order. There's no other fee. They pay by bank transfer, and Malete keeps the money. The app isn't connected yet, so for now
   the team makes test orders at `/vis-ghf1/orders`.
2. The seller films the item within 24 hours (2 hours for food), or the order is cancelled and refunded. Drivers are told
   only when the seller has checked the video and sent it.
3. A driver accepts it, compares the item with the video, and collects it.
4. The buyer checks it, then gives the driver their 4-digit code.
5. The seller is paid their full price after 2 days. A problem reported before then holds the money until the team decides.

`/vis-ghf1/money` lists what to send to sellers and back to buyers. Sending it is done by hand until a
payment company is chosen.

Items the seller marked as too big for a bike have no delivery fee and no driver. Once one is paid for,
the seller gets an automatic message in the order's chat asking if they can deliver it, and the two of
them agree on the fee. The buyer still gives their code when they have the item.

### The AI checks

Claude looks at the photos and words of a new item, and at a few pictures from each video. It points out
items that look too big for a bike, and videos that don't show what was sold. It never stops a seller:
if they carry on anyway, the team gets an email and sees the note on the item or the order.

It's off until someone on the team adds a Claude API key at `/vis-ghf1/ai`, where they also set the most
checks in a day. Without it, a list of words (fridge, sofa, bed) catches large items, and drivers and the
team check the rest. The key is kept beside the uploads on the server, not in this repository.

### Running it on a computer

You need Node, PHP 8.3 or newer with Composer, and MySQL or MariaDB with a user `malete` (password `malete`) that has
all rights on databases starting with `malete`. Set `MALETE_DB_PORT` if it isn't on port 3307.

```sh
cd website
npm install
composer install --no-dev
npm run build   # makes website/dist
npm test        # needs Playwright, and a build
```

`tests/phone.test.cjs` opens every page on small and large phones and checks that it fits, that buttons are big
enough to tap and that words can be read. The build also works in older phones' browsers, back to Chrome 70
(2018): the build rewrites newer grammar, and `src/old.ts` and `src/old.css` fill in what's missing.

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
PrimeReact (MIT). The leather armchair is by Ksenia Chernaya on
[Pexels](https://www.pexels.com/photo/a-brown-leather-chair-on-a-white-surface-11112729/). The typeface is Figtree, with the naira sign from Inter (both SIL Open Font
License). The full texts are in the app, under Settings.
