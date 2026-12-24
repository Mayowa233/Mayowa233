import 'package:flutter/widgets.dart';

/// Quiet, almost grey surfaces, so the colour on a screen comes from what's for sale.
/// Violet is kept for the main button and for showing where you are.
/// Nothing is pure black or pure white. test/theme_test.dart checks that words can be read.
abstract final class C {
  // What everything stands on.
  static const page = Color(0xFF141318);
  static const panel = Color(0xFF1D1C22);
  static const card = Color(0xFF211F27);
  static const field = Color(0xFF27252E);
  static const line = Color(0xFF2C2A33);
  static const raised = Color(0xFF35333D);
  static const outline = Color(0xFF7C7889);

  // Words.
  static const ink = Color(0xFFECEAF1);
  static const soft = Color(0xFFCDCAD5);
  static const mute = Color(0xFFA7A4B2);
  static const link = Color(0xFFBEB2FA);
  static const green = Color(0xFF86CDA3);
  static const red = Color(0xFFF2A69C);
  static const amber = Color(0xFFE3BA78);
  static const star = Color(0xFFE0B45E);

  // Buttons, with [on] for the words on them.
  static const violet = Color(0xFF7162CF);
  static const danger = Color(0xFFB04A40);
  static const on = Color(0xFFFAF8FF);
  static const off = Color(0xFF2C2A33);
  static const offInk = Color(0xFF9E9BA9);

  /// A little light on top of any surface. Buttons that aren't the main one use it.
  static const wash = Color(0x17FFFFFF);

  // Quiet backgrounds for words.
  static const lilac = Color(0xFF2A2838);
  static const sand = Color(0xFF2E2A24);
  static const sage = Color(0xFF212D27);
  static const sky = Color(0xFF212B32);
  static const blush = Color(0xFF362829);

  // The street and its doors.
  static const dusk = Color(0xFF1F1D28);
  static const far = Color(0xFF2B2937);
  static const road = Color(0xFF0F0E12);
  static const dash = Color(0xFF5C5869);
  static const window = Color(0xFF4D495C);
  static const door = Color(0xFF5749A3);
  static const knob = Color(0xFFF0CF8E);
  static const plate = Color(0xFFEADFC9);
  static const plateInk = Color(0xFF221F2B);
}

/// Food's own colours: a warm, dark table, with ripe orange for the main button.
/// The food itself is the brightest thing on the screen.
abstract final class F {
  static const page = Color(0xFF17120F);
  static const panel = Color(0xFF211A16);
  static const card = Color(0xFF261E19);
  static const field = Color(0xFF2C231D);
  static const line = Color(0xFF332923);
  static const raised = Color(0xFF3D3129);
  static const outline = Color(0xFF8B7B70);

  static const ink = Color(0xFFF1EAE4);
  static const soft = Color(0xFFD6CAC1);
  static const mute = Color(0xFFB5A79D);
  static const link = Color(0xFFFFB585);

  static const orange = Color(0xFFFF8F45);
  static const on = Color(0xFF2B1307);

  /// Behind a choice that's been made.
  static const chosen = Color(0xFF38261B);

  // The plates: cream enamel, like the ones at home. Each kitchen has its own rim.
  static const enamel = Color(0xFFE6DBC8);
  static const enamelLight = Color(0xFFF3EADB);
  static const enamelDark = Color(0xFFC9BCA6);
}

/// The colours shared parts take on. Marketplace and Food each have their own, so a page that
/// belongs to both, such as the addresses, looks at home wherever it's opened from.
class Skin {
  const Skin({
    required this.page,
    required this.panel,
    required this.card,
    required this.field,
    required this.line,
    required this.raised,
    required this.outline,
    required this.main,
    required this.on,
    required this.link,
    required this.chosen,
  });
  final Color page, panel, card, field, line, raised, outline;

  /// The main button, and [on] for the words on it.
  final Color main, on;
  final Color link, chosen;

  static const market = Skin(
    page: C.page,
    panel: C.panel,
    card: C.card,
    field: C.field,
    line: C.line,
    raised: C.raised,
    outline: C.outline,
    main: C.violet,
    on: C.on,
    link: C.link,
    chosen: C.lilac,
  );
  static const food = Skin(
    page: F.page,
    panel: F.panel,
    card: F.card,
    field: F.field,
    line: F.line,
    raised: F.raised,
    outline: F.outline,
    main: F.orange,
    on: F.on,
    link: F.link,
    chosen: F.chosen,
  );
}

class SkinScope extends InheritedWidget {
  const SkinScope({super.key, required this.skin, required super.child});
  final Skin skin;
  @override
  bool updateShouldNotify(SkinScope old) => old.skin != skin;
}

extension SkinOf on BuildContext {
  Skin get skin => dependOnInheritedWidgetOfExactType<SkinScope>()?.skin ?? Skin.market;
}

const tileEdge = Color(0xFF232129);

/// Behind everything for sale: one quiet lamp, so black shoes show up as well as white ones.
/// A shop's own doorway has [room] instead.
const tile = RadialGradient(
  center: Alignment(0, -.04),
  radius: .7,
  colors: [Color(0xFF45434E), tileEdge],
  transform: _Glow(-.04, .85),
);

/// The light inside a doorway.
const room = RadialGradient(
  center: Alignment(0, -.4),
  radius: .75,
  colors: [Color(0xFFEFD2A0), Color(0xFFBF9561), Color(0xFF7A5E43)],
  stops: [0, .52, 1],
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

/// Food's headings. Rounder and heavier than the rest of the app.
TextStyle fs(double size, {int w = 800, Color? c, double ls = -.4, double lh = 1.08}) => TextStyle(
  fontFamily: 'Gabarito',
  fontFamilyFallback: const ['Naira'],
  fontSize: size,
  fontWeight: FontWeight(w),
  color: c ?? F.ink,
  letterSpacing: ls,
  height: lh,
  leadingDistribution: TextLeadingDistribution.even,
  decoration: TextDecoration.none,
);

/// True when the phone asks for less movement.
bool calm(BuildContext context) => MediaQuery.disableAnimationsOf(context);

const slideCurve = Cubic(.2, .8, .2, 1);
const popCurve = Cubic(.2, 1.3, .4, 1);
