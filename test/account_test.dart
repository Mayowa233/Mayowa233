import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:malete_marketplace/data/help.dart';
import 'package:malete_marketplace/data/terms.dart' as words;

import 'robot.dart';
import 'scenes.dart';

void main() {
  buyer('every row on the account page leads somewhere', member: true, (r) async {
    mine(r.server);
    await r.news();
    await r.tab('Account');
    r.has(['Aisha Bello', 'Sent to Fola Footwear', '1 still to come']);
    for (final (row, page) in [
      ('Sent to Fola Footwear', 'order'),
      ('My orders', 'orders'),
      ('Wallet', 'wallet'),
      ('Messages', 'messages'),
      ('My addresses', 'addresses'),
      ('Settings', 'settings'),
      ('Help', 'help'),
      ('Edit profile', 'edit'),
    ]) {
      await r.tap(row);
      expect(r.page, page, reason: row);
      await r.back();
      expect(r.page, 'account');
    }
    await r.tap('Saved');
    expect(r.page, 'saved');
  });

  for (final (row, side) in const [('Sell on Malete', 'shop'), ('Deliver as a biker', 'ride')]) {
    buyer('$row: for a guest, and for someone with an account', (r) async {
      await r.tab('Account');
      await r.tap(row);
      expect(r.page, 'login');
      expect(r.nav.top.args, [side]);
      r.server.enter();
      await r.store.refresh();
      await r.open('account');
      await r.tap(row);
      expect(r.page, 'apply');
    });
  }

  buyer('editing the profile', member: true, (r) async {
    await r.open('account', 'edit');
    expect(r.enabled('Save changes'), isFalse);
    expect((r.value('name'), r.value('phone')), ('Aisha Bello', '0803 000 0000'));
    await r.fill('name', '');
    await r.tap('Save changes');
    r.has(['Enter your full name']);
    await r.fill('name', 'Zainab Musa');
    // Back asks first, and Back again only closes the question.
    await r.back();
    r.has(['Save your changes?']);
    await r.back();
    expect(r.page, 'edit');
    expect(r.sheetOpen, isFalse);
    await r.back();
    await r.tap('Don’t save');
    expect(r.page, 'account');
    r.has(['Aisha Bello']);
    await r.go('edit');
    await r.fill('name', 'Zainab Musa');
    await r.tap('Save changes');
    expect(r.page, 'account');
    r.has(['Zainab Musa']);
    expect(r.server.user['name'], 'Zainab Musa');
  });

  buyer('addresses', member: true, (r) async {
    await r.open('account', 'addresses');
    r.has(['No addresses yet']);
    await r.tap('Add an address');
    await r.tap('Save address');
    r.has(['Say where the biker should bring it']);
    await r.tap('Hostel');
    await r.fill('addr', 'Room 12, Unity Hostel');
    await r.tap('Save address');
    expect(r.page, 'addresses');
    await r.tap('Add an address');
    await r.tap('Other');
    await r.fill('addr', '12 Oke Street');
    await r.tap('Someone else will receive it');
    await r.tap('Save address');
    r.has(['Give this place a name', 'Enter their full name']);
    await r.fill('lab', 'Aunty <b>Bisi</b>');
    await r.fill('who', 'Bisi Ola');
    await r.fill('phone', '08055556666');
    await r.tap('Use this address first');
    await r.tap('Save address');
    expect(r.page, 'addresses');
    r.has(['For Bisi Ola, 0805 555 6666', '<b>']);
    expect(r.store.addresses.where((a) => a.main).single.label, 'Aunty <b>Bisi</b>');

    // Leaving a half-typed address asks first.
    await r.tap('Add an address');
    await r.fill('addr', 'Half');
    await r.back();
    r.has(['Save your changes?']);
    await r.tap('Don’t save');
    await r.tap('Edit Hostel');
    await r.tap('Delete this address');
    expect(r.store.addresses, hasLength(1));
    await r.tapToast();
    expect(r.store.addresses, hasLength(2));
  });

  buyer('changing the password, and deleting the account', member: true, (r) async {
    await r.open('account', 'settings');
    await r.tap('Use less data');
    expect(r.store.lite, isTrue);
    await r.tap('Change password');
    await r.fill('old', 'wrong');
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Save password');
    r.has(['That’s not your password.']);
    await r.fill('old', Server.secret);
    await r.tap('Save password');
    expect(r.page, 'settings');
    expect(r.server.accounts[Server.email], 'blue kettle 22');

    // Money in the wallet has to go to a bank first.
    r.server.give(500, 'Money back for MM-20001');
    await r.tap('Delete account');
    r.has(['Delete your account?', Server.email, '₦500 in your wallet']);
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Delete my account');
    r.has(['Send it to your bank, or tick the box']);
    expect(r.store.who, isNotNull);
    await r.tap('Keep my account');
    expect(r.page, 'settings');
    r.server.give(-500, 'Sent to GTBank');
    await r.tap('Delete account');
    r.hasNot(['in your wallet']);
    await r.tap('Delete my account');
    r.has(['Enter your password']);
    await r.fill('pw', 'not this');
    await r.tap('Delete my account');
    r.has(['That’s not your password']);
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Delete my account');
    await r.settle(300);
    expect((r.store.who, r.server.pass, r.server.accounts.length), (null, null, 0));
    expect(r.toast, 'Your account is deleted');
    expect(r.page, 'account');
    // Nothing of theirs is left on the phone.
    expect([...r.store.saved, ...r.store.following, ...r.store.addresses], isEmpty);
  });

  buyer('searching help', (r) async {
    await r.go('help');
    for (final (typed, answer) in [
      ('refund', 'money'),
      ('cancel', 'How do I cancel an order?'),
      ('password', 'password'),
      ('delivery fee', 'How much is delivery?'),
      ('wallet', 'allet'),
    ]) {
      await r.t.enterText(r.within(find.byKey(const ValueKey('search'))), typed);
      await r.settle();
      r.has([answer]);
      r.hasNot(['Nothing for']);
    }
    await r.t.enterText(r.within(find.byKey(const ValueKey('search'))), 'zzz <i>');
    await r.settle();
    r.has(['Nothing for “zzz <i>”']);
  });

  buyer('every help answer opens, and its button leads somewhere', member: true, (r) async {
    for (final (i, t) in helpTopics.indexed) {
      for (final (j, q) in t.items.indexed) {
        await r.open('account', 'answer', ['$i', '$j']);
        r.has([q.question]);
        if (q.target.isEmpty) continue;
        await r.tap(q.link);
        if (q.target.startsWith('talk')) {
          expect(r.page, 'support', reason: q.question);
          continue;
        }
        expect(r.page, isNot('answer'), reason: q.question);
      }
    }
  });

  buyer('the terms can be read from Settings and while joining', (r) async {
    await r.go('settings');
    await r.tap('Terms');
    r.has(['What we all agree to', '12% fee', '₦1,200', 'You can cancel until the shop accepts your order']);
    await r.back();
    await r.tap('Privacy policy');
    r.has(['What we keep about you']);
    await r.open('account', 'signup');
    await r.fill('name', 'Aisha Bello');
    await r.tap('Terms');
    expect(r.page, 'terms');
    await r.back();
    expect(r.page, 'signup');
    expect(r.value('name'), 'Aisha Bello');
  });

  buyer('a biker finds their terms before joining, and from the general ones', (r) async {
    await r.go('login', ['ride']);
    await r.tap('Terms for bikers');
    expect(r.page, 'biker-terms');
    r.has(['Terms for bikers', 'You see the pay before you accept.', 'Your pay', 'If something is lost, stolen or damaged']);
    await r.back();
    expect(r.page, 'login');
    await r.open('account', 'terms');
    await r.tap('Terms for bikers');
    expect(r.page, 'biker-terms');
    await r.tap('General terms');
    r.has(['What we all agree to']);
  });

  test('the biker terms say the same as the page on the website', () {
    String plain(String s) => s.replaceAll(RegExp(r'<[^>]+>'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
    final page = plain(File('website/biker-terms.html').readAsStringSync());
    // The first part is the short version, which the website shows while they apply.
    final short = File('website/src/words.ts').readAsStringSync();
    for (final p in words.bikerTerms.first.points) {
      expect(short, contains(p));
    }
    for (final s in words.bikerTerms.skip(1)) {
      expect(page, contains(s.title));
      for (final p in s.points) {
        expect(page, contains(p));
      }
    }
  });

  test('prices written in the terms and in help are the real ones', () {
    final all = [
      for (final s in [...words.terms, ...words.bikerTerms, ...words.privacy]) ...s.points,
      for (final t in helpTopics)
        for (final i in t.items) ...i.answer,
    ];
    final prices = {
      for (final s in all) ...RegExp(r'₦[\d,]+').allMatches(s).map((m) => m[0]!),
    };
    expect(prices.difference({'₦1,200', '₦1,000', '₦100'}), isEmpty);
  });
}
