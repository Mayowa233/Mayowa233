/// What comes first, on the front pages and in a search. Every shop gets the same chance, however much
/// it sells, and a few things change every quarter of an hour. Shops that boost something get more: as much
/// more as they've put points into it.
library;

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

  /// How far back something is put. The smallest comes first, and more [weight] makes that likelier:
  /// with 2 it comes first twice as often as something with 1.
  ///
  /// Each thing keeps its place for an hour. They don't all change at once: about a quarter do every
  /// 15 minutes.
  double place(String id, [double weight = 1]) {
    final hour = (now.millisecondsSinceEpoch ~/ _quarter + _scatter(id) % 4) ~/ 4;
    final luck = (_scatter('$seed $hour $id') + 1) / 0x100000001;
    return -math.log(luck) / weight;
  }

  /// How much more likely [power] points a day make something to come first, when one of [shops] shops
  /// has a chance of 1. Twice the points are worth twice as much, and it's the same with 10 shops as with 1,000.
  static double pull(int power, int shops) => power <= 0 ? 0 : power / 20 * math.max(5, shops / 4);

  /// Puts [all] in order: one thing from each shop, then a second one from each, and so on. What's
  /// boosted keeps that chance and gets another one, as big as its [power]. What can't be had now comes
  /// after everything else, and a boost doesn't change that.
  List<T> mix<T>(
    Iterable<T> all, {
    required String Function(T) id,
    required String Function(T) shop,
    required bool Function(T) ready,
    required int Function(T) power,
  }) {
    final now = all.where(ready).toList(), n = {for (final t in now) shop(t)}.length;
    final turns = _rounds(now, id, shop);
    return [
      ..._seat(
        [for (final t in now) if (power(t) > 0) (t, place('up ${id(t)}', pull(power(t), n)))],
        turns,
        id,
        shop,
      ),
      for (final (t, _) in _rounds(all.where((t) => !ready(t)), id, shop)) t,
    ];
  }

  /// Every shop's things in turn, and how far back each of them is put.
  List<(T, double)> _rounds<T>(Iterable<T> all, String Function(T) id, String Function(T) shop) {
    final by = <String, List<T>>{};
    for (final t in all) {
      by.putIfAbsent(shop(t), () => []).add(t);
    }
    List<(K, double)> sort<K>(Iterable<K> l, double Function(K) at) =>
        [for (final k in l) (k, at(k))]..sort((a, b) => a.$2.compareTo(b.$2));
    final shelves = {for (final MapEntry(key: s, value: l) in by.entries) s: sort(l, (t) => place(id(t)))};
    return [
      for (var n = 0; shelves.values.any((l) => l.length > n); n++)
        for (final (s, at) in sort(shelves.keys.where((s) => shelves[s]!.length > n), (s) => place('shop $s $n')))
          // Only the first round is before anything that's boosted.
          (shelves[s]![n].$1, n == 0 ? at : double.infinity),
    ];
  }

  /// Brings what's boosted up in [found]. When many have boosted the same kind of thing, each comes first
  /// as often as its [power] is of all their points together.
  List<T> lift<T>(
    List<T> found, {
    required String Function(T) id,
    required String Function(T) shop,
    required int Function(T) power,
  }) => _seat(
    [for (final t in found) if (power(t) > 0) (t, place('found ${id(t)}', power(t).toDouble()))],
    [for (final t in found) (t, double.infinity)],
    id,
    shop,
  );

  /// Lets everything take its place, the smallest number first. What's boosted stands in both lines: with
  /// the others in [all], where it would be without points, and in [boosted]. So points never move it back.
  ///
  /// Of any 4 places next to each other, 3 at most go to those in [boosted], and only one of these to the
  /// same shop, as long as there's something else to put there. The rest have nothing to do with points.
  static List<T> _seat<T>(
    List<(T, double)> boosted,
    List<(T, double)> all,
    String Function(T) id,
    String Function(T) shop,
  ) {
    final up = [...boosted]..sort((a, b) => a.$2.compareTo(b.$2));
    final out = <T>[], placed = <String>{};
    // The shop of each of the last three, if points put it there.
    final last = <String?>[];
    for (var next = 0, first = 0; out.length < all.length;) {
      while (placed.contains(id(all[next].$1))) {
        next++;
      }
      while (first < up.length && placed.contains(id(up[first].$1))) {
        first++;
      }
      var at = first;
      while (at < up.length && (last.contains(shop(up[at].$1)) || placed.contains(id(up[at].$1)))) {
        at++;
      }
      final full = last.length == 3 && !last.contains(null);
      final lift = at < up.length && !full && up[at].$2 <= all[next].$2;
      final t = lift ? up[at].$1 : all[next].$1;
      out.add(t);
      placed.add(id(t));
      last.add(lift ? shop(t) : null);
      if (last.length > 3) last.removeAt(0);
    }
    return out;
  }
}

