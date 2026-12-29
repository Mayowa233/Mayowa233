import 'package:malete_marketplace/pages/offline.dart';
import 'package:malete_marketplace/pages/shopping.dart';
import 'package:malete_marketplace/pages/welcome.dart';
import 'package:malete_marketplace/theme.dart';
import 'package:malete_marketplace/widgets/cards.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';

const _net = MethodChannel('malete/net');

void main() {
  /// Answers for the phone.
  void phone(WidgetTester t, {required bool Function() on, void Function()? switches}) {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_net, (c) async {
      if (c.method == 'connected') return on();
      switches?.call();
      return true;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_net, null));
  }

  testWidgets('opened without internet, the app says so and opens when it returns', (t) async {
    var asked = 0;
    phone(t, on: () => false, switches: () => asked++);
    final r = await Robot.start(t, welcomed: false, side: null, offline: true);
    expect(find.byType(NoInternetPage), findsOneWidget);
    expect(find.text('No internet connection'), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
    await t.tap(find.text('Turn on data or Wi-Fi'));
    expect(asked, 1);
    r.server.dead = true;
    await t.tap(find.text('Try again'));
    await t.pump();
    expect(find.text('Checking'), findsOneWidget);
    await r.settle(700);
    expect(find.text('Still no connection'), findsOneWidget);

    r.server.dead = false;
    r.store.offline = false;
    await r.settle();
    expect(find.byType(NoInternetPage), findsNothing);
    expect(find.byType(WelcomePage), findsOneWidget);
    await r.settle(2500);
  });

  testWidgets('trying again works once there is internet, and brings the shops', (t) async {
    phone(t, on: () => true);
    final r = await Robot.start(t, welcomed: false, side: null, offline: true, live: true);
    r.server.asked.clear();
    await t.tap(find.text('Try again'));
    await r.settle(700);
    expect(r.store.offline, isFalse);
    expect(find.byType(WelcomePage), findsOneWidget);
    await r.settle(2500);
    expect(r.server.asked, contains('front'));
  });

  testWidgets('someone can look around without internet', (t) async {
    final r = await Robot.start(t, welcomed: false, side: null, offline: true);
    await t.tap(find.text('Look around anyway'));
    await r.settle();
    expect(find.byType(WelcomePage), findsOneWidget);
    r.store
      ..started = true
      ..side = Side.market
      ..changed();
    await r.settle();
    expect(find.text('No internet connection'), findsOneWidget);
  });

  for (final (side, seen, fresh) in const [
    (Side.market, ('product', '12'), ('product', '14')),
    (Side.food, ('kitchen', '4'), ('kitchen', '5')),
  ]) {
    testWidgets('losing the internet on ${side.name}', (t) async {
      final r = await Robot.start(t, side: side);
      await r.go(seen.$1, [seen.$2]);
      expect(find.byType(OfflinePage), findsNothing);
      r.store.offline = true;
      await r.settle();
      expect(find.text('No internet connection'), findsOneWidget);
      // What's open stays open.
      expect(find.byType(OfflinePage), findsNothing);
      await r.back();
      await r.go(fresh.$1, [fresh.$2]);
      r.has(['You’re offline', 'Try again']);
      await r.back();
      // Opened before, so it's still here.
      await r.go(seen.$1, [seen.$2]);
      expect(find.byType(OfflinePage), findsNothing);
      await r.back();

      await r.go(fresh.$1, [fresh.$2]);
      expect(find.byType(OfflinePage), findsOneWidget);
      r.store.offline = false;
      await r.settle();
      expect(find.byType(OfflinePage), findsNothing);
      expect(find.text('You’re back online'), findsOneWidget);
      await r.settle(2500);
      expect(find.text('You’re back online'), findsNothing);
    });
  }

  for (final size in const [Size(320, 568), Size(390, 844), Size(800, 360)]) {
    testWidgets('the no internet page fits ${size.width.toInt()} wide, with large letters', (t) async {
      final r = await Robot.start(t, welcomed: false, side: null, offline: true, size: size, textScale: 1.3);
      expect(t.takeException(), isNull);
      r.store.goOn = true;
      r.store
        ..started = true
        ..side = Side.market
        ..changed();
      await r.go('product', ['14']);
      expect(t.takeException(), isNull);
      expect(find.byType(OfflinePage), findsOneWidget);
    });
  }

  testWidgets('shops are shown by their own picture and rating', (t) async {
    await Robot.start(t);
    final card = find.byType(ShopCard).first;
    expect(find.descendant(of: card, matching: find.byType(ShopPhoto)), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('Fola Footwear')), findsWidgets);
  });

  testWidgets('nothing shows through what stays at the top while a page moves', (t) async {
    final r = await Robot.start(t);
    r.store.saved.addAll(['11', '14']);
    for (final (page, args) in const [('shop', ['1']), ('saved', <String>[])]) {
      await r.go(page, args);
      final strip = t.widget<Container>(
        find.descendant(of: find.byType(TabStrip).last, matching: find.byType(Container)).first,
      );
      final color = (strip.decoration! as BoxDecoration).color!;
      expect(color.a, 1, reason: page);
      expect(color, Skin.market.page, reason: page);
      await r.back();
    }
  });
}
