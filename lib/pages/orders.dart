import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../logic/cart.dart';
import '../logic/orders.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import 'buying.dart';


/// "Can't see an order?" and similar: text on the left, a link on the right.
class AskRow extends StatelessWidget {
  const AskRow(this.title, this.text, this.link, {super.key, required this.onTap, this.top = 22});
  final String title, text, link;
  final VoidCallback onTap;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, top, 20, 28),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx(title, 16, 650),
              tx(text, 15, 400, C.mute),
            ]),
          ),
          const SizedBox(width: 14),
          Lk(link, onTap: onTap),
        ]),
      );
}

/// The code to show at the shop, one digit in each door.
class CodeDoors extends StatelessWidget {
  const CodeDoors(this.code, {super.key, this.compact = false});
  final String code;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    Widget door(String d) => Container(
          width: compact ? 29 : null,
          height: compact ? 35 : 76,
          padding: EdgeInsets.only(top: compact ? 4 : 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: compact ? C.field : C.plate,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(compact ? 14 : 32),
              bottom: Radius.circular(compact ? 6 : 11),
            ),
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.1,
            child: tx(d, compact ? 18 : 31, 700, compact ? C.link : C.plateInk, 0, 1.2),
          ),
        );
    return Semantics(
      label: 'Code ${code.split('').join(' ')}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        spacing: compact ? 4 : 9,
        children: [for (final d in code.split('')) compact ? door(d) : Expanded(child: door(d))],
      ),
    );
  }
}

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, member = store.user != null;
    final open = store.openOrders;
    final past = store.orders.where((o) => !o.open).toList();
    if (open.isEmpty && past.isEmpty) {
      return Pg(
        top: const Bar('My orders', right: [CartBtn()]),
        body: Scroll([
          Empty(
            title: member ? 'No orders yet' : 'No orders on this phone',
            text: member
                ? 'When you order something, you can follow it here from the shop to your door.'
                : 'Log in to see the ones on your account.',
            buttons: member
                ? [Btn('Start shopping', onTap: () => nav.tab('home'))]
                : [
                    Btn('Log in', onTap: () => nav.go('login')),
                    Btn('Find an order', style: BtnStyle.soft, onTap: () => nav.go('find')),
                  ],
          ),
          const Popular(['runner', 'pack']),
        ]),
      );
    }
    return Pg(
      top: const Bar('My orders', right: [CartBtn()]),
      body: Scroll([
        if (open.isNotEmpty) const Hd('Still to come', top: 10),
        for (final o in open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: OpenOrderCard(o, key: ValueKey(o.key)),
          ),
        if (past.isNotEmpty) const Hd('Earlier'),
        for (final o in past) _PastRow(o),
        AskRow(
          'Can’t see an order?',
          member
              ? 'You may have used another number.'
              : 'Find it with the order number and your phone number.',
          'Find an order',
          onTap: () => nav.go('find'),
        ),
      ]),
    );
  }
}

class OpenOrderCard extends StatelessWidget {
  const OpenOrderCard(this.o, {super.key});
  final Order o;

  @override
  Widget build(BuildContext context) {
    final store = context.store, riding = o.stage == 2 && o.delivery;
    Widget line(String text, Widget right) => Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
          child: Row(children: [
            Expanded(child: tx(text, 15, 400, C.soft, 0, 1.3)),
            const SizedBox(width: 10),
            right,
          ]),
        );
    return Tap(
      onTap: () => context.nav.go('order', [o.key]),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: C.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (riding) Trip(o, compact: true),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(children: [
              if (!riding) ...[
                Thumb(o.items.first, w: 78, h: 88, more: o.items.length - 1),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (o.late) tx('Running late', 14, 650, C.amber),
                  tx(store.aboutOrder(o).$1, 19, 700, null, -.45, 1.2),
                  const SizedBox(height: 4),
                  tx(store.orderName(o), 15.5, 400, null, 0, 1.3),
                  small(store.orderNote(o)),
                ]),
              ),
            ]),
          ),
          Steps(
            store.stagesOf(o),
            o.stage,
            bold: true,
            size: 13,
            pad: const EdgeInsets.fromLTRB(16, 2, 16, 13),
          ),
          if (o.code.isNotEmpty && o.stage == 2)
            line(
              o.way == Way.pickup ? 'Code for the shop' : 'Check it, then give this code',
              CodeDoors(o.code, compact: true),
            ),
        ]),
      ),
    );
  }
}

class _PastRow extends StatelessWidget {
  const _PastRow(this.o);
  final Order o;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, total = naira(store.totalOf(o));
    final refund = o.cancelled;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Tap(
            onTap: () => nav.go('order', [o.key]),
            child: Row(children: [
              Thumb(o.items.first, w: 72, h: 80, more: o.items.length - 1),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(
                    o.cancelled
                        ? 'Cancelled ${store.dayOf(o.cancelledAt!)}'
                        : '${o.delivery ? 'Delivered' : o.large ? 'Received' : 'Collected'} ${store.dayOf(o.times[3])}',
                    16.5,
                    650,
                    null,
                    0,
                    1.25,
                  ),
                  const SizedBox(height: 2),
                  tx(store.orderName(o), 15.5, 400, null, 0, 1.3),
                  small(store.orderNote(o)),
                  small(refund ? '${o.refundedAt != null ? 'Refunded' : 'Refund of'} $total' : total),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 8),
        Lk(
          'Buy again',
          label: 'Buy ${store.orderName(o)} again',
          onTap: () => nav.buyAgain(o),
        ),
      ]),
    );
  }
}

