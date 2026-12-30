/// Product search with spelling help, filters and sorting. No state, so it is easy to test.
library;

import 'dart:math' as math;

import '../data/catalog.dart';
import '../data/help.dart';
import '../data/models.dart';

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
  ...{for (final p in products.values) p.name.toLowerCase()},
];

/// What came in last.
List<Product> newest(int n) =>
    ([...products.values.where((p) => !p.sold)]..sort((a, b) => a.rank.compareTo(b.rank))).take(n).toList();

class Filters {
  Filters({
    Set<int>? prices,
    Set<String>? sizes,
    Set<String>? conditions,
    Set<String>? shops,
    this.rating = 0,
  }) : prices = prices ?? {},
       sizes = sizes ?? {},
       conditions = conditions ?? {},
       shops = shops ?? {};

  final Set<int> prices;
  final Set<String> sizes, conditions, shops;
  double rating;

  Filters copy() => Filters(
    prices: {...prices},
    sizes: {...sizes},
    conditions: {...conditions},
    shops: {...shops},
    rating: rating,
  );

  int get count =>
      prices.length +
      sizes.length +
      conditions.length +
      shops.length +
      (rating > 0 ? 1 : 0);

  void clear() {
    for (final s in [prices, sizes, conditions, shops]) {
      s.clear();
    }
    rating = 0;
  }

  bool matches(Product p) =>
      (prices.isEmpty ||
          prices.any((i) => p.price >= priceBands[i].$2 && p.price <= priceBands[i].$3)) &&
      (sizes.isEmpty || sizes.any((z) => p.sizes.contains(z) && !p.out.contains(z))) &&
      (conditions.isEmpty || conditions.contains(p.condition)) &&
      (shops.isEmpty || shops.contains(p.shop)) &&
      p.rating >= rating;
}

/// Adds [v] if missing, removes it if there.
void toggle<T>(Set<T> set, T v) => set.remove(v) || set.add(v);

List<Product> sorted(Iterable<Product> items, String sort) {
  final l = items.toList();
  final index = {for (final (i, p) in l.indexed) p.id: i};
  int by(Product a, Product b) => switch (sort) {
    'Newest first' => a.rank.compareTo(b.rank),
    'Lowest price' => a.price.compareTo(b.price),
    'Highest price' => b.price.compareTo(a.price),
    'Best rated' =>
      a.rating != b.rating ? b.rating.compareTo(a.rating) : b.count.compareTo(a.count),
    _ => b.count.compareTo(a.count),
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

const _marks = {'à': 'a', 'á': 'a', 'â': 'a', 'è': 'e', 'é': 'e', 'ê': 'e', 'ẹ': 'e', 'ì': 'i', 'í': 'i', 'î': 'i', 'ò': 'o', 'ó': 'o', 'ô': 'o', 'ọ': 'o', 'ù': 'u', 'ú': 'u', 'û': 'u', 'ṣ': 's', 'ǹ': 'n', 'ń': 'n'};

/// Without capitals and tone marks: Ìyá is found as iya.
String plain(String s) => s.toLowerCase().replaceAll(RegExp('[\u0300-\u036f]'), '').replaceAllMapped(RegExp('[^\x00-\x7f]'), (m) => _marks[m[0]] ?? m[0]!);

final _between = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Whether every word of [typed] is in [text], forgiving a wrong letter in longer words. Mama T’s is also found as mamats.
bool like(String typed, String text, {bool exact = false}) {
  final words = plain(typed).split(_between).where((w) => w.isNotEmpty).toList(), has = plain(text).split(_between);
  if (words.isEmpty) return false;
  bool near(String w, String x) =>
      x.startsWith(w) ||
      w.length > 3 && x.contains(w) ||
      !exact && w.length > 3 && editDistance(w, x) <= (w.length > 6 ? 2 : 1);
  final whole = words.join();
  return words.every((w) => has.any((x) => near(w, x))) || whole.length > 2 && has.join().contains(whole);
}

/// The shops called something like [typed].
List<Shop> shopsCalled(String typed) => named(typed, shops.values, (s) => s.name);

/// Those with [typed] in their [name]. A name that's only close counts when there's no better one.
List<T> named<T>(String typed, Iterable<T> from, String Function(T) name) {
  final right = [for (final x in from) if (like(typed, name(x), exact: true)) x];
  return right.isNotEmpty ? right : [for (final x in from) if (like(typed, name(x))) x];
}

List<String> _wordsOf(String q) => q
      .toLowerCase()
      .replaceAll(RegExp(r'size \d+'), '')
      .trim()
      .split(RegExp(r'\s+'))
      .map((w) => w.length > 3 ? w.replaceFirst(RegExp(r'(es|s)$'), '') : w)
      .toList();

/// Whether [p] is called [q], or is that kind of thing. Others only mention it.
bool called(Product p, String q) => _wordsOf(q).every('${p.name} ${p.cat}'.toLowerCase().contains);

List<Product> _hits(String q) {
  final words = _wordsOf(q);
  return products.values.where((p) {
    final t = '${p.name} ${p.cat} ${p.keywords} ${shops[p.shop]!.name}'.toLowerCase();
    return words.every(t.contains);
  }).toList();
}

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

/// [order] puts the best ones first, since there's only room for a few.
Suggestions suggest(String typed, String scope, List<Product> Function(Iterable<Product>) order) {
  final l = typed.toLowerCase();
  bool starts(String s) => s.split(' ').any((w) => w.startsWith(l));
  final words = searchWords
      .where((w) => (w.startsWith(l) || starts(w)) && search(w, scope).items.isNotEmpty)
      .take(4)
      .toList();
  final items = order(
    _hits(typed).where((p) => scope.isEmpty || p.cat == scope || shops[p.shop]!.name == scope),
  ).take(4).toList();
  final found = scope.isNotEmpty
      ? <String>[]
      : shopsCalled(typed).map((s) => s.id).take(3).toList();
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
          : p.rank <= 40,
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
