import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../nav.dart';
import '../logic/cart.dart';
import '../theme.dart';
import 'icons.dart';
import 'motion.dart';

/// Text in the app's font.
Text tx(
  String s, [
  double size = 16,
  int w = 400,
  Color? c,
  double ls = 0,
  double? lh,
  TextAlign? align,
  int? max,
]) => Text(
  s,
  style: ts(size, w: w, c: c, ls: ls, lh: lh),
  textAlign: align,
  maxLines: max,
  overflow: max == null ? null : TextOverflow.ellipsis,
);

/// Grey text for less important details.
Text small(
  String s, {
  double size = 14.5,
  Color c = C.mute,
  int w = 400,
  int? max,
  TextAlign? align,
}) => tx(s, size, w, c, 0, 1.35, align, max);

/// A page or section heading, announced as one by screen readers.
Widget heading(String s, double size, {double ls = -.6, TextAlign? align, double lh = 1.15}) =>
    Semantics(header: true, child: tx(s, size, 700, C.ink, ls, lh, align));

/// Bold words inside a sentence.
class B {
  const B(this.text);
  final String text;
}

/// A sentence made of plain strings and [B] parts.
Widget rich(List<Object> parts, {TextStyle? style, TextAlign? align}) => Text.rich(
  TextSpan(
    children: [
      for (final p in parts)
        p is B
            ? TextSpan(
                text: p.text,
                style: const TextStyle(fontWeight: FontWeight(650), color: C.ink),
              )
            : p is InlineSpan
            ? p
            : TextSpan(text: '$p'),
    ],
  ),
  style: style ?? ts(16, c: C.mute, lh: 1.45),
  textAlign: align,
);

/// Anything that can be tapped. Fades a little while pressed.
class Tap extends StatefulWidget {
  const Tap({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
    this.checked,
    this.radio = false,
    this.tab = false,
  });
  final VoidCallback? onTap;
  final Widget child;

  /// Read out in place of the text inside.
  final String? label;
  final bool? selected, checked;
  final bool radio, tab;

  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  bool _down = false, _focus = false;
  void _press(bool v) => mounted && _down != v ? setState(() => _down = v) : null;

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    Widget child = AnimatedOpacity(
      opacity: _down ? .6 : 1,
      duration: Duration(milliseconds: _down ? 0 : 120),
      child: widget.child,
    );
    if (_focus) {
      child = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFA79CDB), width: 3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: child,
      );
    }
    return MergeSemantics(
      child: Semantics(
        button: widget.checked == null && !widget.tab,
        enabled: on,
        label: widget.label,
        selected: widget.selected,
        checked: widget.checked,
        inMutuallyExclusiveGroup: widget.radio ? true : null,
        child: FocusableActionDetector(
          enabled: on,
          onShowFocusHighlight: (v) => setState(() => _focus = v),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call()),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onTapDown: on ? (_) => _press(true) : null,
            onTapUp: on ? (_) => _press(false) : null,
            onTapCancel: on ? () => _press(false) : null,
            child: widget.label == null ? child : ExcludeSemantics(child: child),
          ),
        ),
      ),
    );
  }
}

enum BtnStyle { main, soft, white, danger, done }

/// The big button. Stretches to the width it is given.
class Btn extends StatelessWidget {
  const Btn(
    this.text, {
    super.key,
    required this.onTap,
    this.style = BtnStyle.main,
    this.icon,
    this.busy = false,
    this.height = 56,
    this.size = 17,
    this.pad = 14,
    this.label,
  });
  final String text;
  final VoidCallback? onTap;
  final BtnStyle style;
  final String? icon, label;

