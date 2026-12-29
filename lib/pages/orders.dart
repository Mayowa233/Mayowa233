import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../logic/orders.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/fetching.dart';
import '../widgets/doors.dart';
import '../widgets/icons.dart';
import '../widgets/pic.dart';
import '../widgets/dishes.dart';
import 'buying.dart';

/// What was bought: food in a circle, and the rest on a tile.
Widget linePic(Order o, {double size = 78, int more = 0}) => o.food
    ? RoundPic(o.lines.first.photo, size: size)
    : Thumb(o.lines.first.photo, w: size, h: size * 1.1, more: more);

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
            color: C.plate,
            borderRadius: rounded(compact ? 9 : 16),
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.1,
            child: Text(d, style: ts(compact ? 18 : 31, w: 700, c: C.plateInk, lh: 1.2)),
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
    final store = context.store, nav = context.nav, all = store.ordersOf(food: false);
    final open = all.where((o) => o.open).toList(), past = all.where((o) => !o.open).toList();
    if (store.unheard) return const Fetching('My orders');
    if (all.isEmpty) {
      return Pg(
        top: const Bar('My orders'),
        body: Scroll(fresh: true, [
          Empty(
            title: 'No orders yet',
            text: store.who != null ? 'What you order shows here.' : 'Log in to see your orders.',
            buttons: [
              store.who != null
                  ? Btn('Start shopping', onTap: () => nav.tab('home'))
                  : Btn('Log in', onTap: () => nav.go('login')),
            ],
          ),
          const MoreToSee(2),
        ]),
      );
    }
    return Pg(
      top: const Bar('My orders'),
      body: Scroll(fresh: true, [
        if (open.isNotEmpty) const Hd('Still to come', top: 10),
        for (final o in open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: OpenOrderCard(o, key: ValueKey(o.id)),
          ),
        if (past.isNotEmpty) const Hd('Earlier'),
        for (final o in past) PastOrderRow(o),
        const SizedBox(height: 24),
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
    final (names, at) = store.stepsOf(o);
    Widget line(String text, Widget right) => Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: context.skin.line))),
          child: Row(children: [
            Expanded(child: tx(text, 15, 400, C.soft, 0, 1.3)),
            const SizedBox(width: 10),
            right,
          ]),
        );
    final asks = o.waitDay != null && !o.waitOk && o.accepted == null;
    return Tap(
      onTap: () => context.nav.go('order', [o.id]),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: context.skin.panel, borderRadius: rounded(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (riding) Trip(o, compact: true),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(children: [
              if (!riding) ...[linePic(o, more: o.lines.length - 1), const SizedBox(width: 14)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (asks) tx('Answer the shop', 14, 650, C.amber),
                  tx(store.aboutOrder(o).$1, 19, 700, null, -.45, 1.2),
                  const SizedBox(height: 4),
                  tx(store.orderName(o), 15.5, 400, null, 0, 1.3),
                  small(o.shopName),
                ]),
              ),
            ]),
          ),
          if (o.paid)
            Steps(names, at, bold: true, size: 13, pad: const EdgeInsets.fromLTRB(16, 2, 16, 13)),
          if (o.code.isNotEmpty && o.stage == 2) line('Your code', CodeDoors(o.code, compact: true)),
        ]),
      ),
    );
  }
}

