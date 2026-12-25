import '../data/catalog.dart';
import '../data/models.dart';
import 'server.dart';
import 'store.dart';
import 'text.dart';

/// Items from one shop, which are delivered or collected together.
/// Large ones are on their own, because a bike can't carry those.
typedef Group = ({Shop shop, bool large, List<CartItem> items});

enum AddResult { added, chooseSize }

/// What's left to transfer for the payment called [id]. It's nothing when the wallet covered it.
typedef Bought = ({int id, int sum});

extension CartLogic on Store {
  /// Items that will be charged for.
  List<CartItem> get live => [
    for (final i in cart)
      if (i.undo == null && !i.gone) i,
  ];
  int get cartCount => live.fold(0, (n, i) => n + i.quantity);
  int priceOf(CartItem i) => products[i.id]!.price * i.quantity;
  int get subtotal => live.fold(0, (n, i) => n + priceOf(i));

  List<Group> groups([List<CartItem>? items]) {
    final by = <(String, bool), List<CartItem>>{};
    for (final i in items ?? live) {
      final p = products[i.id]!;
      by.putIfAbsent((p.shop, p.large), () => []).add(i);
    }
    return [
      for (final e in by.entries) (shop: shops[e.key.$1]!, large: e.key.$2, items: e.value),
    ];
  }

  Way wayFor(Group g) => g.large
      ? Way.seller
      : ways[g.shop.id] == Way.pickup && g.shop.pickup
      ? Way.pickup
      : Way.delivery;
  int get deliveries => groups().where((g) => wayFor(g) == Way.delivery).length;

  /// Something is brought by a biker, or may be brought by the shop, so we need an address.
  bool get anyDelivery => groups().any((g) => wayFor(g) != Way.pickup);
  bool get anyLarge => groups().any((g) => g.large);

  /// What stands beside "Delivery" in the totals.
  String get feeText => deliveries > 0
      ? naira(fee)
      : anyLarge
      ? 'Agree with the shop'
      : 'Free pickup';
  int get fee => deliveries * deliveryFee;
  int get total => subtotal + fee;
  bool inCart(String id) => live.any((i) => i.id == id);

  String photoOf(CartItem i) => products[i.id]!.photos(i.colour).first;

  /// Yellow, size 41
  String choiceText(CartItem i) {
    final p = products[i.id]!;
    return cap(
      [if (p.choosesColour) p.colours[i.colour], if (i.size != null) p.sizeText(i.size!)].join(', '),
    );
  }

  /// Adds what is picked for this product.
  AddResult addPicked(String id) {
    final p = products[id]!, k = pick(id);
    if (p.sizes.length == 1) k.size = p.sizes.first;
    if (p.sizes.isNotEmpty && k.size == null) return AddResult.chooseSize;
    cart.removeWhere((i) => i.gone && i.id == id);
    addItem(CartItem(id: id, colour: k.colour, size: k.size));
    changed();
    return AddResult.added;
  }

  /// False if that size is sold out.
  bool addItem(CartItem i) {
    final p = products[i.id]!;
    if (p.sample || p.sold || i.size != null && p.out.contains(i.size)) return false;
    final same = live.where((c) => c.sameAs(i)).firstOrNull;
    if (same == null) {
      cart.add(i.copy());
    } else {
      same.quantity = (same.quantity + i.quantity).clamp(1, p.maxOf(i.size));
    }
    return true;
  }

  void changeQuantity(CartItem i, int by) {
    i.quantity = (i.quantity + by).clamp(1, products[i.id]!.maxOf(i.size));
    changed();
  }

  void removeItem(CartItem i) {
    i.undo = 'removed';
    changed();
  }

  void saveForLater(CartItem i) {
    i.undo = saved.contains(i.id) ? 'already saved' : 'saved';
    saved.add(i.id);
    changed();
  }

  void undoItem(CartItem i) {
    if (i.undo == 'saved') saved.remove(i.id);
    i.undo = null;
    changed();
  }

  /// Leaving the cart takes away the Undo rows.
  void tidyCart() => cart.removeWhere((i) => i.undo != null);

  void setWay(String shop, Way w) {
    ways[shop] = w;
    changed();
  }

  List<String> get neededFields =>
      anyDelivery ? const ['name', 'phone', 'address'] : const ['name', 'phone'];

  /// Checkout fields that still need fixing.
  List<String> badFields() => [
    for (final k in neededFields)
      if (!fieldOk(k, form[k])) k,
  ];

  bool fieldOk(String k, String v) => switch (k) {
    'name' => v.trim().length > 1,
    'phone' => phoneOk(v),
    'address' => v.trim().length > 3,
    _ => true,
  };

  /// The address with what it's near, as the biker reads it.
  String get place => [form.address.trim(), form.landmark.trim()].where((t) => t.isNotEmpty).join('. ');

  /// How much of [sum] the wallet can cover.
  int fromWallet(int sum) => (mine?.wallet ?? 0) < sum ? mine?.wallet ?? 0 : sum;

  /// Orders what's in the cart, with one part for each shop.
  Future<Bought> buyCart({required bool wallet}) => _buy(total, wallet, [
    for (final g in groups())
      {
        'shop': int.parse(g.shop.id),
        'way': wayFor(g).name,
        'note': (form.note ?? '').trim(),
        'lines': [
          for (final i in g.items)
            {'item': int.parse(i.id), 'label': i.size ?? '', 'qty': i.quantity},
        ],
      },
  ], () {
    cart = [];
    ways = {};
    form.note = null;
  });

  /// The same for food.
  Future<Bought> buyFood({
    required bool wallet,
    required String kitchen,
    required bool bring,
    required int total,
    required List<Map<String, Object>> lines,
  }) => _buy(total, wallet, [
    {
      'shop': int.parse(kitchen),
      'way': (bring ? Way.delivery : Way.pickup).name,
      'note': foodNote.trim(),
      'lines': lines,
    },
  ], () {
    food = [];
    foodNote = '';
  });

  Future<Bought> _buy(int total, bool wallet, List<Map<String, Object>> parts, void Function() empty) async {
    keepAddress();
    final r = await send('buy', {
      'name': form.name.trim(),
      'phone': form.phone,
      'place': place,
      'parts': parts,
      'total': total,
      'wallet': wallet,
    });
    empty();
    changed();
    // There may be less left now.
    pullFront();
    final p = r.j('payment');
    return (id: p.n('id'), sum: p.n('sum'));
  }

  /// Remembers a new address for next time.
  void keepAddress() {
    if (form.address.trim().isEmpty || addresses.any((a) => a.address == form.address.trim())) return;
    addresses.add(
      Address(
        id: now().microsecondsSinceEpoch,
        label: addresses.isEmpty ? 'Home' : 'Other',
        address: form.address.trim(),
        landmark: form.landmark.trim(),
        main: addresses.isEmpty,
      ),
    );
  }
}
