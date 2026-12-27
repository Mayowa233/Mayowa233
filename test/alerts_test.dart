import 'package:clock/clock.dart' show clock;
import 'package:flutter/widgets.dart';

import 'robot.dart';
import 'scenes.dart';

/// Who the phone was last told to listen for.
Object? duty(Robot r) => r.asked.lastWhere((a) => a.$1 == 'duty', orElse: () => ('', null)).$2;

void main() {
  testWidgets('an order that’s days away can wait', (t) async {
    final s = Server(), o = mine(s);
    final r = await Robot.start(t, live: true, server: s, member: true);
    expect(duty(r), 'buyer');
    o
      ..waitDay = now + 3 * day
      ..waitOk = true;
    await r.news();
    expect(duty(r), 'none');
    s.accept(o);
    await r.news();
    expect(duty(r), 'buyer');
  });

  testWidgets('an alert about something that’s gone says so', (t) async {
    final r = await Robot.start(t, live: true, member: true);
    await r.phone('open', '/my/MM-99999');
    r.has(['This has moved on']);
    await r.tap('Go back');
    expect(r.page, 'home');
  });

  testWidgets('the phone listens for whoever is using it', (t) async {
    final r = await Robot.start(t, live: true);
    expect(duty(r), 'none');
    await r.go('login');
    await r.fill('email', Server.email);
    await r.fill('pw', Server.secret);
    await r.tap('Log in', last: true);
    expect(duty(r), 'none', reason: 'Nothing to wait for yet');
    final o = mine(r.server);
    await r.news();
    expect(duty(r), 'buyer');
    r.server
      ..accept(o)
      ..finish(o);
    await r.news();
    expect(duty(r), 'none');
  });

  testWidgets('the phone listens for an answer from a shop, for half a day', (t) async {
    final r = await Robot.start(t, live: true, member: true);
    final c = r.server.chat(shop: 1);
    r.server.write(c, 'We have new shoes.');
    await r.news();
    expect(duty(r), 'none', reason: 'They haven’t written to it');
    void wrote(int hoursAgo) => (c['messages']! as List).add({
          'me': true, 'text': 'Do you have size 42?', 'auto': false, //
          'at': clock.now().subtract(Duration(hours: hoursAgo)).millisecondsSinceEpoch,
        });
    wrote(13);
    await r.news();
    expect(duty(r), 'none');
    wrote(11);
    await r.news();
    expect(duty(r), 'buyer');
  });

  testWidgets('a shop that’s closed is left alone, unless it has an order', (t) async {
    final s = Server()..makeSeller();
    final r = await Robot.start(t, live: true, server: s, side: Side.shop);
    expect(duty(r), 'seller');
    s.shop!['open'] = false;
    await r.news();
    expect(duty(r), 'none');
    s.sell();
    await r.news();
    expect(duty(r), 'seller');
  });

  testWidgets('a biker is only called while they’re working', (t) async {
    final r = await Robot.start(t, live: true, server: Server()..makeBiker(duty: false), side: Side.ride);
    expect(duty(r), 'none');
    await r.tap('Start working');
    expect(duty(r), 'biker');
    expect(r.asked.map((a) => a.$1), contains('askAlerts'));
    await r.tap('Stop working');
    expect(duty(r), 'none');
  });

  testWidgets('alerts that aren’t allowed are explained', (t) async {
    final r = await Robot.start(t, live: true, server: Server()..makeBiker(duty: false), side: Side.ride);
    r.answers['askAlerts'] = false;
    r.answers['alerts'] = {'allowed': false, 'battery': false, 'maker': 'TECNO'};
    await r.tap('Start working');
    expect(r.page, 'alerts');
    r.has(['Show notifications', 'Keep working in the background', 'Allow autostart']);
  });

  testWidgets('tapping an alert opens what it’s about, and stops the ringing', (t) async {
    final s = Server()..makeSeller();
    final r = await Robot.start(t, live: true, server: s, side: Side.shop);
    final o = s.sell();
    await r.phone('open', '/orders/${o.ref}');
    expect(r.asked.map((a) => a.$1), contains('hush'));
    expect(r.page, 'sale');
    r.has([o.ref, 'Running shoes']);
  });

  for (final (url, side, page) in const [
    ('/drive', Side.ride, 'rides'),
    ('/drive/done', Side.ride, 'earned'),
    ('malete://drive', Side.ride, 'rides'),
  ]) {
    testWidgets('$url goes to $page', (t) async {
      final r = await Robot.start(t, live: true, server: Server()..makeBiker(), member: true);
      await r.phone('open', url);
      await r.settle(900);
      expect(r.store.side, side);
      expect(r.page, page);
    });
  }

  testWidgets('an alert that starts the app skips the welcome', (t) async {
    final s = Server(), o = mine(s);
    final r = await Robot.start(t, live: true, server: s, member: true, side: null, welcomed: false);
    await r.phone('open', '/my/${o.ref}');
    await r.settle(400);
    expect(r.page, 'order');
    r.has(['Sent to Fola Footwear']);
  });

  testWidgets('a bell from the phone brings the news at once', (t) async {
    final s = Server()..makeSeller();
    final r = await Robot.start(t, live: true, server: s, side: Side.shop);
    r.hasNot(['Musa Ibrahim']);
    s.sell();
    await r.phone('bell');
    r.has(['New order', 'For Musa Ibrahim']);
  });

  testWidgets('news arrives by itself while the app is open', (t) async {
    final s = Server()..makeBiker();
    final r = await Robot.start(t, live: true, server: s, side: Side.ride);
    r.has(['Waiting for deliveries']);
    final o = s.sell();
    s
      ..accept(o)
      ..ready(o);
    await r.settle(5200);
    r.has(['Ready for pickup']);
  });

  testWidgets('nothing is asked while the app is away', (t) async {
    final r = await Robot.start(t, live: true, side: Side.ride);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    final before = r.server.asked.length;
    await t.pump(const Duration(seconds: 30));
    expect(r.server.asked, hasLength(before));
    expect(r.asked.last, ('awake', false));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await r.settle();
    expect(r.server.asked.length, greaterThan(before));
  });

  testWidgets('trying out a sound', (t) async {
    final r = await Robot.start(t, live: true, side: Side.ride);
    await r.go('alerts');
    await r.tap('New order for pickup');
    expect(r.asked.last, ('try', 'pickup'));
  });
}
