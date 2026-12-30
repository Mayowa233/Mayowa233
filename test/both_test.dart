/// One account with a shop in the Marketplace and a kitchen in Food.
library;

import 'package:shared_preferences/shared_preferences.dart';

import 'robot.dart';

void main() {
  Future<(Robot, Sale, Sale)> both(WidgetTester t, {bool live = false}) async {
    final s = Server()
      ..makeSeller()
      ..makeSecond();
    final r = await Robot.start(t, side: Side.shop, server: s, live: live);
    final shoes = s.sell(), food = s.sell(shop: 4, what: [(s.items.firstWhere((i) => i['shop'] == 4)['id']! as int, '', 1)]);
    await r.news();
    return (r, shoes, food);
  }

  testWidgets('turning from the shop to the kitchen and back', (t) async {
    final (r, shoes, food) = await both(t);
    expect((r.store.counter, r.store.desk!.name, r.store.otherDesk!.name), (Side.market, 'Fola Footwear', 'Iya Basira Kitchen'));
    expect(r.store.newSales.map((o) => o.id), [shoes.ref]);
    // The other side says that something is waiting there.
    expect(find.bySemanticsLabel('Food, 1 new'), findsOneWidget);
    await r.tap('Food');
    expect((r.store.desk!.name, r.server.counter, r.page), ('Iya Basira Kitchen', 'food', 'today'));
    expect(r.store.newSales.map((o) => o.id), [food.ref]);
    r.has(['Iya Basira Kitchen', 'To cook']);
    r.hasNot(['To record']);
    // Every page of the shop is the kitchen's now.
    await r.tab('Orders');
    r.has(['New (1)']);
    r.hasNot(['Waiting']);
    await r.tab('Account');
    r.has(['My kitchen']);
    await r.tap('Take orders');
    expect((r.server.second!['open'], r.server.shop!['open']), (false, true));
    await r.tap('Marketplace');
    r.has(['My shop']);
    expect(r.store.desk!.taking, isTrue);
  });

  testWidgets('an alert opens the shop it’s about', (t) async {
    final (r, shoes, food) = await both(t, live: true);
    await r.phone('open', '/orders/${food.ref}');
    expect((r.page, r.store.counter), ('sale', Side.food));
    await r.tap('Accept and cook');
    expect(food.accepted, greaterThan(0));
    await r.phone('open', '/orders/${shoes.ref}');
    expect((r.page, r.store.counter), ('sale', Side.market));
    final c = r.server.chat(shop: 4, theirs: true);
    r.server.write(c, 'Is there plantain?');
    await r.news();
    await r.phone('open', '/chats/${c['id']}');
    expect((r.page, r.store.counter), ('chat', Side.food));
    r.has(['Is there plantain?']);
    await r.phone('open', '/points?side=market');
    expect((r.page, r.store.counter), ('points', Side.market));
    // Some of it is on the website, which opens here for the right shop.
    r.answers['site'] = {'pass': null, 'go': null};
    String site() => (r.asked.lastWhere((a) => a.$1 == 'site').$2! as Map)['path'] as String;
    for (final (at, opens, side) in const [
      ('/items/5?side=food', '/items/5?side=food', Side.food),
      ('malete://items/new?side=market', '/items/new?side=market', Side.market),
      ('/verify?side=food', '/verify?side=food', Side.food),
      ('malete://shop?side=market', '/shop?side=market', Side.market),
    ]) {
      await r.phone('open', at);
      expect((r.page, r.store.counter, site()), ('today', side, opens));
    }
    // One that came a moment ago, before the phone has heard of it.
    final fresh = r.server.sell(shop: 4, what: [(23, '', 2)]);
    await r.phone('open', '/orders/${fresh.ref}');
    await r.settle(600);
    expect((r.page, r.store.counter), ('sale', Side.food));
    r.has(['Fried plantain']);
  });

  testWidgets('it’s still the same one after the app was closed', (t) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance(), s = Server()
      ..makeSeller()
      ..makeSecond();
    var r = await Robot.start(t, side: Side.shop, server: s, prefs: p);
    await r.tap('Food');
    s.dead = true;
    r = await r.killed();
    // Without a network, both are still on the phone.
    expect((r.store.desk!.name, r.store.otherDesk!.name, r.store.api.counter), ('Iya Basira Kitchen', 'Fola Footwear', 'food'));
  });

  testWidgets('an answer that comes late doesn’t turn it back', (t) async {
    final (r, _, _) = await both(t);
    r.server.waitFor = 400;
    final late = r.store.pull();
    await r.tap('Food');
    await r.settle(900);
    await late;
    await r.settle(900);
    expect(r.store.desk!.name, 'Iya Basira Kitchen');
  });

  testWidgets('someone with one shop can open the other', (t) async {
    final r = await Robot.start(t, side: Side.shop);
    await r.tap('Food');
    expect(r.sheetOpen, isTrue);
    r.has(['Open a kitchen']);
    r.asked.clear();
    // While the website is open, they set it up there.
    r.server.makeSecond();
    await r.tap('Set up my kitchen');
    expect(r.asked.firstWhere((a) => a.$1 == 'site').$2.toString(), contains('/signup?side=food'));
    await r.settle(300);
    expect((r.store.desk!.name, r.page, r.sheetOpen), ('Iya Basira Kitchen', 'today', false));
  });

  testWidgets('changing their mind leaves everything as it was', (t) async {
    final r = await Robot.start(t, side: Side.shop);
    await r.tap('Food');
    await r.tap('Set up my kitchen');
    await r.settle(300);
    expect((r.store.desk!.name, r.page), ('Fola Footwear', 'today'));
  });

  testWidgets('a paused kitchen doesn’t stop the shop', (t) async {
    final s = Server()
      ..makeSeller()
      ..makeSecond()
      ..pausedSide = 'food';
    final r = await Robot.start(t, side: Side.shop, server: s);
    await r.tap('Food');
    expect(r.toast, contains('paused'));
    expect(r.store.desk!.name, 'Fola Footwear');
  });

  testWidgets('new terms are shown in short, and need a yes', (t) async {
    final s = Server()
      ..makeSeller()
      ..agreed = false;
    final r = await Robot.start(t, side: Side.shop, server: s);
    await r.tap('Our terms have changed');
    r.has(['We pay you 1 day after the buyer gets it.', 'Read the full terms']);
    await r.tap('I agree');
    expect((s.agreed, r.sheetOpen), (true, false));
    r.hasNot(['Our terms have changed']);
  });

  testWidgets('points are saved up until launch day', (t) async {
    final s = Server()
      ..makeSeller()
      ..launched = false;
    final r = await Robot.start(t, side: Side.shop, server: s);
    await r.open('points');
    r.has(['points, saved for launch day', 'Get more points']);
    r.hasNot(['Boost an item', 'Boost']);
    s.launched = true;
    await r.news();
    r.has(['Boost an item']);
  });
}
