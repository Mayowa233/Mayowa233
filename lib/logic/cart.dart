import '../data/catalog.dart';
import '../data/models.dart';
import 'server.dart';
import 'store.dart';
import 'text.dart';

/// Items from one shop, which are delivered or collected together.
/// Large ones are on their own, because a bike can't carry those.
typedef Parcel = ({Shop shop, bool large, List<CartItem> items});

enum AddResult { added, chooseSize }

/// Shops that are closed, with the one that opens first on top.
int byOpening(DateTime? a, DateTime? b) => a == null ? (b == null ? 0 : 1) : b == null ? -1 : a.compareTo(b);

/// What's left to transfer for the payment called [id]. It's nothing when the wallet covered it.
typedef Bought = ({int id, int sum});

extension CartLogic on Store {
  List<CartItem> get live => [
    for (final i in cart)
      if (i.undo == null && !i.gone) i,
  ];
  int get cartCount => live.fold(0, (n, i) => n + i.quantity);

  /// What can be ordered now. The rest waits in the cart until its shop opens.
  List<CartItem> get ready => [
    for (final i in live)
      if (shops[products[i.id]!.shop]!.open) i,
  ];
  int get readyCount => ready.fold(0, (n, i) => n + i.quantity);

  List<Shop> get closedShops => {
    for (final i in live) shops[products[i.id]!.shop]!,
  }.where((s) => !s.open).toList()..sort((a, b) => byOpening(a.opensAt, b.opensAt));

  int priceOf(CartItem i) => products[i.id]!.price * i.quantity;
  int get subtotal => ready.fold(0, (n, i) => n + priceOf(i));

  List<Parcel> groups([List<CartItem>? items]) {
    final by = <(String, bool), List<CartItem>>{};
    for (final i in items ?? ready) {
      final p = products[i.id]!;
      by.putIfAbsent((p.shop, p.large), () => []).add(i);
    }
    return [
      for (final e in by.entries) (shop: shops[e.key.$1]!, large: e.key.$2, items: e.value),
    ];
  }

  Way wayFor(Parcel g) => g.large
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

  /// Orders what can be ordered now, with one part for each shop.
  Future<Bought> buyCart({required bool wallet}) {
    final now = groups(), paid = ready;
    return buyParts(total, wallet, [
    for (final g in now)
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
      cart.removeWhere(paid.contains);
      ways.removeWhere((id, _) => now.any((g) => g.shop.id == id));
      form.note = null;
    });
  }

  /// Asks the server to say when a closed shop opens, or not to.
  Future<void> remind(String shop, {required bool on}) => send('buyer/remind', {'shop': int.parse(shop), 'on': on});

  /// Pays for [parts], one for each shop, and then takes them away with [empty].
  Future<Bought> buyParts(int total, bool wallet, List<Map<String, Object>> parts, void Function() empty) async {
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
