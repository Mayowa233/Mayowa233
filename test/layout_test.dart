import 'package:flutter/rendering.dart';
import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/shell.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';

/// Every page, opened as a guest or with the sample account.
final _pages = <String, Future<void> Function(Robot)>{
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

/// Two shops, and one of them sells something large as well as something small.
void largeCart(Robot r) =>
    r.store.cart = [CartItem(id: 'slip', size: '41'), CartItem(id: 'chair'), CartItem(id: 'mug')];

final _memberPages = <String, Future<void> Function(Robot)>{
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
    final x = p.localToGlobal(Offset.zero).dx, words = p.text.toPlainText();
    final lines = p.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: words.length),
    );
    if (lines.any((l) => x + l.left < 4 || x + l.right > size.width - 4)) {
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
      final all = {..._pages, if (member) ..._memberPages};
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
}
