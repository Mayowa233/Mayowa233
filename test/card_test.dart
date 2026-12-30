import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:malete_marketplace/pages/card.dart';
import 'package:malete_marketplace/widgets/pic.dart' show loadPhoto;

import 'robot.dart';

/// Lets pictures arrive, and be drawn.
Future<void> _wait(Robot r) async {
  for (var i = 0; i < 6; i++) {
    await r.t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await r.settle(100);
  }
}

Map<Object?, Object?> _sent(Robot r) => r.asked.lastWhere((a) => a.$1 == 'picture').$2! as Map<Object?, Object?>;
ShopFront _front(Robot r) => r.t.widget<ShopFrontCard>(find.byType(ShopFrontCard)).front;

void main() {
  Future<Robot> seller(WidgetTester t, {int id = 1, void Function(Server s)? before}) async {
    // Nothing is left from the test before.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    final s = Server()
      ..liked()
      ..makeSeller(id: id);
    before?.call(s);
    final r = await Robot.start(t, server: s, side: Side.shop);
    r.answers['picture'] = true;
    return r;
  }

  for (final (id, what, words) in const [
    (1, 'shop', 'Shop with Fola Footwear on Malete Marketplace\nhttps://maletemarketplace.tech'),
    (4, 'kitchen', 'Order from Iya Basira Kitchen on Malete Marketplace\nhttps://maletemarketplace.tech'),
  ]) {
    testWidgets('a $what’s card is shared and saved as a picture', (t) async {
      final r = await seller(t, id: id);
      await r.tab('Account');
      await r.tap('Share my $what');
      expect(r.page, 'card');
      await _wait(r);
      await r.tap('Share', last: true);
      await _wait(r);
      final sent = _sent(r);
      expect((sent['share'], sent['words']), (true, words));
      final png = sent['png']! as Uint8List;
      final size = await t.runAsync(() async {
        final i = (await (await ui.instantiateImageCodec(png)).getNextFrame()).image;
        final to = Platform.environment['SHOTS'];
        if (to != null) File('$to/card-$what.png').writeAsBytesSync(png);
        return (i.width, i.height);
      });
      expect(size, (1080, 1620));
      await r.tap('Save');
      await _wait(r);
      expect(_sent(r)['share'], isFalse);
      expect(r.toast, 'Saved to your photos');
      r.answers['picture'] = false;
      await r.tap('Save');
      await _wait(r);
      expect(r.toast, 'That didn’t work. Try again');
    });
  }

  testWidgets('what people like most is on it, and only what’s on sale', (t) async {
    final r = await seller(t);
    await r.open('desk', 'card');
    await _wait(r);
    final f = _front(r);
    expect((f.name, f.kind, f.area, f.verified, f.count), ('Fola Footwear', 'Shoes', 'Under G', true, 19));
    expect(f.items, hasLength(2));
    expect(f.photo, isNotNull);
  });

  testWidgets('it can’t be sent before its pictures are there', (t) async {
    final r = await seller(t);
    await r.open('desk', 'card');
    expect(find.byType(ShopFrontCard), findsNothing);
    expect(r.enabled('Save'), isFalse);
    await _wait(r);
    expect(find.byType(ShopFrontCard), findsOneWidget);
    expect(r.enabled('Save'), isTrue);
  });

  testWidgets('photos that can’t be fetched are left out', (t) async {
    final r = await seller(t);
    loadPhoto = (_) async => throw const SocketException('gone');
    await r.open('desk', 'card');
    await _wait(r);
    final f = _front(r);
    expect((f.photo, f.items.length), (null, 0));
    expect(f.drawing, isNotNull);
    expect(r.enabled('Save'), isTrue);
  });

  testWidgets('leaving while it’s being made', (t) async {
    final r = await seller(t);
    await r.open('desk', 'card');
    await r.back();
    expect(r.page, 'desk');
    await _wait(r);
    await r.tap('Share my shop');
    await _wait(r);
    await r.tap('Save');
    await r.back();
    await _wait(r);
    expect(r.page, 'desk');
  });

  testWidgets('a new name is on it at once', (t) async {
    final r = await seller(t);
    await r.open('desk', 'card');
    await _wait(r);
    r.server.shopBy(1)['name'] = 'Fola and Sons';
    await r.store.pull();
    await _wait(r);
    expect(_front(r).name, 'Fola and Sons');
  });

  testWidgets('it doesn’t wait for ever', (t) async {
    final r = await seller(t);
    loadPhoto = (_) => Completer<Uint8List>().future;
    await r.open('desk', 'card');
    await _wait(r);
    expect(find.byType(ShopFrontCard), findsNothing);
    await t.pump(const Duration(seconds: 15));
    await _wait(r);
    expect(_front(r).items, isEmpty);
    expect(r.enabled('Share'), isTrue);
  });

  testWidgets('everything fits, whatever a seller has', (t) async {
    ui.Image photo(double w, double h) {
      final p = ui.PictureRecorder();
      Canvas(p).drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF446688));
      return p.endRecording().toImageSync(w.toInt(), h.toInt());
    }

    final shapes = [photo(400, 400), photo(300, 900), photo(1600, 300)];
    for (final food in [false, true]) {
      for (final own in [null, ...shapes]) {
        for (var n = 0; n < 4; n++) {
          for (final long in [false, true]) {
            await t.pumpWidget(MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: FittedBox(
                  child: ShopFrontCard(ShopFront(
                    name: long ? 'WWWWWWWWWWWWWWWWWWWWWWWW' : 'Jo',
                    kind: long ? 'Phones and accessories' : '',
                    area: long ? 'Shop 14, beside the big pharmacy opposite the main gate, Westend Road, Malete, Kwara State, near the bank and the park' : 'G',
                    food: food,
                    verified: long,
                    rating: 4.8,
                    count: long ? 12345 : 0,
                    photo: own,
                    items: shapes.take(n).toList(),
                    drawing: shapes.first,
                  )),
                ),
              ),
            ));
            final what = '$food $own $n $long';
            expect(t.takeException(), isNull, reason: what);
            // Nothing goes under the cloth or the foot.
            final card = t.getRect(find.byType(ShopFrontCard)), k = card.width / ShopFrontCard.size.width;
            for (final f in [find.text(long ? 'WWWWWWWWWWWWWWWWWWWWWWWW' : 'Jo'), find.byType(RawImage)]) {
              for (final e in f.evaluate()) {
                final b = t.getRect(find.byElementPredicate((x) => x == e));
                expect(b.top, greaterThan(card.top + 76 * k), reason: what);
                expect(b.bottom, lessThan(card.bottom - 98 * k), reason: what);
                expect(b.left, greaterThan(card.left + 10 * k), reason: what);
                expect(b.right, lessThan(card.right - 10 * k), reason: what);
              }
            }
          }
        }
      }
    }
  });
}
