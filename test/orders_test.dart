import 'package:malete_marketplace/widgets/doors.dart';

import 'robot.dart';
import 'scenes.dart';

/// The app, with one paid order in it.
Future<(Robot, Sale)> bought(WidgetTester t, {int shop = 1, List<(int, String, int)> what = const [(11, '41', 1)], String way = 'delivery'}) async {
  final s = Server(), food = shop > 3;
  final o = mine(s, shop: shop, what: what, way: way);
  final r = await Robot.start(t, server: s, member: true, side: food ? Side.food : Side.market);
  await r.go('order', [o.ref]);
  return (r, o);
}

void main() {
  testWidgets('following a delivery from the shop to the door', (t) async {
    final (r, o) = await bought(t);
    r.has(['Sent to Fola Footwear', 'They’ll answer before', 'Paid', 'Accepted', 'On its way', 'Delivered']);
    expect(find.byType(Rider), findsNothing);

    r.server.accept(o);
    await r.news();
    r.has(['Fola Footwear is packing it', 'Your code', '4\n8\n2\n1']);

    r.server.ready(o);
    await r.news();
    r.has(['Finding a biker']);

    r.server.take(o);
    await r.news();
    r.has(['Sani is going to the shop', 'KWL 214 QA']);
    expect(find.byType(Rider), findsOneWidget);
    expect(r.shows('Call'), isTrue);

    r.server.collect(o);
    await r.news();
    r.has(['Sani is bringing it']);
    expect(find.byType(Rider), findsOneWidget);

    r.server.finish(o);
    await r.news();
    await r.settle(2500);
    r.has(['Enjoy it', 'Something wrong? Report it before']);
    expect(r.shows('Call'), isFalse);
    await r.tap('Rate it');
    await r.tap('5 stars');
    await r.tap('Send');
    expect(o.stars, 5);
  });

  for (final (what, shop, item) in const [('market', 1, (11, '41', 1)), ('food', 4, (21, '', 1))]) {
    testWidgets('$what: an order can be cancelled until it’s accepted', (t) async {
      final (r, o) = await bought(t, shop: shop, what: [item]);
      expect(r.shows('Cancel order'), isTrue);
      r.server.accept(o);
      await r.news();
      expect(r.shows('Cancel order'), isFalse);
    });

    testWidgets('$what: money from a cancelled order goes to the wallet', (t) async {
      final (r, o) = await bought(t, shop: shop, what: [item]);
      final paid = '₦${(o.goods + o.fee) ~/ 1000},${'${(o.goods + o.fee) % 1000}'.padLeft(3, '0')}';
      await r.tap('Cancel order');
      r.has(['$paid goes to your wallet right away']);
      await r.tap('Cancel order', last: true);
      expect(o.cancelled, isNotEmpty);
      r.has(['Order cancelled', '$paid is in your wallet']);
      await r.tap('See wallet');
      r.has(['Wallet', paid, 'Money back for ${o.ref}']);
    });

    testWidgets('$what: no answer within the hour cancels it, and says so', (t) async {
      final (r, o) = await bought(t, shop: shop, what: [item]);
      r.server
        ..cancel(o, 'The shop didn’t answer within an hour.')
        ..tell('Your order was cancelled', 'Your money is in your wallet.', '/my/${o.ref}', 'problem');
      await r.news();
      r.has(['Order cancelled', 'The shop didn’t answer within an hour.', 'is in your wallet']);
      expect(r.store.unreadBells, 1);
    });
  }

  testWidgets('cancelling just after the shop accepted is refused', (t) async {
    final (r, o) = await bought(t);
    r.server.accept(o);
    await r.tap('Cancel order');
    await r.tap('Cancel order', last: true);
    expect(o.cancelled, isEmpty);
    expect(r.toast, contains('has accepted this order'));
    expect(r.shows('Cancel order'), isFalse);
  });

  testWidgets('a shop that needs days: waiting, then cancelling', (t) async {
    final (r, o) = await bought(t);
    o
      ..waitDay = now + 3 * day
      ..answerBy = 0;
    await r.news();
    r.has(['Can you wait until', 'or cancel and get your money back']);
    await r.tap('I’ll wait');
    expect(o.waitOk, isTrue);
    expect(r.shows('I’ll wait'), isFalse);
    r.has(['Coming']);
    // They can still change their mind, because the shop hasn't accepted it.
    await r.tap('Cancel order');
    await r.tap('Cancel order', last: true);
    expect(o.cancelled, isNotEmpty);
    expect(r.server.wallet, 16200);
  });

  testWidgets('the shop needs more time than it said', (t) async {
    final (r, o) = await bought(t);
    o
      ..waitDay = now + 2 * day
      ..waitOk = true;
    await r.news();
    expect(r.shows('I’ll wait'), isFalse);
    o
      ..waitDay = now + 5 * day
      ..waitOk = false;
    await r.news();
    expect(r.shows('I’ll wait'), isTrue);
    expect(r.shows('Cancel order'), isTrue);
    r.server.accept(o);
    await r.news();
    expect(r.shows('I’ll wait'), isFalse);
    expect(r.shows('Cancel order'), isFalse);
  });

  testWidgets('collecting it from the shop', (t) async {
    final (r, o) = await bought(t, way: 'pickup');
    r.server
      ..accept(o)
      ..ready(o);
    await r.news();
    r.has(['Ready to collect', 'Your code', 'Collected']);
    expect(r.shows('Call the shop'), isTrue);
    r.server.finish(o);
    await r.news();
    r.has(['You got it']);
  });

  testWidgets('food: cooked, brought, eaten, with nothing recorded', (t) async {
    final (r, o) = await bought(t, shop: 4, what: const [(21, '', 2), (23, '', 1)]);
    r.has(['Sent to Iya Basira Kitchen', 'Sent', 'Cooking', 'On its way', 'Delivered']);
    r.server.accept(o);
    await r.news();
    r.has(['Cooking now']);
    r.server
      ..take(o)
      ..collect(o);
    await r.news();
    r.has(['Sani is bringing it']);
    r.server.finish(o);
    await r.news();
    await r.settle(2500);
    r
      ..has(['Enjoy it'])
      ..hasNot(['video', 'record']);
  });

  testWidgets('reporting a problem', (t) async {
    final (r, o) = await bought(t);
    r.server
      ..accept(o)
      ..ready(o)
      ..take(o)
      ..finish(o);
    await r.news();
    await r.settle(2500);
    await r.tap('Report a problem');
    await r.tap('It’s damaged');
    await r.tap('Report it');
    expect(o.report, contains('damaged'));
    r.has(['We’re looking into it']);
  });

  testWidgets('news arrives with the page open somewhere else', (t) async {
    final s = Server(), o = mine(s);
    final r = await Robot.start(t, server: s, member: true);
    await r.tab('Account');
    r.has(['Sent to Fola Footwear']);
    s
      ..accept(o)
      ..tell('Fola Footwear accepted your order', 'We’ll tell you when it’s on the way.', '/my/${o.ref}');
    await r.news();
    r.has(['Fola Footwear is packing it']);
    await r.go('notes');
    r.has(['Fola Footwear accepted your order']);
    await r.tap('Fola Footwear accepted your order');
    expect(r.page, 'order');
    expect(r.store.unreadBells, 0);
  });
}
