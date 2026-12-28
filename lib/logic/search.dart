/// Product search with spelling help, filters and sorting. No state, so it is easy to test.
library;

import 'dart:math' as math;

import '../data/catalog.dart';
import '../data/help.dart';
import '../data/models.dart';
import '../data/stock.dart';

const priceBands = [
  ('Under ₦5,000', 0, 4999),
  ('₦5,000 to ₦10,000', 5000, 10000),
  ('₦10,000 to ₦15,000', 10001, 15000),
  ('Over ₦15,000', 15001, 1 << 40),
];
const sorts = ['Most popular', 'Newest first', 'Lowest price', 'Highest price', 'Best rated'];

const _commonWords = [
  'sneakers', 'slip-ons', 'slippers', 'shoes', 'running shoes', 'backpack', 'handbag', 'purse', //
  'earbuds', 'headphones', 'speakers', 'phone case', 'hoodie', 'polo shirt', 'tee', 'juice',
  'pillow', 'mug', 'watch', 'sunglasses', 'hat', 'yoga mat', 'controller',
];

/// Words worth suggesting: common ones, and what the shops sell.
List<String> get searchWords => [
  ..._commonWords,
  if (!samplesInShop) ...{for (final p in products.values) p.name.toLowerCase()},
];

/// What people buy most, and can buy now.
List<Product> favourites(int n, {Set<String> not = const {}}) =>
    ([...products.values.where((p) => !p.sold && !not.contains(p.id))]..sort((a, b) => b.count.compareTo(a.count)))
        .take(n)
        .toList();

/// What came in last.
List<Product> newest(int n) =>
    ([...products.values.where((p) => !p.sold)]..sort((a, b) => a.rank.compareTo(b.rank))).take(n).toList();

class Filters {
  Filters({
    Set<int>? prices,
    Set<String>? sizes,
    Set<String>? colours,
    Set<String>? conditions,
    Set<String>? shops,
    this.rating = 0,
  }) : prices = prices ?? {},
       sizes = sizes ?? {},
       colours = colours ?? {},
       conditions = conditions ?? {},
       shops = shops ?? {};

  final Set<int> prices;
  final Set<String> sizes, colours, conditions, shops;
  double rating;

  Filters copy() => Filters(
    prices: {...prices},
    sizes: {...sizes},
    colours: {...colours},
    conditions: {...conditions},
    shops: {...shops},
    rating: rating,
  );

  int get count =>
      prices.length +
      sizes.length +
      colours.length +
      conditions.length +
      shops.length +
      (rating > 0 ? 1 : 0);

  void clear() {
    for (final s in [prices, sizes, colours, conditions, shops]) {
      s.clear();
    }
    rating = 0;
  }

  bool matches(Product p) =>
      (prices.isEmpty ||
          prices.any((i) => p.price >= priceBands[i].$2 && p.price <= priceBands[i].$3)) &&
      (sizes.isEmpty || sizes.any((z) => p.sizes.contains(z) && !p.out.contains(z))) &&
      (colours.isEmpty || colours.any(p.colours.contains)) &&
      (conditions.isEmpty || conditions.contains(p.condition)) &&
      (shops.isEmpty || shops.contains(p.shop)) &&
      p.rating >= rating;
}

/// Adds [v] if missing, removes it if there.
void toggle<T>(Set<T> set, T v) => set.remove(v) || set.add(v);

List<Product> sorted(Iterable<Product> items, String sort) {
  final l = items.toList();
  final index = {for (final (i, p) in l.indexed) p.id: i};
  int popular(Product a, Product b) => a.boost != b.boost ? (a.boost ? -1 : 1) : b.count.compareTo(a.count);
  int by(Product a, Product b) => switch (sort) {
    'Newest first' => a.rank.compareTo(b.rank),
    'Lowest price' => a.price.compareTo(b.price),
    'Highest price' => b.price.compareTo(a.price),
    'Best rated' =>
      a.rating != b.rating ? b.rating.compareTo(a.rating) : b.count.compareTo(a.count),
    _ => popular(a, b),
  };
  return l..sort((a, b) {
    final c = by(a, b);
    return c != 0 ? c : index[a.id]!.compareTo(index[b.id]!);
  });
}

/// How many letters must change to turn [a] into [b].
int editDistance(String a, String b) {
  final d = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    var p = d[0];
    d[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final t = d[j];
      d[j] = math.min(math.min(d[j] + 1, d[j - 1] + 1), p + (a[i - 1] == b[j - 1] ? 0 : 1));
      p = t;
    }
  }
  return d[b.length];
}

List<Product> _hits(String q) {
  final words = q
      .toLowerCase()
      .replaceAll(RegExp(r'size \d+'), '')
      .trim()
      .split(RegExp(r'\s+'))
      .map((w) => w.length > 3 ? w.replaceFirst(RegExp(r'(es|s)$'), '') : w);
  return boostFirst(
    products.values.where((p) {
      final t = '${p.name} ${p.cat} ${p.keywords} ${shops[p.shop]!.name}'.toLowerCase();
      return words.every(t.contains);
    }),
    (p) => p.boost,
  );
}

