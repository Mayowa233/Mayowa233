import '../data/menu.dart';
import '../data/models.dart';
import 'account.dart';
import 'cart.dart' show deliveryFee;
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
  int get foodFee => foodBring ? deliveryFee : 0;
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
      same.quantity = (same.quantity + l.quantity).clamp(1, mostOfOne);
    }
    changed();
    return true;
  }

  static const mostOfOne = 20;

  /// Puts [to] where [from] was, and joins it with a line that's now the same.
  void changeFood(FoodLine from, FoodLine to) {
    final i = food.indexOf(from);
    if (i < 0) return;
    food.removeAt(i);
    final same = food.where((x) => x.sameAs(to)).firstOrNull;
    if (same == null) {
      food.insert(i, to);
    } else {
      same.quantity = (same.quantity + to.quantity).clamp(1, mostOfOne);
    }
    changed();
  }

  /// One more or one less. Taking away the last one removes the line.
  void stepFood(FoodLine l, int by) {
    l.quantity = (l.quantity + by).clamp(0, mostOfOne);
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

  /// Other things from the same kitchen. Something different comes first, then the cheapest.
  List<Dish> goesWith() {
    final k = foodKitchen;
    if (k == null) return [];
    return [
      for (final d in dishes.values)
        if (d.kitchen == k.id && canCook(d) && !food.any((l) => l.dish == d.id)) d,
    ]..sort((a, b) {
        int same(Dish d) => food.any((l) => dishes[l.dish]!.section == d.section) ? 1 : 0;
        return same(a) != same(b) ? same(a) - same(b) : a.price - b.price;
      });
  }

  /// What still has to be filled in before a rider can find you.
  List<String> get foodMissing => [
    for (final k in foodBring ? const ['name', 'phone', 'address'] : const ['name', 'phone'])
      if (!switch (k) {
        'name' => form.name.trim().length > 1,
        'phone' => phoneOk(form.phone),
        _ => form.address.trim().length > 3,
      })
        k,
  ];

  // ---- after paying ----

  FoodOrder placeFood() {
    const codes = ['3915', '6048', '2771'];
    final o = FoodOrder(
      number: 'MF-${1206 + foodMade}',
      kitchen: foodKitchen!.id,
      lines: [for (final l in food) l.copy()],
      bring: foodBring,
      times: [now()],
      code: codes[foodMade % 3],
      contact: Contact(
        name: form.name.trim(),
        phone: phoneText(form.phone),
        address: form.address,
        landmark: form.landmark,
      ),
      note: foodNote.trim(),
      owner: user?.phone ?? '',
    );
    foodMade++;
    ownFood.insert(0, o);
    food = [];
    foodNote = '';
    changed();
    return o;
  }

  /// Newest first: this buyer's own, and one from yesterday on a sample account.
  List<FoodOrder> get foodOrders => [
    ...ownFood.where((o) => o.owner.isEmpty || user != null && o.owner == user!.phone),
    if (user?.sample ?? false) sampleFood,
  ];
  FoodOrder? foodOrderBy(String number) =>
      foodOrders.where((o) => o.number == number).firstOrNull;

  /// The one still being made or brought.
  FoodOrder? get foodComing => foodOrders.where((o) => o.open).firstOrNull;

  int totalOfFood(FoodOrder o) => sumOf(o.lines) + (o.bring ? deliveryFee : 0);

  void nextFoodStage(FoodOrder o) {
    if (!o.open) return;
    o.stage++;
    o.times.add(now());
    changed();
  }

  /// Roughly how many minutes are left.
  int minutesLeft(FoodOrder o) {
    final m = kitchens[o.kitchen]!.minutes;
    return o.bring
        ? switch (o.stage) { 0 => m + 5, 1 => m - 3, 2 => 9, _ => 0 }
        : switch (o.stage) { 0 => m - 5, 1 => m - 8, _ => 0 };
  }

  /// The headline and the sentence under it.
  (String, String) aboutFood(FoodOrder o) {
    final k = kitchens[o.kitchen]!;
    return switch (o.stage) {
      0 => ('Sent to the kitchen', '${k.name} has your order and your payment.'),
      1 => ('Cooking now', '${k.name} is making it fresh.'),
      2 when o.bring => ('On the way', '${o.rider} has it and is coming to ${o.contact.address}.'),
      2 => ('Ready for you', 'Collect it from ${k.name}, ${uncap(k.area)}.'),
      _ => ('Enjoy your food', o.bring ? 'Brought ${whenShort(o.times.last)}.' : 'Collected ${whenShort(o.times.last)}.'),
    };
  }

  /// Smoky jollof rice and 2 more
  String foodName(List<FoodLine> l) {
    final rest = l.length - 1;
    return dishes[l.first.dish]!.name + (rest > 0 ? ' and $rest more' : '');
  }

  /// Fills the order with the same things again. Returns what can't be made now.
  List<Dish> foodAgain(FoodOrder o) {
    final gone = <Dish>[], can = <FoodLine>[];
    for (final l in o.lines) {
      canCook(dishes[l.dish]!) ? can.add(l.copy()) : gone.add(dishes[l.dish]!);
    }
    if (can.isNotEmpty) {
      food = can;
      foodBring = o.bring;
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

/// Eaten yesterday, for the sample account.
FoodOrder makeSampleFood(Store s) {
  final t = s.opened;
  DateTime at(int h, int m) => DateTime(t.year, t.month, t.day - 1, h, m);
  return FoodOrder(
    number: 'MF-1188',
    kitchen: 'iya',
    lines: [
      FoodLine(dish: 'jollof', picks: {'Chicken'}, pepper: Pepper.plenty),
      FoodLine(dish: 'dodo'),
    ],
    bring: true,
    times: [at(13, 5), at(13, 8), at(13, 24), at(13, 36)],
    code: '5520',
    contact: const Contact(
      name: 'Aisha Bello',
      phone: '0803 000 0000',
      address: sampleAddress,
      landmark: sampleLandmark,
    ),
    stage: 3,
  );
}
