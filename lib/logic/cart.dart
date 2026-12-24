import '../data/catalog.dart';
import '../data/models.dart';
import 'chats.dart';
import 'store.dart';
import 'text.dart';

/// What a buyer pays for one of our drivers, for each shop.
const deliveryFee = 1200;

/// Items from one shop, which are delivered or collected together.
/// Large ones are on their own, because the shop delivers those.
typedef Group = ({Shop shop, bool large, List<CartItem> items});

enum AddResult { added, chooseSize }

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

  Way wayFor(Group g) => g.large ? Way.seller : ways[g.shop.id] ?? Way.delivery;
  int get deliveries => groups().where((g) => wayFor(g) == Way.delivery).length;

  /// Something is brought by our driver, or may be brought by the shop, so we need an address.
  bool get anyDelivery => groups().any((g) => wayFor(g) != Way.pickup);
  bool get anyLarge => groups().any((g) => g.large);

  /// What stands beside "Delivery" in the totals.
  String get feeText => deliveries > 0
      ? naira(fee)
      : anyLarge
      ? 'Agreed in your chat'
      : 'Free pickup';
  int get fee => deliveries * deliveryFee;
  int get total => subtotal + fee;
  bool inCart(String id) => live.any((i) => i.id == id);

  /// Yellow, size 41
  String choiceText(CartItem i) {
    final p = products[i.id]!;
    return cap(
      [if (p.choosesColour) p.colours[i.colour], if (i.size != null) 'size ${i.size}'].join(', '),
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
    if (p.sold || i.size != null && p.out.contains(i.size)) return false;
    final same = live.where((c) => c.sameAs(i)).firstOrNull;
    if (same == null) {
      cart.add(i.copy());
    } else {
      same.quantity = (same.quantity + i.quantity).clamp(1, p.maxQuantity);
    }
    return true;
  }

  void changeQuantity(CartItem i, int by) {
    i.quantity = (i.quantity + by).clamp(1, products[i.id]!.maxQuantity);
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

  /// Turns the cart into an order, with one part for each shop.
  PlacedOrder placeOrder() {
    final u = user;
    if (u != null && anyDelivery && form.address.isNotEmpty) {
      final l = u.addresses ??= [];
      if (!l.any((a) => a.address == form.address)) {
        l.add(
          Address(
            id: now().microsecondsSinceEpoch,
            label: l.isEmpty ? 'Hostel' : 'Other',
            address: form.address,
            landmark: form.landmark,
            main: l.isEmpty,
          ),
        );
      }
    }
    const codes = ['4821', '7365', '2094'];
    final gs = groups();
    final o = PlacedOrder(
      number: 'MM-${20418 + madeCount++}',
      name: form.name.trim(),
      phone: form.phone,
      total: total,
      delivery: anyDelivery,
      parts: [
        for (final (i, g) in gs.indexed)
          (
            shop: g.shop.id,
            items: [for (final x in g.items) x.copy()],
            way: wayFor(g),
            when: g.large ? '' : slotText(g.shop.id, wayFor(g)),
            code: codes[i % 3],
          ),
      ],
    );
    final t = now();
    mine.insertAll(0, [
      for (final p in o.parts)
        Order(
          key: '${o.number}${p.shop}${p.way == Way.seller ? '-large' : ''}',
          number: o.number,
          shop: p.shop,
          way: p.way,
          items: [for (final x in p.items) x.copy()],
          times: [t],
          due: p.way == Way.seller ? null : nextSlot(p.shop, p.way),
          code: p.code,
          contact: Contact(
            name: o.name,
            phone: phoneText(o.phone),
            address: form.address,
            landmark: form.landmark,
          ),
          owner: u?.phone ?? '',
        ),
    ]);
    cart = [];
    ways = {};
    placed = o;
    for (final x in mine.take(o.parts.length)) {
      if (x.large) askToDeliver(x);
    }
    changed();
    return o;
  }
}