class PastOrderRow extends StatelessWidget {
  const PastOrderRow(this.o, {super.key});
  final Order o;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.skin.line))),
      child: Row(children: [
        Expanded(
          child: Tap(
            onTap: () => nav.go('order', [o.id]),
            child: Row(children: [
              linePic(o, size: 72, more: o.lines.length - 1),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(store.orderName(o), 16, 650, null, 0, 1.3),
                  const SizedBox(height: 2),
                  small(
                    o.cancelled ? 'Cancelled' : '${o.delivery ? 'Delivered' : 'Collected'} ${store.dayOf(o.finished!)}',
                  ),
                  small(naira(o.total)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        if (store.stillOpen(o))
          Pill('Again', label: 'Buy ${store.orderName(o)} again', toggles: false, onTap: () => nav.buyAgain(o)),
      ]),
    );
  }
}

/// One order: where it is, what is in it, and what can be done about it.
class OrderPage extends StatefulWidget {
  const OrderPage(this.id, {super.key});
  final String id;
  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends PageState<OrderPage> {
  final _scroll = ScrollController();
  int? _was;
  bool _justArrived = false, _busy = false, _log = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() => _scroll.hasClients ? _scroll.jumpTo(0) : null;

  Future<void> _do(Future<void> Function() job, [String? done]) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await nav.attempt(job, done: done);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) _toTop();
  }

  void _cancel(Order o) => nav.sheet((_) => CancelSheet(o, onCancel: () => _do(() => store.cancelOrder(o))));

  @override
  Widget build(BuildContext context) {
    final o = store.orderBy(widget.id);
    if (o == null) return const Fetching('Order');
    // The door opens when it arrives while they're looking.
    if (_was == 2 && o.done && o.delivery) _justArrived = true;
    _was = o.stage;
    final (title, about) = store.aboutOrder(o);
    final (names, at) = store.stepsOf(o);
    final asks = o.waitDay != null && !o.waitOk && o.accepted == null && o.open;
    final foot = _buttons(o, asks), b = o.biker, updates = store.updatesFor(o);
    return Pg(
      topColor: tripColor(o, context.skin),
      body: Scroll(fresh: true, controller: _scroll, [
        Stack(children: [
          Trip(o, key: ValueKey('${o.stage}${o.cancelled}${b == null}${o.self}'), justArrived: _justArrived),
          const Positioned(left: 14, top: 8, child: BackBtn(over: true)),
        ]),
        Intro2(title, about),
        if (!o.cancelled && o.paid)
          Steps(names, at, bold: true, pad: const EdgeInsets.fromLTRB(20, 4, 20, 8)),
        if (b != null && o.open)
          Box(
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Row(spacing: 13, children: [
              Face(b.face, b.name),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(b.first, 17, 650, null, 0, 1.3),
                  if (b.vehicle.isNotEmpty) small([b.vehicle, b.plate].where((x) => x.isNotEmpty).join(', ')),
                ]),
              ),
              Pill('Call', lead: const Ic('call', size: 19), toggles: false, onTap: () => nav.call(b.phone)),
            ]),
          ),
        if (o.code.isNotEmpty && o.open && o.accepted != null && !o.returning)
          Box(
            color: context.skin.chosen,
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            pad: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx('Your code', 17, 650),
              tx(
                'Give it to ${o.delivery ? b?.first ?? 'the biker' : o.shopName} once you’ve checked your order.',
                15,
                400,
                C.soft,
              ),
              const SizedBox(height: 13),
              CodeDoors(o.code),
            ]),
          ),
        if (o.report.isNotEmpty && o.done)
          Tip(
            icon: 'clock',
            size: 22,
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx('We’re looking into it', 16.5, 650),
              Text('Keep the item. We’ll call you on ${phoneText(o.phone)}.', style: tipStyle),
            ]),
          )
        else if (o.canReport)
          Tip(
            icon: 'shield',
            size: 21,
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: rich(['Something wrong? Report it before ', B(store.when(o.dueAt!)), '.'], style: tipStyle),
          ),
        const Hd('What you ordered', top: 28),
        for (final l in o.lines)
          Padding(
            padding: formPadding,
            child: ItemLine(
              l.photo,
              l.name,
              [l.label, if (l.quantity > 1) '${l.quantity} of them'].where((s) => s.isNotEmpty).join(', '),
              l.price * l.quantity,
              w: 62,
              h: 66,
              round: o.food,
              onTap: !o.food && products.containsKey(l.item) ? () => nav.go('product', [l.item]) : null,
            ),
          ),
        Container(
          margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          padding: const EdgeInsets.only(top: 14),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: context.skin.line))),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tx(o.shopName, 17, 650, null, 0, 1.3),
                small(o.area),
              ]),
            ),
            Pill(
              'Message',
              lead: const Ic('msg', size: 19),
              toggles: false,
              onTap: () => nav.talkToShop(o.shop, order: o.id),
            ),
          ]),
        ),
        Hd('Updates', link: _log ? 'Hide' : 'Show', onTap: () => setState(() => _log = !_log)),
        if (_log) for (final (i, (t, text)) in updates.indexed)
          _Update(text, cap(store.when(t)), first: i == 0, last: i == updates.length - 1),
        Hd(o.way == Way.pickup ? 'Collecting' : 'Delivery to'),
        WhoBox(o.name, [phoneText(o.phone), if (o.way != Way.pickup) o.place else o.area, if (o.note.isNotEmpty) o.note]),
        const Hd('Payment'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: Money(
            [
              ('Items (${o.count})', naira(o.total - o.fee)),
              if (o.large) ('Delivery', 'Agree with the shop') else ('Delivery', o.fee > 0 ? naira(o.fee) : 'Free'),
            ],
            !o.paid ? 'To pay' : o.back > 0 ? 'Back in your wallet' : 'Paid',
            naira(o.back > 0 ? o.back : o.total),
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          padding: const EdgeInsets.only(top: 14),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: context.skin.line))),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                small('Order number'),
                tx(o.id, 17, 650),
              ]),
            ),
            CopyBtn(() => nav.copy(o.id, 'Order number'), what: 'order number'),
          ]),
        ),
        if (o.canCancel && !asks && o.paid)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Lk('Cancel order', color: C.red, onTap: () => _cancel(o)),
            ),
          ),
        const SizedBox(height: 26),
      ]),
      bottom: foot.isEmpty ? null : Foot([Expanded(child: foot.length == 1 ? foot.first : Two(foot))]),
    );
  }

  List<Widget> _buttons(Order o, bool asks) {
    if (!o.paid && o.open) return [Btn('Pay for it', onTap: () => nav.go('transfer', ['${o.payment}']))];
    if (asks) {
      return [
        Btn('Cancel order', style: BtnStyle.soft, onTap: _busy ? null : () => _cancel(o)),
        Btn('I’ll wait', busy: _busy, onTap: () => _do(() => store.waitFor(o), 'We’ll tell ${o.shopName}')),
      ];
    }
    final again = store.stillOpen(o) ? Btn('Buy again', onTap: () => nav.buyAgain(o)) : null;
    if (o.cancelled) return [if (o.back > 0) Btn('See wallet', style: BtnStyle.soft, onTap: () => nav.go('wallet')), ?again];
    if (o.done) {
      return [
        if (o.canReport)
          Btn('Report a problem', style: BtnStyle.soft, size: 16, onTap: () => nav.sheet((_) => ReportSheet(o, onReport: (what) => _do(() => store.reportProblem(o, what))))),
        if (o.stars == 0 && o.report.isEmpty)
          Btn('Rate it', onTap: () => nav.sheet((_) => RateSheet(o)))
        else if (!o.canReport)
          ?again,
      ];
    }
    if (o.stage == 2 && !o.delivery) return [Btn('Call the shop', icon: 'call', onTap: () => nav.call(o.shopPhone))];
    return [];
  }
}

/// Someone's photo in a circle, or the first letter of their name.
class Face extends StatelessWidget {
  const Face(this.photo, this.name, {super.key, this.size = 54});
  final String photo, name;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ClipOval(
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            color: context.skin.chosen,
            child: photo.isNotEmpty
                ? Cover(photo, width: size, height: size)
                : tx(name.isEmpty ? '' : name[0].toUpperCase(), size * .42, 700, C.link, 0, 1.1),
          ),
        ),
      );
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
            Positioned(
              left: 8,
              top: 22,
              bottom: 0,
              child: SizedBox(width: 2, child: ColoredBox(color: context.skin.line)),
            ),
          Positioned(
            left: first ? 1 : 4,
            top: first ? 3 : 6,
            child: Container(
              width: first ? 16 : 10,
              height: first ? 16 : 10,
              decoration: BoxDecoration(
                color: first ? context.skin.link : context.skin.outline,
                shape: BoxShape.circle,
                border: first ? Border.all(color: context.skin.far, width: 4) : null,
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
