# Malete Marketplace

An Android app for buying from shops and sellers around Malete, and for ordering food from
kitchens nearby. Built with Flutter.

## Install it on your phone

1. On your Android phone, open the [latest release](../../releases/latest).
2. Download **malete-marketplace.apk**.
3. Open the file. If Android asks, allow your browser to install apps.

It works on Android 7 and newer.

## What it does

**Buyers** look around without an account, then log in with an email (or Google, once it's set up) to buy. They pay by
bank transfer or from their wallet, follow the order, message the shop, and give the biker their 4-digit code. An order
can be cancelled until the shop accepts it, and the money goes to their wallet. In Food, dishes come from kitchens.
One wallet pays on both sides. Delivery is ₦1,200 for each shop in the order and ₦1,000 for each kitchen.

**Working days and hours** are set by each shop. While a shop is closed, its things can go in the cart but can't be ordered.
Buyers order from the open shops now, and can ask to be reminded when the others open.

**Sellers** sign in from the welcome screen. They see sales and new orders, accept an order or say how many days it will take
(1 to 7), record a marketplace item before it leaves, and chat. *Manage business* opens the website, already logged in.
One account can have a shop in the Marketplace and a kitchen in Food, and turn between them in the app and on the website.
Pages and alerts say which one they're about with `?side=market` or `?side=food`. Opening a shop shows the terms in six short
lines first, and when the terms change (`TERMS` in `website/public/api/lib.php`) everyone who sells is asked again. Bikers see six lines of
their own before their application is sent (`bikerTerms` in `website/src/words.ts`), and the whole of it is at `/biker-terms`.

**Photos** are always shown whole, in front of a soft copy that fills the space around them (`Whole` in `lib/widgets/pic.dart`,
`Photo` in `website/src/ui.tsx`). Only faces and the food circles are cut to fit.

**Bikers** sign in from the welcome screen too. Every biker on duty is rung for a pickup and the first to accept gets it. They
compare the item with the seller's recording, collect it, and finish with the buyer's code. They choose to be paid daily, weekly or
monthly. When that day (midnight), week (Sunday night) or month (its last night) ends, **Request payout** opens for what they earned in
it, on Nigerian time. Changing the choice never takes back what was ready. The team sees each request on the money page, and sends it or says why
it couldn't, which puts the money back. `website/public/api/payouts.php` has the rules, and the website does everything for bikers that the app does.

New orders, pickups and a biker at the door ring even when the phone is on silent.

**Sharing a shop.** *Share my shop* on a seller's Account page makes a card with their shop's picture, name, stars and best-liked items,
to send to people or keep with the phone's photos. It's drawn in `lib/pages/card.dart`.

**Ratings.** Items, dishes, shops and kitchens show their stars everywhere, and *New* until somebody has rated them. After a
delivery, the front page asks the buyer how it was.

**Shops and Kitchens** are tabs of their own, with every shop or kitchen there is, a search and a few filters. Names are found without
tone marks or apostrophes, and with a wrong letter (`named` in `lib/logic/search.dart`). Searching the Marketplace finds shops too.

**The front pages** are mixed: every shop has the same chance however much it sells, a few things change every 15 minutes, and
each phone gets its own mix. Closed shops and things that are sold out come last. The rules are in `lib/logic/picks.dart`.

**Points** are earned by sellers in the app and spent on boosting an item for 1, 3 or 7 days. The seller chooses how many points a
day go on it, and can add more at any time. What gives points, and how many, is set in the admin pages. The rules are in
`website/public/api/points.php`. Sellers who open before launch day get some for being early, and points can be used from launch day.

**Boosts.** The more points a day an item has, the more often it's first: 40 a day is first twice as often as 20. That goes for the
front pages, the categories, the lists of shops, "similar items" and searches, where it counts among the things that are called what
was searched. Shops rise with the points on all their items. Each phone gets its own order, which changes every hour. Of any 4 places
at most 3 go by points and at most one of those to the same shop, a closed shop's boost waits until it opens, and points never move
something down. The rules are in `lib/logic/picks.dart`.

Only what real shops sell is shown. Until a side has some, its front page says so.

**A guided tour** shows people around the first time: buyers in the Marketplace and in Food, sellers and bikers in the app, and
sellers and bikers on the website. It has 2 to 4 steps, can be skipped, and seen again from Settings. The steps are in `lib/tour.dart` and
`website/src/tour.tsx`.

**Networks that can't always reach us.** When our address doesn't answer, the app tries our other ones, with the same check of
who it's talking to (`lib/logic/roads.dart`, `Roads.kt`). The server says which addresses work. Nothing loads for longer than
25 seconds, and pulling a page down stops after 12. `lib/logic/net.dart` decides when to say there's no connection.
When none of them answer, the app says that it's the network provider and suggests another network or a VPN. If the phone finds
that the network has no internet at all, it says to check the data balance instead (`Api.why`). Changing networks tries again by itself.

**Deleting an account** is in Settings, in the app and on the website, and at `/delete-account` for anyone. Money we still owe is
sent first. The rules are in `website/public/api/close.php`.

**Help.** Everyone can write to the team from the app or the website, and the team answers in the admin pages.

## Updating the app

Every push runs the tests, and pushes to the default branch put a new APK on the Releases page.
[This link](../../releases/latest/download/malete-marketplace.apk) always downloads the newest one.

Nobody hears about a new build until a manager presses **Push update** in the admin's settings. Then the app shows *New update
available* the next time it's opened on a first page, with a link to the newest build. "Later" waits a day
(`lib/logic/version.dart`, `lib/pages/version.dart`, `app_out()` in `buyer.php`). A manager can also make very old builds update
before they open.

Android refuses a file with a lower version code than the app on the phone, so every build has the same one and a file someone
downloaded earlier still installs (`android/app/build.gradle.kts`). The build number is kept beside it, as `BuildConfig.BUILD`.
An app store wants a version code that goes up.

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
| `lib/data` | What a shop, item, order and message is, help answers and the short terms. Kitchens and dishes are in `menu.dart`, and what the server sent is kept in `stock.dart` |
| `lib/logic` | Talking to the server (`api`, `server`), the cart, orders and chats, selling and delivering (`desk`), and listening for alerts (`live`, `phone`). Food's own rules are in `food.dart` |
| `lib/pages` | Every screen. Food's are `food`, `dish`, `food_order` and `eating`, sellers' are `desk`, `record` and `points`, bikers' are `ride`, and `choose` has the two circles |
| `lib/widgets` | Buttons, cards, tiles and other shared parts |
| `lib/nav.dart`, `lib/shell.dart` | Moving between screens, and between the two sides |
| `lib/tour.dart` | The guided tours |
| `lib/theme.dart` | The colours. The marketplace is light and Food is dark, in one family of colours: deep pepper red, orange and warm near-white. Food has its own headings. Shared parts ask `context.skin` which side they're on |
| `lib/widgets/pic.dart` | The photos, and the light tile behind each one in a pale shade of its own colour |
| `lib/widgets/dishes.dart` | The round photo of every dish, and Food's other shared parts |
| `lib/widgets/board.dart` | The flat surface under chips, small buttons and trays |
| `lib/widgets/icons.dart` | Malete's own icons, drawn in two tones of one colour. To add one, write its layers on a 24 by 24 grid |
| `android/app/src/main/kotlin` | The ringing (`Alerts`), listening while the app is closed (`Listening`) and the website inside the app (`SiteActivity`) |
| `test` | Tests that use the app the way buyers, sellers and bikers do, against a pretend server. `REAL=… flutter test test/real_test.dart` runs whole orders against the real one on your computer. `net_test` breaks the connection in every way a phone's does, `away_test` leaves the app and turns data off and on, `human_test` is people in a hurry on weak phones, and `monkey_test` is random people pressing anything (`FROM=300 MONKEYS=50 flutter test test/monkey_test.dart` for 50 others) |

## The website

`website/` is https://maletemarketplace.tech. Sellers open a shop and add items there, bikers apply at
`/drive`, and the Malete team runs everything from the admin pages at `/vis-ghf1`. A shop is in the
Marketplace (light pages) or a kitchen in Food (dark pages), and is asked which when it opens. The pages are Preact and
TypeScript. The server is plain PHP with MySQL, in `website/public/api`.

| File | What's in it |
| --- | --- |
| `src/seller.tsx`, `src/pages` | The seller's shop |
| `src/drive.tsx` | The drivers' pages |
| `src/admin.tsx`, `src/admin` | The admin pages: sales and sums, orders, items, shops, customers, drivers, payments, reviews, points and boosts, emails, the team and settings. Managers see everything. Helpers only see orders, items, shops, reviews, points and drivers |
| `src/art.ts`, `src/picture.tsx` | The picture a shop starts with, and changing it |
| `terms.html`, `biker-terms.html`, `privacy.html` | What everyone agrees to. `lib/data/terms.dart` has the buyers' short version and the same biker terms, so change both. When a change matters, raise `TERMS` in `lib.php` and everyone is asked to agree again |
| `soon.html`, `src/soon.ts` | The coming soon page |
| `public/api/page.php`, `public/api/early.php` | Which pages are open, the early access list, and launching |
| `public/api/index.php` | Every address the server answers |
| `public/api/account.php` | Accounts for buyers, sellers and bikers |
| `public/api/payouts.php` | What bikers earned, when they can ask for it, and sending it |
| `public/api/staff.php` | The team's accounts. They have their own table, cookie and login under `team/`, and nothing in a customer's account opens the admin pages |
| `public/api/orders.php` | Orders and their money, from the shop to the buyer |
| `public/api/buyer.php` | What the app needs for buyers: the shops, buying, the wallet, chats and reviews |
| `public/api/points.php` | Points, what gives them, and boosting items |
| `public/api/check.php` | The checks of new items and of the videos sellers record |
| `public/api/schema.php` | The database tables. They make themselves; only add to the end of the list |
| `public/sw.js`, `public/api/push.php` | Alerts: what rings, for whom, and when it stops |

### Before launch day

Until a manager presses Launch in the admin pages, `soon.html` is the only page people can open, and it takes their
email. `public/api/page.php` gives out the pages. `/terms`, `/biker-terms`, `/privacy`, `/delete-account`, the admin pages, and the pages the
app opens itself always work. Vendors without the app (an iPhone, or a phone that refuses it) get `/vendors`: it opens the
shop pages in that browser for a year, and nothing on the website leads to it. Bikers without the app get `/bikers` the same way. `public/api/early.php` keeps the list, sends a short welcome, and sends the launch email once
Google Play has the app. Emails go out slowly, inside the mail plan's limit for a day, and each has a link that stops them.
`website/tests/soon.test.cjs` goes through all of it.

### How an order works

1. The buyer sees the seller's price plus Malete's 12% fee, and pays for the delivery of each shop's
   order: ₦1,200, or ₦1,000 for food. There's no other fee. They pay by bank transfer to the account set in the admin settings, or from their wallet. A
   manager confirms each transfer, and Malete keeps the money.
2. The shop has 1 hour to answer (for marketplace shops, time while they're closed isn't counted), or the order is cancelled. A marketplace seller can also say it will take 1 to 7 days. The buyer
   waits or cancels, and on the day the seller accepts or asks for more time. Kitchens only accept.
3. A marketplace seller records the item first, sees how well the video matches the listing, and then accepts. They can record it
   again. Then every biker on duty is rung. For food they're rung as soon as the kitchen accepts.
4. Bikers see the video and its score. The first one to accept collects it. For marketplace items they compare it with the recording first.
   The seller can also bring it themselves, when they accept it or while no biker has taken it. Then they get the delivery fee.
5. The buyer checks it, then gives whoever brought it their 4-digit code.
6. The seller is paid their full price after 1 day. A problem reported before then holds the money until the team decides.

Money from any cancelled order goes to the buyer's wallet. They can spend it, or ask for it in their bank.

`/vis-ghf1/money` lists what to send to sellers, bikers and buyers. Sending it is done by hand until a
payment company is chosen.

Items the seller marked as too big for a bike have no delivery fee and no driver. Once one is paid for,
the seller gets an automatic message in the order's chat asking if they can deliver it, and the two of
them agree on the fee. The buyer still gives their code when they have the item.

### Checking items and videos

`public/api/check.php` has rules for new items: words for things that can't be sold or are too big for a bike,
phone numbers and links, prices that look like typing mistakes, and photos that are dark, blurry, small or already
used by another shop. The seller sees what was noticed and can carry on. The team sees it too.

Videos are compared with the listing by a small program of our own, in `match`. It runs next to the website, on
`match.maletemarketplace.tech`, and the two share a secret that the program makes itself. For a program somewhere else,
put `match_url` and `match_key` in the server's settings. Without it, orders go on without a score.
See `match/README.md`.

### Running it on a computer

You need Node, PHP 8.3 or newer, and MySQL or MariaDB with a user `malete` (password `malete`) that has
all rights on databases starting with `malete`. Set `MALETE_DB_PORT` if it isn't on port 3307.

```sh
cd website
npm install
npm run build   # makes website/dist
npm test        # needs Playwright, and a build
```

`tests/phone.test.cjs` opens every page on small and large phones and checks that it fits, that buttons are big
enough to tap and that words can be read. The build also works in older phones' browsers, back to Chrome 70
(2018): the build rewrites newer grammar, and `src/old.ts` and `src/old.css` fill in what's missing.

`tests/human.test.cjs` closes the page while someone is in another app, loses answers and presses twice. `tests/monkey.test.cjs` is
random people on a network that breaks (`FROM=100 MONKEYS=50` for 50 others). `tests/safe.test.cjs` tries to break in: it asks for
every address as a stranger, another buyer, another seller, a biker and a helper. `tests/doors.test.cjs` has one person with a shop and an
admin account under the same email, and checks that neither opens the other.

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
License). The full texts are in `assets/NOTICES.txt`, which goes out with the app.
