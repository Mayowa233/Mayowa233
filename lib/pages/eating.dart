import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../actions.dart';
import '../data/models.dart';
import '../logic/cart.dart' show deliveryFee;
import '../logic/food.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/board.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/plate.dart';
import 'buying.dart' show Steps, WhoBox;
import 'orders.dart' show Dashes;

/// The plate being waited for, with a ring around it that fills as the food gets closer.
class Ring extends StatelessWidget {
  const Ring(this.order, {super.key, required this.size});
  final FoodOrder order;
  final double size;

  static const _full = [.1, .4, .74, 1.0];

  @override
  Widget build(BuildContext context) {
    final big = size > 160, line = big ? 9.0 : 5.0, d = dishes[order.lines.first.dish]!;
    final inside = size - line * 2 - (big ? 26 : 7);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder(
          tween: Tween(begin: calm(context) ? _full[order.stage] : 0.0, end: _full[order.stage]),
          duration: Duration(milliseconds: calm(context) ? 0 : 1100),
          curve: slideCurve,
          builder: (_, k, plate) {
            final a = -math.pi / 2 + k * 2 * math.pi, r = (size - line) / 2;
            return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
              CustomPaint(size: Size.square(size), painter: _RingLine(k, line)),
              plate!,
              if (big && order.stage == 1) Positioned(top: size * .16, child: _Steam(size * .34)),
              if (big)
                Transform.translate(
                  offset: Offset(math.cos(a), math.sin(a)) * r,
                  child: _Head(switch (order.stage) {
                    0 => 'send',
                    1 => 'food',
                    2 => order.bring ? 'bike' : 'bag',
                    _ => 'chk',
                  }),
                ),
            ]);
          },
          child: Plate(d, size: inside),
        ),
      ),
    );
  }
}

/// Rides on the end of the ring, and says what's happening.
class _Head extends StatelessWidget {
  const _Head(this.icon);
  final String icon;

  @override
  Widget build(BuildContext context) => Loop(
    ms: 2000,
    still: 1,
    builder: (_, t) => Stack(alignment: Alignment.center, children: [
      Container(
        width: 48 + 26 * t,
        height: 48 + 26 * t,
        decoration: BoxDecoration(
          color: F.orange.withValues(alpha: .4 * (1 - t)),
          shape: BoxShape.circle,
        ),
      ),
      Container(
        width: 50,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: F.orange,
          shape: BoxShape.circle,
          border: Border.all(color: F.page, width: 4),
        ),
        child: Ic(icon, size: 24, color: F.on, width: 2.1),
      ),
    ]),
  );
}

class _RingLine extends CustomPainter {
  const _RingLine(this.k, this.width);
  final double k, width;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(width / 2);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = F.raised;
    canvas
      ..drawArc(box, 0, 2 * math.pi, false, p)
      ..drawArc(box, -math.pi / 2, 2 * math.pi * k, false, p..color = F.orange);
  }

  @override
  bool shouldRepaint(_RingLine o) => o.k != k || o.width != width;
}

/// Three curls that rise off hot food.
class _Steam extends StatelessWidget {
  const _Steam(this.size);
  final double size;

  @override
  Widget build(BuildContext context) => Loop(
    ms: 3400,
    still: .4,
    builder: (_, t) => CustomPaint(size: Size(size, size), painter: _SteamPainter(t)),
  );
}

class _SteamPainter extends CustomPainter {
  const _SteamPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final k = (t + i / 3) % 1, x = size.width * (.24 + .26 * i), y = size.height * (1.05 - .7 * k);
      final long = size.height * .42, sway = size.width * .07;
      final path = Path()..moveTo(x, y);
      for (var s = 1; s <= 12; s++) {
        path.lineTo(x + math.sin(s / 12 * 5 + k * 5 + i) * sway * (s / 12), y - long * s / 12);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = size.width * .06
          ..color = const Color(0xFFFFFFFF).withValues(alpha: .62 * math.sin(k * math.pi))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * .025),
      );
    }
  }

  @override
  bool shouldRepaint(_SteamPainter o) => o.t != t;
}

