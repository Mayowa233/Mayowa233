/// Puts what the server has on the shelves.
library;

import 'dart:ui' show Color;

import '../logic/api.dart' show J;
import '../logic/text.dart';
import 'catalog.dart';
import 'menu.dart';
import 'models.dart';

/// Nothing real is on sale on this side yet.
bool get samplesInShop => products.values.every((p) => p.sample);
bool get samplesInFood => dishes.values.every((d) => d.sample);

void useSamples() {
  _fill(shops, sampleShops);
  _fill(products, sampleProducts);
  _fill(kitchens, sampleKitchens);
  _fill(dishes, sampleDishes);
}

void _fill<T>(Map<String, T> to, Map<String, T> from) => to
  ..clear()
  ..addAll(from);

String _since(J s) {
  final t = s.t('since');
  return t == null ? '' : 'Selling here since ${months[t.month - 1]} ${t.year}';
}

/// What there is of each size, and how many altogether.
({Map<String, int> of, int left}) _counts(J i) {
  final of = {for (final s in i.l('stock')) s.s('label'): s.n('left')};
  return (of: of, left: of.values.fold(0, (a, b) => a + b));
}

void stockShops(J front) {
  final open = {
    for (final s in front.l('shops'))
      if (s.s('side') != 'food') s.s('id'): s,
  };
  final items = [
    for (final i in front.l('items'))
      if (open.containsKey(i.s('shop')) && i.words('photos').isNotEmpty) i,
  ];
  if (items.isEmpty) {
    _fill(shops, sampleShops);
    return _fill(products, sampleProducts);
  }
  _fill(shops, {
    for (final MapEntry(key: id, value: s) in open.entries)
      id: Shop(
        id: id,
        name: s.s('name'),
        kind: s.s('kind'),
        rating: s.d('rating'),
        count: s.n('count'),
        area: s.s('area'),
        hours: s.b('open') ? 'Closes ${s.j('hours').s('closes')}' : 'Opens ${s.j('hours').s('opens')}',
        week: _week(s),
        open: s.b('open'),
        verified: s.b('badge'),
        pickup: s.b('pickup'),
        since: _since(s),
        about: s.s('about'),
        photo: s.s('photo').isEmpty ? null : s.s('photo'),
      ),
  });
  _fill(products, {
    for (final (n, i) in items.indexed) i.s('id'): _product(i, n),
  });
}

String _week(J s) {
  final h = s.j('hours');
  return '${h.s('days')}, ${h.s('opens')} to ${h.s('closes')}';
}

Product _product(J i, int rank) {
  final c = _counts(i), labels = [for (final l in c.of.keys) if (l.isNotEmpty) l];
  return Product(
    id: i.s('id'),
    name: i.s('name'),
    price: i.n('price'),
    was: i.n('was'),
    shop: i.s('shop'),
    cat: i.s('kind'),
    images: i.words('photos'),
    width: 100,
    rating: i.d('rating'),
    count: i.n('count'),
    colours: const [],
    keywords: i.s('about').toLowerCase(),
    rank: rank,
    sizes: labels,
    out: [for (final l in labels) if (c.of[l] == 0) l],
    stock: c.of,
    left: c.left,
    sold: c.left == 0,
    condition: i.b('used') ? 'Fairly used' : 'New',
    full: true,
    large: i.b('large'),
    about: i.s('about').isEmpty ? null : i.s('about'),
  );
}

/// Each kitchen's plates have an edge in one of these.
const _rims = [
  Color(0xFFB5482F), Color(0xFF2F6B4F), Color(0xFF3B5B8C), Color(0xFFC98A1B), Color(0xFF8A3B5E), //
];

void stockKitchens(J front) {
  final open = {
    for (final s in front.l('shops'))
      if (s.s('side') == 'food') s.s('id'): s,
  };
  final items = [
    for (final i in front.l('items'))
      if (open.containsKey(i.s('shop')) && i.words('photos').isNotEmpty) i,
  ];
  if (items.isEmpty) {
    _fill(kitchens, sampleKitchens);
    return _fill(dishes, sampleDishes);
  }
  final cooks = {for (final i in items) i.s('shop')};
  // The one most people rated, or the newest.
  String best(String shop) => items
      .where((i) => i.s('shop') == shop)
      .reduce((a, b) => b.n('count') > a.n('count') ? b : a)
      .s('id');
  _fill(kitchens, {
    for (final MapEntry(key: id, value: s) in open.entries)
      if (cooks.contains(id))
        id: Kitchen(
          id: id,
          name: s.s('name'),
          kind: s.s('kind'),
          rim: _rims[s.n('id') % _rims.length],
          rating: s.d('rating'),
          count: s.n('count'),
          minutes: 0,
          area: s.s('area'),
          hours: _week(s),
          until: s.j('hours').s('closes'),
          known: best(id),
          opens: s.b('open') ? null : 'Opens at ${s.j('hours').s('opens')}',
          photo: s.s('photo').isEmpty ? null : s.s('photo'),
          pickup: s.b('pickup'),
          verified: s.b('badge'),
          about: s.s('about'),
        ),
  });
  _fill(dishes, {for (final i in items) i.s('id'): _dish(i)});
}

Dish _dish(J i) {
  final c = _counts(i), kind = i.s('kind');
  final labels = [for (final e in c.of.entries) if (e.key.isNotEmpty && e.value > 0) e.key];
  return Dish(
    id: i.s('id'),
    name: i.s('name'),
    price: i.n('price'),
    kitchen: i.s('shop'),
    section: kind,
    kinds: [foodKinds.first.$1, kind],
    about: i.s('about'),
    photo: i.words('photos').first,
    asks: labels.length > 1 ? [Ask('Which one?', [for (final l in labels) (l, 0)], must: true)] : const [],
    gone: c.left == 0,
    left: c.left,
    label: labels.length == 1 ? labels.first : '',
    small: kind == 'Drinks' || kind == 'Snacks',
    big: 1,
    rating: i.d('rating'),
    count: i.n('count'),
  );
}
