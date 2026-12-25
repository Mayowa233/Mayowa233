import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../logic/food.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import 'common.dart';
import 'board.dart';
import 'icons.dart';
import 'motion.dart';
import 'pic.dart';

/// Food's text, in its warmer white.
Text ft(
  String s, [
  double size = 16,
  int w = 400,
  Color c = F.ink,
  double lh = 1.35,
  TextAlign? align,
  int? max,
]) => tx(s, size, w, c, 0, lh, align, max);

/// A dish on an enamel plate, with its kitchen's colour around the edge. Food is always shown
/// this way, so photos taken in very different places look like they came from one table.
class Plate extends StatelessWidget {
  const Plate(this.dish, {super.key, required this.size, this.turn = 0, this.dim = false});
  final Dish dish;
  final double size;

  /// Turns the food, in radians. The plate stays still, so the light on it does too.
  final double turn;

  /// It can't be ordered now.
  final bool dim;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Opacity(
      opacity: dim ? .45 : 1,
      child: BarePlate(
        size: size,
        rim: (kitchens[dish.kitchen] ?? sampleKitchens[dish.kitchen]!).rim,
        child: Transform.rotate(
          angle: turn,
          child: fromServer(dish.picture)
              // A seller's photo has its own plate, so it's cut to a circle that fills this one.
              ? ClipOval(child: Cover(dish.picture, width: size * .84, height: size * .84))
              : Pic(
            dish.picture,
            maxW: size * dish.big,
            maxH: size * dish.big,
            shadow: .42,
            drop: size * .03,
          ),
        ),
      ),
    ),
  );
}

/// A dish from an order. It's shown as it was, even if the kitchen has taken it off since.
class PhotoPlate extends StatelessWidget {
  const PhotoPlate(this.photo, {super.key, required this.size});
  final String photo;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: BarePlate(
      size: size,
      rim: F.orange,
      child: fromServer(photo)
          ? ClipOval(child: Cover(photo, width: size * .84, height: size * .84))
          : Pic(photo, maxW: size * .8, maxH: size * .8, shadow: .42, drop: size * .03),
    ),
  );
}

/// The plate itself.
class BarePlate extends StatelessWidget {
  const BarePlate({super.key, required this.size, required this.rim, this.child});
  final double size;
  final Color rim;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      RepaintBoundary(child: CustomPaint(size: Size.square(size), painter: _Enamel(rim))),
      ?child,
    ]),
  );
}

class _Enamel extends CustomPainter {
  const _Enamel(this.rim);
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2, c = Offset(r, r), box = Offset.zero & size;
    canvas
      ..drawCircle(
        c + Offset(0, r * .09),
        r * .97,
        Paint()
          ..color = const Color(0x80200608)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .09),
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..shader = LinearGradient(
            begin: const Alignment(-.6, -1),
            end: const Alignment(.6, 1),
            colors: [
              Color.lerp(rim, const Color(0xFFFFFFFF), .28)!,
              rim,
              Color.lerp(rim, const Color(0xFF000000), .3)!,
            ],
          ).createShader(box),
      )
      ..drawCircle(
        c,
        r * .945,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.35, -.5),
            radius: .95,
            colors: [F.enamelLight, F.enamel, F.enamelDark],
            stops: [0, .55, 1],
          ).createShader(box),
      )
      // Where the plate dips.
      ..drawCircle(
        c,
        r * .77,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, r * .022)
          ..shader = const LinearGradient(
            begin: Alignment(-.5, -1),
            end: Alignment(.5, 1),
            colors: [Color(0x66A08F76), Color(0x14A08F76), Color(0x99FFFBF2)],
          ).createShader(box),
      );
  }

  @override
  bool shouldRepaint(_Enamel o) => o.rim != rim;
}

/// Soft light behind a plate. It has no edge, and runs on under whatever is around it.
class Glow extends StatelessWidget {
  const Glow(this.color, {super.key, required this.radius, required this.child});
  final Color color;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _GlowPainter(color, radius), child: child);
}

