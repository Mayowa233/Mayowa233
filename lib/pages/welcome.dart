import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../data/models.dart' show Side, Who;
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pic.dart';

/// The first thing people see, every time they open the app. The logo draws itself, its arches grow into two shop doors,
/// products drop in, and then they keep changing. Times and sizes are from the design,
/// drawn on a 390-wide board.
class WelcomePage extends StatefulWidget {
  const WelcomePage({
    super.key,
    required this.onStart,
    required this.onWork,
    this.back = false,
    this.who,
  });
  final VoidCallback onStart;

  /// They sell, or they deliver.
  final ValueChanged<Side> onWork;

  /// They've been here before, so the logo is already there and the button comes sooner.
  final bool back;

  /// Who is logged in, if anyone.
  final Who? who;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> with SingleTickerProviderStateMixin {
  /// Seconds since the start.
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker(
    (d) => _time.value = WelcomeScene.wrap((widget.back ? _drawn : 0) + d.inMicroseconds / 1e6),
  );

  /// The logo has just been drawn.
  static const _drawn = 1.36;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (calm(context)) {
      _ticker.stop();
      _time.value = WelcomeScene.rest;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
    for (final i in WelcomeScene.items) {
      precacheImage(AssetImage('assets/img/${i.photo}.webp'), context);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  Widget _rise(double start, double length, double from, Widget child, {bool fade = true}) =>
      ValueListenableBuilder(
        valueListenable: _time,
        child: child,
        builder: (_, t, child) => Opacity(
          opacity: fade ? WelcomeScene.part(t, start, start + length * .55) : 1,
          child: Transform.translate(
            offset: Offset(
              0,
              from * (1 - WelcomeScene.out.transform(WelcomeScene.part(t, start, start + length))),
            ),
            child: child,
          ),
        ),
      );

  Widget _word(String s, double delay, double size) =>
      ClipRect(child: _rise(delay, .7, 50, tx(s, size, 700, null, -1.3 * size / 40, 1.15), fade: false));

  @override
  Widget build(BuildContext context) {
    final who = widget.who, name = who?.name.split(' ').first;
    // Someone at work gets there with the big button. Signing in to work is small, because most people come to buy.
    final ways = [
      if (who?.shop ?? false) ('My shop', () => widget.onWork(Side.shop)),
      if (who?.biker != null) ('My deliveries', () => widget.onWork(Side.ride)),
      (who == null ? 'Get started' : who.shop || who.biker != null ? 'Go shopping' : 'Continue', widget.onStart),
    ];
    final signIns = [
      if (!(who?.shop ?? false)) ('Sign in as a seller', () => widget.onWork(Side.shop)),
      if (who?.biker == null) ('Sign in as a biker', () => widget.onWork(Side.ride)),
    ];
    return ColoredBox(
        color: C.page,
        child: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final scaler = MediaQuery.textScalerOf(context).scale(16) / 16;
            final s = math.min(box.maxWidth / 390, (box.maxHeight - (ways.length > 1 ? 312 : 250) * scaler) / 530).clamp(.3, 1.4);
            final title = math.min(40.0, (box.maxWidth - 48) / 8.6 / scaler);
            return SingleChildScrollView(
              primary: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    SizedBox(
                      height: 530 * s,
                      child: ExcludeSemantics(
                        child: Center(
                          child: ValueListenableBuilder(
                            valueListenable: _time,
                            builder: (_, t, _) => WelcomeScene(t, scale: s),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        MergeSemantics(
                          child: Semantics(
                            header: true,
                            child: name == null
                                ? Wrap(children: [
                                    _word('Malete ', 2.5, title),
                                    _word('Marketplace', 2.58, title),
                                  ])
                                : FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: _word('Welcome, $name', 2.5, title),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        _rise(
                          2.74,
                          .65,
                          16,
                          tx('Shops, sellers and hot food from around Malete.', 17.5, 400,
                              C.soft),
                        ),
                      ]),
                    ),
                    const Spacer(),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _rise(
                        2.84,
                        .65,
                        22,
                        Btn(ways.first.$1, size: 18, onTap: ways.first.$2),
                      ),
                    ),
                    if (ways.length > 1) ...[
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: _rise(
                          2.9,
                          .6,
                          18,
                          Two([
                            for (final (text, onTap) in ways.skip(1))
                              Btn(text, style: BtnStyle.soft, size: 15, height: 52, pad: 6, onTap: onTap),
                          ]),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    _rise(
                      2.96,
                      .6,
                      14,
                      Wrap(alignment: WrapAlignment.center, children: [
                        for (final (text, onTap) in signIns)
                          Lk(text, size: 14.5, pad: 14, onTap: onTap),
                      ]),
                    ),
                    const SizedBox(height: 8),
                  ]),
                ),
              ),
            );
          }),
        ),
      );
  }
}

