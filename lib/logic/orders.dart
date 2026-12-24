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
      ? const ['Paid', 'Filmed', 'On the way', 'Delivered']
      : o.large
      ? const ['Paid', 'Filmed', 'Arrange it', 'Received']
      : const ['Paid', 'Filmed', 'Ready', 'Collected'];

  /// today, by 6 pm
  String etaText(Order o) => o.due == null
      ? 'soon'
      : '${dayOf(o.due!)}, ${o.delivery ? 'by' : 'from'}$nb${clock12(o.due!)}';

  /// The headline and the sentence under it.
  (String, String) aboutOrder(Order o) {
    final s = shops[o.shop]!, total = naira(totalOf(o));
    if (o.cancelled) {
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
    if (o.large) {
      const agree = 'It’s too big for our bikes, so agree in your chat on who brings it.';
      return switch (o.stage) {
        0 => ('Agree on delivery', '$agree ${s.name} is getting it ready.'),
        1 => ('Agree on delivery', '$agree ${s.name} has filmed it.'),
        2 => (
          'Ready for you',
          'Agree in your chat on who brings it and when. If ${s.name} delivers it, pay them the delivery fee when it arrives.',
        ),
        _ => ('You got it ${whenShort(o.times[3])}', 'From ${s.name}.'),
      };
    }
    if (!o.delivery) {
      return switch (o.stage) {
        0 => ('Collect ${etaText(o)}', '${s.name} is getting it ready. We’ll text you when it is.'),
        1 => (
          'Collect ${etaText(o)}',
          '${s.name} has filmed it. We’ll text you as soon as you can collect it.',
        ),
        2 => ('Ready to collect', '${s.area}. ${s.hours}.'),
        _ => ('Collected ${whenShort(o.times[3])}', 'From ${s.name}, ${uncap(s.area)}.'),
      };
    }
    if (o.stage == 3) {
      return (
        'Delivered ${whenShort(o.times[3])}',
        'To ${contactOf(o).address}.',
      );
    }
    if (o.late) {
      return (
        'Now arriving ${etaText(o)}',
        'Sorry, this one is late. It was due ${dayOf(o.wasDue!)}, by$nb${clock12(o.wasDue!)}, '
            'but ${s.name} is still waiting for a driver.',
      );
    }
    return switch (o.stage) {
      2 => ('Arriving ${etaText(o)}', '${o.rider} checked it against the shop’s video and is on the way to you.'),
      1 => ('Arrives ${etaText(o)}', '${s.name} has filmed it. The driver checks it’s the same one before taking it.'),
      _ => ('Arrives ${etaText(o)}', '${s.name} has been told, and is getting it ready.'),
    };
  }

  /// Everything that has happened, newest first.
  List<(DateTime, String)> updatesFor(Order o) {
    final s = shops[o.shop]!, t = o.times;
    return [
      (t[0], 'You placed the order'),
      (t[0], 'Your transfer arrived. We’re keeping it safe.'),
      if (o.large) (t[0], 'We asked ${s.name} if they can deliver it'),
      if (t.length > 1) (t[1], '${s.name} filmed it'),
      if (t.length > 2)
        (
          t[2],
          o.delivery
              ? '${o.rider ?? 'The driver'} checked it at the shop and took it'
              : o.large
              ? 'Ready. Agree on delivery in your chat'
              : 'Ready to collect',
        ),
      if (t.length > 3)
        (
          t[3],
          o.delivery
              ? 'You checked it and gave ${o.rider ?? 'the driver'} your code'
              : 'You checked it and gave the shop your code',
        ),
      if (o.reportedAt != null) (o.reportedAt!, 'You reported a problem: ${o.report}'),
      if (o.done && o.reportedAt == null && now().isAfter(o.reportBy!))
        (o.reportBy!, 'We paid ${s.name}'),
      if (o.cancelledAt != null) (o.cancelledAt!, 'You cancelled the order'),
      if (o.refundedAt != null) (o.refundedAt!, '${naira(totalOf(o))} refunded'),
    ].reversed.toList();
  }

  void cancelOrder(Order o) {
    o.cancelledAt = now();
    changed();
  }

  /// Something is wrong with it, so the shop isn't paid yet.
  void reportProblem(Order o, String what) {
    o.report = what;
    o.reportedAt = now();
    changed();
  }

  bool canReport(Order o) => o.done && o.reportedAt == null && now().isBefore(o.reportBy!);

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
      items: [for (final i in a.items) i.copy()],
      times: [...a.times],
      stage: a.stage,
      due: a.due,
      rider: a.rider,
      cancelledAt: a.cancelledAt,
      code: a.code,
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