class _GlowPainter extends CustomPainter {
  const _GlowPainter(this.color, this.radius);
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Rect.fromCircle(center: size.center(Offset.zero), radius: radius);
    canvas.drawCircle(
      box.center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: color.a * .55), color.withValues(alpha: 0)],
          stops: const [.4, .66, 1],
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter o) => o.color != color || o.radius != radius;
}

/// Puts a dish in the order. Once it's in there, it shows how many.
class AddBtn extends StatelessWidget {
  const AddBtn(this.dish, {super.key});
  final Dish dish;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final n = store.food.where((l) => l.dish == dish.id).fold(0, (n, l) => n + l.quantity);
    return Tap(
      onTap: () => context.nav.addDish(dish),
      label: 'Add ${dish.name}${n > 0 ? ', $n in your order' : ''}',
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: F.orange,
          shape: BoxShape.circle,
          border: Border.all(color: F.page, width: 3),
        ),
        child: n == 0
            ? const Ic('plus', size: 20, color: F.on, width: 2.8)
            : PopIn(
                key: ValueKey(n),
                ms: 320,
                rise: 0,
                child: MediaQuery.withNoTextScaling(
                  child: Text('$n', style: fs(19, c: F.on, ls: 0)),
                ),
              ),
      ),
    );
  }
}

/// Minus, how many, plus.
class HowMany extends StatelessWidget {
  const HowMany(this.n, {super.key, required this.onStep, this.least = 1, this.what = ''});
  final int n, least;
  final String what;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    Widget step(String icon, String label, VoidCallback? go) => Tap(
      onTap: go,
      label: '$label$what',
      child: SizedBox.square(
        dimension: 44,
        child: Center(child: Ic(icon, size: 18, width: 2.4, color: go == null ? F.outline : F.ink)),
      ),
    );
    return Board(
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        step('minus', 'One less', n <= least ? null : () => onStep(-1)),
        Semantics(
          liveRegion: true,
          label: 'Quantity $n',
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 22),
            child: ft('$n', 17, 700, F.ink, 1.3, TextAlign.center),
          ),
        ),
        step('plus', 'One more', n >= FoodLogic.mostOfOne ? null : () => onStep(1)),
      ]),
    );
  }
}

/// A few choices side by side. A light slides to the one that's picked.
class PickOne extends StatelessWidget {
  const PickOne(this.names, this.at, {super.key, required this.onPick});
  final List<String> names;
  final int at;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => Board(
    r: 18,
    child: Stack(children: [
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: AnimatedAlign(
            duration: Duration(milliseconds: calm(context) ? 0 : 340),
            curve: slideCurve,
            alignment: Alignment(-1 + 2 * at / (names.length - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / names.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: F.orange, borderRadius: rounded(14)),
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(5),
        child: Row(children: [
          for (final (i, n) in names.indexed)
            Expanded(
              child: Tap(
                onTap: () => onPick(i),
                checked: i == at,
                radio: true,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 46),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: ft(n, 16, 650, i == at ? F.on : F.ink, 1.2, TextAlign.center),
                ),
              ),
            ),
        ]),
      ),
    ]),
  );
}

/// Kitchen, time and stars, with a gap between them.
class FoodFacts extends StatelessWidget {
  const FoodFacts(this.kitchen, {super.key, this.size = 15.5, this.count = true});
  final Kitchen kitchen;
  final double size;
  final bool count;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    runSpacing: 2,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (kitchen.count > 0) Rate(kitchen.rating, count ? '${kitchen.count}' : '', size: size),
      if (kitchen.open)
        Row(mainAxisSize: MainAxisSize.min, spacing: 5, children: [
          const Ic('bike', size: 21, color: F.mute),
          ft(kitchen.time, size, 500, F.soft),
        ])
      else
        ft(kitchen.time, size, 600, C.amber),
    ],
  );
}