extension PickLogic on Store {
  // ignore: invalid_use_of_visible_for_testing_member
  Draw get draw => Draw(luck, mixedAt ?? now());

  /// Things that can be bought, for the marketplace.
  List<Product> pickItems([bool Function(Product)? where, Draw? at]) => (at ?? draw).mix(
    products.values.where((p) => !p.sold && (where == null || where(p))),
    id: (p) => p.id,
    shop: (p) => p.shop,
    ready: (p) => shops[p.shop]!.open,
    power: (p) => p.boost,
  );

  /// A shop is seen more too while something of it is boosted.
  List<Shop> pickShops([bool Function(Shop)? where, Draw? at]) {
    final power = <String, int>{};
    for (final p in products.values) {
      if (p.boost > 0 && !p.sold) power.update(p.shop, (n) => n + p.boost, ifAbsent: () => p.boost);
    }
    return (at ?? draw).mix(
      where == null ? shops.values : shops.values.where(where),
      id: (s) => s.id,
      shop: (s) => s.id,
      ready: (s) => s.open,
      power: (s) => power[s.id] ?? 0,
    );
  }

  List<Dish> pickDishes([bool Function(Dish)? where]) => draw.mix(
    where == null ? dishes.values : dishes.values.where(where),
    id: (d) => d.id,
    shop: (d) => d.kitchen,
    ready: canCook,
    power: (d) => d.boost,
  );

  /// The kitchens that make [kind], and what they've boosted of it.
  List<Kitchen> pickKitchens(String kind, [Draw? at]) {
    final power = <String, int>{};
    for (final d in dishes.values) {
      if (d.boost > 0 && d.kinds.contains(kind) && canCook(d)) {
        power.update(d.kitchen, (n) => n + d.boost, ifAbsent: () => d.boost);
      }
    }
    return (at ?? draw).mix(
      kitchensFor(kind),
      id: (k) => k.id,
      shop: (k) => k.id,
      ready: (k) => k.open,
      power: (k) => power[k.id] ?? 0,
    );
  }

  /// The usual order of a list or a search: what's boosted, then what people buy most, and those that are
  /// equal take turns. A boost counts while the thing can be bought. In a search for [asked], what's called
  /// that comes before what only mentions it.
  List<Product> inOrder(Iterable<Product> found, {Draw? at, String asked = ''}) {
    final d = at ?? draw;
    String id(Product p) => p.id;
    String shop(Product p) => p.shop;
    bool ready(Product p) => !p.sold && shops[p.shop]!.open;
    List<Product> order(Iterable<Product> l) => d.lift(
      sorted(d.mix(l, id: id, shop: shop, ready: ready, power: (_) => 0), sorts.first),
      id: id,
      shop: shop,
      power: (p) => ready(p) ? p.boost : 0,
    );
    if (asked.isEmpty) return order(found);
    final l = found.toList();
    return [...order(l.where((p) => called(p, asked))), ...order(l.where((p) => !called(p, asked)))];
  }

  /// The same for dishes. What can't be ordered now comes last.
  List<Dish> dishesInOrder(Iterable<Dish> found, [Draw? at]) {
    final d = at ?? draw;
    String id(Dish d) => d.id;
    String shop(Dish d) => d.kitchen;
    final all = d.mix(found, id: id, shop: shop, ready: canCook, power: (_) => 0);
    return d.lift(all, id: id, shop: shop, power: (x) => canCook(x) ? x.boost : 0);
  }
}
