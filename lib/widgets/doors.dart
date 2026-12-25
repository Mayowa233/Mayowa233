import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../logic/orders.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import 'icons.dart';
import 'motion.dart';
import 'pic.dart';

/// Fills a doorway with light.
void _lit(Canvas canvas, String path) {
  final p = svgPath(path);
  canvas.drawPath(p, Paint()..shader = room.createShader(p.getBounds()));
}

Paint _line(Color c, double w, {bool round = false}) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
  ..strokeJoin = StrokeJoin.round;

// Door shapes on a 256 by 206 grid: the blue one on the left, the pale one behind it.
const _leftRoom = 'M24 206V77a46 46 0 0 1 92 0v129z';
const _rightRoom = 'M144 206V77a44 44 0 0 1 88 0v129z';
const _leftFrame = 'M12.500 206V75.500a57.500 57.500 0 0 1 115 0V206';
const _rightFrame = 'M127.500 206V75.500a57.500 57.500 0 0 1 115 0V206';
const _gap = 'M-4 234V75.500a74 74 0 0 1 148 0V234z';

/// Keeps a thin gap between the two frames, as in the logo.
void _outside(Canvas canvas, String path, VoidCallback paint) {
  canvas.save();
  canvas.clipPath(Path.combine(
    PathOperation.difference,
    Path()..addRect(const Rect.fromLTWH(-60, -60, 400, 400)),
    svgPath(path),
  ));
  paint();
  canvas.restore();
}

/// A drawing on a fixed grid, scaled to the space it gets.
class Drawing extends StatelessWidget {
  const Drawing(this.grid, this.draw, {super.key, this.width});
  final Size grid;
  final double? width;
  final void Function(Canvas) draw;

  @override
  Widget build(BuildContext context) {
    final w = width ?? grid.width;
    return CustomPaint(size: grid * (w / grid.width), painter: _DrawingPainter(grid, draw));
  }
}

class _DrawingPainter extends CustomPainter {
  _DrawingPainter(this.grid, this.draw);
  final Size grid;
  final void Function(Canvas) draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / grid.width);
    draw(canvas);
  }

  @override
  bool shouldRepaint(_DrawingPainter o) => true;
}

/// The two arches of the logo.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 34});
  final double size;

  static void _draw(Canvas c) {
    c.translate(-5, -8);
    const arch = 'V86H74.500V39.125a8.125 8.125 0 0 0 -16.250 0V86H41.750Z';
    _outside(c, 'M6.400 97.600V39.125a27.225 27.225 0 0 1 54.450 0V97.600Z', () {
      c.drawPath(svgPath('M41.750 39.125a24.625 24.625 0 0 1 49.250 0$arch'), Paint()..color = const Color(0xFF1B2440));
    });
    c.drawPath(
      svgPath('M9 39.125a24.625 24.625 0 0 1 49.250 0V86H41.750V39.125a8.125 8.125 0 0 0 -16.250 0V86H9Z'),
      Paint()..color = const Color(0xFF3C68F3),
    );
  }

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size * 84 / 90, child: const Drawing(Size(90, 84), _draw));
}

/// Two empty doors, for pages with nothing on them.
class EmptyDoors extends StatelessWidget {
  const EmptyDoors({super.key, this.crossed = false, this.dashed = false});
  final bool crossed, dashed;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Center(
          child: Drawing(const Size(150, 112), (c) {
            c.drawPath(svgPath('M75 112V48a30 30 0 0 1 60 0v64'), _line(C.window, 15));
            c.drawPath(svgPath('M15 112V48a30 30 0 0 1 60 0v64'), _line(C.main, 15));
            c.drawPath(
              svgPath('M23 112V48a22 22 0 0 1 44 0v64zM83 112V48a22 22 0 0 1 44 0v64z'),
              Paint()..color = C.panel,
            );
            final p = _line(C.outline, 4, round: true);
            if (crossed) {
              c.drawPath(svgPath('M38 66l14 14M52 66L38 80M98 66l14 14M112 66L98 80'), p);
            }
            if (dashed) c.drawPath(svgPath('M35 76h20M95 76h20'), p);
          }),
        ),
      );
}