/// One order: where it is, what is in it, and what can be done about it.
class OrderPage extends StatefulWidget {
  const OrderPage(this.orderKey, {super.key});
  final String orderKey;
  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends PageState<OrderPage> {
  final _scroll = ScrollController();
  bool _justArrived = false;

  void _report(Order o) => nav.sheet((_) => ReportSheet(o, onReport: (what) {
        store.reportProblem(o, what);
        _toTop();
      }));

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() => _scroll.hasClients ? _scroll.jumpTo(0) : null;

  @override
  Widget build(BuildContext context) {
    final o = store.orderBy(widget.orderKey);
    if (o == null) return const Pg(top: Bar('Order'), body: SizedBox());
    final s = shops[o.shop]!, to = store.contactOf(o), done = o.done;
    final (title, about) = store.aboutOrder(o);
    final parts = store.partsOf(o), updates = store.updatesFor(o);
    final canReport = store.canReport(o), total = naira(store.totalOf(o));
    final giver = !o.delivery ? 'the shop' : o.rider ?? 'the driver';
    final foot = _buttons(o, s);
    return Pg(
      topColor: tripColor(o),
      body: Scroll(controller: _scroll, [
        Stack(children: [
          Trip(o, key: ValueKey('${o.stage}${o.cancelled}'), justArrived: _justArrived),
          const Positioned(left: 12, top: 6, child: BackBtn(bg: C.lift)),
        ]),
        Intro2(title, about),
        if (!o.cancelled)
          Steps(
            store.stagesOf(o),
            o.stage,
            bold: true,
            pad: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          ),
        if (o.code.isNotEmpty && o.open)
          Box(
            line: false,
            color: C.lilac,
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            pad: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx(
                o.stage < 2
                    ? 'Your code'
                    : o.way == Way.pickup
                        ? 'Check it at the shop first'
                        : 'Check your item first',
                17,
                650,
              ),
              tx(
                o.stage == 2
                    ? 'If it’s right, give $giver this code. If it’s wrong or damaged, don’t give the code and don’t take it.'
                    : o.delivery
                        ? 'Only give it to the driver after you’ve checked your item.'
                        : 'Only give it to the shop after you’ve checked your item.',
                15,
                400,
                C.soft,
              ),
              const SizedBox(height: 13),
              CodeDoors(o.code),
            ]),
          ),
        if (o.reportedAt != null)
          Tip(
            icon: 'clock',
            size: 22,
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx('We’re looking into it', 16.5, 650),
              Text(
                'We haven’t paid ${s.name}. Keep the item, and we’ll call ${to.phone}.',
                style: tipStyle,
              ),
            ]),
          )
        else if (canReport)
          Tip(
            icon: 'shield',
            size: 21,
            color: C.panel,
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: rich([
              'We’re keeping your money until ',
              B(store.when(o.reportBy!)),
              '. If something is wrong, report it before then.',
            ], style: tipStyle),
          ),
        if (o.canCancel)
          Box(
            line: false,
            color: C.panel,
            radius: 13,
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            pad: const EdgeInsets.fromLTRB(14, 4, 6, 4),
            child: Row(children: [
              Expanded(
                child: Text(
                  o.late
                      ? 'It’s late, so you can still cancel.'
                      : 'You can cancel until the shop films it.',
                  style: tipStyle,
                ),
              ),
              Lk('Cancel order', color: C.red, pad: 8, onTap: () {
                nav.sheet((_) => CancelSheet(o, onCancel: () {
                      store.cancelOrder(o);
                      _toTop();
                    }));
              }),
            ]),
          ),
        if (o.large && o.open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Btn(
              'Open your chat',
              icon: 'msg',
              onTap: () => nav.talkToShop(o.shop, About.order(o.key)),
            ),
          ),
        const Hd('What you ordered'),
        for (final i in o.items)
          Padding(
            padding: formPadding,
            child: ItemLine(i, w: 62, h: 68, onTap: () => nav.go('product', [i.id])),
          ),
        Container(
          margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          padding: const EdgeInsets.only(top: 14),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
          child: ShopStrip(
            o.shop,
            button: 'Message',
            rating: false,
            onTap: () => nav.talkToShop(o.shop, About.order(o.key)),
          ),
        ),
        if (parts.isNotEmpty) const Hd('Also in this order'),
        for (final x in parts)
          RowLink(
            store.orderName(x),
            lead: Thumb(x.items.first, w: 54, h: 60),
            sub: store.aboutOrder(x).$1,
            onTap: () => nav.swap('order', [x.key]),
          ),
        const Hd('Updates'),
        for (final (i, (at, text)) in updates.indexed)
          _Update(text, cap(store.when(at)), first: i == 0, last: i == updates.length - 1),
        if (!o.cancelled) ...[
          Hd(
            o.way == Way.pickup
                ? 'Collecting'
                : o.large
                    ? 'For'
                    : done
                        ? 'Delivered to'
                        : 'Delivering to',
          ),
          WhoBox(to.name, [
            to.phone,
            if (o.way != Way.pickup) ...[to.address, to.landmark] else '${s.name}, ${uncap(s.area)}',
          ]),
        ],
        const Hd('Payment'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: Money(
            [
              (
                'Items (${o.items.fold(0, (n, i) => n + i.quantity)})',
                naira(store.itemsTotal(o)),
              ),
              if (o.large)
                ('Delivery', 'Agreed in your chat')
              else
                (o.delivery ? 'Delivery' : 'Pickup', o.delivery ? naira(deliveryFee) : 'Free'),
            ],
            o.cancelled
                ? o.refundedAt != null
                    ? 'Refunded'
                    : 'Being refunded'
                : 'Paid by transfer',
            total,
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          padding: const EdgeInsets.only(top: 14),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                small('Order number'),
                tx(o.number, 17, 650),
              ]),
            ),
            CopyBtn(() => nav.copy(o.number, 'Order number'), what: 'order number'),
          ]),
        ),
        const SizedBox(height: 16),
        if (done && !canReport && o.reportedAt == null)
          Padding(
            padding: formPadding,
            child: tx(
              'The 2 days to report a problem ended on ${store.dayOf(o.reportBy!)}.',
              15,
              400,
              C.mute,
              0,
              1.45,
            ),
          )
        else if (o.open && !o.canCancel)
          Padding(
            padding: formPadding,
            child: tx(
              'It can’t be cancelled now. If it’s wrong when it reaches you, don’t give your code and don’t take it.',
              15,
              400,
              C.mute,
              0,
              1.45,
            ),
          ),
        if (o.open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: CustomPaint(
              painter: const _Dashes(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  small('Sample order. Nothing is really on its way.'),
                  Lk('Show the next step', onTap: () {
                    _justArrived = o.stage == 2 && o.delivery;
                    store.nextStage(o);
                    _toTop();
                  }),
                ]),
              ),
            ),
          ),
        const SizedBox(height: 22),
      ]),
      bottom: foot.isEmpty ? null : Foot([Expanded(child: foot.length == 1 ? foot.first : Two(foot))]),
    );
  }

  List<Widget> _buttons(Order o, Shop s) {
    final again = Btn('Buy again', onTap: () => nav.buyAgain(o));
    if (o.cancelled) return [again];
    if (o.done) {
      return [
        store.canReport(o)
            ? Btn('Report a problem', style: BtnStyle.soft, onTap: () => _report(o))
            : Btn('Write a review', style: BtnStyle.soft, onTap: () => nav.later('Write a review')),
        again,
      ];
    }
    if (o.stage != 2) return [];
    final rider = o.rider ?? 'the driver';
    return o.delivery
        ? [
            Btn('Text $rider', style: BtnStyle.soft, onTap: () => nav.talkToRider(rider, o.key)),
            Btn('Call $rider', icon: 'call', onTap: () => nav.call(rider)),
          ]
        : [Btn('Call the shop', icon: 'call', onTap: () => nav.call(s.name))];
  }
}

