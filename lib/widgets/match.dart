import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'cards.dart';
import 'common.dart';
import 'icons.dart';

Color matchColor(int score) => score >= 75 ? C.green : score >= 50 ? C.amber : C.red;
String matchWords(int score) => score >= 75
    ? 'It matches the listing'
    : score >= 50
        ? 'It partly matches the listing'
        : 'It may be the wrong item';

/// A circle that fills up.
class Ring extends CustomPainter {
  const Ring(this.t, this.color, this.back, {this.wide = 7});
  final double t, wide;
  final Color color, back;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(wide / 2 + .5);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = wide
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, 2 * pi, false, p..color = back);
    if (t > 0) canvas.drawArc(r, -pi / 2, 2 * pi * t.clamp(0, 1), false, p..color = color);
  }

  @override
  bool shouldRepaint(Ring o) => o.t != t || o.color != color;
}

/// The score in its circle. It counts up the first time it's seen.
class ScoreRing extends StatelessWidget {
  const ScoreRing(this.score, {super.key, this.size = 58, this.grow = false});
  final int score;
  final double size;
  final bool grow;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
        tween: Tween<double>(begin: grow && !calm(context) ? 0 : score / 100, end: score / 100),
        duration: Duration(milliseconds: grow && !calm(context) ? 1100 : 0),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: Ring(t, matchColor(score), context.skin.line, wide: size / 13),
            child: Center(child: tx('${(t * 100).round()}%', size * .28, 750, null, -size * .008)),
          ),
        ),
      );
}

/// The score, what it means, and what to look at.
class MatchLine extends StatelessWidget {
  const MatchLine(this.score, this.notes, {super.key});
  final int? score;
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    final s = score;
    if (s == null) return const SizedBox();
    return Row(spacing: 13, children: [
      ScoreRing(s),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          tx(matchWords(s), 16, 650, null, 0, 1.3),
          for (final n in notes) small(n),
        ]),
      ),
    ]);
  }
}

/// While the recording is compared with the listing: the two side by side, and a light that goes over them both.
class Comparing extends StatefulWidget {
  const Comparing(this.photo, this.frames, {super.key});
  final String photo;

  /// Pictures from the recording, as the phone made them.
  final List<String> frames;
  @override
  State<Comparing> createState() => _ComparingState();
}

class _ComparingState extends State<Comparing> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final List<Uint8List> _pics = [for (final f in widget.frames) ?_open(f)];

  static Uint8List? _open(String f) {
    try {
      return base64Decode(f);
    } on FormatException {
      return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    calm(context) ? _c.value = .5 : _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final w = min(158.0, (box.maxWidth - 14) / 2), h = w * 1.28;
        Widget none() => ColoredBox(color: context.skin.panel, child: const Center(child: Ic('cam', size: 34, color: C.mute)));
        return SizedBox(
          width: 2 * w + 14,
          height: h,
          child: Stack(children: [
            Positioned(left: 0, top: 0, child: Thumb(widget.photo, w: w, h: h)),
            Positioned(
              right: 0,
              top: 0,
              width: w,
              height: h,
              child: ClipRRect(
                borderRadius: rounded(18),
                child: _pics.isEmpty
                    ? none()
                    : AnimatedBuilder(
                        animation: _c,
                        builder: (context, _) => Image.memory(
                          _pics[(_c.lastElapsedDuration?.inMilliseconds ?? 0) ~/ 900 % _pics.length],
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => none(),
                        ),
                      ),
              ),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => CustomPaint(painter: _Light(Curves.easeInOut.transform(_c.value), context.skin.main)),
              ),
            ),
          ]),
        );
      });
}

/// A bright line with a glow behind it, somewhere between the top and the bottom.
class _Light extends CustomPainter {
  const _Light(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final y = 6 + (size.height - 12) * t, glow = Rect.fromLTWH(0, y - 26, size.width, 52).intersect(Offset.zero & size);
    canvas
      ..drawRect(
        glow,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0), color.withValues(alpha: .3), color.withValues(alpha: 0)],
          ).createShader(Rect.fromLTWH(0, y - 26, size.width, 52)),
      )
      ..drawRRect(RRect.fromRectXY(Rect.fromLTWH(0, y - 1.5, size.width, 3), 2, 2), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Light o) => o.t != t;
}