/// The first photo of an item in the colour that was chosen.
class ItemPic extends StatelessWidget {
  const ItemPic(this.item, {super.key, this.maxW = 72, this.maxH = 66, this.shadow = 0, this.drop = 4});
  final CartItem item;
  final double maxW, maxH, shadow, drop;

  @override
  Widget build(BuildContext context) {
    final p = products[item.id]!;
    return Pic(p.photos(item.colour).first, maxW: maxW, maxH: maxH, shadow: shadow, drop: drop);
  }
}

/// Order placed: both doors draw themselves, then what was bought pops in.
class PlacedDoors extends StatelessWidget {
  const PlacedDoors(this.first, this.second, {super.key});
  final CartItem first;
  final CartItem? second;

  @override
  Widget build(BuildContext context) {
    Widget spot(double left, int delay, Widget child) => Positioned(
          left: left,
          bottom: 4,
          width: 92,
          child: PopIn(delay: delay, child: Align(alignment: Alignment.bottomCenter, child: child)),
        );
    return ExcludeSemantics(
      child: Center(
        child: SizedBox(
          width: 256,
          height: 206,
          child: Stack(clipBehavior: Clip.none, children: [
            Play(
              ms: 1050,
              builder: (_, t) => Drawing(const Size(256, 206), (c) {
                const ease = Cubic(.5, 0, .25, 1);
                _lit(c, _leftRoom);
                _lit(c, _rightRoom);
                final a = ease.transform((t * 1050 / 700).clamp(0, 1));
                final b = ease.transform(((t * 1050 - 350) / 700).clamp(0, 1));
                _outside(c, _gap, () => drawPart(c, _rightFrame, b, _line(C.window, 25)));
                drawPart(c, _leftFrame, a, _line(C.main, 25));
              }),
            ),
            spot(24, 750, ItemPic(first, maxW: 84, maxH: 92, shadow: .18, drop: 6)),
            spot(
              142,
              950,
              second != null
                  ? ItemPic(second!, maxW: 78, maxH: 84, shadow: .18, drop: 6)
                  : const Padding(
                      padding: EdgeInsets.only(bottom: 30),
                      child: Ic('chk', size: 62, color: C.plateInk, width: 3),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Draws the first [t] of a path, from 0 to 1.
void drawPart(Canvas c, String path, double t, Paint paint) {
  if (t <= 0) return;
  if (t >= 1) return c.drawPath(svgPath(path), paint);
  for (final m in svgPath(path).computeMetrics()) {
    c.drawPath(m.extractPath(0, m.length * t), paint);
  }
}

/// A door with a name plate or a letter slot. [open] is 0 when shut and 1 when wide open.
class DoorLeaf extends StatelessWidget {
  const DoorLeaf({super.key, required this.k, this.plate, this.open = 0, this.depth = 620});
  final double k, open, depth;
  final String? plate;

  @override
  Widget build(BuildContext context) {
    final em = 17 * k, w = 96 * k, p = plate;
    return LayoutBuilder(builder: (_, box) {
      final h = box.maxHeight;
      return Transform(
        alignment: Alignment.centerLeft,
        transform: Matrix4.identity()
          ..setEntry(3, 2, -1 / depth)
          ..rotateY(-77 * math.pi / 180 * open),
        child: Container(
          width: w,
          decoration: BoxDecoration(
            color: C.door,
            borderRadius: BorderRadius.vertical(top: Radius.circular(46 * k)),
          ),
          child: Stack(children: [
            if (p != null)
              Positioned(
                left: w * .09,
                right: w * .09,
                top: h * .34,
                height: em * 1.75,
                child: Container(
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: em * .2),
                  decoration: BoxDecoration(
                    color: C.plate,
                    borderRadius: BorderRadius.circular(em * .4),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MediaQuery.withNoTextScaling(
                      child: Text(p, style: ts(em, w: 700, c: C.plateInk, ls: -.02 * em, lh: 1.2)),
                    ),
                  ),
                ),
              )
            else
              Positioned(
                right: w * .1 + em * .125,
                top: h * .62 + em * 1.15,
                child: Container(
                  width: em * .5,
                  height: em * .95,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1D2949),
                    borderRadius: BorderRadius.circular(em * .25),
                  ),
                ),
              ),
            Positioned(
              right: w * .1,
              top: h * .62,
              child: Container(
                width: em * .75,
                height: em * .75,
                decoration:
                    const BoxDecoration(color: C.knob, shape: BoxShape.circle),
              ),
            ),
          ]),
        ),
      );
    });
  }
}

/// A row of doors above the log in pages. The blue one is the buyer's, the pale one is a shop.
class Street extends StatelessWidget {
  const Street({
    super.key,
    this.plate,
    this.k = .84,
    this.color,
    this.items = const ['pack', 'buds'],
    this.side = const ['hat', 'mug'],
    this.open = false,
  });

  /// The name on the door. Without one, the door has a letter slot.
  final String? plate;
  final double k;
  final Color? color;
  final List<String> items, side;

  /// Swings the door open.
  final bool open;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final z = k * (mq.size.height < 720 ? .68 : 1);
    // With the keyboard up on a short phone, the doors make room for the form.
    final tight = mq.size.height - mq.viewInsets.bottom < 480;
    Widget item(String id, double w, double h) => Pic(
          products[id]!.photos().first,
          maxW: w * z,
          maxH: h * z,
          shadow: .18,
          drop: 4,
        );
    Widget neighbour(String id, double w, double h) => Container(
          width: 92 * z,
          height: 138 * z,
          padding: EdgeInsets.only(bottom: 8 * z),
          alignment: Alignment.bottomCenter,
          decoration: BoxDecoration(
            color: context.skin.far,
            borderRadius: BorderRadius.vertical(top: Radius.circular(46 * z)),
          ),
          child: item(id, w, h),
        );
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: Duration(milliseconds: calm(context) ? 0 : 200),
        height: tight ? 56 : 212 * z,
        color: color ?? context.skin.street,
        clipBehavior: Clip.hardEdge,
        child: tight
            ? null
            : OverflowBox(
                maxHeight: 212 * z,
                maxWidth: double.infinity,
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: 1000 * z,
                  height: 212 * z,
                  child: Stack(alignment: Alignment.bottomCenter, children: [
                    if (k < 1.1) ...[
                      Positioned(right: 640 * z, bottom: 0, child: neighbour(side[0], 74, 60)),
                      Positioned(left: 640 * z, bottom: 0, child: neighbour(side[1], 64, 66)),
                    ],
                    Positioned(
                      left: 372 * z,
                      bottom: 0,
                      width: 256 * z,
                      height: 206 * z,
                      child: Stack(clipBehavior: Clip.none, children: [
                        Drawing(const Size(256, 206), width: 256 * z, (c) {
                          _lit(c, _leftRoom);
                          _lit(c, _rightRoom);
                          _outside(c, _gap, () {
                            c.drawPath(svgPath(_rightFrame), _line(C.window, 25));
                          });
                        }),
                        Positioned(
                          left: (open ? 30 : 24) * z,
                          bottom: 0,
                          width: 92 * z,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: item(items[0], 84, 104),
                          ),
                        ),
                        Positioned(
                          left: 142 * z,
                          bottom: 5 * z,
                          width: 92 * z,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: item(items[1], 80, 96),
                          ),
                        ),
                        Positioned(
                          left: 22 * z,
                          top: 29 * z,
                          bottom: 0,
                          width: 96 * z,
                          child: open
                              ? Play(
                                  ms: 900,
                                  delay: 350,
                                  curve: const Cubic(.45, 0, .2, 1),
                                  builder: (_, t) => DoorLeaf(k: z, plate: plate, open: t),
                                )
                              : DoorLeaf(k: z, plate: plate),
                        ),
                        Drawing(const Size(256, 206), width: 256 * z, (c) {
                          c.drawPath(svgPath(_leftFrame), _line(C.main, 25));
                        }),
                      ]),
                    ),
                  ]),
                ),
              ),
      ),
    );
  }
}