/// The order so far: how many, and what it comes to. It floats at the bottom until it's paid for.
class PlateBar extends StatelessWidget {
  const PlateBar({super.key});
  static const height = 60.0;

  @override
  Widget build(BuildContext context) {
    final store = context.store, n = store.foodCount, sum = naira(store.foodSubtotal);
    return Tap(
      onTap: () => context.nav.go('plate'),
      label: 'View your order, ${plural(n, 'item')}, $sum',
      child: Container(
        height: height,
        padding: const EdgeInsets.fromLTRB(9, 0, 22, 0),
        decoration: BoxDecoration(
          color: F.orange,
          borderRadius: rounded(20),
          boxShadow: const [
            BoxShadow(color: Color(0x80200608), blurRadius: 18, offset: Offset(0, 6)),
          ],
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: Row(children: [
            PopIn(
              key: ValueKey(n),
              ms: 380,
              from: .7,
              rise: 0,
              child: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: F.on, shape: BoxShape.circle),
                child: Text('$n', style: fs(20, c: F.link, ls: 0)),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ft('View your order', 17.5, 700, F.on, 1.2, null, 1),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(sum, style: fs(21, c: F.on, ls: 0)),
          ]),
        ),
      ),
    );
  }
}

/// A heading for part of a page.
class FoodHd extends StatelessWidget {
  const FoodHd(this.title, {super.key, this.top = 36, this.hint});
  final String title;
  final String? hint;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, top, 20, 13),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      foodHead(title, 25),
      if (hint != null) Padding(padding: const EdgeInsets.only(top: 4), child: ft(hint!, 15, 400, F.mute)),
    ]),
  );
}

/// One dish in a list: what it is on the left, the plate on the right.
class DishRow extends StatelessWidget {
  const DishRow(this.dish, {super.key, this.kitchen = false});
  final Dish dish;

  /// Says which kitchen makes it, where that isn't clear from the page.
  final bool kitchen;

  @override
  Widget build(BuildContext context) {
    final can = !dish.gone, k = kitchens[dish.kitchen]!;
    final narrow = MediaQuery.sizeOf(context).width <= 350;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 14, 0),
      child: Stack(children: [
        Tap(
          onTap: () => context.nav.go('dish', [dish.id]),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(dish.name, style: fs(20, w: 700, ls: -.2, lh: 1.15)),
                  const SizedBox(height: 4),
                  if (kitchen && !k.open)
                    Says(
                      TextSpan(children: [
                        TextSpan(text: '${k.name}, '),
                        TextSpan(text: uncap(k.opens!), style: const TextStyle(color: C.amber, fontWeight: FontWeight(600))),
                      ]),
                      style: ts(15, c: F.mute, lh: 1.35),
                    )
                  else
                    ft(kitchen ? '${k.name}, ${uncap(k.time)}' : dish.about, 15, 400,
                        F.mute, 1.35, null, 2),
                  const SizedBox(height: 7),
                  if (can)
                    ft(naira(dish.price), 17, 700)
                  else
                    ft('Finished for today', 16, 600, C.amber),
                ]),
              ),
              const SizedBox(width: 16),
              Plate(dish, size: narrow ? 94 : 112, dim: !can),
            ]),
          ),
        ),
        if (can) Positioned(right: -2, bottom: 6, child: AddBtn(dish)),
      ]),
    );
  }
}

/// A small plate with its name and price under it.
class DishBit extends StatelessWidget {
  const DishBit(this.dish, {super.key, this.width = 124});
  final Dish dish;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Stack(children: [
      Tap(
        onTap: () => context.nav.go('dish', [dish.id]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Plate(dish, size: width),
          const SizedBox(height: 12),
          ft(dish.name, 15.5, 600, F.ink, 1.25),
          const SizedBox(height: 2),
          ft(naira(dish.price), 15.5, 500, F.mute, 1.3),
        ]),
      ),
      Positioned(right: -2, top: width - 42, child: AddBtn(dish)),
    ]),
  );
}