  /// Shows a spinner and cannot be tapped.
  final bool busy;
  final double height, size, pad;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (style) {
      _ when busy => (C.violet, C.white),
      _ when onTap == null => (const Color(0xFFDAD7E3), C.mute),
      BtnStyle.main => (C.violet, C.white),
      BtnStyle.soft => (C.lilac, C.violet),
      BtnStyle.white => (C.white, C.violet),
      BtnStyle.danger => (C.red, C.white),
      BtnStyle.done => (C.sage, C.green),
    };
    return Tap(
      onTap: busy ? null : onTap,
      label: label,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: EdgeInsets.symmetric(horizontal: pad, vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(
            height < 48
                ? 13
                : height < 56
                ? 14
                : 16,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              const Padding(padding: EdgeInsets.only(right: 10), child: Spinner(light: true)),
            if (icon != null && !busy)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Ic(
                  icon!,
                  size: icon == 'chk' ? 18 : 21,
                  color: fg,
                  width: icon == 'chk' ? 2.6 : 1.8,
                ),
              ),
            Flexible(child: tx(text, size, 650, fg, 0, 1.15, TextAlign.center)),
          ],
        ),
      ),
    );
  }
}

/// A row of equal buttons.
class Two extends StatelessWidget {
  const Two(this.children, {super.key, this.gap = 10});
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, c) in children.indexed) ...[
          if (i > 0) SizedBox(width: gap),
          Expanded(child: c),
        ],
      ],
    ),
  );
}

/// Violet text that acts as a button.
class Lk extends StatelessWidget {
  const Lk(
    this.text, {
    super.key,
    required this.onTap,
    this.color = C.violet,
    this.size = 15,
    this.label,
    this.pad = 0,
  });
  final String text;
  final VoidCallback? onTap;
  final Color color;
  final double size, pad;
  final String? label;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    label: label,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: pad),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          alignment: Alignment.centerLeft,
          child: tx(text, size, 650, color, 0, 1.25),
        ),
      ),
    ),
  );
}

/// A round 44 by 44 icon button, with a count if [badge] is above zero.
class Ib extends StatelessWidget {
  const Ib(
    this.icon,
    this.label, {
    super.key,
    required this.onTap,
    this.size = 25,
    this.color,
    this.bg,
    this.badge = 0,
    this.width = 1.8,
    this.fill = false,
    this.selected,
  });
  final String icon, label;
  final VoidCallback? onTap;
  final double size, width;
  final Color? color, bg;
  final int badge;
  final bool fill;
  final bool? selected;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    label: label,
    selected: selected,
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Ic(icon, size: size, color: color, width: width, fill: fill),
          if (badge > 0) Positioned(right: 2, top: 2, child: CountDot(badge)),
        ],
      ),
    ),
  );
}

class CountDot extends StatelessWidget {
  const CountDot(this.n, {super.key, this.size = 18, this.color = C.violet});
  final Object n;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    height: size,
    constraints: BoxConstraints(minWidth: size),
    padding: const EdgeInsets.symmetric(horizontal: 4),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size / 2)),
    child: Center(
      widthFactor: 1,
      child: MediaQuery.withNoTextScaling(child: tx('$n', size * .66, 650, C.white, 0, 1)),
    ),
  );
}

class BackBtn extends StatelessWidget {
  const BackBtn({super.key, this.bg});
  final Color? bg;
  @override
  Widget build(BuildContext context) =>
      Ib('back', 'Back', onTap: () => context.nav.back(), width: 2, bg: bg);
}

class CartBtn extends StatelessWidget {
  const CartBtn({super.key, this.bg});
  final Color? bg;
  @override
  Widget build(BuildContext context) {
    final n = context.store.cartCount;
    return Ib('cart', 'Cart, $n items', badge: n, bg: bg, onTap: () => context.nav.go('cart'));
  }
}

/// The bar at the top of most pages.
class Bar extends StatelessWidget {
  const Bar(this.title, {super.key, this.right = const []});
  final String title;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 56),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          const BackBtn(),
          const SizedBox(width: 4),
          Expanded(child: title.isEmpty ? const SizedBox() : heading(title, 20, ls: -.4, lh: 1.2)),
          ...right,
        ],
      ),
    ),
  );
}

/// The larger title on the Categories, Saved and Cart tabs.
class TabBarTitle extends StatelessWidget {
  const TabBarTitle(this.title, {super.key, this.right});
  final String title;
  final Widget? right;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 56),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
      child: Row(
        children: [
          Expanded(child: heading(title, 28, ls: -.8)),
          ?right,
        ],
      ),
    ),
  );
}