/// Follows one food order from the kitchen to the door.
class TrackPage extends StatefulWidget {
  const TrackPage(this.number, {super.key});
  final String number;
  @override
  State<TrackPage> createState() => _TrackPageState();
}

class _TrackPageState extends PageState<TrackPage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = store.foodOrderBy(widget.number);
    if (o == null) return const Pg(top: Bar('Your order'), body: SizedBox());
    final (title, text) = store.aboutFood(o);
    final k = kitchens[o.kitchen]!, left = store.minutesLeft(o);
    final screen = MediaQuery.sizeOf(context);
    final size = math.min(math.min(screen.width, 560.0) * .7, screen.height * .36);
    final safe = MediaQuery.paddingOf(context).top;
    return Pg(
      full: true,
      body: Stack(children: [
        Scroll(controller: _scroll, [
          Padding(
            padding: EdgeInsets.fromLTRB(0, safe + 40, 0, 40),
            child: Center(
              child: Glow(
                F.orange.withValues(alpha: .2),
                radius: size * .84,
                child: Ring(o, size: size),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Semantics(
              liveRegion: true,
              child: Column(children: [
                foodHead(title, 36, align: TextAlign.center),
                const SizedBox(height: 8),
                if (left > 0) ...[
                  ft('About $left minutes left', 19, 650, F.link, 1.3, TextAlign.center),
                  const SizedBox(height: 4),
                ],
                ft(text, 16.5, 400, F.mute, 1.45, TextAlign.center),
              ]),
            ),
          ),
          if (o.open) ...[
            Steps(
              o.bring
                  ? const ['Sent', 'Cooking', 'On the way', 'Yours']
                  : const ['Sent', 'Cooking', 'Ready', 'Yours'],
              o.stage,
              bold: true,
              pad: const EdgeInsets.fromLTRB(20, 24, 20, 8),
            ),
            Box(
              margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              pad: const EdgeInsets.fromLTRB(20, 18, 20, 22),
              radius: 32,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                foodHead('Your code', 22, align: TextAlign.center),
                const SizedBox(height: 5),
                ft(
                  o.bring
                      ? 'Give it to ${o.rider} when the food is in your hands.'
                      : 'Show it to the kitchen when you collect.',
                  15.5,
                  400,
                  F.mute,
                  1.4,
                  TextAlign.center,
                ),
                const SizedBox(height: 16),
                _Code(o.code, k.rim),
              ]),
            ),
          ],
          FoodHd('From ${k.name}'),
          for (final l in o.lines)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Row(spacing: 14, children: [
                Plate(dishes[l.dish]!, size: 58),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ft('${l.quantity > 1 ? '${l.quantity} × ' : ''}${dishes[l.dish]!.name}', 16.5, 650),
                    if (store.lineText(l).isNotEmpty) ft(store.lineText(l), 15, 400, F.mute),
                  ]),
                ),
                ft(naira(store.priceOfLine(l)), 16.5, 500),
              ]),
            ),
          if (o.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: ft('You told them: ${o.note}', 15.5, 400, F.soft, 1.4),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Money([
              ('Food', naira(store.sumOf(o.lines))),
              (o.bring ? 'Delivery' : 'You collect', o.bring ? naira(deliveryFee) : 'Free'),
            ], 'Paid by transfer', naira(store.totalOfFood(o))),
          ),
          FoodHd(o.bring ? 'Going to' : 'For'),
          WhoBox(o.contact.name, [
            o.contact.phone,
            if (o.bring) ...[o.contact.address, o.contact.landmark] else '${k.name}, ${uncap(k.area)}',
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(children: [
              Expanded(child: ft('Order ${o.number}', 15, 400, F.mute)),
              Lk('Get help', onTap: nav.talkToUs),
            ]),
          ),
          if (o.open)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: CustomPaint(
                painter: const Dashes(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ft('Sample order. Nobody is really cooking.', 14.5, 400, F.mute),
                    Lk('Show the next step', onTap: () {
                      store.nextFoodStage(o);
                      if (_scroll.hasClients) _scroll.jumpTo(0);
                    }),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 26),
        ]),
        Positioned(left: 14, top: safe + 8, child: const BackBtn(over: true)),
      ]),
      bottom: switch (o.stage) {
        3 => Foot([Expanded(child: Btn('Order this again', onTap: () => nav.eatAgain(o)))]),
        2 when o.bring => Foot([
          Expanded(child: Btn('Call ${o.rider}', icon: 'call', onTap: () => nav.call(o.rider))),
        ]),
        _ => Foot([
          Expanded(
            child: Btn('Call the kitchen',
                icon: 'call', style: BtnStyle.soft, onTap: () => nav.call(k.name)),
          ),
        ]),
      },
    );
  }
}