/// One door in a street scene, 140 by 206 on the grid.
class _Door extends StatelessWidget {
  const _Door({required this.k, required this.frame, this.child, this.leaf});
  final double k;
  final Color frame;
  final Widget? child, leaf;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 140 * k,
        height: 206 * k,
        child: Stack(clipBehavior: Clip.none, children: [
          Drawing(const Size(140, 206), width: 140 * k, (c) {
            _lit(c, _leftRoom);
          }),
          if (child != null)
            Positioned(
              left: 24 * k,
              bottom: 0,
              width: 92 * k,
              child: Align(alignment: Alignment.bottomCenter, child: child),
            ),
          if (leaf != null)
            Positioned(left: 22 * k, top: 28 * k, bottom: 0, width: 96 * k, child: leaf!),
          Drawing(const Size(140, 206), width: 140 * k, (c) {
            c.drawPath(svgPath(_leftFrame), _line(frame, 25));
          }),
        ]),
      );
}

Widget _far(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: C.far,
        borderRadius: BorderRadius.vertical(top: Radius.circular(w / 2)),
      ),
    );

/// The road, with its markings sliding past while the rider moves.
class _Road extends StatelessWidget {
  const _Road({required this.height, this.moving = false});
  final double height;
  final bool moving;

  @override
  Widget build(BuildContext context) => moving
      ? Loop(ms: 700, builder: (_, t) => _paint(t))
      : _paint(0);

