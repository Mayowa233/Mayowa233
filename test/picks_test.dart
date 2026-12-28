import 'package:flutter_test/flutter_test.dart';
import 'package:malete_marketplace/logic/picks.dart';

typedef _Thing = ({String id, String shop, bool ready, bool boost});

/// [shops] with how much each of them sells.
List<_Thing> _shelves(Map<String, int> shops, {Set<String> boosted = const {}, Set<String> shut = const {}}) => [
  for (final MapEntry(key: s, value: n) in shops.entries)
    for (var i = 0; i < n; i++)
      (id: '$s$i', shop: s, ready: !shut.contains(s), boost: boosted.contains('$s$i')),
];

List<_Thing> _mix(List<_Thing> all, int seed, DateTime at) => Draw(seed, at).mix(
  all,
  id: (t) => t.id,
  shop: (t) => t.shop,
  ready: (t) => t.ready,
  boost: (t) => t.boost,
);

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

  test('something boosted comes first more often, but not always', () {
    final all = _shelves({'a': 10, 'b': 10, 'c': 10, 'd': 10}, boosted: {'b4'});
    var first = 0, top = 0;
    for (var seed = 0; seed < 2000; seed++) {
      final got = _mix(all, seed, at);
      if (got.first.id == 'b4') first++;
      if (got.take(4).any((t) => t.id == 'b4')) top++;
    }
    expect(first, inInclusiveRange(1050, 1240));
    expect(top, 2000);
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

  group('many boost at once', () {
    List<_Thing> find(List<_Thing> all, int seed, DateTime at) =>
        Draw(seed, at).lift(all, id: (t) => t.id, shop: (t) => t.shop, boost: (t) => t.boost);

    test('two shops with the same drink take turns at the top of a search', () {
      final all = _shelves({'old': 1, 'new': 1, 'c': 1, 'd': 1}, boosted: {'old0', 'new0'});
      var phones = 0, hours = 0;
      for (var i = 0; i < 2000; i++) {
        final one = find(all, i, at), two = find(all, 5, at.add(Duration(hours: i)));
        for (final l in [one, two]) {
          expect({for (final t in l.take(2)) t.id}, {'old0', 'new0'});
          expect(l.length, 4);
        }
        if (one.first.id == 'old0') phones++;
        if (two.first.id == 'old0') hours++;
      }
      // Half of the phones, and half of the day on each phone.
      expect(phones, inInclusiveRange(900, 1100));
      expect(hours, inInclusiveRange(900, 1100));
    });

    test('60 of 200 shops boost the same thing: all are seen as often, and so are the others', () {
      final all = _shelves({for (var i = 0; i < 200; i++) 's$i-': 1}, boosted: {for (var i = 0; i < 60; i++) 's$i-0'});
      for (final (what, look) in [('search', find), ('front', _mix)]) {
        final seen = <String, int>{};
        for (var seed = 0; seed < 6000; seed++) {
          final got = look(all, seed, at);
          expect({for (final t in got) t.id}.length, 200);
          for (var i = 0; i < 12; i += 4) {
            expect(got.skip(i).take(4).where((t) => t.boost).length, lessThanOrEqualTo(2), reason: what);
          }
          for (final t in got.take(12).where((t) => t.boost)) {
            seen.update(t.id, (n) => n + 1, ifAbsent: () => 1);
          }
        }
        // Six of the first twelve places, shared by 60, is 600 each.
        final n = seen.values.toList()..sort();
        expect(n.length, 60, reason: what);
        expect(n.first, greaterThan(480), reason: '$what $n');
        expect(n.last, lessThan(720), reason: '$what $n');
      }
    });

    test('boosting ten things doesn’t push another shop’s one away', () {
      final all = _shelves({'big': 10, 'small': 1, 'c': 4}, boosted: {for (var i = 0; i < 10; i++) 'big$i', 'small0'});
      for (var seed = 0; seed < 500; seed++) {
        final got = find(all, seed, at);
        expect({for (final t in got.take(2)) t.shop}, {'big', 'small'});
        expect({for (final t in got.skip(2).take(2)) t.shop}, {'c'});
      }
    });

    test('nothing is lost when only boosted things, or none, are left', () {
      for (final boosted in [<String>{}, {'a0', 'a1', 'a2', 'b0', 'b1', 'b2'}, {'b1'}]) {
        final all = _shelves({'a': 3, 'b': 3}, boosted: boosted);
        expect({for (final t in find(all, 1, at)) t.id}.length, 6);
        expect({for (final t in _mix(all, 1, at)) t.id}.length, 6);
      }
    });
  });
}