/// A section heading with an optional link on the right.
class Hd extends StatelessWidget {
  const Hd(this.title, {super.key, this.link, this.onTap, this.top = 24});
  final String title;
  final String? link;
  final VoidCallback? onTap;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, top, 20, 8),
    child: Row(
      children: [
        Expanded(child: heading(title, 22)),
        if (onTap != null) Lk(link ?? 'See all', onTap: onTap),
      ],
    ),
  );
}

/// Looks like a search box, and opens the search page.
class SearchLink extends StatelessWidget {
  const SearchLink(
    this.text, {
    super.key,
    required this.onTap,
    this.dark = false,
    this.height = 50,
    this.inset = true,
  });
  final String text;
  final VoidCallback onTap;
  final bool dark, inset;
  final double height;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: inset ? 20 : 0),
    child: Tap(
      onTap: onTap,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: C.field, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Ic('se', size: 21, color: dark ? C.ink : C.mute),
            const SizedBox(width: 10),
            Expanded(child: tx(text, dark ? 17 : 16, 400, dark ? C.ink : C.mute, 0, 1.2, null, 1)),
          ],
        ),
      ),
    ),
  );
}

/// A choice chip.
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    required this.onTap,
    this.on = false,
    this.lead,
    this.trail,
    this.height = 44,
    this.soft = false,
    this.grey = false,
    this.crossed = false,
    this.fill = false,
    this.label,
    this.toggles = true,
  });
  final String text;
  final VoidCallback? onTap;
  final bool on, soft, grey, crossed, fill, toggles;
  final Widget? lead, trail;
  final double height;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final fg = crossed
        ? const Color(0xFF8B8894)
        : on || soft
        ? C.violet
        : C.ink;
    return Tap(
      onTap: onTap,
      label: label,
      selected: toggles && !soft && !grey ? on : null,
      child: CustomPaint(
        painter: crossed ? const _Hatch() : null,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: EdgeInsets.symmetric(
            horizontal: fill
                ? 4
                : height < 44
                ? 12
                : 14,
          ),
          decoration: BoxDecoration(
            color: soft || on
                ? C.lilac
                : grey
                ? C.field
                : null,
            borderRadius: BorderRadius.circular(13),
            border: soft || grey ? null : Border.all(color: on ? C.violet : C.line, width: 1.5),
          ),
          child: Row(
            mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (lead != null) ...[lead!, const SizedBox(width: 7)],
              Flexible(
                child: tx(
                  text,
                  15,
                  on
                      ? 650
                      : soft || grey
                      ? 600
                      : 550,
                  fg,
                  0,
                  1.2,
                ),
              ),
              if (trail != null) ...[const SizedBox(width: 7), trail!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Fine diagonal lines behind sizes that are sold out.
class _Hatch extends CustomPainter {
  const _Hatch();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(13)));
    final p = Paint()
      ..color = const Color(0xFFE4E1EB)
      ..strokeWidth = 1.2;
    for (var x = -size.height; x < size.width; x += 11) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(_Hatch o) => false;
}

/// A sideways row that scrolls when it does not fit.
class HRow extends StatelessWidget {
  const HRow(
    this.children, {
    super.key,
    this.gap = 12,
    this.pad = const EdgeInsets.symmetric(horizontal: 20),
    this.align = CrossAxisAlignment.start,
  });
  final List<Widget> children;
  final double gap;
  final EdgeInsets pad;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: pad,
    child: Row(crossAxisAlignment: align, spacing: gap, children: children),
  );
}

/// Two columns. Rows grow with their content, so large text never gets cut off.
class Grid2 extends StatelessWidget {
  const Grid2(
    this.children, {
    super.key,
    this.pad = const EdgeInsets.fromLTRB(20, 6, 20, 28),
    this.gap = 24,
    this.across = 14,
    this.stretch = false,
  });
  final List<Widget> children;
  final EdgeInsets pad;
  final double gap, across;

  /// Makes both cards in a row the same height.
  final bool stretch;

  @override
  Widget build(BuildContext context) => Padding(
    padding: pad,
    child: Column(
      spacing: gap,
      children: [
        for (var i = 0; i < children.length; i += 2)
          _row([
            Expanded(child: children[i]),
            SizedBox(width: across),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
          ]),
      ],
    ),
  );

  Widget _row(List<Widget> l) => stretch
      ? IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: l),
        )
      : Row(crossAxisAlignment: CrossAxisAlignment.start, children: l);
}