typedef _Item = ({String id, String photo, double x, double w, double base});
typedef _Pose = ({double opacity, double dy, double sx, double sy, double turn, double shade});

/// One moment of the animation, [t] seconds in.
class WelcomeScene extends StatelessWidget {
  const WelcomeScene(this.t, {super.key, this.scale = 1});
  final double t, scale;

  /// Everything has settled and the first two products are in the doors.
  static const rest = 5.6;
  static const _end = 10.8;

  /// After the first time through, only the products keep changing.
  static double wrap(double t) => t < _end ? t : rest + (t - rest) % (_end - rest);

  static const items = <_Item>[
    (id: 'pack', photo: 'backpack', x: 44, w: 150, base: 516),
    (id: 'mug', photo: 'mug', x: 228, w: 98, base: 514),
    (id: 'hat', photo: 'hat', x: 200, w: 146, base: 146),
    (id: 'bag', photo: 'shoulderbag', x: 50, w: 138, base: 515),
    (id: 'sun', photo: 'sunglasses', x: 222, w: 98, base: 513),
  ];

  static const out = Cubic(.16, 1, .3, 1);
  static const _grow = Cubic(.7, 0, .12, 1);
  static const _swapA = 5.7, _swapB = 8.7;

  static double part(double t, double a, double b) => ((t - a) / (b - a)).clamp(0, 1);
  static double _mix(double a, double b, double k) => a + (b - a) * k;

  /// A wobble that dies down.
  static double _ring(double u, double size, double fade, double speed) =>
      u < 0 ? 0 : size * math.exp(-fade * u) * math.sin(speed * u);

  static const _Pose _hidden = (opacity: 0, dy: 0, sx: 1, sy: 1, turn: 0, shade: 0);

  /// Falls, lands and settles.
  _Pose _drop(double a, double b, double height, double squash) {
    final p = part(t, a, b);
    if (p <= 0) return _hidden;
    final q = _ring(t - b, squash, 8, 23);
    return (
      opacity: 1,
      dy: -height * (1 - math.pow(p, 2.1)),
      sx: 1 + q * .7,
      sy: 1 - q,
      turn: 0,
      shade: math.pow(p, 5).toDouble(),
    );
  }

  /// Steps back into the shop while the next one steps out.
  _Pose _swap(double inAt, double outAt) {
    final i = part(t, inAt, inAt + .62), o = part(t, outAt, outAt + .3), oo = o * o;
    final q = i >= .35 ? _ring(t - inAt - .22, .022, 7, 19) : 0;
    final s = (i < 1 ? _mix(.62, 1, out.transform(i)) : 1) * _mix(1, .62, oo);
    final op = (i * 4).clamp(0.0, 1.0) * (1 - o * 1.15).clamp(0.0, 1.0);
    return (
      opacity: op,
      dy: _mix(-16, 0, out.transform(i)) - 16 * oo,
      sx: s * (1 + q * .6),
      sy: s * (1 - q),
      turn: 0,
      shade: op,
    );
  }

  _Pose _pose(String id) {
    final first = t < _swapA - .1, back = t >= _swapB - .1;
    return switch (id) {
      'pack' => first
          ? _drop(2.12, 2.5, 560, .075)
          : back
              ? _swap(_swapB + .25, 99)
              : _swap(0, _swapA),
      'mug' => first
          ? _drop(2.28, 2.62, 540, .06)
          : back
              ? _swap(_swapB + .39, 99)
              : _swap(0, _swapA + .14),
      'bag' => first ? _hidden : _swap(_swapA + .25, _swapB),
      'sun' => first ? _hidden : _swap(_swapA + .39, _swapB + .14),
      _ => _hat(),
    };
  }

