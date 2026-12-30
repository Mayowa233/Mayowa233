import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:malete_marketplace/logic/camera.dart';
import 'package:malete_marketplace/logic/text.dart' show nb;

import 'robot.dart';
import 'scenes.dart';

/// Someone's shop, with one new order in it.
Future<(Robot, Sale)> shop(WidgetTester t, {int id = 1, List<(int, String, int)> what = const [(11, '41', 1)], String way = 'delivery'}) async {
  openCamera = NoCamera.new;
  NoCamera.reset();
  final s = Server()..makeSeller(id: id);
  final o = s.sell(shop: id, what: what, way: way);
  final r = await Robot.start(t, server: s, side: Side.shop);
  return (r, o);
}

void main() {
  testWidgets('today: a new order, what was sold, and the way to the website', (t) async {
    final (r, o) = await shop(t);
    expect(r.page, 'today');
    r.has(['Fola Footwear', 'New order', 'Running shoes', 'For Musa Ibrahim', 'Answer in', 'Sold today']);
    for (final what in ['New, 1', 'To record, 0', 'Waiting, 0', 'On the way, 0']) {
      expect(r.shows(what), isTrue, reason: what);
    }
    expect(r.shows('Manage business'), isTrue);
    await r.tap('Record it or pick a day');
    expect(r.page, 'sale');
    r.has([o.ref, 'New order from Musa Ibrahim', '₦13,393']);
    // Neither the price the buyer paid nor their number is the seller's business.
    r.hasNot(['₦15,000', '0803 000 0000']);
  });

  testWidgets('record, see the score, accept, and a biker takes it to the buyer', (t) async {
    final (r, o) = await shop(t);
    await r.go('sale', [o.ref]);
    expect(r.shows('Accept'), isFalse, reason: 'It’s recorded first');
    await r.tap('Record it');
    expect(o.accepted, 0);
    expect(r.page, 'record');
    r.has(['Running shoes, 41', '10 seconds']);

    await r.tap('Start recording');
    for (final show in ['Show the front', 'Turn it round', 'Show the label: 41']) {
      r.has([show]);
      for (var i = 0; i < 9; i++) {
        await r.settle(480);
      }
    }
    await r.settle(500);
    expect(r.shows('Record again'), isTrue);
    await r.tap('Continue');
    for (var i = 0; i < 6 && !r.text.contains('Checking the video'); i++) {
      await r.settle(100);
    }
    r.has(['Checking the video']);
    await r.settle(1700);
    await r.settle(1200);
    expect(r.server.asked, containsAllInOrder(['upload/video', 'seller/order/film']));
    r.has(['86%', 'It matches the listing']);
    expect((o.stage, o.accepted), (0, 0), reason: 'No biker is called before the shop accepts');
    await r.tap('Accept');
    expect(o.accepted, greaterThan(0));
    expect(o.stage, 1);
    expect(r.page, 'sale');
    r.has(['Finding a biker']);

    r.server.take(o);
    await r.news();
    r.has(['Sani is coming for it', 'KWL 214 QA']);
    r.server.collect(o);
    await r.news();
    r.has(['Sani is taking it to Musa Ibrahim']);
    r.server.finish(o);
    await r.news();
    r.has(['Musa Ibrahim has it', 'We send you ₦13,393 after']);
    await r.back();
    r.has(['1 order finished today']);
  });

  /// Records it, and goes on to the check.
  Future<void> record(Robot r) async {
    await r.tap('Start recording');
    for (var i = 0; i < 24; i++) {
      await r.settle(480);
    }
    await r.tap('Continue');
    await r.settle(1700);
    await r.settle(1200);
  }

  testWidgets('a low score never stops the shop, and it can be recorded again', (t) async {
    final (r, o) = await shop(t);
    r.server
      ..score = 21
      ..look = ['This doesn’t look like Running shoes.'];
    await r.go('record', [o.ref]);
    await record(r);
    r.has(['21%', 'It may be the wrong item', 'This doesn’t look like Running shoes.']);
    r.server
      ..score = 91
      ..look = [];
    await r.tap('Record again');
    await record(r);
    r.has(['91%', 'It matches the listing']);
    expect(r.server.asked.where((a) => a == 'upload/video'), hasLength(2));

    // Leaving it for later: the score is still there on the order.
    await r.back();
    await r.go('sale', [o.ref]);
    r.has(['Ready to accept', '91%']);
    r.hasNot(['3 days']);
    expect(o.stage, 0);
    r.server.score = 21;
    await r.tap('Accept');
    expect(o.stage, 1);
    r.has(['Finding a biker']);
  });

  testWidgets('a score that has to wait its turn, and one that never comes', (t) async {
    final (r, o) = await shop(t);
    r.server.queue = 2;
    await r.go('record', [o.ref]);
    await record(r);
    r.has(['Checking the video']);
    r.hasNot(['%']);
    r.server.score = null;
    await r.settle(2600);
    await r.settle(2600);
    await r.settle(1200);
    r.has(['We couldn’t check this one']);
    await r.tap('Accept');
    expect(o.stage, 1);
  });

  testWidgets('a shop with nothing in it starts with adding something', (t) async {
    final s = Server()
      ..makeSeller()
      ..empty = true;
    final r = await Robot.start(t, server: s, side: Side.shop);
    r.answers['site'] = {'pass': null, 'go': null};
    await r.tap('Add your first item');
    expect((r.asked.lastWhere((a) => a.$1 == 'site').$2! as Map)['path'], '/items/new?side=market');

    final (r2, _) = await shop(t);
    r2.hasNot(['Add your first item']);
  });

  testWidgets('no camera allowed', (t) async {
    final (r, o) = await shop(t);
    r.server.accept(o);
    await r.news();
    NoCamera.allowed = false;
    addTearDown(NoCamera.reset);
    await r.go('record', [o.ref]);
    // The phone asked, and the answer was no. It isn't asked again and again.
    t.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await r.settle();
    r.has(['Let Malete use your camera']);
    expect(r.shows('Open settings'), isTrue);
    expect(NoCamera.opened, 1);

    // Allowed in the phone's settings, and back.
    NoCamera.allowed = true;
    t.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await r.settle();
    expect(r.shows('Start recording'), isTrue);
  });

  testWidgets('the phone’s question about the camera takes the app away for a moment', (t) async {
    final (r, o) = await shop(t);
    r.server.accept(o);
    await r.news();
    NoCamera.slow = const Duration(seconds: 2);
    addTearDown(NoCamera.reset);
    await r.go('record', [o.ref]);
    t.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(seconds: 3));
    await r.settle();
    r.hasNot(['Let Malete use your camera', 'The camera didn’t open']);
    expect(r.shows('Start recording'), isTrue);
    expect(NoCamera.opened, 1);
  });

  testWidgets('the camera is given back while the app is away, and opened again after', (t) async {
    final (r, o) = await shop(t);
    r.server.accept(o);
    await r.news();
    addTearDown(NoCamera.reset);
    await r.go('record', [o.ref]);
    await r.tap('Start recording');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump(const Duration(seconds: 20));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await r.settle();
    expect(r.shows('Start recording'), isTrue);
    expect(NoCamera.opened, 2);
  });

  testWidgets('another app has the camera', (t) async {
    final (r, o) = await shop(t);
    r.server.accept(o);
    await r.news();
    NoCamera.broken = true;
    addTearDown(NoCamera.reset);
    await r.go('record', [o.ref]);
    r.has(['The camera didn’t open']);
    NoCamera.broken = false;
    await r.tap('Try again');
    expect(r.shows('Start recording'), isTrue);
  });

  testWidgets('it isn’t in the shop yet: pick a day, postpone, or accept sooner', (t) async {
    final (r, o) = await shop(t);
    await r.go('sale', [o.ref]);
    for (var n = 1; n <= 7; n++) {
      expect(r.shows(n == 1 ? '1 day' : '$n days'), isTrue, reason: '$n');
    }
    expect(r.shows('8 days'), isFalse);
    await r.tap('3 days');
    await r.tap('Tell Musa Ibrahim');
    expect(o.waitDay, greaterThan(now + 2 * day));
    expect(o.accepted, 0);
    r.has(['You’ll have it']);

    // Another day, before that one has come.
    await r.tap('7 days');
    await r.tap('Tell Musa Ibrahim');
    expect(o.waitDay, greaterThan(now + 6 * day));

    await r.open('sales');
    await r.tap('Waiting (1)');
    r.has(['Running shoes']);
    await r.go('sale', [o.ref]);
    await r.tap('Record it');
    await record(r);
    await r.tap('Accept');
    expect(o.accepted, greaterThan(0));
    expect(o.waitDay, 0);
  });

  testWidgets('food: accept, and a biker comes. Nothing is recorded, and there are no days', (t) async {
    final (r, o) = await shop(t, id: 4, what: const [(21, '', 2)]);
    r
      ..has(['Iya Basira Kitchen', 'Smoky jollof rice', 'To cook'])
      ..hasNot(['To record', 'Waiting']);
    await r.go('sale', [o.ref]);
    expect(r.shows('3 days'), isFalse);
    await r.tap('Accept and cook');
    expect(o.stage, 1);
    r
      ..has(['Finding a biker', 'Start cooking'])
      ..hasNot(['ecord']);
    expect(r.server.asked, isNot(contains('seller/order/film')));
  });

  testWidgets('they take it to the buyer themselves, and the delivery fee is theirs', (t) async {
    final (r, o) = await shop(t);
    r.server.ready(o..stage = 0);
    o.stage = 0;
    await r.news();
    await r.go('sale', [o.ref]);
    r.has(['Ready to accept', 'Accept', 'I’ll take it there, +₦1,200']);
    await r.tap('I’ll take it there, +₦1,200');
    expect((o.stage, o.self, r.server.asked.last), (1, true, 'seller/order/accept'));
    r.has(['Take it to Musa Ibrahim', 'You get, with delivery', '₦14,593', 'I’m on my way', 'Call']);
    r.hasNot(['Finding a biker', '4-digit']);
    // They change their mind, and change it back while nobody has come.
    await r.tap('Send a biker instead');
    expect(o.self, isFalse);
    r.has(['Finding a biker', '₦13,393']);
    await r.tap('I’ll take it there, +₦1,200');
    expect(o.self, isTrue);
    await r.tap('I’m on my way');
    r.has(['On your way to Musa Ibrahim']);
    await r.fill('code', '1111');
    await r.tap('Hand it over');
    r.has(['That’s not the code for this order.']);
    await r.fill('code', o.code);
    await r.tap('Hand it over');
    expect(o.stage, 3);
    r.has(['Musa Ibrahim has it', 'We send you ₦14,593 after']);
    await r.back();
    r.has(['₦14,593']);
  });

  testWidgets('a kitchen takes the food there', (t) async {
    final (r, o) = await shop(t, id: 4, what: const [(21, '', 1)]);
    await r.go('sale', [o.ref]);
    r.has(['Accept and cook', 'I’ll take it there, +₦1,000']);
    await r.tap('I’ll take it there, +₦1,000');
    r.has(['Cook it, then take it to Musa Ibrahim', 'I’m on my way']);
    await r.tap('I’m on my way');
    await r.tap('They didn’t take it');
    r.has(['Nobody answered']);
    r.hasNot(['They never came for it']);
  });

  testWidgets('a biker took it a moment before they did', (t) async {
    final (r, o) = await shop(t);
    r.server
      ..accept(o)
      ..ready(o);
    await r.news();
    await r.go('sale', [o.ref]);
    r.has(['Finding a biker', 'I’ll take it there, +₦1,200']);
    r.server.take(o);
    await r.tap('I’ll take it there, +₦1,200');
    expect(o.self, isFalse);
    r.has(['Sani is coming for it']);
  });

  testWidgets('food the buyer collects', (t) async {
    final (r, o) = await shop(t, id: 4, what: const [(21, '', 2)], way: 'pickup');
    await r.go('sale', [o.ref]);
    await r.tap('Accept and cook');
    await r.tap('It’s ready');
    r.has(['Waiting for Musa Ibrahim']);
    await r.fill('code', '1111');
    await r.tap('Hand it over');
    r.has(['That’s not the code for this order']);
    await r.fill('code', '4821');
    await r.tap('Hand it over');
    expect(o.stage, 3);
    r.has(['Musa Ibrahim collected it']);
  });

  testWidgets('it can’t be sent, or wasn’t taken', (t) async {
    final (r, o) = await shop(t);
    await r.go('sale', [o.ref]);
    await r.tap('I can’t send it');
    await r.tap('It’s sold out');
    await r.tap('Cancel the order');
    expect(o.cancelled, 'It’s sold out');
    r.has(['This order was cancelled']);

    final other = r.server.sell(way: 'pickup');
    r.server
      ..accept(other)
      ..ready(other);
    await r.news();
    await r.go('sale', [other.ref]);
    await r.tap('They didn’t take it');
    await r.tap('They changed their mind');
    await r.tap('Cancel the order');
    expect(other.cancelled, 'They changed their mind');
  });

  testWidgets('an order that comes back', (t) async {
    final (r, o) = await shop(t);
    r.server
      ..accept(o)
      ..ready(o)
      ..take(o)
      ..collect(o);
    o.back = 'It’s damaged';
    await r.news();
    await r.go('sale', [o.ref]);
    r.has(['It’s coming back to you']);
    await r.tap('I have it back');
    expect(o.cancelled, isNotEmpty);
  });

  testWidgets('messages, from an order and back', (t) async {
    final (r, o) = await shop(t);
    await r.go('sale', [o.ref]);
    await r.tap('Message Musa Ibrahim');
    expect(r.page, 'chat');
    await r.fill('message', 'Your shoes are ready');
    await r.tap('Send');
    expect((r.server.chats.single['messages']! as List).last['text'], 'Your shoes are ready');
    r.has(['Your shoes are ready']);
    r.server.write(r.server.chats.single, 'Thank you');
    await r.news();
    r.has(['Thank you']);
    await r.open('messages');
    r.has(['Musa Ibrahim', 'Thank you']);
  });

  testWidgets('closing the shop, and going shopping', (t) async {
    final (r, _) = await shop(t);
    await r.tap('Close');
    if (r.sheetOpen) await r.tap('Close', last: true);
    expect(r.server.shop!['open'], isFalse);
    await r.open('desk');
    r.has(['My shop', 'Manage business']);
    await r.tap('Go shopping');
    await r.settle(900);
    expect(r.store.side, Side.market);
    await r.tab('Account');
    await r.tap('My shop');
    await r.settle(900);
    expect(r.store.side, Side.shop);
  });

  testWidgets('choosing days and hours', (t) async {
    final s = Server()..makeSeller();
    (s.shop!['hours']! as Map)['set'] = false;
    final r = await Robot.start(t, side: Side.shop, server: s);
    await r.tap('Choose your working days and hours');
    expect(r.page, 'hours');
    await r.tap('Sunday');
    await r.tap('Closes');
    await r.tap('7 am');
    await r.tap('Save');
    r.has(['Closing time has to be after opening time']);
    await r.tap('Closes');
    await r.tap('6 pm');
    await r.tap('Save');
    expect(r.page, 'today');
    r.hasNot(['Choose your working days and hours']);
    final h = s.shop!['hours']! as Map;
    expect(h['on'], [1, 2, 3, 4, 5, 6]);
    expect((h['opens'], h['closes']), ('9 am', '6 pm'));
  });

  testWidgets('after closing time, and closed by hand', (t) async {
    final (r, _) = await shop(t);
    r.has(['Open until 8 pm']);
    r.server.shut(r.server.shop!['id']! as int);
    await r.news();
    r.has(['Closed', 'Opens tomorrow at 9 am']);
    await r.tap('Opens tomorrow at 9 am');
    expect(r.page, 'hours');
    await r.back();
    await r.open('desk');
    await r.tap('Take orders');
    expect(r.toast, 'Closed for now');
    await r.tap('Take orders');
    expect(r.toast, 'Closed, opens tomorrow at 9${nb}am');
  });

  testWidgets('logging out goes back to the welcome', (t) async {
    final (r, _) = await shop(t);
    await r.open('desk');
    await r.tap('Log out');
    if (r.sheetOpen) await r.tap('Log out', last: true);
    await r.settle(300);
    expect(r.store.who, isNull);
    expect(find.text('Sign in as a seller'), findsOneWidget);
  });
}