/// The scrolling part of a page.
class Scroll extends StatelessWidget {
  const Scroll(this.children, {super.key, this.controller, this.pad = EdgeInsets.zero});
  final List<Widget> children;
  final ScrollController? controller;
  final EdgeInsets pad;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: controller,
    primary: false,
    padding: pad,
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}

/// A page: something fixed on top, a scrolling body, and something fixed below.
/// [topColor] fills the space behind the phone's status bar.
class Pg extends StatelessWidget {
  const Pg({super.key, this.top, required this.body, this.bottom, this.topColor = C.white});
  final Widget? top, bottom;
  final Widget body;
  final Color topColor;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: C.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: topColor,
            child: SizedBox(height: safe.top),
          ),
          ?top,
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              removeBottom: true,
              child: body,
            ),
          ),
          if (bottom != null) bottom! else SizedBox(height: safe.bottom),
        ],
      ),
    );
  }
}

/// The strip of buttons fixed at the bottom of a page.
class Foot extends StatelessWidget {
  const Foot(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: C.white,
      border: Border(top: BorderSide(color: C.line)),
    ),
    padding: EdgeInsets.fromLTRB(20, 12, 20, math.max(12, MediaQuery.paddingOf(context).bottom)),
    child: Row(spacing: 10, children: children),
  );
}

/// Star, rating and how many reviews.
class Rate extends StatelessWidget {
  const Rate(this.rating, this.count, {super.key, this.size = 15.5});
  final double rating;
  final String count;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rating stars, $count',
    excludeSemantics: true,
    child: Text.rich(
      TextSpan(
        children: [
          const WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(padding: EdgeInsets.only(right: 3), child: StarIcon()),
          ),
          TextSpan(
            text: '$rating',
            style: const TextStyle(color: C.star, fontWeight: FontWeight(650)),
          ),
          TextSpan(
            text: ' ($count)',
            style: const TextStyle(color: C.mute),
          ),
        ],
      ),
      style: ts(size, lh: 1.35),
    ),
  );
}

class Stars extends StatelessWidget {
  const Stars(this.n, {super.key});
  final double n;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$n out of 5 stars',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 2,
      children: [
        for (var i = 0; i < 5; i++) StarIcon(size: 16, amount: (n - i).clamp(0, 1).toDouble()),
      ],
    ),
  );
}

class Spinner extends StatelessWidget {
  const Spinner({super.key, this.light = false});
  final bool light;

  @override
  Widget build(BuildContext context) => Loop(
    ms: 1000,
    builder: (_, t) => Transform.rotate(
      angle: t * 2 * math.pi,
      child: CustomPaint(size: Size.square(light ? 20 : 26), painter: _SpinPainter(light)),
    ),
  );
}

class _SpinPainter extends CustomPainter {
  _SpinPainter(this.light);
  final bool light;
  @override
  void paint(Canvas canvas, Size size) {
    final w = light ? 3.0 : 3.5;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = light ? const Color(0x55FFFFFF) : const Color(0xFFD8D3EA);
    final r = (Offset.zero & size).deflate(w / 2);
    canvas.drawArc(r, 0, 2 * math.pi, false, p);
    canvas.drawArc(r, -math.pi * .75, math.pi / 2, false, p..color = light ? C.white : C.violet);
  }

  @override
  bool shouldRepaint(_SpinPainter o) => o.light != light;
}

