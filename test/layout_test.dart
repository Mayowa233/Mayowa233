import 'package:flutter/rendering.dart';
import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/logic/food.dart';
import 'package:malete_marketplace/pages/buying.dart';
import 'package:malete_marketplace/shell.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:malete_marketplace/widgets/plate.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';

/// Every page, opened as a guest or with the sample account.
final pages = <String, Future<void> Function(Robot)>{
  for (final p in const ['home', 'categories', 'saved', 'cart', 'account'])
    p: (r) => r.open(p),
  for (final (name, args) in const <(String, List<String>)>[
    ('list', ['Shoes']),
    ('list', ['Results', 'runing']),
    ('list', ['Results', 'shoe', 'Shoes']),
    ('search', []),
    ('search', ['', 'sh']),
    ('none', ['drone']),
    ('loading', ['Shoes']),
    ('offline', ['Shoes']),
    ('product', ['slip']),
    ('product', ['pad']),
    ('product', ['pack']),
    ('product', ['chair']),
    ('terms', []),
    ('privacy', []),
    ('reviews', ['slip']),
    ('shop', ['fola']),
    ('shop', ['kike']),
    ('shops', []),
    ('signup', []),
    ('login', []),
    ('code', ['login']),
    ('reset', []),
    ('newpass', []),
    ('find', []),
    ('orders', []),
    ('messages', []),
    ('notes', []),
    ('settings', []),
    ('help', []),
    ('topic', ['0']),
    ('answer', ['3', '1']),
  ])
    '$name ${args.join(' ')}': (r) => r.open('home', name, args),
  'details': (r) => r.open('cart', 'details'),
  ...foodPages,
  'payment': (r) async {
    await r.open('cart', 'payment');
  },
  'transfer': (r) => r.open('cart', 'transfer'),
  'placed': (r) async {
    fillForm(r);
    r.store.setWay('tobi', Way.pickup);
    r.store.placeOrder();
    await r.open('placed');
  },
  for (final p in const ['cart', 'details', 'payment'])
    'a large item, $p': (r) async {
      largeCart(r);
      if (p != 'details') fillForm(r);
      await r.open('cart', p == 'cart' ? null : p);
    },
  for (final p in const ['placed', 'order', 'chat'])
    'a large item, $p': (r) async {
      largeCart(r);
      fillForm(r);
      r.store.placeOrder();
      await r.open('placed');
      if (p == 'order') await r.go('order', [r.store.mine.firstWhere((o) => o.large).key]);
      if (p == 'chat') await r.go('chat', ['home']);
    },
};

/// Food's own pages, and the shared ones as they look when they're opened from Food.
final foodPages = <String, Future<void> Function(Robot)>{
  for (final p in const ['fhome', 'fsearch', 'forders', 'faccount']) p: (r) => r.open(p),
  for (final (name, args) in const <(String, List<String>)>[
    ('kitchen', ['iya']),
    ('kitchen', ['oven']),
    ('dish', ['egusi']),
    ('dish', ['shawarma']),
    ('dish', ['pizza']),
    ('dish', ['orange']),
    ('plate', []),
    ('fwhere', []),
    ('settings', []),
    ('help', []),
    ('login', []),
  ])
    'food, $name ${args.join(' ')}': (r) => r.open('fhome', name, args),
  for (final p in const ['fhome', 'kitchen', 'plate', 'fwhere', 'fpay'])
    'a full plate, $p': (r) async {
      fillPlate(r);
      if (p == 'fpay') fillForm(r);
      await r.open('fhome', p == 'fhome' ? null : p, [if (p == 'kitchen') 'iya']);
    },
  for (var stage = 0; stage < 4; stage++)
    'food on its way, $stage': (r) async {
      eat(r, stage, bring: stage != 2);
      await r.open('forders', 'track', [r.store.ownFood.first.number]);
    },
  'food orders': (r) async {
    eat(r, 3);
    eat(r, 1);
    await r.open('forders');
  },
  'food home while it cooks': (r) async {
    eat(r, 1);
    await r.open('fhome');
  },
};

void fillPlate(Robot r) => r.store.food = [
      FoodLine(dish: 'egusi', picks: {'Pounded yam', 'Chicken', 'Beef'}, pepper: Pepper.plenty),
      FoodLine(dish: 'amala', quantity: 2),
      FoodLine(dish: 'dodo'),
    ];

void eat(Robot r, int stage, {bool bring = true}) {
  fillForm(r);
  fillPlate(r);
  r.store
    ..foodBring = bring
    ..foodNote = 'Please cut the onions small';
  final o = r.store.placeFood();
  for (var i = 0; i < stage; i++) {
    r.store.nextFoodStage(o);
  }
}

/// Two shops, and one of them sells something large as well as something small.
void largeCart(Robot r) =>
    r.store.cart = [CartItem(id: 'slip', size: '41'), CartItem(id: 'chair'), CartItem(id: 'mug')];

final memberPages = <String, Future<void> Function(Robot)>{
  for (final (name, args) in const <(String, List<String>)>[
    ('edit', []),
    ('newphone', []),
    ('addresses', []),
    ('addr', []),
    ('addr', ['2']),
    ('password', []),
    ('phones', []),
    ('delacc', []),
    ('inside', ['new']),
    ('inside', ['reset']),
    ('order', ['a']),
    ('order', ['b']),
    ('order', ['c']),
    ('order', ['d']),
    ('order', ['e']),
    ('chat', ['musa']),
    ('chat', ['fola']),
    ('chat', ['home']),
    ('chat', ['kike']),
  ])
    '$name ${args.join(' ')}': (r) => r.open('account', name, args),
};

