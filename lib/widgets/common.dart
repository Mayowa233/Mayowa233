import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/models.dart' show Side;
import '../logic/cart.dart';
import '../logic/text.dart' show plural;
import '../nav.dart';
import '../theme.dart';
import 'board.dart';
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
]) => _Words(
  s,
  style: ts(size, w: w, c: c, ls: ls, lh: lh),
  textAlign: align,
  maxLines: max,
  overflow: max == null ? null : TextOverflow.ellipsis,
);

/// Text that takes on the colours of the side it's on.
class _Words extends Text {
  const _Words(super.data, {super.style, super.textAlign, super.maxLines, super.overflow});

  @override
  Widget build(BuildContext context) => Text(
    data!,
    style: style!.copyWith(color: context.skin.tint(style!.color!)),
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  ).build(context);
}

/// A sentence in parts of different styles. It takes on the colours of the side it's on too.
class Says extends StatelessWidget {
  const Says(this.span, {super.key, this.style, this.textAlign, this.maxLines, this.overflow});
  final InlineSpan span;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  static TextStyle? _style(TextStyle? s, Skin skin) =>
      s?.color == null ? s : s!.copyWith(color: skin.tint(s.color!));

  static InlineSpan _tinted(InlineSpan s, Skin skin) => s is! TextSpan
      ? s
      : TextSpan(
          text: s.text,
          style: _style(s.style, skin),
          recognizer: s.recognizer,
          semanticsLabel: s.semanticsLabel,
          children: [for (final c in s.children ?? const <InlineSpan>[]) _tinted(c, skin)],
        );

  @override
  Widget build(BuildContext context) {
    final skin = context.skin;
    return Text.rich(
      _tinted(span, skin),
      style: _style(style, skin),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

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

/// A page's title, in the lettering of the side it's on.
Widget pageTitle(BuildContext context, String s, double size, double ls) =>
    identical(context.skin, Skin.food) ? foodHead(s, size) : heading(s, size, ls: ls, lh: 1.12);

/// A heading in Food's own lettering.
Widget foodHead(String s, double size, {TextAlign? align, int? max}) => Semantics(
  header: true,
  child: Text(
    s,
    style: fs(size),
    textAlign: align,
    maxLines: max,
    overflow: max == null ? null : TextOverflow.ellipsis,
  ),
);

/// Bold words inside a sentence.
class B {
  const B(this.text);
  final String text;
}

/// A sentence made of plain strings and [B] parts.
Widget rich(List<Object> parts, {TextStyle? style, TextAlign? align}) => Says(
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

/// Anything that can be tapped. Gives way a little while pressed.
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
  double _give = .97;

  /// Everything gives way by about the same distance, so wide things don't shrink more.
  void _press(bool v) {
    if (!mounted || _down == v) return;
    final wide = context.size?.width ?? 0;
    if (v && wide > 0) _give = 1 - (6 / wide).clamp(.012, .08);
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    Widget child = AnimatedScale(
      scale: _down ? _give : 1,
      duration: Duration(milliseconds: calm(context) ? 0 : 140),
      curve: Curves.easeOut,
      child: widget.child,
    );
    if (_focus) {
      child = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: context.skin.link, width: 3),
          borderRadius: BorderRadius.circular(16),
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

enum BtnStyle { main, soft, white, line, danger, done }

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
    this.tight = false,
  });
  final String text;
  final VoidCallback? onTap;
  final BtnStyle style;

  /// The words need all the room on a narrow phone, so the icon goes there.
  final bool tight;
  final String? icon, label;

  /// Shows a spinner and cannot be tapped.
  final bool busy;
  final double height, size, pad;

  @override
  Widget build(BuildContext context) {
    final skin = context.skin;
    final (bg, fg) = switch (style) {
      _ when busy => (skin.main, skin.on),
      _ when onTap == null => (skin.line, C.offInk),
      BtnStyle.main => (skin.main, skin.on),
      BtnStyle.soft => (skin.wash, C.ink),
      BtnStyle.white => (C.plate, C.plateInk),
      BtnStyle.line => (skin.raised, skin.link),
      BtnStyle.danger => (C.danger, C.on),
      BtnStyle.done => (skin.good, C.green),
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
          borderRadius: rounded(math.min(16, height * .3)),
          border: style == BtnStyle.line ? Border.all(color: skin.link, width: 1.6) : null,
        ),
        // One line, however big the letters are.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                const Padding(padding: EdgeInsets.only(right: 10), child: Spinner(light: true)),
              if (icon != null && !busy && !(tight && MediaQuery.textScalerOf(context).scale(10) * 36 > MediaQuery.sizeOf(context).width))
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Ic(
                    icon!,
                    size: icon == 'chk' ? 18 : 21,
                    color: fg,
                    width: 2.8,
                  ),
                ),
              tx(text, size, 650, fg, 0, 1.15, TextAlign.center, 1),
            ],
          ),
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

/// Coloured text that acts as a button.
class Lk extends StatelessWidget {
  const Lk(
    this.text, {
    super.key,
    required this.onTap,
    this.color,
    this.size = 15,
    this.label,
    this.pad = 0,
  });
  final String text;
  final VoidCallback? onTap;
  final Color? color;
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
          child: tx(text, size, 650, color ?? context.skin.link, 0, 1.25),
        ),
      ),
    ),
  );
}