/// A rounded panel with rows of icon, bold line and grey line.
class Facts extends StatelessWidget {
  const Facts(this.rows, {super.key, this.margin = const EdgeInsets.fromLTRB(20, 20, 20, 0)});
  final List<(String, String, String)> rows;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(18)),
    child: Column(
      children: [
        for (final (i, (icon, title, text)) in rows.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: i == 0
                ? null
                : const BoxDecoration(
                    border: Border(top: BorderSide(color: C.line)),
                  ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Ic(icon, color: C.violet),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      tx(title, 15.5, 650, null, 0, 1.35),
                      tx(text, 15.5, 400, C.mute, 0, 1.35),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// A sand-coloured note with an icon.
class Tip extends StatelessWidget {
  const Tip({
    super.key,
    required this.icon,
    required this.child,
    this.color = C.sand,
    this.margin = const EdgeInsets.fromLTRB(20, 0, 20, 12),
    this.iconColor,
    this.size = 20,
  });
  final String icon;
  final Widget child;
  final Color color;
  final Color? iconColor;
  final EdgeInsets margin;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(13)),
    child: Row(
      children: [
        Ic(icon, size: size, color: iconColor),
        const SizedBox(width: 9),
        Expanded(child: child),
      ],
    ),
  );
}

TextStyle get tipStyle => ts(15, lh: 1.35);

/// A row of facts and amounts ending in a total.
class Money extends StatelessWidget {
  const Money(this.rows, this.total, this.amount, {super.key});
  final List<(String, String)> rows;
  final String total, amount;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (a, b) in rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: tx(a, 16, 400, C.mute)),
              const SizedBox(width: 8),
              tx(b),
            ],
          ),
        ),
      Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: C.line)),
        ),
        child: Row(
          children: [
            Expanded(child: tx(total, 19, 700, null, -.3, 1.25)),
            const SizedBox(width: 8),
            tx(amount, 19, 700, null, -.3),
          ],
        ),
      ),
    ],
  );
}

/// A choice with a round marker, a title and details.
class Option extends StatelessWidget {
  const Option({
    super.key,
    required this.on,
    required this.onTap,
    required this.title,
    required this.lines,
    this.trail,
    this.extra,
  });
  final bool on;
  final VoidCallback onTap;
  final String title;
  final List<String> lines;
  final Widget? trail, extra;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    checked: on,
    radio: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: on ? const Color(0xFFF6F4FB) : null,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: on ? C.violet : C.line, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(top: 1, right: 12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: C.white,
              border: on
                  ? Border.all(color: C.violet, width: 7)
                  : Border.all(color: const Color(0xFFA9A6B5), width: 2),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tx(title, 16.5, 650, null, 0, 1.35),
                for (final l in lines) tx(l, 14.5, 400, C.mute),
                ?extra,
              ],
            ),
          ),
          if (trail != null) ...[const SizedBox(width: 8), trail!],
        ],
      ),
    ),
  );
}

/// A tick box or round choice in a sheet.
class CheckRow extends StatelessWidget {
  const CheckRow(
    this.text, {
    super.key,
    required this.on,
    required this.onTap,
    this.count,
    this.round = false,
  });
  final String text;
  final bool on, round;
  final VoidCallback? onTap;
  final int? count;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? .45 : 1,
    child: Tap(
      onTap: onTap,
      checked: on,
      radio: round,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? C.violet : null,
                borderRadius: BorderRadius.circular(round ? 12 : 7),
                border: Border.all(color: on ? C.violet : const Color(0xFFA9A6B5), width: 2),
              ),
              child: on ? const Ic('chk', size: 17, color: C.white, width: 3) : null,
            ),
            const SizedBox(width: 12),
            Expanded(child: tx(text)),
            if (count != null) small('$count'),
          ],
        ),
      ),
    ),
  );
}

