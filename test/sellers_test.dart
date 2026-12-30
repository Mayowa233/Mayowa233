import 'package:malete_marketplace/data/catalog.dart';
import 'package:malete_marketplace/logic/picks.dart';
import 'package:malete_marketplace/logic/search.dart';
import 'package:malete_marketplace/pages/sellers.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';

void eater(String what, Future<void> Function(Robot r) body) => buyer(what, body, side: Side.food);

void main() {
  Future<void> type(Robot r, String s) async {
    await r.t.enterText(r.within(find.byKey(const ValueKey('search'))), s);
    await r.settle();
  }

  buyer('every shop is a tap away, and can be searched', (r) async {
    await r.tab('Shops');
    expect(r.page, 'shops');
    r.has(['3 shops', 'Fola Footwear', 'Kike Home', 'Tobi Gadgets']);
    r.hasNot(['Iya Basira Kitchen']);
    await type(r, 'kike');
    r.has(['1 shop', 'Kike Home']);
    r.hasNot(['Fola Footwear']);
    await type(r, 'gadgts');
    r.has(['1 shop', 'Tobi Gadgets']);
    await type(r, 'nobody');
    r.has(['No shop called “nobody”']);
    await r.tap('See all shops');
    r.has(['3 shops']);
    await r.tap('Fola Footwear');
    expect(r.page, 'shop');
    await r.back();
    expect(r.page, 'shops');
    await r.tap('Verified');
    r.has(['1 shop', 'Fola Footwear']);
    r.hasNot(['Kike Home']);
  });

  eater('every kitchen is a tap away, and can be searched', (r) async {
    await r.tab('Kitchens');
    expect(r.page, 'kitchens');
    r.has(['2 kitchens', 'Iya Basira Kitchen', 'The Oven Boys']);
    r.hasNot(['Fola Footwear']);
    await type(r, 'oven');
    r.has(['1 kitchen', 'The Oven Boys']);
    await r.tap('The Oven Boys');
    expect(r.page, 'kitchen');
    await r.back();
    expect(r.page, 'kitchens');
    r.has(['1 kitchen']);
    await r.tap('Clear');
    await r.tap('Open now');
    r.has(['1 kitchen', 'Iya Basira Kitchen']);
    r.hasNot(['The Oven Boys']);
  });

  buyer('searching the Marketplace finds shops too', (r) async {
    await r.go('search');
    await r.t.enterText(r.within(find.byType(TextField)), 'tobi gadgets');
    await r.enter();
    expect(r.page, 'list');
    r.has(['Tobi Gadgets', 'Headphones']);
    await r.tap('Tobi Gadgets');
    expect(r.page, 'shop');
  });

  testWidgets('names with tone marks, apostrophes and mistakes are found', (t) async {
    final s = Server()..grow(), r = await Robot.start(t, server: s);
    List<String> of(String typed) => [for (final x in sellersLike(typed, [for (final s in shops.values) Seller.shop(s)])) x.name];
    expect(of('iya ola'), contains('Ìyá Ọlá Foods'));
    expect(of('mamats'), ['Mama T’s Store']);
    expect(of('mama t'), ['Mama T’s Store']);
    expect(of('MAMA T’S STORE'), ['Mama T’s Store']);
    expect(of('campus fones'), isEmpty);
    expect(of('campus phnes'), ['Campus Phones and Accessories, Malete Main Gate']);
    expect(of('zee'), contains('Zee'));
    expect(of('fola'), ['Fola Footwear'], reason: 'Sola isn’t Fola');
    expect(of('  '), hasLength(shops.length));
    expect(of('.*(['), isEmpty);
    expect(shopsCalled('fola').single.name, 'Fola Footwear');
    expect([for (final k in r.store.findFood('moria').kitchens) k.name], ['Ìyá Moría Buka']);
  });

  group('everyone is seen, in Food as in the Marketplace', () {
    const phones = 1500;

    /// How many phones see each one first.
    Map<String, int> first(Iterable<String> Function(Draw) list) {
      final n = <String, int>{}, at = DateTime.now();
      for (var i = 0; i < phones; i++) {
        n.update(list(Draw(i, at)).first, (n) => n + 1, ifAbsent: () => 1);
      }
      return n;
    }

    testWidgets('each open kitchen gets a turn at the top', (t) async {
      final s = Server()..grow(), r = await Robot.start(t, server: s);
      for (final (who, open, list) in [
        ('kitchens', [for (final k in kitchens.values) if (k.open) k.id], (Draw d) => r.store.pickKitchens(foodKinds.first.$1, d).map((k) => k.id)),
        ('shops', [for (final s in shops.values) if (s.open) s.id], (Draw d) => r.store.pickShops(null, d).map((s) => s.id)),
      ]) {
        final n = first(list), even = phones / open.length;
        expect(n.keys.toSet(), open.toSet(), reason: who);
        for (final id in open) {
          expect(n[id], inInclusiveRange(even * .4, even * 1.8), reason: '$who $id');
        }
      }
    });

    testWidgets('a boosted dish lifts its kitchen, and more points lift it more', (t) async {
      Future<(int, int)> top(int power) async {
        final s = Server()..grow();
        if (power > 0) s.boost(2002, power);
        final r = await Robot.start(t, server: s), at = DateTime.now();
        expect(dishes['2002']!.boost, power);
        expect(r.store.canCook(dishes['2002']!), isTrue);
        var kitchen = 0, dish = 0;
        for (var i = 0; i < phones; i++) {
          r.store
            ..luck = i
            ..mixedAt = at;
          if (r.store.pickKitchens(foodKinds.first.$1).take(4).any((k) => k.id == '202')) kitchen++;
          if (r.store.pickDishes().take(4).any((d) => d.id == '2002')) dish++;
        }
        return (kitchen, dish);
      }

      final (k0, d0) = await top(0);
      final (k20, d20) = await top(20);
      final (k100, d100) = await top(100);
      debugPrint('In the first 4 of $phones phones: kitchen $k0, $k20, $k100; dish $d0, $d20, $d100');
      expect(k20, greaterThan(k0 * 2));
      expect(k100, greaterThanOrEqualTo(k20));
      expect(d20, greaterThan(d0 * 2));
      expect(d100, greaterThanOrEqualTo(d20));
    });
  });
}