/// The code, one number on each plate.
class _Code extends StatelessWidget {
  const _Code(this.code, this.rim);
  final String code;
  final Color rim;

  @override
  Widget build(BuildContext context) => Semantics(
    label: code.split('').join(' '),
    excludeSemantics: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 9, children: [
        for (final c in code.split(''))
          BarePlate(
            size: 64,
            rim: rim,
            child: MediaQuery.withNoTextScaling(child: Text(c, style: fs(32, c: F.on, ls: 0))),
          ),
      ]),
    ),
  );
}

class FoodOrdersPage extends StatelessWidget {
  const FoodOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, all = store.foodOrders;
    final open = all.where((o) => o.open).toList(), past = all.where((o) => !o.open).toList();
    return Pg(
      top: const TabBarTitle('Orders'),
      body: Scroll([
        if (all.isEmpty)
          EmptyPlate(
            title: 'No food ordered yet',
            text: 'What you order shows here, from the kitchen to your door.',
            button: Btn('Find something to eat', onTap: () => nav.tab('fhome')),
          ),
        for (final o in open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: Tap(
              onTap: () => nav.go('track', [o.number]),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 18, 16),
                decoration: BoxDecoration(color: F.chosen, borderRadius: doorway(34)),
                child: Row(spacing: 16, children: [
                  Ring(o, size: 104),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(store.aboutFood(o).$1, style: fs(23, w: 700, ls: -.3, lh: 1.12)),
                      const SizedBox(height: 4),
                      if (store.minutesLeft(o) > 0)
                        ft('About ${store.minutesLeft(o)} minutes left', 15.5, 600, F.link),
                      ft('${store.foodName(o.lines)}, ${kitchens[o.kitchen]!.name}', 15, 400, F.soft),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        if (past.isNotEmpty) FoodHd(open.isEmpty ? 'You ate' : 'Before that', top: open.isEmpty ? 8 : 26),
        for (final o in past)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              Expanded(
                child: Tap(
                  onTap: () => nav.go('track', [o.number]),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(spacing: 14, children: [
                      Plate(dishes[o.lines.first.dish]!, size: 72),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          ft(store.foodName(o.lines), 17, 650, F.ink, 1.3),
                          ft('${cap(store.whenShort(o.times.last))}, ${naira(store.totalOfFood(o))}',
                              15, 400, F.mute),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Pill('Again',
                  label: 'Order ${store.foodName(o.lines)} again',
                  toggles: false,
                  onTap: () => nav.eatAgain(o)),
            ]),
          ),
        const SizedBox(height: 20),
      ]),
    );
  }
}

/// A clean plate, for pages with nothing on them yet.
class EmptyPlate extends StatelessWidget {
  const EmptyPlate({super.key, required this.title, required this.text, required this.button});
  final String title, text;
  final Widget button;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 44, 32, 10),
    child: Column(children: [
      const PopIn(rise: 14, child: BarePlate(size: 168, rim: Color(0xFF2F5D8C))),
      const SizedBox(height: 34),
      foodHead(title, 28, align: TextAlign.center),
      const SizedBox(height: 8),
      ft(text, 16.5, 400, F.mute, 1.45, TextAlign.center),
      const SizedBox(height: 22),
      button,
    ]),
  );
}
