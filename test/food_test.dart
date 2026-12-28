import 'dart:io';

import 'package:malete_marketplace/logic/text.dart' show naira, nb;
import 'package:malete_marketplace/pages/choose.dart';
import 'package:malete_marketplace/theme.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:malete_marketplace/widgets/dishes.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';
import 'scenes.dart';

/// Like [buyer], but in Food.
void eater(String what, Future<void> Function(Robot r) body, {bool member = false, bool motion = false}) =>
    buyer(what, body, side: Side.food, member: member, motion: motion);

void main() {
  group('choosing a side', () {
    for (final (what, page, seen) in const [
      ('Marketplace.', 'home', 'Fola Footwear'),
      ('Food.', 'fhome', 'What are you eating?'),
    ]) {
      testWidgets('the circle for $what', (t) async {
        final r = await Robot.start(t, side: null);
        expect(find.byType(ChoosePage), findsOneWidget);
        expect(r.nav.choosing, isTrue);
        await r.pick(what);
        expect(find.byType(ChoosePage), findsNothing);
        expect(r.page, page);
        r.has([seen]);
      });
    }

    for (final (size, scale) in const [
      (Size(320, 568), 1.0),
      (Size(320, 568), 1.3),
      (Size(360, 640), 1.0),
      (Size(390, 844), 1.0),
      (Size(430, 932), 1.3),
      (Size(800, 1200), 1.0),
      (Size(740, 360), 1.0),
    ]) {
      testWidgets('the circles fit ${size.width.round()}×${size.height.round()}, text x$scale', (t) async {
        final r = await Robot.start(t, side: null, size: size, textScale: scale);
        final a = t.getRect(r.button('Marketplace.', any: true)), b = t.getRect(r.button('Food.', any: true));
        expect(a.width, b.width);
        expect(a.width, greaterThan(110));
        // Round, so they can sit close without touching.
        expect((a.center - b.center).distance, greaterThan(a.width));
        expect(a.top, greaterThan(t.getRect(find.text('What do you need today?')).top));
        expect(b.bottom, lessThanOrEqualTo(size.height));
        for (final (circle, name) in [(a, 'Marketplace'), (b, 'Food')]) {
          final box = t.getRect(find.text(name).last);
          // Inside the round edge, not only inside the square around it.
          for (final corner in [box.bottomLeft, box.bottomRight]) {
            expect((corner - circle.center).distance, lessThan(circle.width / 2), reason: name);
          }
        }
      });
    }
  });

  group('pictures', () {
    eater('the big dishes roll past by themselves', motion: true, (r) async {
      String middle() => [for (final d in dishes.values) if (r.shows('See ${d.name}')) d.name].single;
      final seen = <String>[middle()];
      for (var i = 0; i < 3; i++) {
        await r.t.pump(const Duration(milliseconds: 3300));
        await r.settle(900);
        seen.add(middle());
      }
      expect(seen.toSet(), hasLength(4), reason: '$seen');

      // They wait while a finger is on them, and for a while after.
      final finger = await r.t.startGesture(r.t.getCenter(find.byType(PageView).first));
      for (var i = 0; i < 4; i++) {
        await r.t.pump(const Duration(milliseconds: 3300));
      }
      expect(middle(), seen.last);
      await finger.cancel();
      await r.t.pump(const Duration(milliseconds: 3300));
      await r.settle(900);
      expect(middle(), seen.last);
      await r.t.pump(const Duration(milliseconds: 4000));
      await r.settle(900);
      expect(middle(), isNot(seen.last));

      // And while another page is in front.
      final now = middle();
      await r.go('settings');
      await r.settle(900);
      await r.t.pump(const Duration(milliseconds: 3300));
      await r.t.pump(const Duration(milliseconds: 3300));
      r.nav.back();
      await r.settle(900);
      expect(middle(), now);
    });

    eater('they stand still for people who want less movement', (r) async {
      expect(r.shows('See Smoky jollof rice'), isTrue);
      await r.t.pump(const Duration(seconds: 12));
      await r.settle();
      expect(r.shows('See Smoky jollof rice'), isTrue);
    });

    eater('a dish without a photo has our drawing, and can be ordered', member: true, (r) async {
      await r.go('kitchen', ['4']);
      r.has(['Menu', 'Amala and ewedu', 'Cold zobo']);
      final pictures = {for (final p in r.t.widgetList<RoundPic>(find.byType(RoundPic))) p.photo};
      expect(pictures, containsAll(['/img/dish-swallow.webp', '/img/dish-drinks.webp']));
      expect(dishes['25']!.hasPhoto, isFalse);
      expect(dishes['21']!.hasPhoto, isTrue);
      await r.tap('Add Cold zobo');
      await r.go('basket');
      r.has(['Cold zobo', '₦600']);
    });

    test('every drawing and every sample has its file', () {
      for (final name in [...dishDrawings.values, for (final d in sampleDishes.values) d.picture, 'c-kitchen']) {
        expect(File('assets/img/$name.webp').existsSync(), isTrue, reason: name);
      }
    });
  });

  group('switching', () {
    buyer('each side stays where it was', (r) async {
      await r.tab('Saved');
      await r.tap('Switch to Food');
      expect(r.page, 'fhome');
      await r.tab('Orders');
      await r.tap('Switch to Marketplace');
      expect(r.page, 'saved');
      await r.tap('Switch to Food');
      expect(r.page, 'forders');
    });

    buyer('the button is in the same place on every main page', (r) async {
      final spots = <Offset>{};
      for (final p in ['home', 'categories', 'saved', 'cart', 'account']) {
        await r.open(p);
        spots.add(r.t.getCenter(r.button('Switch to Food')));
      }
      for (final p in ['fhome', 'fsearch', 'forders', 'faccount']) {
        await r.open(p);
        spots.add(r.t.getCenter(r.button('Switch to Marketplace')));
      }
      expect({for (final s in spots) s.dx}, hasLength(1));
      for (final s in spots) {
        expect(s.dy, closeTo(spots.first.dy, 4));
      }
    });

    buyer('a circle grows over the old side, then the old side rests', motion: true, (r) async {
      await r.t.tap(r.button('Switch to Food'));
      await r.t.pump();
      await r.t.pump(const Duration(milliseconds: 300));
      expect(r.nav.crossing, isNotNull);
      expect(find.text('Shops in Malete'), findsOneWidget, reason: 'the shop is still behind it');
      expect(find.text('What are you eating?'), findsOneWidget);
      await r.t.pump(const Duration(milliseconds: 500));
      await r.settle();
      expect(r.nav.crossing, isNull);
      expect(find.text('Shops in Malete'), findsNothing);
      // Back and forth before it has finished.
      await r.pick('Switch to Marketplace');
      await r.t.pump(const Duration(milliseconds: 80));
      r.nav.cross(Side.food, from: const Offset(300, 60));
      await r.t.pump(const Duration(milliseconds: 80));
      r.nav.cross(Side.market, from: const Offset(300, 60));
      await r.t.pump();
      await r.settle(900);
      expect(r.nav.crossing, isNull);
      expect(r.page, 'home');
    });

    eater('shared pages take the colours of the side they’re opened from', (r) async {
      Color page() => r.t.widget<Scaffold>(r.within(find.byType(Scaffold))).backgroundColor!;
      await r.go('settings');
      expect(page(), F.page);
      await r.open('home', 'shops');
      expect(r.store.side, Side.market);
      expect(page(), C.page);
    });

    eater('logging in comes back to Food', (r) async {
      await r.tab('Account');
      await r.tap('Log in');
      await r.fill('email', Server.email);
      await r.fill('pw', Server.secret);
      await r.tap('Log in', last: true);
      await r.settle(600);
      expect(r.page, 'faccount');
      r.has(['Aisha Bello', 'My addresses']);
      await r.tap('Log out');
      if (r.sheetOpen) await r.tap('Log out', last: true);
      expect(r.page, 'faccount');
      expect(r.shows('Create account'), isTrue);
    });
  });

  group('ordering', () {
    eater('from the first look to the kitchen having it', member: true, (r) async {
      await r.tap('Add Smoky jollof rice');
      expect(r.store.foodCount, 1);
      expect(find.byType(BasketBar), findsOneWidget);

      await r.go('kitchen', ['4']);
      await r.tap('Egusi and pounded yam');
      expect(r.page, 'dish');
      r.has(['Which one?', 'Small', 'Large']);
      await r.tap('Large');
      await r.tap('One more');
      await r.tap('Add, ₦5,600');
      expect(r.page, 'kitchen');
      await r.pick('View your order, 3 items, ₦7,800');
      expect(r.page, 'basket');
      r.has(['Smoky jollof rice', 'Egusi and pounded yam', 'Large', '₦7,800', '₦1,200', '₦9,000']);

      await r.tap('Change Egusi and pounded yam');
      await r.tap('Small');
      await r.tap('Save, ₦5,600');
      expect(r.page, 'basket');
      r.has(['Small']);
      await r.fill('note 4', 'No onions');
      await r.tap('Continue');
      expect(r.page, 'fwhere');
      await r.fill('name', '');
      await r.fill('phone', '');
      await r.tap('Save');
      r.has(['Enter your full name', 'Enter an 11-digit number', 'Say where']);
      await r.fill('name', 'Aisha Bello');
      await r.fill('phone', '08030000000');
      await r.fill('address', 'Block C, Room 4');
      await r.tap('Save');
      if (r.page == 'basket') await r.tap('Pay ₦9,000');
      expect(r.page, 'transfer');
      r.has(['₦9,000', '5012345678']);
      expect(r.store.food, isEmpty);
      final o = r.server.orders.single;
      expect((o.way, o.note, o.place), ('delivery', 'No onions', 'Block C, Room 4'));
      r.server.confirm();
      await r.news();
      await r.tap('Follow it');
      expect(r.page, anyOf('forders', 'order'));
    });

    eater('collecting it is free and needs no address', member: true, (r) async {
      fillBasket(r);
      await r.go('basket');
      await r.tap('I’ll collect it');
      if (r.shows('Continue')) {
        await r.tap('Continue');
        r.hasNot(['Hostel or house address']);
        await r.fill('name', 'Aisha Bello');
        await r.fill('phone', '08030000000');
        await r.tap('Save');
      }
      await r.tap('Pay ₦8,000');
      expect(r.page, 'transfer');
      expect(r.server.orders.single.way, 'pickup');
    });

    eater('a guest logs in on the way to paying', (r) async {
      fillForm(r);
      fillBasket(r);
      await r.go('basket');
      await r.tap('Pay ₦9,200');
      expect(r.page, 'login');
      await r.fill('email', Server.email);
      await r.fill('pw', Server.secret);
      await r.enter();
      await r.settle(400);
      // They had already said to pay, so the order is placed.
      expect(r.store.side, Side.food);
      expect(r.page, 'transfer');
      expect(r.server.orders.single.lines, hasLength(3));
    });

    eater('food from two kitchens, each with its own delivery', member: true, (r) async {
      r.server
        ..shut(5, false)
        ..give(2000, 'Money back for MM-20001');
      await r.store.refresh();
      fillForm(r);
      fillBasket(r);
      await r.go('dish', ['24']);
      await r.tap('Add, ₦6,500');
      expect(r.store.foodCount, 5);
      await r.go('basket');
      r.has(['Iya Basira Kitchen', 'The Oven Boys', 'Delivery from 2 kitchens', '₦2,400', '₦2,000']);
      r.hasNot(['Goes well with it', 'Closed now']);
      // 8,000 for the food, 6,500 for the pizza, a trip for each, and what the wallet has.
      expect(r.shows('Pay ₦14,900'), isTrue);
      await r.tap('I’ll collect it', at: 1);
      expect(r.shows('Pay ₦13,700'), isTrue);
      r.hasNot(['Delivery from 2 kitchens']);
      await r.fill('note 4', 'No onions');
      await r.tap('Pay ₦13,700');
      expect(r.page, 'transfer');
      expect([for (final o in r.server.orders.reversed) (o.shop['id'], o.way, o.note, o.fee)], [(4, 'delivery', 'No onions', 1200), (5, 'pickup', '', 0)]);
      expect(r.store.food, isEmpty);
      expect(r.store.ways, isEmpty);
      expect(r.store.foodNotes, isEmpty);
    });

    eater('money back from the Marketplace pays for food, and the other way round', member: true, (r) async {
      final shoes = mine(r.server);
      r.server.cancel(shoes, 'It’s sold out');
      await r.news();
      final had = r.store.mine!.wallet;
      expect(had, greaterThan(9200));
      fillForm(r);
      fillBasket(r);
      await r.go('basket');
      await r.tap('Pay from wallet');
      r.has(['Order placed']);
      expect(r.server.wallet, had - 9200);
      await r.go('wallet');
      r.has([naira(had - 9200), 'Order food']);
      r.server.cancel(r.server.orders.first, 'We can’t make it today');
      await r.news();
      r.nav.cross(Side.market);
      await r.settle(900);
      await r.go('wallet');
      r.has([naira(had), 'Shop']);
      expect(r.store.side, Side.market);
    });

    eater('a closed kitchen’s food waits on the plate', member: true, (r) async {
      fillForm(r);
      fillBasket(r);
      await r.go('kitchen', ['5']);
      r.has(['Opens tomorrow at 9 am']);
      await r.tap('Add Pepperoni pizza');
      expect(r.toast, 'Added. The Oven Boys opens tomorrow at 9${nb}am');
      await r.go('basket');
      r.has(['Closed now', 'Pepperoni pizza', 'Opens tomorrow at 9 am', 'Remind me']);
      await r.tap('Pay ₦9,200');
      expect(r.page, 'transfer');
      expect(r.server.orders.single.shop['id'], 4);
      expect([for (final l in r.store.food) l.dish], ['24']);

      await r.go('basket');
      expect(r.enabled('Opens tomorrow at 9 am'), isFalse);
      r.hasNot(['To pay']);
      r.server.shut(5, false);
      await r.store.pullFront();
      await r.settle();
      expect(r.shows('Pay ₦7,700'), isTrue);
    });

    eater('taking the last one out can be undone', (r) async {
      fillBasket(r);
      await r.go('basket');
      final n = r.store.food.length;
      await r.tap('One less Fried plantain');
      expect(r.store.food, hasLength(n - 1));
      await r.tapToast();
      expect(r.store.food, hasLength(n));
    });

    eater('a dish that’s finished can’t be added', (r) async {
      ((r.server.items.firstWhere((i) => i['id'] == 24)['stock']! as List).single as Map)['left'] = 0;
      await r.store.pullFront();
      await r.go('kitchen', ['5']);
      expect(r.shows('Add Pepperoni pizza'), isFalse);
      await r.tap('Pepperoni pizza');
      expect(r.enabled('Finished for today'), isFalse);
    });

    eater('ordering the same again', member: true, (r) async {
      final o = mine(r.server, shop: 4, what: const [(21, '', 2)]);
      r.server
        ..accept(o)
        ..finish(o);
      await r.news();
      await r.tab('Orders');
      await r.tap('Buy Smoky jollof rice again');
      expect(r.page, 'basket');
      expect(r.store.foodCount, 2);
    });
  });

  group('finding food', () {
    eater('kinds change the page without leaving it', (r) async {
      await r.tap('Swallow');
      expect(r.page, 'fhome');
      r.has(['Egusi and pounded yam']);
      r.hasNot(['Fried plantain']);
    });

    eater('the search page', (r) async {
      await r.tap('Search food or a kitchen');
      await r.settle(100);
      expect(r.page, 'fsearch');
      final box = find.byKey(const ValueKey('search'));
      expect(r.t.widget<TextField>(box).focusNode!.hasFocus, isTrue);
      await r.t.enterText(box, 'jolof');
      await r.settle();
      r.has(['Smoky jollof rice']);
      await r.t.enterText(box, 'laptop');
      await r.settle();
      r.has(['Nobody is cooking “laptop”']);
    });

    eater('chips jump to a part of the menu', (r) async {
      await r.go('kitchen', ['4']);
      bool lit(String s) => (r.button(s).evaluate().first.widget as Tap).selected ?? false;
      expect(lit('Rice'), isTrue);
      expect(lit('Swallow'), isFalse);
    });
  });

  eater('everything still moves and settles with animations on', member: true, motion: true, (r) async {
    fillForm(r);
    fillBasket(r);
    final o = mine(r.server, shop: 4, what: const [(21, '', 2)]);
    await r.news();
    Future<void> watch() async {
      for (var i = 0; i < 12; i++) {
        await r.t.pump(const Duration(milliseconds: 100));
      }
    }

    for (final (n, a) in [
      ('kitchen', ['4']),
      ('dish', ['22']),
      ('basket', <String>[]),
      ('order', [o.ref]),
    ]) {
      await r.go(n, a);
      await watch();
      expect(r.page, n);
    }
    for (final step in [r.server.accept, r.server.take, r.server.collect, r.server.finish]) {
      step(o);
      await r.news();
      await watch();
    }
    r.has(['Enjoy it']);
  });
}
