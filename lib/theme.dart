import 'package:flutter/widgets.dart';

/// Malete in the evening: a violet street, and warm lamp light in every doorway.
/// Lamp yellow is for the main button and for where you are. Violet is for doors.
/// Nothing is black, grey or pure white. test/theme_test.dart checks that words can be read.
abstract final class C {
  // What everything stands on.
  static const page = Color(0xFF302563);
  static const panel = Color(0xFF3E327B);
  static const card = Color(0xFF453886);
  static const field = Color(0xFF453886);
  static const line = Color(0xFF4F4296);
  static const raised = Color(0xFF5647A0);
  static const outline = Color(0xFFA193DE);

  /// The street at the bottom, where the tabs and the big buttons are.
  static const bar = Color(0xFF221A4C);

  // Words.
  static const ink = Color(0xFFFCF5E8);
  static const soft = Color(0xFFE2DAF2);
  static const mute = Color(0xFFD3CAEF);
  static const link = Color(0xFFFFD27A);
  static const green = Color(0xFF98E3B8);
  static const red = Color(0xFFFFBAAF);
  static const amber = Color(0xFFFFCB85);
  static const star = Color(0xFFFFC857);

  // Buttons. [lampInk] is for words on [lamp], and [on] for words on the others.
  static const lamp = Color(0xFFFFC857);
  static const lampInk = Color(0xFF2A1B4A);
  static const violet = Color(0xFF7460DA);
  static const danger = Color(0xFFB8433C);
  static const on = Color(0xFFFFFBF2);
  static const off = Color(0xFF4F4296);
  static const offInk = Color(0xFFCFC5EE);

  /// A little light on top of any surface. Buttons that aren't the main one use it.
  static const wash = Color(0x3D9D8AFF);

  // Backgrounds for words that stand apart.
  static const lilac = Color(0xFF50429A);
  static const sand = Color(0xFF5A3F66);
  static const sage = Color(0xFF2F4E70);
  static const sky = Color(0xFF364796);
  static const blush = Color(0xFF693663);

  // The street and its doors.
  static const dusk = Color(0xFF281F56);
  static const far = Color(0xFF463A88);
  static const road = Color(0xFF1D1541);
  static const dash = Color(0xFF7C6FB8);
  static const window = Color(0xFF685AAE);
  static const door = Color(0xFF6552C6);
  static const knob = Color(0xFFFFC857);
  static const plate = Color(0xFFF6EAD2);
  static const plateInk = Color(0xFF2A1B4A);

  // The cloth over a shop's front.
  static const cream = Color(0xFFFBF1DE);
  static const awning = Color(0xFF7460DA);
}

/// Food's own colours: ground pepper, with ripe orange for the main button.
/// The food itself is the brightest thing on the screen.
abstract final class F {
  static const page = Color(0xFF4B1A1E);
  static const panel = Color(0xFF60262A);
  static const card = Color(0xFF682B2F);
  static const field = Color(0xFF682B2F);
  static const line = Color(0xFF773539);
  static const raised = Color(0xFF82393C);
  static const outline = Color(0xFFCB938A);
  static const bar = Color(0xFF371115);

  static const ink = Color(0xFFFFF4E6);
  static const soft = Color(0xFFF3DBCF);
  static const mute = Color(0xFFE5C0B4);
  static const link = Color(0xFFFFC593);
  static const wash = Color(0x33FF9C80);

  static const orange = Color(0xFFFF8F45);
  static const on = Color(0xFF2B1307);

  /// Behind a choice that's been made.
  static const chosen = Color(0xFF702C24);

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
    required this.bar,
    required this.main,
    required this.on,
    required this.link,
    required this.wash,
    required this.chosen,
  });
  final Color page, panel, card, field, line, raised, outline, bar;

  /// The main button, and [on] for the words on it.
  final Color main, on;
  final Color link, wash, chosen;

  /// Parts that both sides share ask for [C]'s colours for words. Food has warmer ones.
  Color tint(Color c) => this != food
      ? c
      : c == C.ink
      ? F.ink
      : c == C.soft
      ? F.soft
      : c == C.mute
      ? F.mute
      : c == C.link
      ? F.link
      : c;

  static const market = Skin(
    page: C.page,
    panel: C.panel,
    card: C.card,
    field: C.field,
    line: C.line,
    raised: C.raised,
    outline: C.outline,
    bar: C.bar,
    main: C.lamp,
    on: C.lampInk,
    link: C.link,
    wash: C.wash,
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
    bar: F.bar,
    main: F.orange,
    on: F.on,
    link: F.link,
    wash: F.wash,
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

/// The lamp behind everything for sale. It's soft enough for white shoes to stand out, and light
/// enough for black ones.
const tile = RadialGradient(
  center: Alignment(0, -.35),
  radius: .8,
  colors: [Color(0xFFFFE0A8), Color(0xFFF0B873), Color(0xFFC88550)],
  stops: [0, .5, 1],
  transform: _Glow(-.35, .8),
);

/// The light inside a drawn doorway.
const room = RadialGradient(
  center: Alignment(0, -.4),
  radius: .75,
  colors: [Color(0xFFFFE0A8), Color(0xFFF0B873), Color(0xFFB8764A)],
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