const formPadding = EdgeInsets.symmetric(horizontal: 20);

class Intro2 extends StatelessWidget {
  const Intro2(this.title, this.text, {super.key});
  final String title, text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Semantics(
          liveRegion: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            heading(title, MediaQuery.sizeOf(context).width <= 350 ? 24 : 27, ls: -.8, lh: 1.12),
            const SizedBox(height: 6),
            tx(text, 16, 400, C.mute, 0, 1.45),
          ]),
        ),
      );
}

class _Dashes extends CustomPainter {
  const _Dashes();
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)));
    final p = Paint()
      ..color = C.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashes o) => false;
}

/// One thing that happened, with a dot on a line.
class _Update extends StatelessWidget {
  const _Update(this.text, this.at, {required this.first, required this.last});
  final String text, at;
  final bool first, last;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Stack(children: [
          if (!last)
            const Positioned(
              left: 8,
              top: 22,
              bottom: 0,
              child: SizedBox(width: 2, child: ColoredBox(color: C.line)),
            ),
          Positioned(
            left: first ? 1 : 4,
            top: first ? 3 : 6,
            child: Container(
              width: first ? 16 : 10,
              height: first ? 16 : 10,
              decoration: BoxDecoration(
                color: first ? C.link : C.outline,
                shape: BoxShape.circle,
                border: first ? Border.all(color: const Color(0xFF4D4670), width: 4) : null,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(28, 0, 0, last ? 0 : 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx(text, 16, first ? 650 : 500, null, 0, 1.35),
              small(at),
            ]),
          ),
        ]),
      );
}
