import 'package:flutter/widgets.dart';

/// The shop's colours. The shop is light and Food is dark, so it's always clear which side you're on.
/// Both are one family: the shop's main button is the deep red Food's pages are made of, on a warm
/// near-white, and orange is always Food. Every photo sits on a tile in a pale shade of its own colour. See [tintOf].
/// Nothing is black or pure white. test/theme_test.dart checks that words can be read.
///
/// These are for pages only the shop has. Parts that Food shares ask [SkinOf.skin].
abstract final class C {
  // What everything stands on.
  static const page = Color(0xFFFFFBF8);
  static const panel = Color(0xFFF9F2EC);
  static const card = Color(0xFFFFFEFC);
  static const field = Color(0xFFF8F0EA);
  static const line = Color(0xFFECE0D8);
  static const raised = Color(0xFFFFFEFC);
  static const outline = Color(0xFF927A71);

  /// The tabs, and the big buttons at the bottom.
  static const bar = Color(0xFFFFFEFC);

  // Words.
  static const ink = Color(0xFF35211E);
  static const soft = Color(0xFF523C38);
  static const mute = Color(0xFF6C534D);
  static const link = Color(0xFF9C3D14);
  static const green = Color(0xFF1B6A45);
  static const red = Color(0xFFB3261E);
  static const amber = Color(0xFF854D00);
  static const star = Color(0xFFF2A413);

  // Buttons. [on] is for words on any of them.
  static const main = Color(0xFF8A2A30);
  static const danger = Color(0xFFC2341F);
  static const badge = Color(0xFFC8362B);
  static const on = Color(0xFFFFFBF6);
  static const offInk = Color(0xFF6C534D);

  /// A little warmth on top of any surface. Buttons that aren't the main one use it.
  static const wash = Color(0x249A5A28);

  // Tiles for photos that have no shade of their own, and what's written on tiles.
  static const tile = Color(0xFFEFE9E4);
  static const tileInk = Color(0xFF523C38);
  static const heart = Color(0xFFD92F3F);

  // Backgrounds for words that stand apart.
  static const deep = Color(0xFFFCE8DA);
  static const sand = Color(0xFFFCEBD0);
  static const sage = Color(0xFFDDF1E3);
  static const sky = Color(0xFFFBEADF);
  static const blush = Color(0xFFFBE0E0);

  // The street and its doors.
  static const dusk = Color(0xFFFBE9DD);
  static const far = Color(0xFFF4D5C2);
  static const road = Color(0xFFE6CFC1);
  static const dash = Color(0xFFFFFEFC);
  static const window = Color(0xFFF2B690);
  static const door = Color(0xFF7A2229);
  static const knob = Color(0xFFFFC24B);
  static const plate = Color(0xFFFFFEFC);

  /// Not quite [ink], which turns light in Food. This is on something white there too.
  static const plateInk = Color(0xFF35211F);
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
  static const green = Color(0xFF82E2B4);
  static const red = Color(0xFFFFB0A8);
  static const amber = Color(0xFFFFCE85);
  static const star = Color(0xFFFFC24B);

  // Backgrounds for words that stand apart.
  static const good = Color(0xFF2C4F3A);
  static const warn = Color(0xFF6B3A22);
  static const bad = Color(0xFF7A2A35);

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
    required this.pick,
    required this.onPick,
    required this.link,
    required this.wash,
    required this.chosen,
    required this.good,
    required this.warn,
    required this.bad,
    required this.star,
    required this.street,
    required this.far,
    required this.frame,
  });
  final Color page, panel, card, field, line, raised, outline, bar;

  /// The main button, and [on] for the words on it.
  final Color main, on;

  /// A choice that's been made, and the words on it.
  final Color pick, onPick;
  final Color link, wash, chosen;

  /// Behind good news, a warning, and a mistake.
  final Color good, warn, bad;
  final Color star;

  /// The street behind the doors on the log in pages, the doors further away, and the frame
  /// around the nearest one.
  final Color street, far, frame;

  /// Parts that both sides share ask for [C]'s colours for words. In Food they get light ones.
  Color tint(Color c) => identical(this, food) ? _light[c] ?? c : c;

  static final _light = <Color, Color>{
    C.ink: F.ink,
    C.soft: F.soft,
    C.mute: F.mute,
    C.link: F.link,
    C.green: F.green,
    C.red: F.red,
    C.amber: F.amber,
  };

  static const market = Skin(
    page: C.page,
    panel: C.panel,
    card: C.card,
    field: C.field,
    line: C.line,
    raised: C.raised,
    outline: C.outline,
    bar: C.bar,
    main: C.main,
    on: C.on,
    pick: C.ink,
    onPick: C.page,
    link: C.link,
    wash: C.wash,
    chosen: C.deep,
    good: C.sage,
    warn: C.sand,
    bad: C.blush,
    star: C.star,
    street: C.dusk,
    far: C.far,
    frame: C.main,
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
    pick: F.orange,
    onPick: F.on,
    link: F.link,
    wash: F.wash,
    chosen: F.chosen,
    good: F.good,
    warn: F.warn,
    bad: F.bad,
    star: F.star,
    street: F.bar,
    far: F.card,
    frame: F.orange,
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

/// The light inside a drawn doorway.
const room = RadialGradient(
  center: Alignment(0, -.4),
  radius: .75,
  colors: [Color(0xFFFFFCF4), Color(0xFFFFEBCF), Color(0xFFF7C795)],
  stops: [0, .52, 1],
  transform: _Glow(-.4, .73),
);

/// The corners of everything. Small things have about 13, buttons 16 and cards 20.
BorderRadius rounded([double r = 14]) => BorderRadius.circular(r);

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