void fillForm(Robot r) => r.store.form
  ..name = 'Aisha Bello'
  ..phone = '0803 000 0000'
  ..address = 'Room 12, Unity Hostel'
  ..ready = true;

/// Buttons too small for a thumb, and words cut off or pushed off the side.
List<String> problems(Robot r) {
  final bad = <String>[], size = r.t.view.physicalSize, bar = r.t.view.padding.top;
  for (final e in r.within(find.byType(Tap)).evaluate()) {
    final box = e.renderObject! as RenderBox;
    // The bars that show how many people gave each star are thin in the design.
    // The links to the terms sit inside a sentence.
    final what = Robot.wordsOn(e);
    if (what.contains(RegExp(r'reviews? with|^Terms$|^Privacy policy$'))) continue;
    if (box.size.height < 43.5 || box.size.width < 43.5) {
      bad.add('small ${box.size}: $what');
    }
    final y = box.localToGlobal(Offset.zero).dy;
    if (y < bar && Scrollable.maybeOf(e) == null) bad.add('under the status bar: $what');
  }
  for (final e in r.within(find.byType(RichText)).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    // Rows that scroll sideways, and pictures with words in them, may go past the edge.
    var skip = false;
    e.visitAncestorElements((a) {
      final w = a.widget;
      if (w is SingleChildScrollView && w.scrollDirection == Axis.horizontal ||
          w is ExcludeSemantics && w.excluding) {
        skip = true;
      }
      return !skip && w is! Shell;
    });
    if (skip) continue;
    final words = p.text.toPlainText();
    // Where it really is, also when it's been scaled to fit.
    double at(double x) => p.localToGlobal(Offset(x, 0)).dx;
    final lines = p.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: words.length),
    );
    if (lines.any((l) => at(l.left) < 4 || at(l.right) > size.width - 4)) {
      bad.add('off the side: $words');
    }
    if (p.didExceedMaxLines && p.overflow != TextOverflow.ellipsis) {
      bad.add('cut off: ${p.text.toPlainText()}');
    }
  }
  return bad;
}

void main() {
  for (final (size, scale) in const [
    (Size(320, 568), 1.0),
    (Size(360, 640), 1.0),
    (Size(390, 844), 1.0),
    (Size(430, 932), 1.0),
    (Size(360, 740), 1.3),
    (Size(320, 568), 1.3),
  ]) {
    for (final member in [false, true]) {
      final all = {...pages, if (member) ...memberPages};
      for (final e in all.entries) {
        testWidgets(
          '${e.key} fits ${size.width.round()} wide, text x$scale${member ? ', logged in' : ''}',
          (t) async {
            final r = await Robot.start(t, size: size, textScale: scale, member: member);
            await e.value(r);
            await r.settle(100);
            expect(problems(r), isEmpty);
          },
        );
      }
    }
  }

  // The page runs behind the glass, so its end has to come out from under it.
  for (final e in {...pages, ...memberPages}.entries) {
    testWidgets('the end of ${e.key} is not hidden by the glass', (t) async {
      final r = await Robot.start(t, member: true);
      if (e.key == 'payment') fillForm(r);
      await e.value(r);
      await r.settle(100);
      if (r.sheetOpen) return;
      final bars = [
        for (final f in [
          r.within(find.byType(Foot)),
          r.within(find.byType(PayBar)),
          find.byType(PlateBar),
          if (r.nav.showsTabs) find.byWidgetPredicate((w) => w is Tap && w.label == 'Home'),
        ])
          ...f.evaluate().map((e) => t.getRect(find.byElementPredicate((x) => x == e)).top),
      ];
      if (bars.isEmpty) return;
      final glass = bars.reduce((a, b) => a < b ? a : b);
      for (final s in r.within(find.byType(Scrollable)).evaluate()) {
        final p = ((s as StatefulElement).state as ScrollableState).position;
        if (p.axis != Axis.vertical || p.viewportDimension < 300) continue;
        // A chat starts at its end.
        p.jumpTo(p.axisDirection == AxisDirection.up ? 0 : p.maxScrollExtent);
        await t.pump();
        await t.pump();
        for (final w in find.descendant(
          of: find.byElementPredicate((x) => x == s),
          matching: find.byType(RichText),
        ).evaluate()) {
          final b = w.renderObject! as RenderParagraph;
          expect(b.localToGlobal(Offset(0, b.size.height)).dy, lessThanOrEqualTo(glass),
              reason: b.text.toPlainText());
        }
      }
    });
  }

  testWidgets('a box being typed in is not under the glass', (t) async {
    final r = await Robot.start(t, size: const Size(360, 640), member: true);
    await r.open('account', 'edit');
    t.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(t.view.resetViewInsets);
    await r.settle();
    await t.showKeyboard(r.field('mail'));
    // It scrolls there.
    for (var i = 0; i < 5; i++) {
      await r.settle(100);
    }
    expect(t.getRect(r.field('mail')).bottom, lessThan(t.getRect(r.within(find.byType(Foot))).top));
  });

  testWidgets('“Use less data” swaps the glass for a plain panel', (t) async {
    final r = await Robot.start(t);
    expect(find.byType(BackdropFilter), findsWidgets);
    r.store.lite = true;
    r.store.changed();
    await r.settle();
    expect(find.byType(BackdropFilter), findsNothing);
    await r.tab('Cart');
    expect(r.page, 'cart');
  });
}
