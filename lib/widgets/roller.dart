import 'dart:async';

import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Things that roll past by themselves, one at a time, until somebody touches them.
///
/// The list can change while it's on screen: the one in the middle and its neighbours stay, and the
/// others are swapped out of sight.
mixin Rolling<W extends StatefulWidget, T> on State<W> {
  /// What there is now, from the widget.
  List<T> get things;
  String idOf(T thing);

  /// How much of the width each one gets.
  double get share;

  /// How long one stays in the middle, and how long it stays after someone has touched it.
  Duration get stay => const Duration(milliseconds: 3200);
  static const _rest = Duration(seconds: 7);

  late List<T> _list = things;

  /// Which of [_list] is at page 0.
  int _first = 0;

  int get count => _list.length;

  /// With three or more it goes round and round, so there's always one on each side.
  bool get round => count > 2;
  late int at = round ? count * 400 : 0;
  late final pages = PageController(initialPage: at, viewportFraction: share);
  T thing(int page) => _list[(page - _first) % count];

  /// Which one is in the middle, from 0.
  int get place => (at - _first) % count;

  Timer? _next;
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _wait(stay);
  }

  @override
  void didUpdateWidget(W oldWidget) {
    super.didUpdateWidget(oldWidget);
    final now = {for (final t in things) idOf(t): t};
    final here = [for (final t in _list) idOf(t)];
    if (here.length == now.length && here.every(now.containsKey)) {
      // The same ones, perhaps with a new price. They keep their order until some of them change.
      _list = [for (final id in here) now[id] as T];
      return;
    }
    final wasRound = round;
    final keep = {
      for (final p in wasRound ? [at - 1, at, at + 1] : [at])
        if (now.containsKey(idOf(thing(p)))) idOf(thing(p)),
    };
    final middle = keep.contains(idOf(thing(at))) ? [...keep].indexOf(idOf(thing(at))) : 0;
    _list = [
      for (final id in keep) now[id] as T,
      for (final t in things)
        if (!keep.contains(idOf(t))) t,
    ];
    if (round && wasRound) {
      _first = at - middle;
    } else {
      // It has started or stopped going round, so it begins again.
      _first = 0;
      at = round ? count * 400 : 0;
      final to = at;
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted && pages.hasClients ? pages.jumpToPage(to) : null);
      _wait(stay);
    }
  }

  void _wait(Duration time) {
    _next?.cancel();
    if (count > 1) _next = Timer(time, _roll);
  }

  void _roll() {
    if (!mounted) return;
    _wait(stay);
    // It stands still when another page is in front, and for people who want less movement or use a screen reader.
    if (_held || calm(context) || MediaQuery.accessibleNavigationOf(context)) return;
    if (!TickerMode.valuesOf(context).enabled || !pages.hasClients || pages.position.isScrollingNotifier.value) return;
    pages.animateToPage(
      round ? at + 1 : (at + 1) % count,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOutCubic,
    );
  }

  void _hold(bool on) {
    _held = on;
    on ? _next?.cancel() : _wait(_rest);
  }

  void show(int page) => calm(context)
      ? pages.jumpToPage(page)
      : pages.animateToPage(page, duration: const Duration(milliseconds: 420), curve: slideCurve);

  @override
  void dispose() {
    _next?.cancel();
    pages.dispose();
    super.dispose();
  }

  Widget roller(Widget Function(BuildContext context, int page) each) => Listener(
    onPointerDown: (_) => _hold(true),
    onPointerUp: (_) => _hold(false),
    onPointerCancel: (_) => _hold(false),
    child: PageView.builder(
      controller: pages,
      clipBehavior: Clip.none,
      itemCount: round ? null : count,
      onPageChanged: (i) => setState(() => at = i),
      itemBuilder: each,
    ),
  );
}