/// A small square button with an icon, and a count if [badge] is above zero.
/// [over] is for one that floats on a picture, and [bare] for one with nothing behind it.
class Ib extends StatelessWidget {
  const Ib(
    this.icon,
    this.label, {
    super.key,
    required this.onTap,
    this.size = 24,
    this.color,
    this.over = false,
    this.bare = false,
    this.badge = 0,
    this.width = 2.6,
    this.fill = false,
    this.selected,
  });
  final String icon, label;
  final VoidCallback? onTap;
  final double size, width;
  final Color? color;
  final int badge;
  final bool fill, over, bare;
  final bool? selected;

  @override
  Widget build(BuildContext context) => Tap(
    onTap: onTap,
    label: label,
    selected: selected,
    child: SizedBox(
      width: 46,
      height: 46,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Board(
              // Food's pictures are dark, and the shop's stand on light tiles.
              color: bare
                  ? const Color(0x00000000)
                  : !over
                  ? null
                  : identical(context.skin, Skin.food)
                  ? F.panel
                  : C.plate,
              child: Center(
                child: Ic(
                  icon,
                  size: size,
                  color: color ??
                      (over && !identical(context.skin, Skin.food) ? C.plateInk : null),
                  width: width,
                  fill: fill,
                ),
              ),
            ),
          ),
          if (badge > 0)
            Positioned(right: bare ? 1 : -4, top: bare ? 1 : -4, child: CountDot(badge)),
        ],
      ),
    ),
  );
}

class CountDot extends StatelessWidget {
  const CountDot(this.n, {super.key, this.size = 18, this.color});
  final Object n;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final orange = color == null && identical(context.skin, Skin.food);
    return Container(
      height: size,
      constraints: BoxConstraints(minWidth: size),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: color ?? (orange ? F.orange : C.badge),
        borderRadius: BorderRadius.circular(size / 2),
      ),
      child: Center(
        widthFactor: 1,
        child: MediaQuery.withNoTextScaling(
          child: tx('$n', size * .66, 700, orange ? F.on : C.on, 0, 1),
        ),
      ),
    );
  }
}

class BackBtn extends StatelessWidget {
  const BackBtn({super.key, this.over = false});
  final bool over;
  @override
  Widget build(BuildContext context) =>
      Ib('back', 'Back', onTap: () => context.nav.back(), over: over);
}

class CartBtn extends StatelessWidget {
  const CartBtn({super.key, this.over = false});
  final bool over;
  @override
  Widget build(BuildContext context) {
    final n = context.store.cartCount;
    return Ib('cart', 'Cart, $n items', badge: n, over: over, onTap: () => context.nav.go('cart'));
  }
}

