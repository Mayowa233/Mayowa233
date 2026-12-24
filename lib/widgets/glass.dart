import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'pic.dart';

/// Colours behind the glass get 1.8 times stronger and then 77% darker. Words on the glass can
/// be read even with a white photo behind it.
const frost = <double>[
  .3749, -.1316, -.0133, 0, 0, //
  -.0391, .2824, -.0133, 0, 0, //
  -.0391, -.1316, .4007, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// The light the glass itself catches.
const glassWash = Color(0x24FFFFFF);

/// Marks the place you're at, on a glass bar.
const glassPatch = Color(0x1AFFFFFF);

final _frosted = ui.ImageFilter.compose(
  outer: const ColorFilter.matrix(frost),
  inner: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20, tileMode: TileMode.mirror),
);

/// Frosted glass with a bright top edge, for things that float above the page: the bar at the
/// bottom, chips and round buttons. Never for the page's own cards.
///
/// [live] glass blurs what moves behind it. That takes some work, so it's only for glass with
/// something behind it. "Use less data" and high contrast turn it into a plain dark panel.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 100,
    this.live = false,
    this.shadow = false,
    this.color = C.wash,
  });
  final Widget child;
  final double radius;
  final bool live, shadow;

  /// Used when it isn't [live].
  final Color color;

  @override
  Widget build(BuildContext context) {
    final solid = LiteMode.of(context) || MediaQuery.highContrastOf(context);
    final round = BorderRadius.circular(radius);
    final strength = live ? 1.0 : .55;
    // The light lies on the glass, under what's written on it. The edge goes on top.
    final child = CustomPaint(painter: _Light(radius, strength), child: this.child);
    Widget glass = CustomPaint(
      foregroundPainter: _Edge(radius, strength),
      child: live && !solid
          ? ClipRRect(
              borderRadius: round,
              child: BackdropFilter.grouped(
                filter: _frosted,
                child: ColoredBox(color: glassWash, child: child),
              ),
            )
          : DecoratedBox(
              decoration: BoxDecoration(color: live ? context.skin.raised : color, borderRadius: round),
              child: child,
            ),
    );
    if (shadow) {
      glass = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: round,
          boxShadow: const [
            // Only around the glass. Behind it, a shadow would show through.
            BoxShadow(
              color: Color(0x73050408),
              blurRadius: 26,
              offset: Offset(0, 8),
              blurStyle: BlurStyle.outer,
            ),
          ],
        ),
        child: glass,
      );
    }
    return glass;
  }
}

LinearGradient _down(double strength, List<double> light, List<double> stops) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: stops,
      colors: [for (final x in light) Color.fromRGBO(255, 255, 255, x * strength)],
    );

RRect _shape(Size size, double radius) =>
    RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius).clampTo(size));

/// A little light on the upper half.
class _Light extends CustomPainter {
  const _Light(this.radius, this.strength);
  final double radius, strength;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
        _shape(size, radius),
        Paint()
          ..shader = _down(strength, [.08, 0], [0, .45]).createShader(Offset.zero & size),
      );

  @override
  bool shouldRepaint(_Light o) => o.radius != radius || o.strength != strength;
}

/// Light along the edge, strongest at the top.
class _Edge extends CustomPainter {
  const _Edge(this.radius, this.strength);
  final double radius, strength;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
        _shape(size, radius).deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = _down(strength, [.38, .10, .05, .16], [0, .3, .7, 1])
              .createShader(Offset.zero & size),
      );

  @override
  bool shouldRepaint(_Edge o) => o.radius != radius || o.strength != strength;
}

extension on Radius {
  Radius clampTo(Size s) => Radius.circular(x.clamp(0, s.shortestSide / 2));
}

/// Places side by side, with a patch of light that slides to the one you're at.
class Places extends StatelessWidget {
  const Places({super.key, required this.at, required this.children, this.pad = 5});
  final int at;
  final List<Widget> children;
  final double pad;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.all(pad),
        child: Stack(children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: Duration(milliseconds: calm(context) ? 0 : 380),
              curve: slideCurve,
              alignment: Alignment(-1 + 2 * at / (children.length - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / children.length,
                heightFactor: 1,
                child: const Glass(color: glassPatch, child: SizedBox.expand()),
              ),
            ),
          ),
          Row(children: [for (final c in children) Expanded(child: c)]),
        ]),
      );
}
