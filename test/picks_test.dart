import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:malete_marketplace/logic/picks.dart';

typedef _Thing = ({String id, String shop, bool ready, int power});

/// [shops] with how much each of them sells, and the points a day on what's boosted.
List<_Thing> _shelves(Map<String, int> shops, {Map<String, int> boosted = const {}, Set<String> shut = const {}}) => [
  for (final MapEntry(key: s, value: n) in shops.entries)
    for (var i = 0; i < n; i++)
      (id: '$s$i', shop: s, ready: !shut.contains(s), power: boosted['$s$i'] ?? 0),
];

List<_Thing> _mix(List<_Thing> all, int seed, DateTime at) => Draw(seed, at).mix(
  all,
  id: (t) => t.id,
  shop: (t) => t.shop,
  ready: (t) => t.ready,
  power: (t) => t.power,
);
List<_Thing> _find(List<_Thing> all, int seed, DateTime at) =>
    Draw(seed, at).lift(all, id: (t) => t.id, shop: (t) => t.shop, power: (t) => t.ready ? t.power : 0);

/// How many of [phones] see each thing in the first [places].
Map<String, double> _seen(List<_Thing> all, DateTime at, {required int places, int phones = 3000, bool front = false}) {
  final n = <String, int>{};
  for (var seed = 0; seed < phones; seed++) {
    for (final t in (front ? _mix : _find)(all, seed, at).take(places)) {
      n.update(t.id, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return {for (final t in all) t.id: (n[t.id] ?? 0) / phones};
}

/// A market of [n] shops with 4 things each, where one of them has [power] points a day on something.
List<_Thing> _market(int n, int power) =>
    _shelves({for (var i = 0; i < n; i++) 's$i-': 4}, boosted: {if (power > 0) 's0-0': power});

void main() {
  final at = DateTime(2026, 12, 28, 12);

  test('nothing is lost or shown twice', () {
    final all = _shelves({'a': 50, 'b': 2, 'c': 7}, shut: {'c'});
    final got = _mix(all, 3, at);
    expect(got.length, all.length);
    expect({for (final t in got) t.id}.length, all.length);
    // What can't be had now is at the end.
    expect(got.take(52).every((t) => t.ready), isTrue);
  });

  test('every shop gets the same chance, however much it sells', () {
    final all = _shelves({'a': 50, 'b': 2, 'c': 7, 'd': 1});
    final first = <String, int>{}, item = <String, int>{};
    for (var seed = 0; seed < 4000; seed++) {
      final got = _mix(all, seed, at);
      // One from each shop before any shop has a second.
      expect({for (final t in got.take(4)) t.shop}.length, 4);
      first.update(got.first.shop, (n) => n + 1, ifAbsent: () => 1);
      item.update(got.firstWhere((t) => t.shop == 'c').id, (n) => n + 1, ifAbsent: () => 1);
    }
    for (final n in first.values) {
      expect(n, inInclusiveRange(880, 1120), reason: '$first');
    }
    expect(item.length, 7);
    for (final n in item.values) {
      expect(n, inInclusiveRange(470, 670), reason: '$item');
    }
  });

  test('a few things change every quarter of an hour, and not before', () {
    final all = _shelves({for (var i = 0; i < 12; i++) 'shop$i': 9});
    List<String> top(DateTime t) => [for (final x in _mix(all, 11, t).take(12)) x.id]..sort();
    var last = top(at);
    expect(top(at.add(const Duration(minutes: 14))), last);
    var kept = 0;
    for (var q = 1; q <= 40; q++) {
      final now = top(at.add(Duration(minutes: 15 * q)));
      kept += now.where(last.contains).length;
      last = now;
    }
    // Most of the 12 stay each time.
    expect(kept / 40, inInclusiveRange(7, 11.6));
    expect(top(at.add(const Duration(hours: 1))).where(top(at).contains).length, lessThan(6));
  });

  test('another phone sees something else', () {
    final all = _shelves({for (var i = 0; i < 12; i++) 'shop$i': 9});
    List<String> ids(int seed) => [for (final x in _mix(all, seed, at)) x.id];
    expect(ids(1), isNot(ids(2)));
    expect(ids(1), ids(1));
  });

  group('points a day', () {
    test('40 comes first twice as often as 20, on every phone and all day', () {
      final all = _shelves({'a': 1, 'b': 1, 'c': 1, 'd': 1}, boosted: {'a0': 20, 'b0': 40});
      var phones = 0, hours = 0;
      for (var i = 0; i < 4000; i++) {
        final one = _find(all, i, at), two = _find(all, 5, at.add(Duration(hours: i)));
        for (final l in [one, two]) {
          expect({for (final t in l.take(2)) t.id}, {'a0', 'b0'}, reason: 'both are above what isn’t boosted');
          expect(l.length, 4);
        }
        if (one.first.id == 'b0') phones++;
        if (two.first.id == 'b0') hours++;
      }
      expect(phones / 4000, closeTo(2 / 3, .03));
      expect(hours / 4000, closeTo(2 / 3, .03));
    });

    test('the more of all the points something has, the more it’s first', () {
      for (final powers in [[20, 100], [50, 50], [20, 30, 50], [20, 20, 20, 40, 100, 300]]) {
        final all = _shelves({for (var i = 0; i < powers.length; i++) 's$i-': 1, 'x': 9},
            boosted: {for (final (i, p) in powers.indexed) 's$i-0': p});
        final sum = powers.reduce((a, b) => a + b), first = _seen(all, at, places: 1, phones: 6000);
        for (final (i, p) in powers.indexed) {
          expect(first['s$i-0'], closeTo(p / sum, .025), reason: '$p of $powers');
        }
      }
    });

    test('with 40 shops boosting the same thing, more points are still seen more', () {
      // Ten shops with each of these.
      const powers = [20, 40, 80, 160];
      final all = _shelves({for (var i = 0; i < 100; i++) 's$i-': 1}, boosted: {for (var i = 60; i < 100; i++) 's$i-0': powers[i % 4]});
      final seen = _seen(all, at, places: 8);
      double of(int k) => [for (var i = 60 + k; i < 100; i += 4) seen['s$i-0']!].reduce((a, b) => a + b) / 10;
      for (var k = 0; k < 3; k++) {
        expect(of(k + 1) / of(k), inInclusiveRange(1.5, 2.1), reason: '${powers[k + 1]} against ${powers[k]}');
      }
      // The same points are worth the same to everybody.
      for (var k = 0; k < 4; k++) {
        for (var i = 60 + k; i < 100; i += 4) {
          expect(seen['s$i-0']! / of(k), inInclusiveRange(.8, 1.2));
        }
      }
    });

    test('on the front page every point counts, even with nobody else boosting', () {
      for (final shops in [5, 20, 200]) {
        final got = [for (final p in [0, 20, 40, 100, 300]) _seen(_market(shops, p), at, places: 6, phones: shops > 50 ? 500 : 1500, front: true)['s0-0']!];
        for (var i = 1; i < got.length; i++) {
          expect(got[i], greaterThan(got[i - 1] - (got[i - 1] > .98 ? .02 : 0)), reason: '$shops shops: $got');
        }
        // As the market grows, a boost is still worth what it was.
        expect(got[1], greaterThan(.6), reason: '$shops shops: $got');
        expect(got[3], greaterThan(.95), reason: '$shops shops: $got');
      }
    });

    test('adding points never moves something down', () {
      final r = math.Random(4);
      for (var n = 0; n < 400; n++) {
        final shops = {for (var i = 0; i < 2 + r.nextInt(14); i++) 's$i-': 1 + r.nextInt(5)};
        final others = {for (final s in shops.keys.skip(1)) if (r.nextBool()) '${s}0': 20 + r.nextInt(12) * 10};
        for (final (what, look) in [('front', _mix), ('search', _find)]) {
          var last = 1 << 20;
          for (final p in [0, 20, 30, 60, 110, 400]) {
            final now = look(_shelves(shops, boosted: {...others, 's0-0': p}), n, at).indexWhere((t) => t.id == 's0-0');
            expect(now, lessThanOrEqualTo(last), reason: '$what $n with $p');
            last = now;
          }
        }
      }
    });

    test('the points can be on one thing or on two, and the shop is first as often', () {
      double first(Map<String, int> mine) {
        final seen = _seen(_shelves({'a': 3, 'b': 2, 'c': 5}, boosted: {...mine, 'b0': 60}), at, places: 1, phones: 5000);
        return seen['a0']! + seen['a1']!;
      }

      expect(first({'a0': 60}), closeTo(.5, .03));
      expect(first({'a0': 30, 'a1': 30}), closeTo(.5, .03));
    });
  });

  group('nobody takes it all', () {
    /// Whatever the others have boosted, everything is at most four times as far back as it would be without.
    void fair(List<_Thing> got, List<_Thing> without, String why) {
      final at = {for (final (i, t) in got.indexed) t.id: i};
      for (final (i, t) in without.indexed) {
        expect(at[t.id], lessThanOrEqualTo(4 * i + 3), reason: '$why: ${t.id}');
      }
    }

    List<_Thing> plain(List<_Thing> all) => [for (final t in all) (id: t.id, shop: t.shop, ready: t.ready, power: 0)];

    test('300 different markets: everything is there once, in the right order', () {
      final r = math.Random(9);
      for (var n = 0; n < 300; n++) {
        final shops = {for (var i = 0; i < 1 + r.nextInt(12); i++) 's$i-': 1 + r.nextInt(9)}, all0 = _shelves(shops);
        final much = r.nextDouble();
        final all = _shelves(shops,
            boosted: {for (final t in all0) if (r.nextDouble() < much) t.id: 20 + r.nextInt(50)},
            shut: {for (final s in shops.keys) if (r.nextInt(5) == 0) s});
        for (final (what, look) in [('front', _mix), ('search', _find)]) {
          final got = look(all, n, at);
          expect(got.length, all.length);
          expect({for (final t in got) t.id}.length, all.length, reason: '$what $n');
          fair(got, look(plain(all), n, at), '$what $n');
          if (what == 'front') {
            final open = all.where((t) => t.ready).length;
            expect(got.take(open).every((t) => t.ready), isTrue, reason: 'closed ones are last');
          }
        }
      }
    });

    test('a shop that boosts ten things doesn’t push out another shop’s one', () {
      final all = _shelves({'c': 9, 'small': 1, 'big': 10}, boosted: {for (var i = 0; i < 10; i++) 'big$i': 100, 'small0': 20});
      for (var seed = 0; seed < 500; seed++) {
        final got = _find(all, seed, at);
        expect({for (final t in got.take(2)) t.shop}, {'big', 'small'});
        expect(got.take(8).where((t) => t.shop == 'big').length, 2);
      }
    });

    test('60 of 200 shops boost: every fourth place is still for the others, and each of them gets there', () {
      final all = _shelves({for (var i = 0; i < 200; i++) 's$i-': 1}, boosted: {for (var i = 0; i < 60; i++) 's$i-0': 20});
      final seen = <String>{};
      var others = 0;
      for (var seed = 0; seed < 1500; seed++) {
        final got = _mix(all, seed, at), rest = got.take(12).where((t) => t.power == 0);
        if (seed < 200) fair(got, _mix(plain(all), seed, at), 'front $seed');
        others += rest.length;
        seen.addAll([for (final t in rest) t.id]);
      }
      expect(seen.length, 140);
      expect(others / 1500, inInclusiveRange(2, 4));
    });

    test('when everything is boosted it’s only the points that count', () {
      final all = _shelves({'a': 1, 'b': 1, 'c': 1, 'd': 1, 'e': 1}, boosted: {'a0': 20, 'b0': 20, 'c0': 20, 'd0': 20, 'e0': 80});
      final first = _seen(all, at, places: 1, phones: 5000);
      expect(first['e0'], closeTo(.5, .03));
      for (final s in ['a0', 'b0', 'c0', 'd0']) {
        expect(first[s], closeTo(.125, .02));
      }
    });

    test('a boost waits while its shop is closed', () {
      final all = _shelves({'a': 2, 'b': 2, 'c': 2}, boosted: {'a0': 500}, shut: {'a'});
      for (var seed = 0; seed < 300; seed++) {
        expect({for (final t in _mix(all, seed, at).skip(4)) t.shop}, {'a'});
        expect([for (final t in _find(all, seed, at)) t.id], [for (final t in all) t.id], reason: 'as if there was none');
      }
    });
  });

  test('1,500 things are put in order quickly', () {
    for (final every in [1, 3, 1000]) {
      final all = _shelves({for (var i = 0; i < 150; i++) 's$i-': 10}, boosted: {for (var i = 0; i < 1500; i += every) 's${i % 150}-${i ~/ 150}': 20 + i % 7 * 10});
      final t = Stopwatch()..start();
      for (var seed = 0; seed < 20; seed++) {
        _mix(all, seed, at);
        _find(all, seed, at);
      }
      expect(t.elapsedMilliseconds / 40, lessThan(60), reason: 'every $every');
      printOnFailure('${t.elapsedMilliseconds / 40} ms each');
    }
  });
}