  Widget _paint(double t) => SizedBox(
        height: height,
        child: CustomPaint(painter: _RoadPainter(t), size: Size.infinite),
      );
}

class _RoadPainter extends CustomPainter {
  _RoadPainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = C.road);
    final p = Paint()..color = C.dash;
    for (var x = -60 - 44 * t; x < size.width; x += 44) {
      canvas.drawRect(Rect.fromLTWH(x, size.height / 2 - 1.5, 22, 3), p);
    }
  }

  @override
  bool shouldRepaint(_RoadPainter o) => o.t != t;
}

void _miniLogo(Canvas c, double x, double y, double scale, Color a, Color b) {
  c
    ..save()
    ..translate(x, y)
    ..scale(scale)
    ..drawPath(svgPath('M17.200 86V39a16.400 16.400 0 0 1 32.800 0V86'), _line(a, 16.5))
    ..drawPath(svgPath('M50 86V39a16.400 16.400 0 0 1 32.800 0V86'), _line(b, 16.5))
    ..restore();
}

/// The packed order.
class PackedBag extends StatelessWidget {
  const PackedBag({super.key, this.width = 50});
  final double width;

  @override
  Widget build(BuildContext context) => PopIn(
        ms: 450,
        delay: 100,
        origin: Alignment.bottomCenter,
        child: Drawing(const Size(56, 64), width: width, (c) {
          c.drawPath(
            svgPath('M19 20v-6a9 9 0 0 1 18 0v6'),
            _line(const Color(0xFFA98B5B), 3),
          );
          c.drawPath(svgPath('M5 18h46l3 46H2z'), Paint()..color = const Color(0xFFF0E0C0));
          c.drawPath(svgPath('M43 18h8l3 46h-8z'), Paint()..color = const Color(0xFFDCC697));
          _miniLogo(c, 11.5, 27, .26, C.main, const Color(0xFF27324E));
        }),
      );
}

/// The rider on a motorbike, with turning wheels.
class Rider extends StatelessWidget {
  const Rider({super.key});

  @override
  Widget build(BuildContext context) => Loop(
        ms: 4000,
        builder: (_, t) => Drawing(const Size(118, 104), (c) {
          final wheel = t * 5 % 1 * 2 * math.pi;
          final bob = -1.6 * (1 - math.cos(t * 4 * 2 * math.pi)) / 2;
          _draw(c, wheel, bob);
        }),
      );

  static const _tyre = Color(0xFF566487), _metal = Color(0xFF8593B8);

