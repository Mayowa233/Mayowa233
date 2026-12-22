import '../data/catalog.dart';
import '../data/models.dart';
import 'account.dart';
import 'cart.dart';
import 'store.dart';
import 'text.dart';

extension OrderLogic on Store {
  /// Orders this buyer can see: their own, plus samples on a sample account.
  List<Order> get orders => [
    ...mine.where((o) => o.owner.isEmpty || user != null && o.owner == user!.phone),
    if (user?.sample ?? false) ...sampleOrders,
  ];

  /// Still to come, with the one on the road first.
  List<Order> get openOrders {
    final l = orders.where((o) => o.open).toList();
    int rank(Order o) => o.stage == 2 && o.delivery ? 9 : o.stage;
    final at = {for (final (i, o) in l.indexed) o.key: i};
    return l..sort((a, b) => rank(a) != rank(b) ? rank(b) - rank(a) : at[a.key]! - at[b.key]!);
  }

  Order? orderBy(String key) => [...mine, ...sampleOrders].where((o) => o.key == key).firstOrNull;
  List<Order> partsOf(Order o) =>
      [...mine, ...sampleOrders].where((x) => x.number == o.number && x != o).toList();

  int itemsTotal(Order o) => o.items.fold(0, (n, i) => n + priceOf(i));
  int totalOf(Order o) => itemsTotal(o) + (o.delivery ? deliveryFee : 0);
  Contact contactOf(Order o) =>
      o.contact ??
      Contact(
        name: 'Aisha Bello',
        phone: phoneText(user?.phone ?? '08030000000'),
        address: sampleAddress,
        landmark: sampleLandmark,
      );

  String orderName(Order o) =>
      products[o.items.first.id]!.name +
      (o.items.length > 1 ? ' and ${o.items.length - 1} more' : '');

  /// Orange, size L, from Fola Wears
  String orderNote(Order o) => cap(
    [
      if (o.items.length == 1 && choiceText(o.items.first).isNotEmpty) choiceText(o.items.first),
      'from ${shops[o.shop]!.name}',
    ].join(', '),
  );

  List<String> stagesOf(Order o) => o.delivery
      ? const ['Ordered', 'Packed', 'On the way', 'Delivered']
      : const ['Ordered', 'Packed', 'Ready', 'Collected'];

  /// today, by 6 pm
  String etaText(Order o) => o.due == null
      ? 'soon'
      : '${dayOf(o.due!)}, ${o.delivery ? 'by' : 'from'}$nb${clock12(o.due!)}';

  /// The headline and the sentence under it.
  (String, String) aboutOrder(Order o) {
    final s = shops[o.shop]!, total = naira(totalOf(o));
    if (o.cancelled) {
      if (o.pay == PayBy.later) {
        return ('Order cancelled', 'You hadn’t paid, so there’s nothing to refund.');
      }
      final back = o.refundedAt;
      if (back != null) {
        final d = dayOf(back), on = d.contains('day') || d == 'tomorrow' ? d : 'on $d';
        return ('Order cancelled', '$total went back to the account you paid from $on.');
      }
      return (
        'Order cancelled',
        '$total is going back to the account you paid from. '
            'It should be there by ${when(o.cancelledAt!.add(const Duration(days: 1)))}.',
      );
    }
    if (!o.delivery) {
      return switch (o.stage) {
        0 => ('Collect ${etaText(o)}', '${s.name} is packing it. We’ll text you when it’s ready.'),
        1 => (
          'Collect ${etaText(o)}',
          'It’s packed. We’ll text you as soon as you can collect it.',
        ),
        2 => ('Ready to collect', '${s.area}. ${s.hours}.'),
        _ => ('Collected ${whenShort(o.times[3])}', 'From ${s.name}, ${uncap(s.area)}.'),
      };
    }
    if (o.stage == 3) {
      return (
        'Delivered ${whenShort(o.times[3])}',
        o.confirmed
            ? 'To ${contactOf(o).address}.'
            : 'Check it’s what you ordered, then tell us you got it.',
      );
    }
    if (o.late) {
      return (
        'Now arriving ${etaText(o)}',
        'Sorry, this one is late. It was due ${dayOf(o.wasDue!)}, by$nb${clock12(o.wasDue!)}, '
            'but ${s.name} is still waiting for a rider.',
      );
    }
    return switch (o.stage) {
      2 => ('Arriving ${etaText(o)}', '${o.rider} has it and is on the way to you.'),
      1 => ('Arrives ${etaText(o)}', 'It’s packed and waiting for the rider.'),
      _ => ('Arrives ${etaText(o)}', '${s.name} has your order and is packing it.'),
    };
  }

  /// Everything that has happened, newest first.
  List<(DateTime, String)> updatesFor(Order o) {
    final s = shops[o.shop]!, t = o.times;
    return [
      (t[0], 'You placed the order'),
      if (o.pay != PayBy.later)
        (t[0], o.pay == PayBy.bank ? 'Your transfer arrived' : 'Your card payment went through'),
      if (t.length > 1) (t[1], '${s.name} packed it'),
      if (t.length > 2)
        (
          t[2],
          o.delivery ? '${o.rider ?? 'The rider'} picked it up from the shop' : 'Ready to collect',
        ),
      if (t.length > 3)
        (
          t[3],
          o.delivery
              ? 'Delivered to ${contactOf(o).address}'
              : 'You showed the code and collected it',
        ),
      if (o.gotAt != null) (o.gotAt!, 'You told us you got it'),
      if (o.cancelledAt != null) (o.cancelledAt!, 'You cancelled the order'),
      if (o.refundedAt != null) (o.refundedAt!, '${naira(totalOf(o))} refunded'),
    ].reversed.toList();
  }

  void cancelOrder(Order o) {
    o.cancelledAt = now();
    changed();
  }

  void confirmGot(Order o) {
    o.confirmed = true;
    o.gotAt = now();
    changed();
  }

  /// Moves a sample order along, because no shop is really packing it.
  void nextStage(Order o) {
    if (!o.open) return;
    o.stage++;
    o.wasDue = null;
    o.times.add(now());
    if (o.stage == 2 && o.delivery) {
      o.rider = 'Musa';
      o.due = soon(35);
    }
    if (o.stage == 3) o.confirmed = !o.delivery;
    changed();
  }

  /// Puts everything back in the cart. Returns what could not be added.
  List<CartItem> buyAgain(Order o) {
    final missing = o.items.where((i) => !addItem(i)).toList();
    changed();
    return missing;
  }

  /// Finds an order made without an account. Samples stand in for ones we do not know.
  Order findOrder(String number, String phone) {
    final n = 'MM-${number.replaceAll(RegExp(r'\D'), '')}';
    final found = mine
        .where((o) => o.number == n && phoneDigits(o.contact?.phone) == phone)
        .firstOrNull;
    if (found != null) return found;
    final a = sampleOrders.first;
    final o = Order(
      key: '${n}f',
      number: n,
      shop: a.shop,
      way: a.way,
      pay: a.pay,
      items: [for (final i in a.items) i.copy()],
      times: [...a.times],
      stage: a.stage,
      due: a.due,
      rider: a.rider,
      confirmed: a.confirmed,
      cancelledAt: a.cancelledAt,
      gotAt: a.gotAt,
      contact: Contact(
        name: 'Aisha Bello',
        phone: phoneText(phone),
        address: sampleAddress,
        landmark: sampleLandmark,
      ),
    );
    mine = [o, ...mine.where((x) => x.key != o.key)];
    changed();
    return o;
  }
}