/// What sellers have boosted, and then the rest. Only for things that were being looked for anyway.
List<T> boostFirst<T>(Iterable<T> found, bool Function(T) boost) => [
  ...found.where(boost),
  ...found.where((t) => !boost(t)),
];

/// One "sneaker" as well as "sneakers", so either can be misspelt.
Set<String> _vocabulary() {
  final words = {
    ...searchWords,
    for (final p in products.values)
      ...'${p.name} ${p.keywords}'.toLowerCase().split(RegExp(r'[^a-z0-9’-]+')).where((w) => w.length > 3),
  };
  return {
    ...words,
    for (final w in words)
      if (w.length > 4 && w.endsWith('s')) w.substring(0, w.length - 1),
  };
}

class Found {
  const Found(this.items, [this.corrected]);
  final List<Product> items;

  /// The word searched for instead, when what was typed looked misspelt.
  final String? corrected;
}

/// [scope] is a category or shop name, or empty for everywhere.
Found search(String q, [String scope = '']) {
  bool within(Product p) => scope.isEmpty || p.cat == scope || shops[p.shop]!.name == scope;
  final direct = _hits(q);
  if (direct.isNotEmpty) return Found(direct.where(within).toList());
  var best = '';
  var bestDistance = 1 << 30;
  for (final w in _vocabulary()) {
    final d = editDistance(q.toLowerCase(), w);
    if (d < bestDistance) (best, bestDistance) = (w, d);
  }
  if (bestDistance <= math.max(1, q.length ~/ 4)) {
    return Found(_hits(best).where(within).toList(), best);
  }
  return const Found([]);
}

class Suggestions {
  const Suggestions(this.words, this.items, this.shopIds, this.didYouMean);
  final List<String> words, shopIds;
  final List<Product> items;
  final String? didYouMean;
  bool get isEmpty => words.isEmpty && items.isEmpty && shopIds.isEmpty && didYouMean == null;
}

Suggestions suggest(String typed, String scope) {
  final l = typed.toLowerCase();
  bool starts(String s) => s.split(' ').any((w) => w.startsWith(l));
  final words = searchWords
      .where((w) => (w.startsWith(l) || starts(w)) && search(w, scope).items.isNotEmpty)
      .take(4)
      .toList();
  final items = _hits(typed)
      .where((p) => scope.isEmpty || p.cat == scope || shops[p.shop]!.name == scope)
      .take(4)
      .toList();
  final found = scope.isNotEmpty
      ? <String>[]
      : shops.values.where((s) => starts(s.name.toLowerCase())).map((s) => s.id).take(2).toList();
  final fix = words.isEmpty && items.isEmpty && typed.length > 3 ? search(typed).corrected : null;
  return Suggestions(words, items, found, fix);
}

String? firstCategoryOf(String word) => _hits(word).firstOrNull?.cat;

/// Items in a list page: a category, 'Under ₦5,000' or 'New today'.
List<Product> itemsIn(String name) => products.values
    .where(
      (p) => categories.any((c) => c.name == name)
          ? p.cat == name
          : name == 'Under ₦5,000'
          ? p.price < 5000
          : p.rank <= (p.sample ? 5 : 40),
    )
    .toList();

/// How many reviews gave each number of stars.
Map<int, int> starCounts(List<Review> l) => {
  for (var n = 5; n > 0; n--) n: l.where((r) => r.stars == n).length,
};

/// A help question and where to find it.
typedef HelpHit = ({int topic, int item});

HelpItem helpAt(HelpHit h) => helpTopics[h.topic].items[h.item];

final _helpIndex = [
  for (final (i, t) in helpTopics.indexed)
    for (final (j, q) in t.items.indexed)
      (
        hit: (topic: i, item: j),
        question: q.question.toLowerCase(),
        words: '${q.question} ${q.answer.join(',')} ${q.link} ${q.target} ${q.keywords} ${t.title}'
            .toLowerCase(),
      ),
];

List<HelpHit> searchHelp(String v) {
  const skip = {'the', 'how', 'can', 'what', 'why', 'does', 'and', 'for', 'you', 'with'};
  final words = v
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((w) => w.length > 2 && !skip.contains(w))
      .map(
        (w) => w.length > 4
            ? w
                  .replaceFirst(RegExp(r'(ing|ed|es|s)$'), '')
                  .replaceFirstMapped(RegExp(r'([rltp])\1$'), (m) => m[1]!)
            : w,
      )
      .toList();
  if (words.isEmpty) return [];
  final scored = [
    for (final (i, f) in _helpIndex.indexed)
      (
        i: i,
        hit: f.hit,
        n: words.where(f.words.contains).length + words.where(f.question.contains).length,
      ),
  ].where((x) => x.n > 0).toList()..sort((a, b) => a.n != b.n ? b.n - a.n : a.i - b.i);
  return [for (final x in scored.take(6)) x.hit];
}
