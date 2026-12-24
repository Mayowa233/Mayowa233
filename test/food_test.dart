import 'dart:convert';

import 'package:malete_marketplace/actions.dart';
import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/logic/food.dart';
import 'package:malete_marketplace/logic/store.dart';
import 'package:malete_marketplace/pages/choose.dart';
import 'package:malete_marketplace/theme.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:malete_marketplace/widgets/pic.dart';
import 'package:malete_marketplace/widgets/plate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'layout_test.dart' show eat, fillForm, fillPlate;
import 'robot.dart';

/// Says the money was sent, and waits for the bank.
Future<void> pay(Robot r) async {
  await r.tap('I’ve sent the money');
  await r.settle(2000);
}

/// Like [buyer], but in Food.
void eater(String what, Future<void> Function(Robot r) body, {bool member = false, bool motion = false}) =>
    testWidgets(what, (t) async {
      await body(await Robot.start(t, side: Side.food, member: member, motion: motion));
    });

void main() {
  test('every dish has a photo, a kitchen and a kind that’s on the home page', () {
    for (final d in dishes.values) {
      expect(imgSizes, contains(d.picture), reason: d.id);
      expect(kitchens, contains(d.kitchen), reason: d.id);
      expect([for (final k in foodKinds) k.$1], containsAll(d.kinds), reason: d.id);
      // Each choice is kept by its name, so a dish can't have two with the same one.
      final names = [for (final a in d.asks) for (final (n, _) in a.options) n];
      expect(names.toSet().length, names.length, reason: d.id);
    }
    for (final k in kitchens.values) {
      expect(imgSizes, contains(k.cover));
      expect(dishes[k.known]!.kitchen, k.id);
    }
    for (final (name, dish) in foodKinds) {
      expect(dishes, contains(dish));
      expect(dishes.values.where((d) => d.kinds.contains(name)).length, greaterThan(1), reason: name);
    }
  });

  group('choosing a side', () {
    testWidgets('two circles after the welcome page, and the choice is kept', (t) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final r = await Robot.start(t, welcomed: false, side: null, prefs: prefs);
      await t.tap(find.text('Get started'));
      await r.settle(300);
      expect(find.byType(ChoosePage), findsOneWidget);
      expect(r.nav.choosing, isTrue);
      expect(r.button('Marketplace.', any: true), findsOneWidget);
      await r.pick('Food.');
      expect(find.byType(ChoosePage), findsNothing);
      expect(r.page, 'fhome');
      r.has(['What are you eating?']);
      await r.settle();
      expect(Store(prefs: prefs).side, Side.food);
    });

    testWidgets('Marketplace opens the shops', (t) async {
      final r = await Robot.start(t, side: null);
      await r.pick('Marketplace.');
      expect(r.page, 'home');
      r.has(['New today']);
    });

    testWidgets('people who log in first are asked afterwards', (t) async {
      final r = await Robot.start(t, welcomed: false, side: null);
      await t.tap(find.text('Log in'));
      await r.settle(300);
      expect(r.page, 'login');
      expect(find.byType(ChoosePage), findsNothing);
      await r.back();
      await r.settle(300);
      expect(find.byType(ChoosePage), findsOneWidget);
    });

    testWidgets('someone who had the app before Food keeps everything, and is asked once', (t) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final old = Store(startAt: morning, prefs: prefs)
        ..welcomed = true
        ..saved = {'mug'}
        ..changed();
      await t.pump();
      final j = jsonDecode(prefs.getString('malete.v1')!) as Map<String, dynamic>
        ..removeWhere((k, _) => k == 'side' || k.startsWith('food'));
      await prefs.setString('malete.v1', jsonEncode(j));
      old.dispose();
      final r = await Robot.start(t, side: null, prefs: prefs);
      expect(r.store.saved, {'mug'});
      expect(r.store.food, isEmpty);
      expect(find.byType(ChoosePage), findsOneWidget);
    });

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
        final title = t.getRect(find.text('What do you need today?'));
        final hint = t.getRect(find.textContaining('You can switch any time'));
        expect(a.top, greaterThan(title.top));
        expect(b.bottom, lessThan(hint.bottom));
        for (final (circle, words) in [
          (a, ['Marketplace', 'Shoes, gadgets, bags']),
          (b, ['Food', 'Rice, suya, cold drinks']),
        ]) {
          for (final w in words) {
            // Small circles leave the second line out.
            if (w != words.first && find.text(w).evaluate().isEmpty) {
              expect(size.width < 400 || size.height < 700, isTrue, reason: w);
              continue;
            }
            final box = t.getRect(find.text(w));
            expect(box.left, greaterThan(4), reason: w);
            expect(box.right, lessThan(size.width - 4), reason: w);
            // Inside the round edge, not only inside the square around it.
            for (final corner in [box.bottomLeft, box.bottomRight]) {
              expect((corner - circle.center).distance, lessThan(circle.width / 2), reason: w);
            }
          }
        }
      });
    }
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

    buyer('it’s there on the account page of a member too', member: true, (r) async {
      await r.open('account');
      await r.tap('Switch to Food');
      expect(r.page, 'fhome');
    });

    buyer('a circle grows over the old side, then the old side rests', motion: true, (r) async {
      await r.t.tap(r.button('Switch to Food'));
      await r.t.pump();
      await r.t.pump(const Duration(milliseconds: 300));
      expect(r.nav.crossing, isNotNull);
      expect(find.text('New today'), findsOneWidget, reason: 'the shop is still behind it');
      expect(find.text('What are you eating?'), findsOneWidget);
      await r.t.pump(const Duration(milliseconds: 500));
      await r.settle();
      expect(r.nav.crossing, isNull);
      expect(find.text('New today'), findsNothing);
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
      expect(find.text('What are you eating?'), findsNothing);
    });

    eater('Back goes home on this side first, then leaves the app', (r) async {
      await r.tab('Orders');
      await r.back();
      expect(r.page, 'fhome');
      expect(r.nav.atRoot, isTrue);
    });

    eater('shared pages take the colours of the side they’re opened from', (r) async {
      Color page() => r.t.widget<Scaffold>(r.within(find.byType(Scaffold))).backgroundColor!;
      await r.go('settings');
      expect(page(), F.page);
      await r.open('home', 'shops');
      expect(r.store.side, Side.market, reason: 'shops are only in the marketplace');
      expect(page(), C.page);
    });

    eater('logging in comes back to Food', (r) async {
      await r.tab('Account');
      await r.tap('Log in');
      await r.fill('phone', phone);
      await r.fill('pw', password);
      await r.tap('Log in', last: true);
      await r.sent();
      await r.settle(600);
      expect(r.store.side, Side.food);
      expect(r.page, 'faccount');
      r.has(['Aisha Bello', 'My addresses']);
      await r.tap('Log out');
      expect(r.page, 'faccount');
      r.has(['One account for food and shopping']);
    });
  });

  group('ordering', () {
    eater('from the first look to an empty plate', (r) async {
      // The one in the middle of the wheel.
      await r.tap('Add Smoky jollof rice');
      expect(r.store.foodCount, 1);
      expect(r.store.cartCount, 2, reason: 'the marketplace cart is left alone');
      expect(find.byType(PlateBar), findsOneWidget);

      await r.go('kitchen', ['iya']);
      await r.tap('Egusi and swallow');
      expect(r.page, 'dish');
      r.has(['Which swallow?', 'Eba', 'Pounded yam', 'Add some meat', 'How much pepper?']);
      await r.tap('Pounded yam');
      await r.tap('Chicken');
      await r.tap('Beef');
      await r.tap('Beef');
      await r.tap('Plenty');
      await r.tap('One more');
      expect(r.shows('Add, ₦7,600'), isTrue);
      await r.tap('Add, ₦7,600');
      expect(r.page, 'kitchen');

      await r.pick('View your order');
      expect(r.page, 'plate');
      r.has(['Smoky jollof rice', 'Egusi and swallow', 'Pounded yam, chicken, plenty of pepper']);
      r.has(['₦10,100', '₦1,200', '₦11,300']);

      await r.tap('Change Egusi and swallow');
      await r.tap('Semo');
      await r.tap('Save, ₦7,000');
      expect(r.page, 'plate');
      r.has(['Semo, chicken, plenty of pepper']);
      await r.fill('note', 'No onions');

      await r.tap('Pay ₦10,700 by transfer');
      expect(r.page, 'fwhere');
      await r.tap('Go to payment');
      r.has(['Enter your full name', 'Enter an 11-digit number', 'Tell the rider where to bring it']);
      await r.fill('name', 'Tunde Ade');
      await r.fill('phone', '08031234567');
      await r.fill('address', 'Block C, Room 4');
      await r.tap('Go to payment');
      await r.settle(300);
      expect(r.page, 'fpay');
      r.has(['₦10,700', 'Account number']);
      await pay(r);

      expect(r.page, 'track');
      expect(r.store.food, isEmpty);
      final o = r.store.ownFood.single;
      expect(o.note, 'No onions');
      r.has(['Sent to the kitchen', 'About 30 minutes left', 'Your code', 'Block C, Room 4']);
      await r.tap('Show the next step');
      r.has(['Cooking now']);
      await r.tap('Show the next step');
      r.has(['On the way']);
      expect(r.shows('Call Sodiq'), isTrue);
      await r.tap('Show the next step');
      r.has(['Enjoy your food']);
      expect(r.shows('Show the next step'), isFalse);

      await r.back();
      await r.settle(300);
      expect(r.page, 'forders');
      await r.tab('Home');
      await r.tap('Order again');
      expect(r.page, 'plate');
      expect(r.store.foodCount, 3);
    });

    eater('collecting it is free and needs no address', (r) async {
      fillPlate(r);
      await r.go('plate');
      await r.tap('I’ll collect it');
      r.has(['You collect', 'Free']);
      await r.tap('Pay ');
      expect(r.page, 'fwhere');
      r.has(['Who is collecting?']);
      r.hasNot(['Hostel or house address']);
      await r.fill('name', 'Tunde Ade');
      await r.fill('phone', '08031234567');
      await r.tap('Go to payment');
      await r.settle(300);
      await pay(r);
      await r.tap('Show the next step');
      await r.tap('Show the next step');
      r.has(['Ready for you']);
      expect(r.store.totalOfFood(r.store.ownFood.single), r.store.sumOf(r.store.ownFood.single.lines));
    });

    eater('one kitchen for each order', (r) async {
      fillPlate(r);
      await r.go('dish', ['burger']);
      await r.tap('Add, ₦3,500');
      expect(r.sheetOpen, isTrue);
      r.has(['Start a new order?', 'Iya Moji Kitchen']);
      await r.tap('Keep what I have');
      expect(r.sheetOpen, isFalse);
      expect(r.store.foodKitchen!.id, 'iya');
      await r.tap('Add, ₦3,500');
      await r.tap('Start a new order');
      await r.settle(300);
      expect(r.store.food.single.dish, 'burger');
      expect(r.page, 'fhome', reason: 'the dish page closes once it’s added');
    });

    eater('the same dish made the same way is one line', (r) async {
      final d = dishes['jollof']!;
      r.store
        ..addFood(r.store.plain(d))
        ..addFood(r.store.plain(d))
        ..addFood(FoodLine(dish: 'jollof', pepper: Pepper.plenty));
      expect([for (final l in r.store.food) l.quantity], [2, 1]);
      // Changed to be the same as the other one.
      r.store.changeFood(r.store.food.last, r.store.plain(d));
      expect(r.store.food.single.quantity, 3);
    });

    eater('only sides and drinks are suggested with a meal', (r) async {
      List<String> beside(List<String> ids) {
        r.store.food = [for (final d in ids) r.store.plain(dishes[d]!)];
        return [for (final d in r.store.goesWith()) d.id];
      }

      expect(beside(['jollof']), ['zobo2', 'dodo']);
      expect(beside(['egusi', 'dodo']), ['zobo2']);
      expect(beside(['burger']), ['fries', 'crispy']);
      expect(beside(['zobo']), isNot(contains('orange')), reason: 'it’s finished');
      expect(beside(['jollof', 'dodo', 'zobo2']), isEmpty);
      await r.go('plate');
      r.hasNot(['Goes well with it']);
      // Every open kitchen has something to go with its meals.
      for (final d in dishes.values.where((d) => !d.small && kitchens[d.kitchen]!.open)) {
        expect(beside([d.id]), isNotEmpty, reason: d.id);
      }
    });

    eater('taking the last one out can be undone', (r) async {
      fillPlate(r);
      await r.go('plate');
      await r.tap('One less Dodo');
      expect(r.store.food, hasLength(2));
      expect(r.toast, 'Dodo taken out');
      await r.tapToast();
      expect(r.store.food.last.dish, 'dodo');
      for (final w in ['Egusi and swallow', 'Amala, ewedu and gbegiri', 'Amala, ewedu and gbegiri', 'Dodo']) {
        await r.tap('One less $w');
      }
      r.has(['Your plate is empty']);
      await r.tap('Find something to eat');
      expect(r.page, 'fhome');
    });

    eater('closed kitchens and finished dishes can be seen but not ordered', (r) async {
      await r.go('kitchen', ['oven']);
      r.has(['Opens tomorrow at 11 am']);
      expect(r.shows('Add Pepperoni pizza'), isFalse);
      await r.tap('Pepperoni pizza');
      expect(r.enabled('Opens tomorrow at 11 am'), isFalse);
      await r.go('dish', ['orange']);
      expect(r.enabled('Finished for today'), isFalse);
      final o = FoodOrder(
        number: 'x',
        kitchen: 'sip',
        lines: [FoodLine(dish: 'zobo'), FoodLine(dish: 'orange')],
        bring: true,
        times: [],
        code: '',
        contact: const Contact(name: '', phone: ''),
      );
      r.nav.eatAgain(o);
      await r.settle();
      expect([for (final l in r.store.food) l.dish], ['zobo']);
      expect(r.toast, contains('Orange juice can’t be made right now'));
    });

    eater('someone logged in picks one of their addresses', member: true, (r) async {
      await r.tap('Bring it to');
      expect(r.sheetOpen, isTrue);
      await r.back();
      fillPlate(r);
      await r.go('plate');
      await r.tap('Pay ');
      expect(r.page, 'fpay', reason: 'everything is known already');
    });

    eater('what a guest ordered goes with them when they log in', (r) async {
      eat(r, 1);
      final mine = r.store.ownFood.single;
      r.store.enter(sampleUser('08030000000'));
      expect(mine.owner, '08030000000');
      expect(r.store.foodOrders, hasLength(2), reason: 'and yesterday’s sample');
      r.store.logOut();
      expect(r.store.foodOrders, isEmpty);
    });
  });

  group('finding food', () {
    eater('kinds change the page without leaving it', (r) async {
      r.has(['Kitchens near you', 'Small and cheap']);
      await r.tap('Drinks');
      expect(r.page, 'fhome');
      r.has(['Who makes it', 'Zobo and ginger', 'Sip Sip']);
      r.hasNot(['Suya Junction', 'Small and cheap']);
      await r.tap('Popular');
      r.has(['Suya Junction']);
    });

    eater('plates roll past when swiped', (r) async {
      r.has(['Smoky jollof rice']);
      await r.t.drag(find.byType(PageView), const Offset(-150, 0));
      await r.settle(600);
      await r.settle(600);
      expect(r.shows('Add Egusi and swallow'), isTrue);
      // This one has a choice to make first.
      await r.tap('Add Egusi and swallow');
      expect(r.page, 'dish');
    });

    eater('searching forgives a wrong letter', (r) async {
      Set<String> ids(String s) => {for (final d in r.store.findFood(s).dishes) d.id};
      expect(ids('jolof'), contains('jollof'));
      expect(ids('sharwama'), contains('shawarma'));
      expect(ids('indomie'), containsAll(['noodles', 'eggrice']));
      expect(ids('rice'), containsAll(['jollof', 'friedrice', 'ricestew', 'ricebeans']));
      expect(ids('rice beans').first, 'ricebeans');
      expect(ids('fufu'), {'egusi'});
      expect(ids('juice').first, isNot('orange'), reason: 'finished ones go last');
      expect(r.store.findFood('suya').kitchens.single.id, 'suya');
      expect(ids('xylophone'), isEmpty);
      expect(ids('  '), isEmpty);
    });

    eater('the search page', (r) async {
      await r.tap('Search food or a kitchen');
      await r.settle(100);
      expect(r.page, 'fsearch');
      expect(r.t.widget<TextField>(find.byKey(const ValueKey('search'))).focusNode!.hasFocus, isTrue);
      await r.t.enterText(find.byKey(const ValueKey('search')), 'suya');
      await r.settle();
      r.has(['Beef suya', 'Suya Junction']);
      await r.enter(TextInputAction.search);
      expect(r.store.foodRecent, ['suya']);
      await r.t.enterText(find.byKey(const ValueKey('search')), 'laptop');
      await r.settle();
      r.has(['Nobody is cooking “laptop”']);
      await r.tap('Zobo');
      r.has(['Zobo and ginger', 'Cold zobo']);
      await r.tap('Clear');
      r.has(['You looked for', 'All kitchens']);
    });

    eater('chips jump to a part of the menu and follow along', (r) async {
      await r.go('kitchen', ['iya']);
      bool lit(String s) => (r.button(s).evaluate().first.widget as Tap).selected ?? false;
      expect(lit('Rice'), isTrue);
      await r.t.tap(r.button('Soup and swallow'));
      await r.settle();
      expect(lit('Soup and swallow'), isTrue);
      final head = find.descendant(of: r.within(find.byType(FoodHd)), matching: find.text('Soup and swallow'));
      expect(r.t.getTopLeft(head).dy, inInclusiveRange(140, 220));
      await r.t.drag(r.within(find.byType(CustomScrollView)), const Offset(0, 900));
      await r.settle();
      expect(lit('Rice'), isTrue);
    });
  });

  testWidgets('the plate, orders and side are still there next time', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final r = await Robot.start(t, side: Side.food, prefs: prefs);
    eat(r, 2);
    fillPlate(r);
    r.store
      ..foodBring = false
      ..changed();
    await r.settle();
    final again = Store(startAt: morning, prefs: prefs);
    expect(again.side, Side.food);
    expect([for (final l in again.food) again.priceOfLine(l)], [for (final l in r.store.food) r.store.priceOfLine(l)]);
    expect(again.foodBring, isFalse);
    expect(again.ownFood.single.stage, 2);
    expect(again.ownFood.single.lines.first.picks, {'Pounded yam', 'Chicken', 'Beef'});
    expect(again.aboutFood(again.ownFood.single).$1, 'On the way');
    again.dispose();
  });

  eater('everything still moves and settles with animations on', motion: true, (r) async {
    fillForm(r);
    fillPlate(r);
    for (final (n, a) in [
      ('kitchen', ['iya']),
      ('dish', ['egusi']),
      ('plate', <String>[]),
      ('fpay', <String>[]),
    ]) {
      await r.go(n, a);
      for (var i = 0; i < 12; i++) {
        await r.t.pump(const Duration(milliseconds: 80));
      }
      expect(r.page, n);
    }
    final o = r.store.placeFood();
    for (var s = 0; s < 4; s++) {
      await r.go('track', [o.number]);
      for (var i = 0; i < 12; i++) {
        await r.t.pump(const Duration(milliseconds: 120));
      }
      r.store.nextFoodStage(o);
    }
  });
}
