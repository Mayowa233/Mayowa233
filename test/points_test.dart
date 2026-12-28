import 'robot.dart';

Future<Robot> seller(WidgetTester t, {int id = 1, void Function(Server s)? also}) {
  final s = Server()..makeSeller(id: id);
  also?.call(s);
  return Robot.start(t, server: s, side: Side.shop);
}

void main() {
  testWidgets('the first page has the points, and they open', (t) async {
    final r = await seller(t);
    await r.tap('20 points');
    expect(r.page, 'points');
    r.has(['20', 'Boost an item', 'Get more points', 'Get verified', '+30', 'On every order', 'Video matches 90% or more', 'History', 'Set your opening hours']);
    await r.back();
    expect(r.page, 'today');
  });

  testWidgets('from the shop’s own page too', (t) async {
    final r = await seller(t);
    await r.open('desk');
    await r.tap('Points');
    expect(r.page, 'points');
  });

  testWidgets('more points a day, for as long as they like', (t) async {
    final r = await seller(t, also: (s) => s
      ..earn('badge', 80)
      ..boost(12, 60));
    await r.go('points');
    // What has the most is on top.
    r.has(['60 a day until', 'First in Shoes 100% of the time']);
    expect(r.t.getCenter(find.text('Classic slip-on')).dy, lessThan(r.t.getCenter(find.text('Running shoes')).dy));
    await r.tap('Boost Running shoes');
    r.has(['You have 100 points', 'Points a day', '20', 'First in Shoes', '25% of the time', 'First in Marketplace', '22% of the time', 'Boost for 20 points']);
    expect(r.enabled('Fewer points'), isFalse);
    await r.tap('More points');
    r.has(['30', '33% of the time', '29% of the time', 'Boost for 30 points']);
    for (var i = 0; i < 3; i++) {
      await r.tap('More points');
    }
    r.has(['60', '50% of the time']);
    await r.tap('Fewer points');
    r.has(['50', 'Boost for 50 points']);
    // Three days of it is more than there is.
    await r.tap('3 days');
    r.has(['33', 'Boost for 99 points']);
    expect(r.enabled('More points'), isFalse);
    expect(r.enabled('7 days'), isFalse);
    await r.tap('Boost for 99 points');
    expect(r.toast, 'Running shoes is boosted');
    expect(r.sheetOpen, isFalse);
    expect(r.server.sum, 1);
    expect(r.server.boosted(11)!['power'], 33);
    r.has(['33 a day until', 'First in Shoes 35% of the time', 'Boosted Running shoes', '33 a day for 3 days', '−99']);
  });

  testWidgets('points can be added to what’s boosted already', (t) async {
    final r = await seller(t, also: (s) => s
      ..earn('badge', 30)
      ..boost(11, 40, now + 2 * day)
      ..boost(12, 60));
    await r.go('points');
    await r.tap('Add points to Running shoes');
    r.has(['On top of 40 now', '50% of the time']);
    await r.tap('Boost for 20 points');
    expect(r.server.boosted(11)!['power'], 60);
    r.has(['60 a day until', 'First in Shoes 50% of the time']);
  });

  testWidgets('with too few points it says how many are missing', (t) async {
    final r = await seller(t, also: (s) => s.points.removeLast());
    await r.go('points');
    await r.tap('Boost Running shoes');
    expect(r.enabled('10 more points needed'), isFalse);
    expect(r.enabled('More points'), isFalse);
    expect(r.enabled('3 days'), isFalse);
  });

  testWidgets('no points at all, or less than none, is fine too', (t) async {
    final r = await seller(t, also: (s) => s.points
      ..clear()
      ..add({'what': 'x', 'name': 'Order delivered', 'about': '', 'sum': -12, 'at': now}));
    await r.go('points');
    await r.tap('Boost Running shoes');
    expect(r.enabled('32 more points needed'), isFalse);
    expect(r.t.takeException(), isNull);
  });

  testWidgets('the server has the last word', (t) async {
    final r = await seller(t);
    await r.go('points');
    await r.tap('Boost Running shoes');
    r.server.points.clear();
    await r.tap('Boost for 20 points');
    expect(r.toast, 'You don’t have enough points for that yet.');
    expect(r.server.boosted(11), isNull);
  });

  testWidgets('news about points opens them', (t) async {
    final r = await seller(t, also: (s) => s.tell('You got 50 points', 'You helped a new seller', '/points', 'points'));
    r.nav.openUrl('/points');
    await r.settle();
    expect(r.page, 'points');
    await r.back();
    expect(r.page, 'today');
  });

  testWidgets('hours and the rest open where they’re done', (t) async {
    final r = await seller(t, also: (s) => s.points.removeWhere((p) => p['what'] == 'hours'));
    r.answers['site'] = null;
    await r.go('points');
    await r.tap('Set your opening hours');
    expect(r.page, 'hours');
    await r.back();
    await r.tap('Get verified');
    expect(r.asked.where((a) => a.$1 == 'site').single.$2.toString(), contains('/verify'));
  });

  testWidgets('a great video and a fast answer say what they gave', (t) async {
    final r = await seller(t, also: (s) => s.sell(what: const [(11, '41', 1)])
      ..video = '/private/video1'
      ..score = 93);
    await r.go('sale', [r.server.orders.first.ref]);
    await r.tap('Accept');
    expect(r.toast, contains('+7 points'));
    expect(r.store.desk!.points, 27);
  });

  testWidgets('a kitchen has dishes, and nothing about videos', (t) async {
    final r = await seller(t, id: 4);
    await r.go('points');
    r.has(['Boost a dish', 'Smoky jollof rice', 'Accept an order in 10 minutes']);
    r.hasNot(['Video matches', 'Cold zobo']);
    await r.tap('See all');
    r.has(['Cold zobo']);
  });
}
