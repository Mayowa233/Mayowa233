import 'package:flutter/widgets.dart';

/// The street after dark. Nothing is pure black or pure white, so it's easy to look at for long.
/// website/src/base.css has the same colours, and test/theme_test.dart checks that words can be read.
abstract final class C {
  // What everything stands on.
  static const page = Color(0xFF1C1A24);
  static const panel = Color(0xFF25222F);
  static const card = Color(0xFF2A2735);
  static const field = Color(0xFF2F2C3B);
  static const line = Color(0xFF383445);
  static const raised = Color(0xFF3F3B50);
  static const lift = Color(0xFF39344F);
  static const outline = Color(0xFF7A7492);

  // Words.
  static const ink = Color(0xFFE9E6EF);
  static const soft = Color(0xFFCDC9D8);
  static const mute = Color(0xFFA9A4B8);
  static const link = Color(0xFFBFB4F0);
  static const green = Color(0xFF84CBA0);
  static const red = Color(0xFFF2A69C);
  static const amber = Color(0xFFE3BA78);
  static const star = Color(0xFFE0B45E);

  // Buttons, with [on] for the words on them.
  static const violet = Color(0xFF6F60B5);
  static const danger = Color(0xFFB04A40);
  static const on = Color(0xFFFAF8FF);
  static const off = Color(0xFF37333F);
  static const offInk = Color(0xFFA39EB0);

  // Quiet backgrounds for words.
  static const lilac = Color(0xFF312C48);
  static const sand = Color(0xFF362F27);
  static const sage = Color(0xFF24352D);
  static const sky = Color(0xFF233440);
  static const blush = Color(0xFF3D2A2B);

  // The street and its doors.
  static const dusk = Color(0xFF2B2740);
  static const far = Color(0xFF38334F);
  static const road = Color(0xFF131119);
  static const dash = Color(0xFF67627C);
  static const window = Color(0xFF5A5474);
  static const door = Color(0xFF51458F);
  static const knob = Color(0xFFF0CF8E);
  static const plate = Color(0xFFEADFC9);
  static const plateInk = Color(0xFF221F2B);
}

/// A lamp behind something for sale, so black shoes show up as well as white ones.
RadialGradient lamp(Color c) => RadialGradient(
  center: const Alignment(0, -.04),
  radius: .65,
  colors: [Color.lerp(c, const Color(0xFFFFF1DC), .24)!, c],
  transform: const _Glow(-.04, .85),
);

/// The light inside a doorway.
const room = RadialGradient(
  center: Alignment(0, -.4),
  radius: .75,
  colors: [Color(0xFFD8BB88), Color(0xFFA98B5F), Color(0xFF806A4A)],
  stops: [0, .6, 1],
  transform: _Glow(-.4, .73),
);

/// Stretches a round glow to the shape of its doorway, so it fades out instead of ending in a circle.
class _Glow extends GradientTransform {
  const _Glow(this.at, this.tall);
  final double at, tall;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final c = Alignment(0, at).withinRect(bounds), side = bounds.shortestSide;
    if (side == 0) return Matrix4.identity();
    return Matrix4.translationValues(c.dx, c.dy, 0)
      ..scaleByDouble(bounds.width / side, bounds.height / side * tall, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1);
  }
}

/// Text style in the app's font. [w] is any weight from 300 to 900.
TextStyle ts(double size, {int w = 400, Color? c, double ls = 0, double? lh}) => TextStyle(
  fontFamily: 'Figtree',
  fontFamilyFallback: const ['Naira'],
  fontSize: size,
  fontWeight: FontWeight(w),
  color: c ?? C.ink,
  letterSpacing: ls,
  height: lh ?? 1.4,
  leadingDistribution: TextLeadingDistribution.even,
  decoration: TextDecoration.none,
);

/// True when the phone asks for less movement.
bool calm(BuildContext context) => MediaQuery.disableAnimationsOf(context);

const slideCurve = Cubic(.2, .8, .2, 1);
const popCurve = Cubic(.2, 1.3, .4, 1);