/// Goes to the other side: Food from Marketplace, and back. It's in the same corner of every main
/// page, and in the colour of the place it leads to.
class SwitchBtn extends StatelessWidget {
  const SwitchBtn({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, food = nav.side == Side.food;
    return Tap(
      label: food ? 'Switch to Marketplace' : 'Switch to Food',
      onTap: () {
        final box = context.findRenderObject()! as RenderBox;
        nav.cross(food ? Side.market : Side.food, from: box.localToGlobal(box.size.center(Offset.zero)));
      },
      child: Container(
        height: 42,
        // As wide on both sides, so it doesn't move when they change.
        width: 94,
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.only(right: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: food ? C.plate : F.orange, borderRadius: rounded(21)),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.1,
          child: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
            Ic(food ? 'shop' : 'food', size: 22, color: food ? C.main : F.on),
            tx(food ? 'Shop' : 'Food', 15.5, 700, food ? C.main : F.on, 0, 1.2),
          ]),
        ),
      ),
    );
  }
}

/// The bar at the top of most pages.
class Bar extends StatelessWidget {
  const Bar(this.title, {super.key, this.right = const []});
  final String title;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 62),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          const BackBtn(),
          const SizedBox(width: 13),
          Expanded(child: title.isEmpty ? const SizedBox() : pageTitle(context, title, 23, -.6)),
          for (final r in right) ...[const SizedBox(width: 8), r],
        ],
      ),
    ),
  );
}

/// The larger title on every tab but Home.
class TabBarTitle extends StatelessWidget {
  const TabBarTitle(this.title, {super.key, this.right});
  final String title;
  final Widget? right;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 72),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          const BackBtn(),
          const SizedBox(width: 13),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: pageTitle(context, title, 28, -.9),
            ),
          ),
          const SizedBox(width: 8),
          ?right,
          if (context.nav.side.buying) ...const [SizedBox(width: 9), SwitchBtn()],
        ],
      ),
    ),
  );
}

/// A section heading. With [onTap] it opens the rest: an arrow after the words, or [link] on the right.
class Hd extends StatelessWidget {
  const Hd(this.title, {super.key, this.link, this.onTap, this.top = 34});
  final String title;
  final String? link;
  final VoidCallback? onTap;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, top, 20, 12),
    child: onTap != null && link == null
        ? Align(
            alignment: Alignment.centerLeft,
            child: Tap(
              onTap: onTap,
              label: 'See all, $title',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Flexible(child: heading(title, 23, ls: -.7)),
                    const Ic('right', size: 21, width: 2.4, color: C.mute),
                  ],
                ),
              ),
            ),
          )
        : Row(
            children: [
              Expanded(child: heading(title, 23, ls: -.7)),
              if (onTap != null) Lk(link!, onTap: onTap),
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
    this.height = 52,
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
      child: Board(
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Ic('se', size: 23, color: dark ? C.ink : C.mute),
              const SizedBox(width: 11),
              Expanded(
                child: tx(text, dark ? 17 : 16, 400, dark ? C.ink : C.mute, 0, 1.2, null, 1),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A chip. The chosen one is light with dark words, or orange in Food.
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    required this.onTap,
    this.on = false,
    this.lead,
    this.trail,
    this.height = 44,
    this.crossed = false,
    this.fill = false,
    this.label,
    this.toggles = true,
  });
  final String text;
  final VoidCallback? onTap;

  final bool on, crossed, fill, toggles;
  final Widget? lead, trail;
  final double height;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      constraints: BoxConstraints(minHeight: height),
      padding: EdgeInsets.symmetric(horizontal: fill ? 4 : 17),
      child: Row(
        mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (lead != null) ...[lead!, const SizedBox(width: 7)],
          Flexible(
            child: tx(
              text,
              15.5,
              620,
              crossed
                  ? C.mute
                  : on
                  ? context.skin.onPick
                  : C.ink,
              0,
              1.2,
            ),
          ),
          if (trail != null) ...[const SizedBox(width: 7), trail!],
        ],
      ),
    );
    return Tap(
      onTap: onTap,
      label: label,
      selected: toggles ? on : null,
      child: crossed
          ? CustomPaint(painter: const _Hatch(), child: body)
          : on
          ? DecoratedBox(
              decoration: BoxDecoration(color: context.skin.pick, borderRadius: rounded(13)),
              child: body,
            )
          : Board(r: 13, child: body),
    );
  }
}

