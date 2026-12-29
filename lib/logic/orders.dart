import '../data/catalog.dart';
import '../data/menu.dart';
import '../data/models.dart';
import '../data/times.dart';
import 'cart.dart';
import 'server.dart';
import 'store.dart';
import 'text.dart';

/// What somebody has bought.
extension OrderLogic on Store {
  List<Order> ordersOf({required bool food}) => [
    for (final o in mine?.orders ?? const <Order>[])
      if (o.food == food) o,
  ];
  Order? orderBy(String id) => mine?.orders.where((o) => o.id == id).firstOrNull;
  Payment? paymentBy(int id) => mine?.payments.where((p) => p.id == id).firstOrNull;
  List<Order> paidWith(int payment) => [
    for (final o in mine?.orders ?? const <Order>[])
      if (o.payment == payment) o,
  ];

  /// The food that's still coming.
  Order? get foodComing => ordersOf(food: true).where((o) => o.open && o.paid).firstOrNull;

  /// The newest thing they have that nobody has given stars yet, for a few days.
  Order? toRate({required bool food}) => ordersOf(food: food)
      .where(
        (o) =>
            o.done &&
            o.stars == 0 &&
            o.report.isEmpty &&
            !o.test &&
            !unrated.contains(o.id) &&
            now().difference(o.finished!) < const Duration(days: 5),
      )
      .firstOrNull;

  /// Something is happening today, so news about it should reach a phone in a pocket at once.
  /// An order that's a few days away can wait for the next time the phone looks.
  bool get waiting =>
      _asked ||
      (mine?.orders.any((o) => o.open && !(o.accepted == null && o.waitDay != null && o.waitDay!.isAfter(now()))) ?? false);

  /// They wrote to a shop in the last 12 hours, so an answer may be on its way.
  bool get _asked {
    final from = now().subtract(const Duration(hours: 12));
    return mine?.chats.any((c) => c.messages.any((m) => m.mine && !m.auto && m.at.isAfter(from))) ?? false;
  }

  /// Smoky jollof rice and 2 more, size 41
  String orderName(Order o) =>
      Line.all(o.lines) + (o.lines.length == 1 && o.lines.first.label.isNotEmpty ? ', ${o.lines.first.label}' : '');

  /// The steps, and how far it is.
  (List<String>, int) stepsOf(Order o) => (
    [
      if (o.food) 'Sent' else 'Paid',
      o.food ? 'Cooking' : 'Accepted',
      ...switch (o.way) {
        Way.delivery => const ['On its way', 'Delivered'],
        Way.pickup => const ['Ready', 'Collected'],
        Way.seller => const ['Arrange it', 'Received'],
      },
    ],
    o.stage > 1
        ? o.stage
        : o.accepted != null
        ? 1
        : 0,
  );

  /// The headline and the sentence under it.
  (String, String) aboutOrder(Order o) {
    final shop = o.shopName, b = o.biker;
    if (o.cancelled) {
      return (
        'Order cancelled',
        [o.why, if (o.back > 0) '${naira(o.back)} is in your wallet.'].join(' '),
      );
    }
    if (!o.paid) {
      final p = paymentBy(o.payment);
      return p?.said ?? false
          ? ('Checking your transfer', 'We’ll send your order to $shop as soon as it arrives.')
          : ('Waiting for your transfer', p == null ? '' : 'Pay before ${clock12(p.until)} to keep it.');
    }
    if (o.returning) {
      return ('Going back to $shop', 'You’ll get your money in your wallet when it’s there.');
    }
    if (o.done) return ('Enjoy it', '${o.delivery ? 'Delivered' : 'You got it'} ${whenShort(o.finished!)}.');
    if (o.stage == 0 && o.accepted == null) {
      final day = o.waitDay;
      if (day == null) return ('Sent to $shop', 'They’ll answer before ${byText(o.answerBy ?? o.at)}.');
      return o.waitOk
          ? ('Coming ${dayOf(day)}', '$shop will have it ${dayOf(day)}. We’ll tell you when they send it.')
          : ('Can you wait until ${dayOf(day)}?', '$shop will have it by then. You can wait, or cancel and get your money back.');
    }
    if (o.food && o.stage < 2) {
      if (!o.delivery) return ('Cooking now', '$shop is making it. We’ll tell you when it’s ready.');
      if (o.self) return ('Cooking now', '$shop is making it, and will bring it to you.');
      return (
        'Cooking now',
        b == null ? '$shop is making it, and we’re finding a biker.' : '$shop is making it. ${b.first} is going to get it.',
      );
    }
    if (o.self && o.stage == 1) return ('$shop will bring it', 'We’ll tell you when they leave.');
    return switch ((o.stage, o.way)) {
      (0, _) => ('$shop is packing it', 'We’ll tell you when it’s on the way.'),
      (1, _) => (
        b == null ? 'Finding a biker' : '${b.first} is going to the shop',
        b == null ? '$shop has it ready.' : 'They’ll check it, then bring it to you.',
      ),
      (_, Way.delivery) => (
        '${b?.first ?? 'Your biker'} is bringing it',
        'Check it, then give ${b?.first ?? 'them'} your code.',
      ),
      (_, Way.pickup) => ('Ready to collect', 'Go to $shop, ${uncap(o.area)}. Check it, then show them your code.'),
      (_, Way.seller) => ('Ready for you', 'Agree with $shop on who brings it. Check it, then give them your code.'),
    };
  }

  /// Everything that has happened, newest first.
  List<(DateTime, String)> updatesFor(Order o) => [
    (o.at, 'You placed the order'),
    if (o.accepted case final t?) (t, '${o.shopName} accepted it'),
    if (o.packed case final t? when !o.food || !o.delivery) (t, '${o.shopName} got it ready'),
    if (o.taken case final t?) (t, '${o.biker?.first ?? 'A biker'} went to get it'),
    if (o.collected case final t?) (t, o.self ? '${o.shopName} left with it' : '${o.biker?.first ?? 'The biker'} picked it up'),
    if (o.finished case final t?) (t, 'You checked it and gave your code'),
  ].reversed.toList();

  /// Puts everything back in the cart. Returns what could not be added.
  List<Line> buyAgain(Order o) {
    final missing = [
      for (final l in o.lines)
        if (products[l.item] == null ||
            !addItem(CartItem(id: l.item, size: l.label.isEmpty ? null : l.label, quantity: l.quantity)))
          l,
    ];
    changed();
    return missing;
  }

  /// The shop is still there, on either side.
  bool stillOpen(Order o) => o.food ? kitchens.containsKey(o.shop) : shops.containsKey(o.shop);

  // ---- things a buyer can do ----

  Future<void> cancelOrder(Order o) => send('buy/cancel', {'id': o.id});
  Future<void> waitFor(Order o) => send('buy/wait', {'id': o.id});
  Future<void> reportProblem(Order o, String what) => send('buy/report', {'id': o.id, 'what': what});
  Future<void> rate(Order o, int stars, String words) =>
      send('buy/rate', {'id': o.id, 'stars': stars, 'words': words});
  Future<void> saySent(Payment p, String sender) => send('buy/sent', {'payment': p.id, 'sender': sender});
  Future<void> dropPayment(Payment p) => send('buy/off', {'payment': p.id});
  Future<void> cashOut(int sum, String bank, String number, String holder) =>
      send('wallet/cashout', {'sum': sum, 'bank': bank, 'number': number, 'holder': holder});
  Future<void> editMe(String name, String phone) => send('me/edit', {'name': name, 'phone': phone});
}
