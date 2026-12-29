import 'package:flutter/widgets.dart';

import '../logic/server.dart';
import '../nav.dart';
import '../theme.dart';
import 'cards.dart';
import 'common.dart';
import 'doors.dart';
import 'motion.dart';

/// Nobody answered. [onTry] asks again, and is false if there's still nobody.
class Unreachable extends StatefulWidget {
  const Unreachable({super.key, required this.onTry});
  final Future<bool> Function() onTry;
  @override
  State<Unreachable> createState() => _UnreachableState();
}

class _UnreachableState extends State<Unreachable> {
  bool _busy = false;

  Future<void> _try() async {
    setState(() => _busy = true);
    await widget.onTry();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final (title, text) = context.store.api.why ?? ('This didn’t load', 'Check your internet, then try again.');
    return Empty(
      art: const EmptyDoors(crossed: true),
      title: title,
      text: text,
      buttons: [Btn('Try again', busy: _busy, onTap: _try)],
    );
  }
}

/// Stands in for a page whose things haven't arrived yet, and for one this phone hasn't heard of, such as an order
/// opened from an alert.
class Fetching extends StatefulWidget {
  const Fetching(this.title, {super.key, this.tab = false, this.mine = false, this.then});
  final String title;

  /// One of the tabs, with the larger title. What it needs is always there once the server has answered.
  final bool tab;

  /// Waits for what they have as a buyer, on whichever side they are.
  final bool mine;

  /// The page itself, once what it shows has arrived.
  final Widget? Function()? then;
  @override
  State<Fetching> createState() => _FetchingState();
}

class _FetchingState extends State<Fetching> {
  /// Null until the server has answered, or hasn't.
  bool? _got;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  Future<bool> _ask() async {
    final store = context.store, got = await (widget.then != null ? store.pullFront() : widget.mine ? store.pullMine() : store.pullMe());
    if (mounted) setState(() => _got = got);
    return got;
  }

  @override
  Widget build(BuildContext context) => widget.then?.call() ?? Pg(
        top: widget.tab ? TabBarTitle(widget.title) : Bar(widget.title),
        body: switch (_got) {
          null => const Center(child: Spinner()),
          true when !widget.tab => Scroll([
              Empty(
                title: 'This has moved on',
                buttons: [Btn('Go back', onTap: context.nav.back)],
              ),
            ]),
          _ => Scroll([Unreachable(onTry: _ask)]),
        },
      );
}

/// Grey shapes that shimmer where the shops will be.
class Bones extends StatelessWidget {
  const Bones({super.key});

  @override
  Widget build(BuildContext context) {
    final skin = context.skin;
    return Semantics(
      label: 'Loading',
      child: Loop(
        ms: 1600,
        still: .1,
        builder: (context, t) {
          Widget bone(double? w, double h, double r) => Container(
                width: w,
                height: h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(r),
                  gradient: LinearGradient(
                    begin: Alignment(-3 + 4 * t, -.2),
                    end: Alignment(-1 + 4 * t, .2),
                    colors: [skin.panel, skin.line, skin.panel],
                  ),
                ),
              );
          return Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: bone(null, 186, 24)),
              const SizedBox(height: 26),
              Grid2([
                for (var i = 0; i < 4; i++)
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    bone(null, 178, 20),
                    const SizedBox(height: 12),
                    bone(72, 18, 9),
                    const SizedBox(height: 9),
                    bone(130, 14, 7),
                  ]),
              ]),
            ]),
          );
        },
      ),
    );
  }
}
