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

  testWidgets('boosting an item uses points', (t) async {
    final r = await seller(t, also: (s) => s.earn('badge', 30));
    await r.go('points');
    await r.tap('Boost Running shoes');
    r.has(['You have 50 points', '1 day', '3 days', '7 days']);
    expect(r.enabled('Boost'), isFalse, reason: 'Nothing is chosen yet');
    expect(r.enabled('7 days for 100 points'), isFalse);
    await r.tap('3 days for 50 points');
    await r.tap('Boost');
    expect(r.toast, 'Running shoes is boosted');
    expect(r.sheetOpen, isFalse);
    expect(r.server.sum, 0);
    expect(r.server.boosted(11), isTrue);
    r.has(['Until', 'Boosted Running shoes', '−50']);
    expect(r.shows('Add days to Running shoes'), isTrue);
  });

  testWidgets('with too few points it says how many are missing', (t) async {
    final r = await seller(t, also: (s) => s.points.removeLast());
    await r.go('points');
    await r.tap('Boost Running shoes');
    expect(r.shows('10 more points needed'), isTrue);
    expect(r.enabled('10 more points needed'), isFalse);
    expect(r.enabled('1 day for 20 points'), isFalse);
  });

  testWidgets('the server has the last word', (t) async {
    final r = await seller(t);
    await r.go('points');
    await r.tap('Boost Running shoes');
    await r.tap('1 day for 20 points');
    r.server.points.clear();
    await r.tap('Boost');
    expect(r.toast, 'You don’t have enough points for that yet.');
    expect(r.server.boosted(11), isFalse);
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
