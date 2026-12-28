import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart' show Side;
import '../nav.dart';
import '../theme.dart';
import '../tour.dart' show Spot;
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/pic.dart';
import '../widgets/dishes.dart';

/// Marketplace or Food? Two big circles. The one that's tapped grows until you're inside it.
class ChoosePage extends StatelessWidget {
  const ChoosePage({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: C.page,
    child: SafeArea(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(14, 8, 14, 0),
          child: Align(alignment: Alignment.centerLeft, child: BackBtn()),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
          child: PopIn(from: 1, rise: 18, ms: 560, curve: slideCurve, child: heading('What do you need today?', 36, ls: -1.3, lh: 1.08)),
        ),
        Expanded(
          child: LayoutBuilder(builder: (_, box) {
            // As big as they can be: one at the top left, one at the bottom right, nearly touching.
            // They run a little off the sides.
            const off = 22.0, gap = 10.0, air = 14.0;
            final w = box.maxWidth, h = box.maxHeight - air;
            var d = math.min(w * .86, 380.0), down = 0.0;
            for (; d > 120; d -= 2) {
              final across = w - d + off * 2;
              down = math.sqrt(math.max(0, math.pow(d + gap, 2) - across * across));
              if (d + down <= h) break;
            }
            final top = air / 2 + (h - d - down) / 2;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: -off,
                top: top,
                child: Spot(
                  'to market',
                  round: true,
                  child: _Circle(
                    size: d,
                    side: Side.market,
                    title: 'Marketplace',
                    text: 'Shoes, gadgets, bags',
                    delay: 120,
                    picture: _Doorway(d),
                  ),
                ),
              ),
              Positioned(
                right: -off,
                top: top + down,
                child: Spot(
                  'to food',
                  round: true,
                  child: _Circle(
                    size: d,
                    side: Side.food,
                    title: 'Food',
                    text: 'Rice, suya, cold drinks',
                    delay: 260,
                    picture: _Table(d),
                  ),
                ),
              ),
            ]);
          }),
        ),
        const SizedBox(height: 18),
      ]),
    ),
  );
}

class _Circle extends StatelessWidget {
  const _Circle({
    required this.size,
    required this.side,
    required this.title,
    required this.text,
    required this.picture,
    required this.delay,
  });
  final double size;
  final Side side;
  final String title, text;
  final Widget picture;
  final int delay;

  @override
  Widget build(BuildContext context) {
    final food = side == Side.food;
    // Orange for Food, like the button that leads there, and the shop's own red.
    final (color, on) = food ? (F.orange, F.on) : (C.main, C.on);
    // On a small phone the second line would touch the edge. The picture says it anyway.
    final roomy = size >= 262;
    return PopIn(
      ms: 620,
      delay: delay,
      from: .5,
      rise: 40,
      child: Tap(
        label: '$title. $text',
        onTap: () {
          final box = context.findRenderObject()! as RenderBox;
          HapticFeedback.lightImpact();
          context.nav.cross(side,
              from: box.localToGlobal(box.size.center(Offset.zero)), radius: size / 2);
        },
        child: SizedBox.square(
          dimension: size,
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Stack(alignment: Alignment.topCenter, clipBehavior: Clip.none, children: [
              picture,
              Positioned(
                left: size * .14,
                right: size * .14,
                top: size * (roomy ? .7 : .735),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.1,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(children: [
                      if (food)
                        Text(title, style: fs(size * .118, c: on, lh: 1.05))
                      else
                        tx(title, size * .105, 700, on, -size * .003, 1.12),
                      if (roomy) ...[
                        const SizedBox(height: 3),
                        // The circle is narrower down here.
                        ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: size * .53),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: tx(text, math.max(14, size * .053), 550, on, 0, 1.3),
                          ),
                        ),
                      ],
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Things on sale in a lit doorway, a little too big for the circle.
class _Doorway extends StatelessWidget {
  const _Doorway(this.d);
  final double d;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    top: d * .035,
    height: d * .64,
    child: Stack(alignment: Alignment.bottomCenter, clipBehavior: Clip.none, children: [
      Container(
        width: d * .44,
        height: d * .56,
        decoration: BoxDecoration(
          gradient: room,
          borderRadius: BorderRadius.vertical(top: Radius.circular(d * .22)),
        ),
      ),
      Positioned(
        left: d * .29,
        bottom: d * .012,
        child: Pic('backpack', maxW: d * .34, maxH: d * .43, shadow: .4, drop: d * .02),
      ),
      Positioned(
        left: d * .54,
        bottom: -d * .008,
        child: _Bob(
          by: d * .012,
          child: Pic('slip-y3', maxW: d * .38, maxH: d * .25, shadow: .5, drop: d * .02),
        ),
      ),
    ]),
  );
}

/// A pot of jollof seen from above, turning slowly, with something cold beside it.
class _Table extends StatelessWidget {
  const _Table(this.d);
  final double d;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    top: d * .05,
    height: d * .62,
    child: Stack(clipBehavior: Clip.none, children: [
      Positioned(
        left: d * .17,
        child: Loop(
          ms: 90000,
          builder: (_, t) => Transform.rotate(angle: t * 2 * math.pi, child: RoundPic('f-jollof', size: d * .58)),
        ),
      ),
      Positioned(
        right: d * .1,
        bottom: d * .0,
        child: _Bob(by: d * .012, child: RoundPic('f-zobo', size: d * .27)),
      ),
    ]),
  );
}

/// Drifts slowly up and down.
class _Bob extends StatelessWidget {
  const _Bob({required this.by, required this.child});
  final double by;
  final Widget child;

  @override
  Widget build(BuildContext context) => Loop(
    ms: 5200,
    builder: (_, t) => Transform.translate(
      offset: Offset(0, -by * (1 - math.cos(t * 2 * math.pi))),
      child: child,
    ),
  );
}