  _Pose _hat() {
    final p = part(t, 2.42, 2.86), u = t - 2.86;
    return (
      opacity: p > 0 ? 1 : 0,
      dy: -190 * (1 - math.pow(p, 1.8)) + _ring(u, -5, 7, 15),
      sx: 1,
      sy: 1 - _ring(u, .05, 9, 22),
      turn: -4 +
          (1 - p) * -13 +
          _ring(u, 5, 4.2, 13) +
          _ring(t - _swapA - .3, 2.2, 4, 13) +
          _ring(t - _swapB - .3, 2.2, 4, 13),
      shade: 0,
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 390 * scale,
        height: 530 * scale,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(child: CustomPaint(painter: _ArchPainter(t, scale))),
          for (final i in items) ..._place(i, _pose(i.id)),
        ]),
      );

  List<Widget> _place(_Item i, _Pose p) {
    if (p.opacity <= 0) return const [];
    return [
      if (p.shade > 0)
        Positioned(
          left: (i.x + i.w * .08) * scale,
          top: (i.base - 8) * scale,
          child: Transform.scale(
            scaleX: _mix(.5, 1, p.shade),
            child: CustomPaint(
              size: Size(i.w * .84, 9) * scale,
              painter: _Shade(p.shade.clamp(0, 1)),
            ),
          ),
        ),
      Positioned(
        left: i.x * scale,
        width: i.w * scale,
        bottom: (530 - i.base) * scale,
        child: Opacity(
          opacity: p.opacity.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, p.dy * scale),
            child: Transform.rotate(
              angle: p.turn * math.pi / 180,
              alignment: Alignment.bottomCenter,
              child: Transform.scale(
                scaleX: p.sx,
                scaleY: p.sy,
                alignment: Alignment.bottomCenter,
                child: Pic(i.photo, maxW: i.w * scale),
              ),
            ),
          ),
        ),
      ),
    ];
  }
}

class _Shade extends CustomPainter {
  const _Shade(this.strength);

  /// Fades the paint itself. Android can't fade a blurred shape from outside.
  final double strength;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawOval(
        Offset.zero & size,
        Paint()
          ..color = const Color(0xFF3A1D08).withValues(alpha: .42 * strength)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
  @override
  bool shouldRepaint(_Shade o) => o.strength != strength;
}

/// The two arches: x, width, thickness, top, bottom and the gap between them.
class _ArchPainter extends CustomPainter {
  _ArchPainter(this.t, this.scale);
  final double t, scale;

  static const _logo = [120.0, 90.0, 30.0, 330.0, 461.0, 4.7];
  static const _door = [24.0, 190.0, 38.0, 118.0, 512.0, 6.0];
  static const _draw = Cubic(.5, 0, .25, 1);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(scale);
    final k = WelcomeScene._grow.transform(WelcomeScene.part(t, 1.5, 2.38));
    var [x, w, th, top, bottom, gap] = [
      for (var i = 0; i < 6; i++) WelcomeScene._mix(_logo[i], _door[i], k),
    ];
    // Crouches a little before it grows.
    final crouch = math.sin(math.pi * WelcomeScene.part(t, 1.36, 1.62)) * .035;
    if (crouch > 0) {
      final c = 1 - crouch;
      x = 195 + (x - 195) * c;
      top = 395 + (top - 395) * c;
      bottom = 395 + (bottom - 395) * c;
      w *= c;
      th *= c;
    }
    final cy = top + w / 2, r = (w - th) / 2, x1 = x + th / 2, x2 = x1 + w - th;
    Path frame(double at) => Path()
      ..moveTo(at, bottom)
      ..lineTo(at, cy)
      ..arcToPoint(Offset(at + 2 * r, cy), radius: Radius.circular(r))
      ..lineTo(at + 2 * r, bottom);
    final ri = w / 2 - th + .5;
    Path inside(double at) => Path()
      ..moveTo(at + th / 2 - .5, cy)
      ..arcToPoint(Offset(at + th / 2 - .5 + 2 * ri, cy), radius: Radius.circular(ri))
      ..lineTo(at + th / 2 - .5 + 2 * ri, bottom)
      ..lineTo(at + th / 2 - .5, bottom)
      ..close();
    final front = Path()
      ..moveTo(x - gap, bottom + 30)
      ..lineTo(x - gap, cy)
      ..arcToPoint(Offset(x + w + gap, cy), radius: Radius.circular(w / 2 + gap))
      ..lineTo(x + w + gap, bottom + 30)
      ..close();

    // The lamps come on once the doors are up.
    Paint light(Path p) => Paint()
      ..shader = room.createShader(p.getBounds())
      ..color = C.on.withValues(alpha: WelcomeScene.part(t, 1.8, 2.28));
    void line(Path p, double amount, Color color) {
      if (amount <= 0) return;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = th;
      for (final m in p.computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * amount), paint);
      }
    }

    canvas.drawPath(inside(x1), light(inside(x1)));
    canvas.save();
    canvas.clipPath(Path.combine(
      PathOperation.difference,
      Path()..addRect(const Rect.fromLTWH(-50, -50, 900, 1000)),
      front,
    ));
    canvas.drawPath(inside(x2), light(inside(x2)));
    final second = t < .66
        ? 0.0
        : WelcomeScene._mix(.36, 1, _draw.transform(WelcomeScene.part(t, .66, 1.36)));
    line(frame(x2), second, C.window);
    canvas.restore();
    line(frame(x1), _draw.transform(WelcomeScene.part(t, .15, .95)), C.main);
  }

  @override
  bool shouldRepaint(_ArchPainter o) => o.t != t || o.scale != scale;
}