/// Fine diagonal lines behind sizes that are sold out.
class _Hatch extends CustomPainter {
  const _Hatch();
  @override
  void paint(Canvas canvas, Size size) {
    final r = rounded(13).toRRect(Offset.zero & size);
    final edge = Paint()
      ..color = C.line
      ..style = PaintingStyle.stroke;
    canvas
      ..drawRRect(r.deflate(.5), edge)
      ..clipRRect(r);
    final p = Paint()
      ..color = C.line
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
    this.pad = const EdgeInsets.fromLTRB(20, 4, 20, 28),
    this.gap = 26,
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
  const Scroll(this.children, {super.key, this.controller, this.pad = EdgeInsets.zero, this.fresh = false});
  final List<Widget> children;
  final ScrollController? controller;
  final EdgeInsets pad;

  /// Can be pulled down to ask for the newest.
  final bool fresh;

  @override
  Widget build(BuildContext context) => fresh ? Pull(_list(context)) : _list(context);

  Widget _list(BuildContext context) => SingleChildScrollView(
    controller: controller,
    primary: false,
    physics: fresh ? const AlwaysScrollableScrollPhysics() : null,
    // The last things can be scrolled clear of the board at the bottom.
    padding: pad + EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}

/// Asks the server again when it's pulled down.
class Pull extends StatelessWidget {
  const Pull(this.child, {super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    color: context.skin.on,
    backgroundColor: context.skin.main,
    onRefresh: context.nav.again,
    child: child,
  );
}

/// A page: something fixed on top, a scrolling body, and a board across the bottom.
/// The body runs behind the board. It's told how much is covered as [MediaQueryData.padding].
/// [topColor] fills the space behind the phone's status bar.
class Pg extends StatelessWidget {
  const Pg({
    super.key,
    this.top,
    required this.body,
    this.bottom,
    this.topColor,
    this.full = false,
  });

  /// The body starts at the very top, behind the clock. It has to keep clear of that itself.
  final bool full;
  final Widget? top, bottom;
  final Widget body;
  final Color? topColor;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    final page = context.skin.page;
    return ColoredBox(
      color: page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!full)
            ColoredBox(
              color: topColor ?? page,
              child: SizedBox(height: safe.top),
            ),
          ?top,
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: !full,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Scaffold(
                    backgroundColor: page,
                    extendBody: true,
                    primary: false,
                    resizeToAvoidBottomInset: false,
                    body: body,
                    // The column keeps it as tall as what's in it, and no taller.
                    bottomNavigationBar: bottom == null
                        ? null
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [bottom!],
                          ),
                  ),
                  // The body fades out under the top instead of being cut off.
                  if (top != null)
                    const Positioned(left: 0, right: 0, top: 0, height: 10, child: Fade())
                  else if (full)
                    Positioned(left: 0, right: 0, top: 0, height: safe.top * 1.3, child: const Fade()),
                  if (bottom == null) const Align(alignment: Alignment.bottomCenter, child: PhoneKeys()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps words from running behind back, home and recent, on phones that show them as three buttons.
/// A thin line for swiping doesn't need it.
class PhoneKeys extends StatelessWidget {
  const PhoneKeys({super.key});

  @override
  Widget build(BuildContext context) {
    final keys = MediaQuery.viewPaddingOf(context).bottom;
    if (keys < 40 || MediaQuery.paddingOf(context).bottom == 0) return const SizedBox();
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(width: double.infinity, height: 10, child: Fade(up: true)),
      IgnorePointer(
        child: ColoredBox(color: context.skin.page, child: SizedBox(width: double.infinity, height: keys)),
      ),
    ]);
  }
}

/// The page's own colour, fading to nothing.
class Fade extends StatelessWidget {
  const Fade({super.key, this.up = false});

  /// Strongest at the bottom instead.
  final bool up;

  @override
  Widget build(BuildContext context) {
    final page = context.skin.page;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: up ? Alignment.bottomCenter : Alignment.topCenter,
            end: up ? Alignment.topCenter : Alignment.bottomCenter,
            colors: [page, page.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

/// At the end of a page with its own scrolling, so the last things can be moved clear of the board.
class UnderBar extends StatelessWidget {
  const UnderBar({super.key});

  @override
  Widget build(BuildContext context) =>
      SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom));
}

/// Chips that stay under the title while the page moves behind them.
class Afloat extends StatelessWidget {
  const Afloat(this.children, {super.key, this.scrolls = true});
  final List<Widget> children;
  final bool scrolls;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.skin.page,
      border: Border(bottom: BorderSide(color: context.skin.line)),
    ),
    child: scrolls
        ? HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 8, 20, 12), children)
        : Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Wrap(spacing: 8, runSpacing: 8, children: children),
          ),
  );
}

