import 'package:flutter/widgets.dart';

import '../theme.dart';

typedef MotionBuilder = Widget Function(BuildContext context, double t);

/// Plays once from 0 to 1. Shows the end straight away when less movement is asked for.
class Play extends StatefulWidget {
  const Play({
    super.key,
    required this.ms,
    this.delay = 0,
    this.curve = Curves.linear,
    this.onDone,
    required this.builder,
  });
  final int ms, delay;
  final Curve curve;
  final VoidCallback? onDone;
  final MotionBuilder builder;

  @override
  State<Play> createState() => _PlayState();
}

class _PlayState extends State<Play> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.ms + widget.delay),
  );
  late final _t = CurvedAnimation(
    parent: _c,
    curve: Interval(widget.delay / (widget.ms + widget.delay), 1, curve: widget.curve),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (calm(context)) {
      _c.value = 1;
      if (widget.onDone != null) WidgetsBinding.instance.addPostFrameCallback((_) => _done());
    } else {
      _c.forward().whenComplete(_done);
    }
  }

  void _done() => mounted ? widget.onDone?.call() : null;

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AnimatedBuilder(animation: _t, builder: (c, _) => widget.builder(c, _t.value));
}

/// Repeats from 0 to 1 for as long as it is on screen. Stands still when less movement is asked for.
class Loop extends StatefulWidget {
  const Loop({super.key, required this.ms, this.still = 0, required this.builder});
  final int ms;

  /// The moment to show when standing still.
  final double still;
  final MotionBuilder builder;

  @override
  State<Loop> createState() => _LoopState();
}

class _LoopState extends State<Loop> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.ms),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (calm(context)) {
      _c.stop();
      _c.value = widget.still;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AnimatedBuilder(animation: _c, builder: (c, _) => widget.builder(c, _c.value));
}

/// Grows into place from a little below.
class PopIn extends StatelessWidget {
  const PopIn({
    super.key,
    this.ms = 500,
    this.delay = 0,
    this.from = .6,
    this.rise = 10,
    this.curve = popCurve,
    this.origin = Alignment.center,
    required this.child,
  });
  final int ms, delay;
  final double from, rise;
  final Curve curve;
  final Alignment origin;
  final Widget child;

  @override
  Widget build(BuildContext context) => Play(
    ms: ms,
    delay: delay,
    curve: curve,
    builder: (_, t) => Opacity(
      opacity: t.clamp(0, 1),
      child: Transform.translate(
        offset: Offset(0, rise * (1 - t)),
        child: Transform.scale(scale: from + (1 - from) * t, alignment: origin, child: child),
      ),
    ),
  );
}
