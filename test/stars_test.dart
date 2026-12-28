import 'package:malete_marketplace/data/catalog.dart';
import 'package:malete_marketplace/logic/picks.dart';
import 'package:malete_marketplace/logic/search.dart';
import 'package:malete_marketplace/pages/home.dart';
import 'package:malete_marketplace/widgets/cards.dart';
import 'package:malete_marketplace/widgets/common.dart' show Rated;
import 'package:malete_marketplace/widgets/dishes.dart';
import 'package:malete_marketplace/widgets/reviews.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';
import 'scenes.dart';

/// Opens on a side where people have bought for a while.
Future<Robot> liked(WidgetTester t, {Side side = Side.market, bool motion = false, void Function(Server s)? also}) {
  final s = Server()..liked();
  also?.call(s);
  return Robot.start(t, server: s, side: side, member: true, motion: motion);
}

void main() {
  group('stars', () {
    testWidgets('are on everything in the marketplace', (t) async {
      final r = await liked(t);
      final cards = r.within(find.byType(ProductCard));
      expect(cards, findsWidgets);
      for (final e in [...cards.evaluate(), ...r.within(find.byType(ShopCard)).evaluate()]) {
        expect(find.descendant(of: find.byWidget(e.widget), matching: find.byType(Rated)), findsOneWidget);
      }
      // The slider too.
      r.has(['4.5 (14)']);
      expect(find.byType(ItemWheel), findsOneWidget);
    });

    testWidgets('are on everything in Food', (t) async {
      final r = await liked(t, side: Side.food);
      r.has(['Smoky jollof rice', '4.5 (38)']);
      for (final kind in [DishBit, DishRow]) {
        if (kind == DishRow) await r.go('kitchen', ['4']);
        final all = r.within(find.byType(kind));
        expect(all, findsWidgets);
        for (final e in all.evaluate()) {
          expect(find.descendant(of: find.byWidget(e.widget), matching: find.byType(Rated)), findsOneWidget);
        }
      }
    });

    eater('say New until somebody has rated it', (r) async {
      r.has(['New']);
      await r.go('dish', ['25']);
      r.has(['New']);
      r.hasNot(['Reviews']);
    });

    testWidgets('open what people said about a dish', (t) async {
      final r = await liked(t, side: Side.food);
      await r.go('dish', ['21']);
      r.has(['4.5 (38 reviews)', 'See all 38']);
      await r.tap('4.5 (38 reviews)');
      expect(r.page, 'reviews');
      expect(r.nav.side, Side.food);
      r.has(['38 reviews', 'Very good, and it came fast.']);
      final all = r.within(find.byType(ReviewCard)).evaluate().length;
      await r.tap('reviews with 4 stars');
      expect(r.within(find.byType(ReviewCard)).evaluate().length, lessThan(all));
      await r.back();
      expect(r.page, 'dish');
    });

    testWidgets('open what people said about a kitchen', (t) async {
      final r = await liked(t, side: Side.food);
      await r.go('kitchen', ['4']);
      await r.tap('See the reviews');
      expect(r.page, 'reviews');
      r.has(['82 reviews']);
    });
  });

  group('rating on the front page', () {
    for (final (side, shop, item) in const [(Side.market, 1, (11, '41', 1)), (Side.food, 4, (21, '', 1))]) {
      testWidgets(side.name, (t) async {
        final s = Server(), o = mine(s, shop: shop, what: [item]);
        final r = await Robot.start(t, server: s, side: side, member: true);
        expect(find.byType(RateCard), findsNothing, reason: 'It hasn’t come yet');
        s
          ..accept(o)
          ..ready(o)
          ..finish(o);
        await r.news();
        r.has(['How was it?']);
        await r.tap('4 stars');
        expect(r.sheetOpen, isTrue);
        await r.tap('Send');
        expect(o.stars, 4);
        await r.settle(400);
        expect(find.byType(RateCard), findsNothing);
        // Others see it as soon as the shelves are fetched again.
        expect(side == Side.food ? dishes['21']!.count : products['11']!.count, side == Side.food ? 1 : 3);
      });
    }

    testWidgets('can wait, and doesn’t ask again', (t) async {
      final s = Server(), o = mine(s);
      s
        ..accept(o)
        ..ready(o)
        ..finish(o);
      final r = await Robot.start(t, server: s, member: true);
      await r.tap('Not now');
      expect(find.byType(RateCard), findsNothing);
      await r.news();
      expect(find.byType(RateCard), findsNothing);
      expect(o.stars, 0);
    });

    testWidgets('a test order isn’t rated', (t) async {
      final s = Server(), o = mine(s)..test = true;
      s
        ..accept(o)
        ..ready(o)
        ..finish(o);
      await Robot.start(t, server: s, member: true);
      expect(find.byType(RateCard), findsNothing);
    });
  });

  group('the front pages', () {
    testWidgets('closed shops and what’s sold out come last', (t) async {
      final r = await liked(t, also: (s) => s.shut(3));
      for (var i = 0; i < 30; i++) {
        r.store.luck = i;
        final open = [for (final p in r.store.pickItems()) shops[p.shop]!.open];
        expect(open, [...open]..sort((a, b) => a == b ? 0 : a ? -1 : 1));
        expect(r.store.pickItems().any((p) => p.sold), isFalse);
        expect(r.store.pickShops().last.id, '3');
        // The Oven Boys are closed.
        expect(r.store.pickDishes().last.id, '24');
        expect(r.store.pickKitchens('Popular').last.id, '5');
      }
    });

    testWidgets('the marketplace slider moves by itself, and opens what’s on it', (t) async {
      final r = await liked(t, motion: true);
      String middle() => [
        for (final p in products.values)
          if (r.within(find.byType(PageView)).evaluate().isNotEmpty &&
              r.t.getRect(find.byType(ItemWheel)).overlaps(
                find.bySemanticsLabel(RegExp('^${RegExp.escape(p.name)}, .*(stars|no reviews yet)\$')).evaluate().isEmpty
                    ? Rect.zero
                    : r.t.getRect(find.bySemanticsLabel(RegExp('^${RegExp.escape(p.name)}, .*(stars|no reviews yet)\$')).first),
              ))
            p.id,
      ].first;
      final a = middle();
      await r.t.pump(const Duration(milliseconds: 4300));
      await r.settle(900);
      expect(middle(), isNot(a));
      await r.t.tap(find.byType(ItemWheel));
      await r.settle(900);
      expect(r.page, 'product');
    });

    testWidgets('new things come in without moving the one being looked at', (t) async {
      final r = await liked(t, side: Side.food);
      expect(r.shows('See Smoky jollof rice'), isTrue);
      r.server.addItem(27, 4, 'Moi moi', 'Snacks', 500, [], left: 9);
      r.server.items.removeWhere((i) => i['id'] == 23);
      await r.store.pullFront();
      await r.settle();
      expect(r.shows('See Smoky jollof rice'), isTrue);
      expect(dishes.containsKey('27'), isTrue);

      // It's taken off the menu while it's being looked at.
      r.server.items.removeWhere((i) => i['id'] == 21);
      await r.store.pullFront();
      await r.settle();
      expect(r.shows('Smoky jollof rice'), isFalse);
      expect(t.takeException(), isNull);
      // Down to one, and back to many.
      final rest = [...r.server.items];
      r.server.items.removeWhere((i) => i['shop'] == 4 && i['id'] != 26);
      r.server.items.removeWhere((i) => i['shop'] == 5);
      await r.store.pullFront();
      await r.settle();
      expect(r.shows('See Cold zobo'), isTrue);
      r.server.items
        ..clear()
        ..addAll(rest);
      await r.store.pullFront();
      await r.settle();
      await r.settle();
      expect(t.takeException(), isNull);
      expect([for (final d in dishes.values) if (r.shows('See ${d.name}')) d.name], hasLength(1));
    });

    testWidgets('the kind being looked at can run out', (t) async {
      final r = await liked(t, side: Side.food);
      await r.tap('Drinks');
      expect(r.shows('See Cold zobo'), isTrue);
      r.server.items.removeWhere((i) => i['id'] == 26);
      await r.store.pullFront();
      await r.settle();
      expect(t.takeException(), isNull);
      r.has(['Kitchens near you']);
    });
  });

  group('boosted', () {
    testWidgets('goes to the top of what was searched for, and only there', (t) async {
      final r = await liked(t, also: (s) => s.boosts[12] = now + day);
      List<String> ids(String q) => [for (final p in r.store.inOrder(search(q).items)) p.id];
      expect(products['12']!.boost, isTrue);
      expect(ids('shoe'), ['12', '11']);
      expect(ids('mug'), ['14']);
      // Not when they asked for the cheapest.
      expect([for (final p in sorted(products.values, 'Lowest price')) p.id].first, '14');
      await r.go('list', ['Results', 'shoe']);
      expect(r.t.getCenter(find.text('Classic slip-on')).dx, lessThan(r.t.getCenter(find.text('Running shoes')).dx));
      // Nothing on it says so.
      r.hasNot(['Promoted', 'Boost']);
    });

    testWidgets('two shops with the same thing take turns', (t) async {
      final r = await liked(t, also: (s) {
        s
          ..addItem(31, 2, 'Orange juice', 'Drinks', 900, [], left: 9)
          ..addItem(32, 3, 'Fresh orange juice', 'Drinks', 900, [], left: 9)
          ..boosts[31] = now + day
          ..boosts[32] = now + day;
      });
      final first = <String>{};
      for (var i = 0; i < 40; i++) {
        r.store.luck = i;
        final l = [for (final p in r.store.inOrder(search('juice').items)) p.id];
        expect(l.take(2).toSet(), {'31', '32'});
        first.add(l.first);
      }
      expect(first, {'31', '32'});
      // A closed shop's boost waits until it opens.
      r.server.shut(3);
      await r.store.pullFront();
      for (var i = 0; i < 20; i++) {
        r.store.luck = i;
        expect(r.store.inOrder(search('juice').items).first.id, '31');
      }
    });

    testWidgets('the results stay as they are while somebody is looking', (t) async {
      final r = await liked(t);
      await r.go('list', ['Under ₦5,000']);
      final before = r.text;
      r.store
        ..mixedAt = DateTime(2026, 12, 29, 17)
        ..changed();
      await r.settle();
      expect(r.text, before);
    });

    testWidgets('goes to the top in Food search', (t) async {
      final r = await liked(t, side: Side.food, also: (s) => s.boosts[25] = now + day);
      final found = r.store.findFood('swallow').dishes;
      expect([for (final d in found) d.id].first, '25');
      expect(found.length, greaterThan(1));
    });

    testWidgets('ends by itself', (t) async {
      await liked(t, also: (s) => s.boosts[12] = now - 1);
      expect(products['12']!.boost, isFalse);
    });
  });
}

void eater(String what, Future<void> Function(Robot r) body) => buyer(what, body, side: Side.food);