  static void _draw(Canvas c, double wheel, double bob) {
    // The headlamp is on.
    final beam = svgPath('M92 47L190 58v36L92 53z');
    c.drawPath(
      beam,
      Paint()
        ..shader = const LinearGradient(colors: [Color(0x6BF7DFA6), Color(0x00F7DFA6)])
            .createShader(beam.getBounds()),
    );
    for (final x in const [25.0, 97.0]) {
      c.save();
      c.translate(x, 86);
      c.rotate(wheel);
      c.drawCircle(Offset.zero, 14, Paint()..color = const Color(0xFF141B2E));
      c.drawCircle(Offset.zero, 14, _line(_tyre, 6));
      c.drawPath(svgPath('M0 -9v18M-9 0h18'), _line(_metal, 2, round: true));
      c.restore();
    }
    c.save();
    c.translate(0, bob);
    void s(String d, Color color, double w) => c.drawPath(svgPath(d), _line(color, w, round: true));
    void f(String d, Color color) => c.drawPath(svgPath(d), Paint()..color = color);
    s('M97 86L85 50', _metal, 5);
    s('M25 86l17-13h22l14-16', _metal, 5);
    s('M44 80h24', _tyre, 9);
    f('M58 61c4-9 22-11 28-4l3 8c-8 1-14 8-22 9H46l-6-9z', const Color(0xFF7D9BFF));
    s('M34 62h26', _tyre, 8);
    s('M85 50l-8-3', _tyre, 5);
    c.drawCircle(const Offset(90, 50), 4.5, Paint()..color = const Color(0xFFF7DFA6));
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(3, 24, 35, 36), const Radius.circular(5)),
      Paint()..color = C.main,
    );
    s('M3 33h35', const Color(0xFF2745B4), 2.5);
    _miniLogo(c, 10.5, 36, .2, const Color(0xFFE6ECFF), const Color(0xFFE6ECFF));
    s('M51 60l15 6-3 15h7', const Color(0xFF3D4A70), 8);
    s('M50 57l6-24', const Color(0xFFCF9A42), 17);
    s('M58 35l8 13 11 0', const Color(0xFFB98431), 7);
    c.drawCircle(const Offset(78, 48), 3.6, Paint()..color = const Color(0xFF8A5636));
    head(c);
    c.restore();
  }

  static void head(Canvas c, {double neck = 6}) {
    c.drawPath(svgPath('M62 21c0 5-3 7-7 7'), _line(const Color(0xFF8A5636), neck, round: true));
    c.drawPath(
      svgPath('M49 19a11.500 11.500 0 0 1 23-1l-1 5H56c-4 0-7-1-7-4z'),
      Paint()..color = const Color(0xFFD8E0F4),
    );
    c.drawPath(svgPath('M62 15h9.500l.500 5.500h-9z'), Paint()..color = const Color(0xFF2745B4));
  }
}

/// The rider's face, for chats.
class RiderFace extends StatelessWidget {
  const RiderFace({super.key, required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: Drawing(const Size(44, 40), width: width, (c) {
          c.translate(-38, -4);
          c.drawPath(
            svgPath('M50 57l6-24'),
            _line(const Color(0xFFCF9A42), 20, round: true),
          );
          Rider.head(c, neck: 7);
        }),
      );
}

/// The background colour of an order's street, also used behind the status bar.
Color tripColor(Order o) => o.cancelled
    ? C.field
    : o.stage == 3
        ? C.sage
        : o.late
            ? C.sand
            : o.delivery
                ? C.dusk
                : C.sky;

/// The shop's door on the left, the buyer's on the right, and the order somewhere between them.
class Trip extends StatelessWidget {
  const Trip(this.order, {super.key, this.compact = false, this.justArrived = false});
  final Order order;
  final bool compact;

  /// The rider leaves first, then the door opens.
  final bool justArrived;

