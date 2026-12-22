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
- Writing a review, reporting a problem, sharing, the terms and the privacy policy haven't been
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

## The seller website

`website/` is where sellers open a shop and look after it: orders, items, messages, sales and the
verified badge. It is the front end only. Everything is kept in the visitor's own browser
(`website/src/store.ts`), and "Try things out" does what a buyer or the Malete team would.

```sh
cd website
npm install
npm run dev
npm run build   # makes website/dist, which goes in public_html
npm test        # needs Playwright, and a build
```

## The ISELUXE website

`iseluxe/` is a separate client website for ISELUXE Emporium Limited. See its own README.

## Credits

Product photos come from the Material Components web codelabs (MIT), Saleor (BSD-3-Clause) and
PrimeReact (MIT). The typeface is Figtree, with the naira sign from Inter (both SIL Open Font
License). The full texts are in the app, under Settings.
