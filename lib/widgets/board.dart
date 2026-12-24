import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme.dart';

/// The corners of almost everything here: round at the top and nearly square at the bottom, like
/// the doorways the app is built from. [floor] is the bottom corners.
BorderRadius doorway([double top = 22, double? floor]) => BorderRadius.vertical(
      top: Radius.circular(top),
      bottom: Radius.circular(floor ?? top * .38),
    );

/// A solid board that's painted on: chips, small buttons, search boxes and trays.
class Board extends StatelessWidget {
  const Board({
    super.key,
    required this.child,
    this.top = 22,
    this.floor,
    this.color,
    this.over = false,
  });
  final Widget child;
  final double top;
  final double? floor;
  final Color? color;

  /// Lies on a photo or on top of the page, so it needs its own dark colour.
  final bool over;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: color ?? (over ? context.skin.panel : context.skin.wash),
          borderRadius: doorway(top, floor),
        ),
        child: child,
      );
}

/// A whole doorway: the top is a half circle, however wide it is.
class DoorShape extends ShapeBorder {
  const DoorShape([this.floor = 12]);
  final double floor;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final r = Radius.circular(math.min(rect.width / 2, math.max(0, rect.height - floor)));
    return Path()
      ..addRRect(RRect.fromRectAndCorners(
        rect,
        topLeft: r,
        topRight: r,
        bottomLeft: Radius.circular(floor),
        bottomRight: Radius.circular(floor),
      ));
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => DoorShape(floor * t);

  @override
  bool operator ==(Object other) => other is DoorShape && other.floor == floor;

  @override
  int get hashCode => floor.hashCode;
}

/// Places side by side. The one you're at has its own board, which slides across.
class Places extends StatelessWidget {
  const Places({super.key, required this.at, required this.children, this.pad = 4});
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
                child: Board(
                  top: 18,
                  color: context.skin.raised,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          Row(children: [for (final c in children) Expanded(child: c)]),
        ]),
      );
}

/// The striped cloth over a shop's front.
class Awning extends StatelessWidget {
  const Awning({super.key, this.height = 42, this.stripe = 46});
  final double height, stripe;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(double.infinity, height),
        painter: _AwningPainter(stripe),
      );
}

class _AwningPainter extends CustomPainter {
  const _AwningPainter(this.stripe);
  final double stripe;

  @override
  void paint(Canvas canvas, Size size) {
    // An odd number, so it's the same on both sides.
    final n = (size.width / stripe / 2).round() * 2 + 1, w = size.width / n;
    RRect flap(int i, [double down = 0]) => RRect.fromRectAndCorners(
          Rect.fromLTWH(i * w, 0, w, size.height + down),
          bottomLeft: Radius.circular(w / 2),
          bottomRight: Radius.circular(w / 2),
        );
    for (var i = 0; i < n; i++) {
      canvas.drawRRect(
        flap(i, 5),
        Paint()
          ..color = const Color(0x382A1400)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    for (var i = 0; i < n; i++) {
      canvas.drawRRect(flap(i), Paint()..color = i.isEven ? C.cream : C.awning);
    }
  }

  @override
  bool shouldRepaint(_AwningPainter o) => o.stripe != stripe;
}