  @override
  Widget build(BuildContext context) {
    final o = order, st = o.cancelled ? 0 : o.stage, home = o.done;
    final narrow = MediaQuery.sizeOf(context).width <= 350;
    final k = compact ? .56 : narrow ? .62 : .74;
    final road = compact ? 20.0 : 26.0;
    final riding = st == 2 && o.delivery;
    Widget thing(double h, double w) => ItemPic(
          o.items.first,
          maxW: compact ? math.min(42, w) : w,
          maxH: compact ? math.min(50, h) : h,
          shadow: .2,
          drop: 3,
        );
    final contact = context.store.contactOf(o);
    final plate = plateName(contact.name);

    return ExcludeSemantics(
      child: Container(
        height: compact ? 150 : 236,
        decoration: BoxDecoration(color: tripColor(o)),
        clipBehavior: Clip.hardEdge,
        child: LayoutBuilder(builder: (_, box) {
          final mid = box.maxWidth / 2;
          return Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: mid - (compact ? 56 : 66),
              bottom: road,
              child: compact ? _far(50, 66) : _far(62, 84),
            ),
            Positioned(
              left: mid + 4,
              bottom: road,
              child: compact ? _far(50, 66) : _far(62, 84),
            ),
            Positioned(
              left: 20,
              bottom: road,
              child: _Door(
                k: k,
                frame: C.window,
                child: st == 0
                    ? thing(66, 58)
                    : st == 1 || st == 2 && !o.delivery
                        ? PackedBag(width: compact ? 38 : 50)
                        : null,
              ),
            ),
            Positioned(
              right: 20,
              bottom: road,
              child: _Door(
                k: k,
                frame: C.main,
                leaf: home
                    ? Play(
                        ms: 900,
                        delay: justArrived ? 950 : 350,
                        curve: const Cubic(.45, 0, .2, 1),
                        builder: (_, t) => DoorLeaf(k: k, plate: plate, open: t, depth: 420),
                      )
                    : DoorLeaf(k: k, plate: plate),
                child: home
                    ? Padding(padding: EdgeInsets.only(left: 16 * k), child: thing(62, 46))
                    : null,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _Road(height: road, moving: riding),
            ),
            if (riding)
              Positioned(
                left: mid - 59,
                bottom: compact ? 10 : 14,
                child: Play(
                  ms: 1500,
                  curve: const Cubic(.2, .7, .25, 1),
                  builder: (_, t) => Transform.translate(
                    offset: Offset((compact ? -90 : -105) * (1 - t), 0),
                    child: Transform.scale(
                      scale: compact ? (narrow ? .7 : .86) : narrow ? .8 : 1,
                      alignment: Alignment.bottomCenter,
                      child: const Rider(),
                    ),
                  ),
                ),
              ),
            if (home && justArrived && !compact)
              Positioned(
                left: mid - 59,
                bottom: 14,
                child: Play(
                  ms: 1050,
                  curve: const Cubic(.5, 0, .8, .5),
                  builder: (_, t) => t >= 1
                      ? const SizedBox()
                      : Transform.translate(offset: Offset(300 * t, 0), child: const Rider()),
                ),
              ),
          ]);
        }),
      ),
    );
  }
}

/// The buyer's own front door, with their name on it.
class MyDoor extends StatelessWidget {
  const MyDoor(this.name, {super.key, this.k = .7});
  final String name;
  final double k;

  @override
  Widget build(BuildContext context) =>
      _Door(k: k, frame: C.main, leaf: DoorLeaf(k: k, plate: plateName(name)));
}

/// The band behind [MyDoor] on the account and edit profile pages.
class MyStreet extends StatelessWidget {
  const MyStreet({super.key, required this.name, this.centred = false, this.text});
  final String name;
  final bool centred;
  final Widget? text;

  @override
  Widget build(BuildContext context) => Container(
        constraints: BoxConstraints(minHeight: centred ? 200 : 186),
        // The evening gets darker towards the road.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [C.page, C.dusk],
          ),
        ),
        child: Stack(alignment: centred ? Alignment.bottomCenter : Alignment.topLeft, children: [
          const Positioned(left: 0, right: 0, bottom: 0, child: _Road(height: 26)),
          if (centred)
            Padding(
              padding: const EdgeInsets.only(bottom: 26, top: 9),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 28,
                children: [_far(62, 84), MyDoor(name, k: .8), _far(62, 84)],
              ),
            )
          else ...[
            Positioned(right: 26, bottom: 26, child: ExcludeSemantics(child: MyDoor(name))),
            Padding(padding: const EdgeInsets.fromLTRB(20, 14, 142, 34), child: text),
          ],
        ]),
      );
}
