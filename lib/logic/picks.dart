/// What the front pages show. Every shop gets the same chance, however much it sells, and a few
/// things change every quarter of an hour.
library;

import 'dart:math' as math;

import '../data/catalog.dart';
import '../data/models.dart';
import 'food.dart';
import 'store.dart';

/// A number that looks random, but is always the same for the same words.
int _scatter(String s) {
  var h = 0x811C9DC5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  h = ((h ^ (h >> 16)) * 0x45D9F3B) & 0xFFFFFFFF;
  h = ((h ^ (h >> 16)) * 0x45D9F3B) & 0xFFFFFFFF;
  return h ^ (h >> 16);
}

/// One look at the shelves. [seed] is different on every phone.
class Draw {
  const Draw(this.seed, this.now);
  final int seed;
  final DateTime now;

  static const _quarter = 15 * 60 * 1000;

  /// How far back something is put. The smallest comes first, and more [weight] makes that likelier.
  ///
  /// Each thing keeps its place for an hour. They don't all change at once: about a quarter do every
  /// 15 minutes.
  double place(String id, [double weight = 1]) {
    final hour = (now.millisecondsSinceEpoch ~/ _quarter + _scatter(id) % 4) ~/ 4;
    final luck = (_scatter('$seed $hour $id') + 1) / 0x100000001;
    return -math.log(luck) / weight;
  }

  /// Puts [all] in order: one thing from each shop, then a second one from each, and so on. What
  /// can't be had now comes after everything else.
  List<T> mix<T>(
    Iterable<T> all, {
    required String Function(T) id,
    required String Function(T) shop,
    required bool Function(T) ready,
    required bool Function(T) boost,
  }) => [
    ..._rounds(all.where(ready), id, shop, boost),
    ..._rounds(all.where((t) => !ready(t)), id, shop, boost),
  ];

  List<T> _rounds<T>(Iterable<T> all, String Function(T) id, String Function(T) shop, bool Function(T) boost) {
    final by = <String, List<T>>{};
    for (final t in all) {
      by.putIfAbsent(shop(t), () => []).add(t);
    }
    List<K> sort<K>(Iterable<K> l, double Function(K) at) {
      final places = {for (final k in l) k: at(k)};
      return places.keys.toList()..sort((a, b) => places[a]!.compareTo(places[b]!));
    }

    final shelves = {
      for (final MapEntry(key: s, value: l) in by.entries)
        s: [...sort(l.where(boost), (t) => place(id(t))), ...sort(l.where((t) => !boost(t)), (t) => place(id(t)))],
    };
    return [
      for (var n = 0; shelves.values.any((l) => l.length > n); n++)
        for (final s in sort(
          shelves.keys.where((s) => shelves[s]!.length > n),
          (s) => place('shop $s $n', boost(shelves[s]![n]) ? 4 : 1),
        ))
          shelves[s]![n],
    ];
  }
}

extension PickLogic on Store {
  // ignore: invalid_use_of_visible_for_testing_member
  Draw get _draw => Draw(luck, mixedAt ?? now());

  /// Things that can be bought, for the marketplace.
  List<Product> pickItems([bool Function(Product)? where]) => _draw.mix(
    products.values.where((p) => !p.sold && (where == null || where(p))),
    id: (p) => p.id,
    shop: (p) => p.shop,
    ready: (p) => shops[p.shop]!.open,
    boost: (p) => p.boost,
  );

  List<Shop> pickShops() => _draw.mix(
    shops.values,
    id: (s) => s.id,
    shop: (s) => s.id,
    ready: (s) => s.open,
    boost: (_) => false,
  );

  List<Dish> pickDishes([bool Function(Dish)? where]) => _draw.mix(
    where == null ? dishes.values : dishes.values.where(where),
    id: (d) => d.id,
    shop: (d) => d.kitchen,
    ready: canCook,
    boost: (d) => d.boost,
  );

  List<Kitchen> pickKitchens(String kind) => _draw.mix(
    kitchensFor(kind),
    id: (k) => k.id,
    shop: (k) => k.id,
    ready: (k) => k.open,
    boost: (_) => false,
  );
}
