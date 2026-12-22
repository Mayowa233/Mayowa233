import 'package:flutter/foundation.dart';
import 'package:malete_marketplace/data/help.dart';
import 'package:malete_marketplace/data/models.dart';

import 'robot.dart';

void main() {
  buyer('every row on the account page leads somewhere', member: true, (r) async {
    await r.tab('Account');
    r.has(['Aisha Bello', 'Arriving today, by 10:30 am', '3 still to come', 'Room 12, Unity Hostel']);
    for (final (row, page) in [
      ('Arriving today', 'order'),
      ('My orders', 'orders'),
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

  buyer('editing the profile', member: true, (r) async {
    await r.open('account', 'edit');
    expect(r.enabled('Save changes'), isFalse);
    await r.back();
    expect(r.page, 'account');
    await r.go('edit');
    await r.fill('name', '');
    await r.fill('mail', 'aisha@');
    await r.tap('Save changes');
    r.has(['Enter your full name', 'Check the email']);
    await r.fill('name', 'Zainab Musa');
    r.has(['Zainab\n']);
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
    await r.back();
    await r.tap('Save');
    expect(r.page, 'account');
    r.has(['Zainab Musa']);
    expect(r.toast, 'Profile saved');
  });

  buyer('changing the phone number', member: true, (r) async {
    await r.open('account', 'edit');
    await r.fill('mail', 'z@mail.com');
    await r.tap('Change phone number');
    await r.fill('phone', phone);
    await r.tap('Send code');
    r.has(['using now']);
    r.store.known['08031112222'] = User(name: 'Else', phone: '08031112222');
    await r.fill('phone', '08031112222');
    await r.tap('Send code');
    await r.sent();
    r.has(['We texted']);
    await r.code('482915');
    expect(r.page, 'newphone');
    r.has(['already has an account']);
    await r.fill('phone', '08091234567');
    await r.tap('Send code');
    await r.sent();
    await r.code('482915');
    expect(r.page, 'edit');
    r.has(['0809 123 4567']);
    expect(r.value('mail'), 'z@mail.com');
    await r.tap('Save changes');
    r.has(['0809 123 4567']);
    await r.tap('Log out');
    await r.tap('Log in');
    await r.fill('phone', '08091234567');
    await r.fill('pw', password);
    await r.enter();
    await r.sent();
    expect(r.page, 'account');
    r.has(['Aisha']);
  });

  buyer('addresses', member: true, (r) async {
    await r.open('account', 'addresses');
    expect(r.text.indexOf('Hostel'), lessThan(r.text.indexOf('Shop')));
    await r.tap('Use Shop first');
    expect(r.store.mainAddress!.label, 'Shop');
    expect(r.store.form.name, 'Mrs Bello');
    await r.tap('Edit Hostel');
    expect(r.enabled('Save changes'), isFalse);
    await r.fill('addr', 'Room 14, Unity Hostel');
    await r.tap('Save changes');
    expect(r.page, 'addresses');
    r.has(['Room 14']);
    await r.tap('Edit Shop');
    await r.tap('Delete this address');
    expect(r.store.addresses, hasLength(1));
    expect(r.store.mainAddress!.label, 'Hostel');
    await r.tapToast();
    expect(r.store.addresses, hasLength(2));
    expect(r.store.mainAddress!.label, 'Shop');

    await r.tap('Add an address');
    await r.tap('Save address');
    r.has(['Choose one', 'where to bring it']);
    await r.tap('Other');
    await r.tap('Save address');
    r.has(['Give this place a name']);
    await r.fill('lab', 'Aunty <b>Bisi</b>');
    await r.fill('addr', '12 Oke Street');
    await r.tap('Someone else will receive it');
    await r.tap('Save address');
    r.has(['Enter their full name', '11-digit']);
    await r.fill('who', 'Bisi Ola');
    await r.fill('phone', '08055556666');
    await r.tap('Use this address first');
    await r.tap('Save address');
    expect(r.page, 'addresses');
    r.has(['For Bisi Ola, 0805 555 6666', '<b>']);
    expect(r.store.addresses.where((a) => a.main), hasLength(1));

    // Leaving a half-typed address asks first.
    await r.tap('Add an address');
    await r.fill('addr', 'Half');
    await r.back();
    r.has(['Save your changes?']);
    await r.tap('Don’t save');
    expect(r.store.addresses, hasLength(3));
    for (var i = 0; i < 3; i++) {
      await r.tap('Edit ');
      r.nav.hideToast(); // It covers the link for five seconds.
      await r.tap('Delete this address');
    }
    r.has(['No addresses yet']);
    await r.back();
    r.has(['Add one for quicker checkout']);
  });

  buyer('checkout uses saved addresses and keeps new ones', member: true, (r) async {
    await r.open('cart', 'details');
    r.has(['Room 12']);
    await r.tap('Change');
    r.has(['Where should it go?']);
    await r.tap('Shop');
    r.has(['Bello Provisions', 'Mrs Bello']);
    await r.tap('Change');
    await r.tap('Add an address');
    await r.tap('Work');
    await r.fill('addr', 'Lecture Theatre 2');
    await r.tap('Save address');
    expect(r.page, 'details');
    r.has(['Lecture Theatre 2', 'Aisha Bello']);
    await r.tap('Go to payment');
    expect(r.page, 'payment');
    r.has(['Lecture Theatre 2']);
    await r.tap('Pay on delivery');
    await r.tap('Place order');
    expect(r.store.addresses, hasLength(3));
  });

  buyer('the first address typed at checkout is saved', (r) async {
    r.store.enter(User(name: 'New One', phone: '08030000007'));
    await r.open('cart', 'details');
    await r.fill('address', 'Block C, room 4');
    await r.tap('Go to payment');
    await r.tap('Pay on delivery');
    await r.tap('Place order');
    await r.open('account', 'addresses');
    r.has(['Block C, room 4', 'Used first']);
  });

  buyer('settings, phones and passwords', member: true, (r) async {
    await r.open('account', 'settings');
    r.has(['Off on this phone']);
    await r.tap('Notifications');
    await r.tap('Turn on');
    await r.back();
    r.has(['On, for 3 of 4 things']);
    await r.tap('Use less data');
    expect(r.store.lite, isTrue);
    await r.tap('Phones logged in');
    await r.tap('Log out Tecno Spark 10');
    r.hasNot(['Tecno']);
    r.has(['Chrome']);
    await r.back();
    r.has(['This one and 1 more']);
    await r.tap('Change password');
    await r.tap('Save password');
    r.has(['Enter the password you use now', 'Choose a password']);
    await r.fill('now', 'wrong');
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Save password');
    r.has(['not the password you use now']);
    await r.fill('now', password);
    await r.fill('pw', password);
    await r.tap('Save password');
    r.has(['different from the old one']);
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Save password');
    await r.sent();
    expect(r.page, 'settings');
    r.has(['Only this one']);

    // Deleting waits for orders to arrive, then needs the password.
    await r.tap('Delete account');
    r.has(['You still have 3 orders to come']);
    expect(r.shows('Delete my account'), isFalse);
    await r.back();
    for (final o in r.store.openOrders) {
      while (o.open) {
        r.store.nextStage(o);
      }
    }
    await r.tap('Delete account');
    await r.tap('Delete my account');
    r.has(['Enter your password']);
    await r.fill('pw', 'nope');
    await r.tap('Delete my account');
    r.has(['not your password']);
    await r.tap('Keep my account');
    expect(r.page, 'settings');
    await r.tap('Delete account');
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Delete my account');
    await r.sent();
    expect(r.page, 'account');
    r.has(['Create account']);
    expect(r.store.known, isEmpty);
    expect(r.store.saved, isEmpty);
  });

  buyer('the licences page opens', (r) async {
    await r.open('home', 'settings');
    await r.tap('licences');
    await r.settle(300);
    expect(r.sheetOpen, isTrue);
    await r.back();
    await r.settle(400);
    expect(r.page, 'settings');
  });

  buyer('searching help', member: true, (r) async {
    await r.open('account', 'help');
    r.has(['Pullover hoodie', 'Call Musa', 'Talk to us']);
    for (final (typed, answer) in [
      ('refund', 'When do I get my money back?'),
      ('cancel', 'How do I cancel an order?'),
      ('scam', 'A shop asked me to pay outside the app'),
      ('pickup', 'Can I collect it myself?'),
      ('password', 'I forgot my password'),
      ('transferred', 'I sent the money'),
      ('delivery fee', 'How much is delivery?'),
    ]) {
      await r.t.enterText(r.within(find.byKey(const ValueKey('search'))), typed);
      await r.settle();
      r.has([answer]);
    }
    await r.t.enterText(r.within(find.byKey(const ValueKey('search'))), 'zzz <i>');
    await r.settle();
    r.has(['Nothing for “zzz <i>”', 'Chat with us']);
    await r.t.enterText(r.within(find.byKey(const ValueKey('search'))), '');
    await r.settle();
    await r.tap('I sent the money');
    r.has(['up to 10 minutes']);
    await r.tap('No');
    r.has(['Let’s sort it out']);
    await r.tap('Chat with us');
    expect(r.page, 'chat');
    await r.back();
    await r.tap('How can I pay?');
    await r.tap('Yes');
    r.has(['Thanks']);
  });

  buyer('every help answer opens, and its button leads somewhere', member: true, (r) async {
    for (final (i, t) in helpTopics.indexed) {
      for (final (j, q) in t.items.indexed) {
        await r.open('account', 'answer', ['$i', '$j']);
        r.has([q.question]);
        if (q.target.isEmpty) continue;
        await r.tap(q.link);
        expect(r.page, isNot('answer'), reason: q.question);
      }
    }
  });

  buyer('help about a profile asks a guest to log in', (r) async {
    final i = helpTopics.indexWhere((t) => t.items.any((q) => q.target == 'go:edit'));
    final j = helpTopics[i].items.indexWhere((q) => q.target == 'go:edit');
    await r.go('answer', ['$i', '$j']);
    await r.tap('Edit profile');
    expect(r.page, 'login');
  });
}
