import 'package:flutter/widgets.dart';

import '../theme.dart';

/// A flat surface a little lighter than the page: chips, small buttons, search boxes and trays.
class Board extends StatelessWidget {
  const Board({super.key, required this.child, this.r = 14, this.color});
  final Widget child;
  final double r;
  final Color? color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(color: color ?? context.skin.wash, borderRadius: rounded(r)),
        child: child,
      );
}

/// Places side by side. The one you're at has its own board, which slides across.
class Places extends StatelessWidget {
  const Places({super.key, required this.at, required this.children, this.pad = 4});
  final int at;
  final List<Widget> children;
  final double pad;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.all(pad),
        child: Stack(children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: Duration(milliseconds: calm(context) ? 0 : 380),
              curve: slideCurve,
              alignment: Alignment(-1 + 2 * at / (children.length - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / children.length,
                heightFactor: 1,
                child: Board(
                  r: 11,
                  color: context.skin.raised,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          Row(children: [for (final c in children) Expanded(child: c)]),
        ]),
      );
}
