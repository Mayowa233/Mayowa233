import 'dart:math' as math;

import '../data/menu.dart';
import '../data/models.dart';
import 'cart.dart';
import 'search.dart' show editDistance;
import 'store.dart';
import 'text.dart';

export '../data/menu.dart';

/// Ordering food. One order comes from one kitchen, so it's all brought hot at the same time.
extension FoodLogic on Store {
  int get foodCount => food.fold(0, (n, l) => n + l.quantity);

  /// The kitchen the order is from, or null while there's nothing in it.
  Kitchen? get foodKitchen => food.isEmpty ? null : kitchens[dishes[food.first.dish]!.kitchen];

  int eachOf(FoodLine l) {
    final d = dishes[l.dish]!;
    var sum = d.price;
    for (final a in d.asks) {
      for (final (name, more) in a.options) {
        if (l.picks.contains(name)) sum += more;
      }
    }
    return sum;
  }

  int priceOfLine(FoodLine l) => eachOf(l) * l.quantity;
  int sumOf(List<FoodLine> l) => l.fold(0, (n, x) => n + priceOfLine(x));
  int get foodSubtotal => sumOf(food);

  /// A kitchen may not let people come for their food.
  bool get foodBrought => foodBring || !(foodKitchen?.pickup ?? true);
  int get foodFee => foodBrought ? deliveryFee : 0;
  int get foodTotal => foodSubtotal + foodFee;

  /// Eba, beef, plenty of pepper
  String lineText(FoodLine l) {
    final d = dishes[l.dish]!;
    return cap([
      for (final a in d.asks)
        for (final (name, _) in a.options)
          if (l.picks.contains(name)) uncap(name),
      if (l.pepper == Pepper.little) 'a little pepper',
      if (l.pepper == Pepper.plenty) 'plenty of pepper',
    ].join(', '));
  }

  /// A dish as it comes, with the first of everything that has to be chosen.
  FoodLine plain(Dish d) => FoodLine(
    dish: d.id,
    picks: {
      for (final a in d.asks)
        if (a.must) a.options.first.$1,
    },
  );

  bool canCook(Dish d) => !d.gone && kitchens[d.kitchen]!.open;

  /// False if the order is from another kitchen, and nothing was added.
  bool addFood(FoodLine l) {
    final k = foodKitchen;
    if (k != null && k.id != dishes[l.dish]!.kitchen) return false;
    final same = food.where((x) => x.sameAs(l)).firstOrNull;
    if (same == null) {
      food.add(l);
    } else {
      same.quantity = (same.quantity + l.quantity).clamp(1, mostOf(same));
    }
    changed();
    return true;
  }

  static const mostOfOne = 20;
  int mostOf(FoodLine l) => math.min(mostOfOne, dishes[l.dish]!.left ?? mostOfOne);

  /// Puts [to] where [from] was, and joins it with a line that's now the same.
  void changeFood(FoodLine from, FoodLine to) {
    final i = food.indexOf(from);
    if (i < 0) return;
    food.removeAt(i);
    final same = food.where((x) => x.sameAs(to)).firstOrNull;
    if (same == null) {
      food.insert(i, to);
    } else {
      same.quantity = (same.quantity + to.quantity).clamp(1, mostOf(same));
    }
    changed();
  }

  /// One more or one less. Taking away the last one removes the line.
  void stepFood(FoodLine l, int by) {
    l.quantity = (l.quantity + by).clamp(0, mostOf(l));
    if (l.quantity == 0) food.remove(l);
    changed();
  }

  void emptyFood() {
    food.clear();
    foodNote = '';
    changed();
  }

  void setBring(bool on) {
    foodBring = on;
    changed();
  }

  /// Sides, snacks and drinks from the same kitchen that aren't in the order yet, cheapest first.
  List<Dish> goesWith() {
    final k = foodKitchen;
    if (k == null) return [];
    return [
      for (final d in dishes.values)
        if (d.small && d.kitchen == k.id && canCook(d) && !food.any((l) => l.dish == d.id)) d,
    ]..sort((a, b) => a.price - b.price);
  }

  /// What still has to be filled in before a biker can find you.
  List<String> get foodMissing => [
    for (final k in foodBrought ? const ['name', 'phone', 'address'] : const ['name', 'phone'])
      if (!switch (k) {
        'name' => form.name.trim().length > 1,
        'phone' => phoneOk(form.phone),
        _ => form.address.trim().length > 3,
      })
        k,
  ];

  Future<Bought> orderFood({required bool wallet}) => buyFood(
    wallet: wallet,
    kitchen: foodKitchen!.id,
    bring: foodBrought,
    total: foodTotal,
    lines: [
      for (final l in food)
        {'item': int.parse(l.dish), 'label': l.picks.firstOrNull ?? dishes[l.dish]!.label, 'qty': l.quantity},
    ],
  );

  /// Fills the order with the same things again. Returns what can't be had now.
  List<Line> foodAgain(Order o) {
    final gone = <Line>[], can = <FoodLine>[];
    for (final l in o.lines) {
      final d = dishes[l.item];
      if (d == null || !canCook(d) || l.label.isNotEmpty && d.mustChoose && !d.asks.first.options.any((x) => x.$1 == l.label)) {
        gone.add(l);
      } else {
        can.add(FoodLine(dish: d.id, picks: {if (d.mustChoose) l.label}, quantity: l.quantity));
      }
    }
    if (can.isNotEmpty) {
      food = can;
      foodBring = o.delivery;
      changed();
    }
    return gone;
  }

  // ---- finding food ----

  /// Dishes that can be made now come first.
  List<Dish> foodOf(String kind) => _openFirst([
    for (final d in dishes.values)
      if (d.kinds.contains(kind)) d,
  ]);

  List<Dish> _openFirst(List<Dish> l) => [
    ...l.where(canCook),
    ...l.where((d) => !canCook(d)),
  ];

  List<Kitchen> kitchensFor(String kind) => [
    for (final k in kitchens.values)
      if (kind == foodKinds.first.$1 ||
          dishes.values.any((d) => d.kitchen == k.id && d.kinds.contains(kind)))
        k,
  ];

  /// Finds dishes and kitchens, forgiving a wrong letter in longer words.
  ({List<Dish> dishes, List<Kitchen> kitchens}) findFood(String typed) {
    final words = typed.toLowerCase().split(RegExp(r'[^a-z0-9]+')).where((w) => w.length > 1).toList();
    if (words.isEmpty) return (dishes: const [], kitchens: const []);
    bool near(String w, String x) =>
        x.startsWith(w) ||
        w.length > 3 && x.contains(w) ||
        w.length > 3 && editDistance(w, x) <= (w.length > 6 ? 2 : 1);
    bool all(String text) {
      final has = text.toLowerCase().split(RegExp(r'[^a-z0-9]+'));
      return words.every((w) => has.any((x) => near(w, x)));
    }

    // What it's called counts for more than what's in it.
    final byName = <Dish>[], others = <Dish>[];
    for (final d in dishes.values) {
      if (all(d.name)) {
        byName.add(d);
      } else if (all('${d.name} ${d.words} ${d.kinds.skipWhile((k) => k == 'Popular').join(' ')}')) {
        others.add(d);
      }
    }
    return (
      dishes: _openFirst([...byName, ...others]),
      kitchens: [
        for (final k in kitchens.values)
          if (all('${k.name} ${k.kind}')) k,
      ],
    );
  }

  void rememberFood(String typed) {
    final t = typed.trim();
    if (t.length < 2) return;
    foodRecent = [t, ...foodRecent.where((r) => r.toLowerCase() != t.toLowerCase())].take(5).toList();
    keep();
  }
}