/// A line with a switch on the right.
class Toggle extends StatelessWidget {
  const Toggle(
    this.title,
    this.text, {
    super.key,
    required this.on,
    required this.onTap,
    this.icon,
  });
  final String title, text;
  final bool on;
  final VoidCallback onTap;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final d = Duration(milliseconds: calm(context) ? 0 : 180);
    return MergeSemantics(
      child: Semantics(
        toggled: on,
        child: Tap(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: icon == null ? 0 : 20, vertical: 8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  if (icon != null) ...[Ic(icon!, color: C.mute), const SizedBox(width: 14)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        tx(title, 16.5, icon == null ? 600 : 400),
                        tx(text, 14.5, 400, C.mute, 0, 1.3),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  AnimatedContainer(
                    duration: d,
                    width: 52,
                    height: 32,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: on ? C.violet : const Color(0xFF8F8B9C),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: AnimatedAlign(
                      duration: d,
                      alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(color: C.white, shape: BoxShape.circle),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A line in a menu: icon or picture, text, and an arrow.
class RowLink extends StatelessWidget {
  const RowLink(
    this.text, {
    super.key,
    required this.onTap,
    this.icon,
    this.lead,
    this.sub,
    this.count = 0,
    this.arrow = true,
    this.color,
    this.bold = false,
    this.minHeight = 56,
    this.pad = 20,
    this.trail,
  });
  final String text;
  final VoidCallback onTap;
  final String? icon, sub;
  final Widget? lead, trail;
  final int count;
  final bool arrow, bold;
  final Color? color;
  final double minHeight, pad;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: pad, vertical: 6),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight - 12),
        child: Row(
          children: [
            if (icon != null) Ic(icon!, color: color ?? C.mute, size: 23),
            ?lead,
            if (icon != null || lead != null) const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tx(text, 16.5, bold ? 700 : 400, color, bold ? -.2 : 0, 1.3),
                  if (sub != null && sub!.isNotEmpty) small(sub!, size: 14),
                ],
              ),
            ),
            if (count > 0)
              Padding(padding: const EdgeInsets.only(left: 8), child: CountDot(count, size: 22)),
            ?trail,
            if (arrow) ...[
              const SizedBox(width: 8),
              const Ic('right', size: 20, color: Color(0xFF8F8B9C)),
            ],
          ],
        ),
      ),
    ),
  );
}

const thinLine = Divider(height: 1, thickness: 1, color: C.line, indent: 20, endIndent: 20);

/// A soft grey band between groups of rows.
const band = Padding(
  padding: EdgeInsets.symmetric(vertical: 5),
  child: SizedBox(height: 8, child: ColoredBox(color: Color(0xFFF4F3F7))),
);

/// Rounded box with a thin outline.
class Box extends StatelessWidget {
  const Box({
    super.key,
    required this.child,
    this.pad = const EdgeInsets.all(12),
    this.margin = EdgeInsets.zero,
    this.color,
    this.radius = 20,
    this.line = true,
  });
  final Widget child;
  final EdgeInsets pad, margin;
  final Color? color;
  final double radius;
  final bool line;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: pad,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: line ? Border.all(color: C.line) : null,
    ),
    child: child,
  );
}

/// Heading, close button, scrolling content and buttons, for a sheet.
class SheetBody extends StatelessWidget {
  const SheetBody({
    super.key,
    required this.title,
    required this.children,
    this.right,
    this.foot = const [],
    this.stackFoot = false,
    this.titleColor,
    this.titleIcon,
    this.pad = 20,
  });
  final String title;
  final String? titleIcon;
  final Color? titleColor;
  final Widget? right;
  final List<Widget> children, foot;

  /// Puts the buttons under each other.
  final bool stackFoot;
  final double pad;

  @override
  Widget build(BuildContext context) {
    final bottom = math.max(14.0, MediaQuery.paddingOf(context).bottom) + 2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 10, 6),
          child: Row(
            children: [
              if (titleIcon != null) ...[
                Ic(titleIcon!, color: titleColor, width: 2.6),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Semantics(header: true, child: tx(title, 22, 700, titleColor, -.5, 1.2)),
              ),
              ?right,
              Ib('x', 'Close', size: 24, onTap: () => context.nav.close()),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            primary: false,
            padding: EdgeInsets.fromLTRB(pad, 0, pad, foot.isEmpty ? bottom + 4 : 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
        if (foot.isNotEmpty)
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: C.line)),
            ),
            padding: EdgeInsets.fromLTRB(20, 14, 20, bottom),
            child: stackFoot
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: foot,
                  )
                : foot.length == 1
                ? foot.first
                : Two(foot),
          ),
      ],
    );
  }
}

/// Copies [value] when tapped.
class CopyBtn extends StatelessWidget {
  const CopyBtn(this.onTap, {super.key, required this.what});
  final VoidCallback onTap;
  final String what;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    label: 'Copy $what',
    child: Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 17),
      decoration: BoxDecoration(color: C.lilac, borderRadius: BorderRadius.circular(12)),
      child: Center(widthFactor: 1, child: tx('Copy', 15, 650, C.violet)),
    ),
  );
}