/// How far the last thing on a page stays from the bottom of the screen.
double floorGap(double safe) => safe > 0 ? safe + 4 : 12;

/// The buttons at the bottom of a page, on a board of their own.
class Foot extends StatelessWidget {
  const Foot(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(16, 10, 16, floorGap(MediaQuery.paddingOf(context).bottom)),
    decoration: BoxDecoration(
      color: context.skin.bar,
      border: Border(top: BorderSide(color: context.skin.line)),
    ),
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
    label: count.isEmpty ? '$rating stars' : '$rating stars, $count',
    excludeSemantics: true,
    child: Says(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(padding: const EdgeInsets.only(right: 3), child: StarIcon(size: size)),
          ),
          TextSpan(
            text: rating.toStringAsFixed(1),
            style: const TextStyle(color: C.ink, fontWeight: FontWeight(650)),
          ),
          if (count.isNotEmpty)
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

/// The stars, or that nobody has given any yet.
class Rated extends StatelessWidget {
  const Rated(this.rating, this.count, {super.key, this.size = 15.5, this.word, this.brief = false});
  final double rating, size;
  final int count;

  /// What's counted, where there's room to say it: 31 reviews.
  final String? word;

  /// Only the number, for the smallest places.
  final bool brief;

  @override
  Widget build(BuildContext context) => count > 0
      ? Semantics(
          label: '${rating.toStringAsFixed(1)} stars, ${plural(count, word ?? 'review')}',
          excludeSemantics: true,
          child: Rate(rating, brief ? '' : word == null ? '$count' : plural(count, word!), size: size),
        )
      : Semantics(
          label: 'No reviews yet',
          excludeSemantics: true,
          child: Says(
            TextSpan(children: [
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(padding: const EdgeInsets.only(right: 3), child: StarIcon(size: size)),
              ),
              const TextSpan(text: 'New', style: TextStyle(color: C.ink, fontWeight: FontWeight(650))),
            ]),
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
      child: CustomPaint(size: Size.square(light ? 20 : 26), painter: _SpinPainter(light, context.skin)),
    ),
  );
}

class _SpinPainter extends CustomPainter {
  _SpinPainter(this.light, this.skin);
  final bool light;
  final Skin skin;
  @override
  void paint(Canvas canvas, Size size) {
    final w = light ? 3.0 : 3.5;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = light ? skin.on.withValues(alpha: .33) : skin.line;
    final r = (Offset.zero & size).deflate(w / 2);
    canvas.drawArc(r, 0, 2 * math.pi, false, p);
    canvas.drawArc(r, -math.pi * .75, math.pi / 2, false, p..color = light ? skin.on : skin.link);
  }

