/// What comes first, on the front pages and in a search. Every shop gets the same chance, however
/// much it sells, and a few things change every quarter of an hour.
library;

import 'dart:collection' show Queue;
import 'dart:math' as math;

import '../data/catalog.dart';
import '../data/models.dart';
import 'food.dart';
import 'search.dart';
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
        ..._room([
          for (final s in sort(
            shelves.keys.where((s) => shelves[s]!.length > n),
            (s) => place('shop $s $n', boost(shelves[s]![n]) ? 4 : 1),
          ))
            shelves[s]![n],
        ], boost),
    ];
  }

  /// However many are boosted, at least half of the places stay for the others, as long as there are any.
  static List<T> _room<T>(List<T> all, bool Function(T) boost) {
    final out = <T>[], waiting = Queue<T>();
    var up = 0;
    void add(T t) {
      if (out.length % 4 == 0) up = 0;
      if (boost(t)) up++;
      out.add(t);
    }

    bool full() => up == 2 && out.length % 4 != 0;
    for (final t in all) {
      if (boost(t) && (full() || waiting.isNotEmpty)) {
        waiting.add(t);
      } else {
        add(t);
      }
      while (waiting.isNotEmpty && !full()) {
        add(waiting.removeFirst());
      }
    }
    return out..addAll(waiting);
  }

  /// Brings what's boosted up in [found]: two of them, then two others, and so on. When many have
  /// boosted the same kind of thing they take turns, and a shop's second one comes after everybody's first.
  List<T> lift<T>(
    List<T> found, {
    required String Function(T) id,
    required String Function(T) shop,
    required bool Function(T) boost,
  }) {
    final up = _rounds(found.where(boost), id, shop, (_) => false), rest = [...found.where((t) => !boost(t))];
    return [
      for (var i = 0; i < math.max(up.length, rest.length); i += 2) ...[...up.skip(i).take(2), ...rest.skip(i).take(2)],
    ];
  }
}

extension PickLogic on Store {
  // ignore: invalid_use_of_visible_for_testing_member
  Draw get draw => Draw(luck, mixedAt ?? now());

  /// Things that can be bought, for the marketplace.
  List<Product> pickItems([bool Function(Product)? where]) => draw.mix(
    products.values.where((p) => !p.sold && (where == null || where(p))),
    id: (p) => p.id,
    shop: (p) => p.shop,
    ready: (p) => shops[p.shop]!.open,
    boost: (p) => p.boost,
  );

  List<Shop> pickShops() => draw.mix(
    shops.values,
    id: (s) => s.id,
    shop: (s) => s.id,
    ready: (s) => s.open,
    boost: (_) => false,
  );

  List<Dish> pickDishes([bool Function(Dish)? where]) => draw.mix(
    where == null ? dishes.values : dishes.values.where(where),
    id: (d) => d.id,
    shop: (d) => d.kitchen,
    ready: canCook,
    boost: (d) => d.boost,
  );

  List<Kitchen> pickKitchens(String kind) => draw.mix(
    kitchensFor(kind),
    id: (k) => k.id,
    shop: (k) => k.id,
    ready: (k) => k.open,
    boost: (_) => false,
  );

  /// The usual order of a list or a search: what people buy most, and those that are equal take turns.
  /// A boost counts while the thing can be bought.
  List<Product> inOrder(Iterable<Product> found, [Draw? at]) {
    final d = at ?? draw;
    String id(Product p) => p.id;
    String shop(Product p) => p.shop;
    bool ready(Product p) => !p.sold && shops[p.shop]!.open;
    return d.lift(
      sorted(d.mix(found, id: id, shop: shop, ready: ready, boost: (_) => false), sorts.first),
      id: id,
      shop: shop,
      boost: (p) => p.boost && ready(p),
    );
  }

  /// The same for dishes. What can't be ordered now comes last.
  List<Dish> dishesInOrder(Iterable<Dish> found) {
    String id(Dish d) => d.id;
    String shop(Dish d) => d.kitchen;
    final all = draw.mix(found, id: id, shop: shop, ready: canCook, boost: (_) => false);
    return draw.lift(all, id: id, shop: shop, boost: (d) => d.boost && canCook(d));
  }
}