  @override
  bool shouldRepaint(_SpinPainter o) => o.light != light || o.skin != skin;
}

/// A rounded panel with rows of icon, bold line and grey line.
class Facts extends StatelessWidget {
  const Facts(this.rows, {super.key, this.margin = const EdgeInsets.fromLTRB(20, 20, 20, 0)});
  final List<(String, String, String)> rows;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
    decoration: BoxDecoration(color: context.skin.panel, borderRadius: rounded(20)),
    child: Column(
      children: [
        for (final (i, (icon, title, text)) in rows.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: i == 0
                ? null
                : BoxDecoration(
                    border: Border(top: BorderSide(color: context.skin.line)),
                  ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Ic(icon, color: C.soft),
                const SizedBox(width: 14),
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
    this.margin = const EdgeInsets.fromLTRB(20, 0, 20, 12),
    this.iconColor,
    this.size = 20,
  });
  final String icon;
  final Widget child;
  final Color? iconColor;
  final EdgeInsets margin;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    decoration: BoxDecoration(color: context.skin.panel, borderRadius: rounded(14)),
    child: Row(
      children: [
        Ic(icon, size: size, color: iconColor),
        const SizedBox(width: 12),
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
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.skin.line)),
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
        color: on ? context.skin.chosen : context.skin.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: on ? context.skin.link : context.skin.line, width: 1.5),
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
              color: context.skin.card,
              border: on
                  ? Border.all(color: context.skin.link, width: 7)
                  : Border.all(color: context.skin.outline, width: 2),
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
                color: on ? context.skin.main : null,
                borderRadius: BorderRadius.circular(round ? 12 : 7),
                border: Border.all(color: on ? context.skin.link : context.skin.outline, width: 2),
              ),
              child: on ? Ic('chk', size: 17, color: context.skin.on, width: 3) : null,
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
                      color: on ? context.skin.main : context.skin.outline.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: AnimatedAlign(
                      duration: d,
                      alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(color: C.on, shape: BoxShape.circle),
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
    this.minHeight = 58,
    this.pad = 18,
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
              const Ic('right', size: 20, color: C.mute),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Rows that belong together, on one card.
class Group extends StatelessWidget {
  const Group(this.children, {super.key, this.margin = const EdgeInsets.fromLTRB(20, 0, 20, 14)});
  final List<Widget> children;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: const EdgeInsets.symmetric(vertical: 6),
    decoration: BoxDecoration(color: context.skin.panel, borderRadius: rounded(20)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
  );
}

/// A rounded card.
class Box extends StatelessWidget {
  const Box({
    super.key,
    required this.child,
    this.pad = const EdgeInsets.all(14),
    this.margin = EdgeInsets.zero,
    this.color,
    this.radius = 20,
  });
  final Widget child;
  final EdgeInsets pad, margin;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    margin: margin,
    padding: pad,
    decoration: BoxDecoration(
      color: color ?? context.skin.panel,
      borderRadius: rounded(radius),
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
          padding: const EdgeInsets.fromLTRB(20, 18, 14, 10),
          child: Row(
            children: [
              if (titleIcon != null) ...[
                Ic(titleIcon!, color: titleColor, width: 2.6),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: titleColor == null
                    ? pageTitle(context, title, 25, -.8)
                    : Semantics(header: true, child: tx(title, 25, 700, titleColor, -.8, 1.15)),
              ),
              ?right,
              Ib('x', 'Close', size: 20, width: 2, onTap: () => context.nav.close()),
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
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.skin.line)),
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
      padding: const EdgeInsets.symmetric(horizontal: 19),
      decoration: BoxDecoration(color: context.skin.wash, borderRadius: rounded(14)),
      child: Center(widthFactor: 1, child: tx('Copy', 15, 650)),
    ),
  );
}

/// Something to know, with a link beside it.
class AskRow extends StatelessWidget {
  const AskRow(this.title, this.text, this.link, {super.key, required this.onTap, this.top = 22});
  final String title, text, link;
  final VoidCallback onTap;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, top, 20, 28),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx(title, 16, 650),
              tx(text, 15, 400, C.mute),
            ]),
          ),
          const SizedBox(width: 14),
          Lk(link, onTap: onTap),
        ]),
      );
}
