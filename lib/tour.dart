import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'data/catalog.dart';
import 'data/models.dart' show Side;
import 'logic/picks.dart';
import 'logic/store.dart';
import 'logic/version.dart';
import 'nav.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/icons.dart';

/// Every tour there is: the Marketplace, Food, a shop's pages and a biker's.
/// The website has the same thing for sellers and bikers in website/src/tour.tsx.
const tourNames = ['market', 'food', 'shop', 'ride'];
const _seen = -1;

/// Something a tour can point at.
class Spot extends StatefulWidget {
  const Spot(this.name, {super.key, required this.child});
  final String name;
  final Widget child;

  static final _all = <String, List<BuildContext>>{};

  /// The first of [names] that's on the page in front.
  static BuildContext? find(List<String> names) {
    for (final name in names) {
      for (final c in (_all[name] ?? const <BuildContext>[]).reversed) {
        if (!c.mounted) continue;
        final box = c.findRenderObject();
        if (box is! RenderBox || !box.attached || !box.hasSize || box.size.width < 2 || box.size.height < 2) continue;
        var here = true;
        c.visitAncestorElements((e) {
          final w = e.widget;
          if (w is Offstage && w.offstage || w is IgnorePointer && w.ignoring) here = false;
          return here;
        });
        if (here) return c;
      }
    }
    return null;
  }

  @override
  State<Spot> createState() => _SpotState();
}

class _SpotState extends State<Spot> {
  @override
  void initState() {
    super.initState();
    (Spot._all[widget.name] ??= []).add(context);
  }

  @override
  void dispose() {
    Spot._all[widget.name]?.remove(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// One step of a tour.
class Stop {
  const Stop(this.title, this.text, {this.at, this.args = const [], this.on = const [], this.icon, this.end = 'Next'});
  final String title, text;

  /// The page it's on. Null stays where it is.
  final String? at;
  final List<String> args;

  /// What it points at: the first of these that can be seen.
  final List<String> on;

  /// Drawn when there's nothing to point at.
  final String? icon;

  /// What the button says that goes on.
  final String end;
}

/// The steps, for what there is on this phone right now. Never more than four, or nobody reads them.
List<Stop> stopsOf(String name, Store store) {
  Stop code(String at, String end) =>
      Stop('Your 4-digit code', 'Check your order first. If it’s right, give the code to whoever brought it.', at: at, icon: 'lock', end: end);
  switch (name) {
    case 'market':
      final item = store.pickItems((p) => !p.sold).firstOrNull ?? products.values.firstOrNull;
      return [
        if (item == null)
          const Stop('Look around', 'Shoes, clothes, bags, gadgets and more.', at: 'categories', on: ['tab categories'])
        else ...[
          const Stop('Looking for something?', 'Search here, or tap a picture below.', at: 'home', on: ['search']),
          Stop('Like it?', 'Add it to your cart, or ask the seller about it first.', at: 'product', args: [item.id], on: const ['buy']),
        ],
        const Stop('Your cart', 'Pay from here with your bank app.', at: 'cart', on: ['tab cart']),
        code('home', 'Start shopping'),
      ];
    case 'food':
      return [
        const Stop('Where are you?', 'Put your address in, so your food finds you.', at: 'fhome', on: ['where']),
        if (store.pickDishes((d) => !d.gone).isNotEmpty)
          const Stop('Hungry?', 'Tap a dish, choose how many, and pay with your bank app.', at: 'fhome', on: ['wheel']),
        code('fhome', 'Start ordering'),
      ];
    case 'shop':
      final food = store.desk!.food;
      return [
        const Stop('Open or closed', 'Buyers can order while you’re open.', at: 'today', on: ['sign']),
        const Stop('New orders', 'Your phone rings for each one. Answer within 1 hour, or it’s cancelled.', at: 'today', on: ['tiles']),
        food
            ? const Stop('Accept, then cook', 'A biker picks it up, or you take it there and keep the delivery fee.', at: 'today', icon: 'pot')
            : const Stop('Record, then accept', 'A biker picks it up, or you take it there and keep the delivery fee.', at: 'today', icon: 'cam'),
        Stop(food ? 'Your menu' : 'Your items', 'Prices, stock and your bank account are here too.', at: 'desk', on: const ['manage'], end: 'Done'),
      ];
    default:
      return const [
        Stop('Start working', 'Turn this on, and your phone rings when there’s a delivery.', at: 'rides', on: ['duty']),
        Stop('At the shop', 'Compare the item with the seller’s video. If it’s different, leave it.', at: 'rides', icon: 'cam'),
        Stop('At the door', 'Let the buyer check it, then type in their code.', at: 'rides', icon: 'lock'),
        Stop('Getting paid', 'We send your money to this account.', at: 'rider', on: ['bank'], end: 'Done'),
      ];
  }
}

extension Tours on Nav {
  /// Shows the tour of the side they're on, from the start.
  void takeTour() {
    store.tours.remove(side.name);
    store.keep();
    tab('home');
  }
}

/// Shows a tour to whoever hasn't seen it, over the page it's about. Closing the app half way
/// carries on from there the next time.
class TourHost extends StatefulWidget {
  const TourHost({super.key});
  @override
  State<TourHost> createState() => _TourHostState();
}

class _TourHostState extends State<TourHost> with TickerProviderStateMixin {
  String? _name;
  List<Stop> _stops = const [];
  int _i = 0;

  /// The part that's lit, where it was before, and whether this step has settled.
  Rect? _hole, _was;

  bool _ready = false, _moved = false;
  int _tries = 0;
  Timer? _wait, _look;
  late Nav _nav;
  late Store _store;
  late final _slide = AnimationController(vsync: this, duration: const Duration(milliseconds: 300), value: 1);
  late final _appear = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));

  Stop get _stop => _stops[_i];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _nav = context.nav;
    _store = context.store;
    _check();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _look?.cancel();
    if (_name != null) _nav.guide = null;
    _slide.dispose();
    _appear.dispose();
    super.dispose();
  }

  /// The tour that belongs to this page, if they haven't seen it.
  String? _due() {
    if (!_store.started || _store.tooOld || _nav.crossing != null || _nav.sheetUp) return null;
    String? name;
    if (_nav.choosing) return null;
    if (_store.side case final side?) {
      if (_store.offline || _nav.stack.length > 1 || _nav.top.name != tabsOf(side).first.$1) return null;
      final here = switch (side) {
        Side.shop => _store.desk != null,
        Side.ride => _store.ride?.status == 'approved',
        _ => _store.stocked,
      };
      if (here) name = side.name;
    }
    return name == null || _store.tours[name] == _seen ? null : name;
  }

  void _check() {
    if (_name != null) {
      // Something else opened, such as an alert that was tapped. They come back to this later.
      final at = _stop.at;
      if (_nav.choosing || _store.side?.name != _name || at != null && _nav.top.name != at || _store.who == null && !_store.side!.buying) {
        _leave();
      }
      return;
    }
    final due = _due();
    if (due == null) {
      _wait?.cancel();
      _wait = null;
    } else {
      _wait ??= Timer(const Duration(milliseconds: 700), () {
        _wait = null;
        final name = _due();
        if (!mounted || name == null) return;
        _name = name;
        _stops = stopsOf(name, _store);
        _i = (_store.tours[name] ?? 0).clamp(0, _stops.length - 1);
        _nav.guide = _back;
        _appear.forward(from: 0);
        _open();
      });
    }
  }

  /// Goes to a step.
  void _open() {
    final s = _stop;
    _look?.cancel();
    setState(() {
      _ready = _moved = false;
      _tries = 0;
    });
    _store.tours[_name!] = _i;
    _store.keep();
    if (s.at != null) _nav.visit(s.at!, s.args);
    // Once the page is there.
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _measure() : null);
  }

  void _measure() {
    if (!mounted || _name == null) return;
    _look?.cancel();
    final s = _stop, c = s.on.isEmpty ? null : Spot.find(s.on), me = context.findRenderObject();
    if (me is! RenderBox || !me.hasSize) return;
    if (c == null && s.on.isNotEmpty && _tries++ < 12) {
      _look = Timer(const Duration(milliseconds: 80), _measure);
      return;
    }
    Rect? to;
    if (c != null) {
      final box = c.findRenderObject()! as RenderBox;
      Rect rect() => (box.localToGlobal(Offset.zero) - me.localToGlobal(Offset.zero)) & box.size;
      if (!_moved) {
        _moved = true;
        final r = rect(), h = me.size.height, holder = Scrollable.maybeOf(c, axis: Axis.vertical), scroll = holder?.position;
        // It goes near the top, so what's said about it fits under it.
        final body = holder?.context.findRenderObject(), start = body is RenderBox && body.hasSize ? body.localToGlobal(Offset.zero).dy - me.localToGlobal(Offset.zero).dy : 0.0;
        final want = math.max(start + 10, h < 640 ? 0.0 : h * .17);
        if (scroll != null && scroll.hasContentDimensions && (r.top < want || r.top + math.min(r.height, h * .4) > h * .5)) {
          scroll.jumpTo((scroll.pixels + r.top - want).clamp(scroll.minScrollExtent, scroll.maxScrollExtent));
          WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
          WidgetsBinding.instance.scheduleFrame();
          return;
        }
      }
      final all = Offset.zero & me.size, r = rect().inflate(6);
      to = r.intersect(all.deflate(5));
      if (to.width < 8 || to.height < 8) to = null;
    }
    if (!_ready || to != _hole) {
      final quick = calm(context);
      setState(() {
        if (!_ready) {
          _was = _hole;
          _ready = true;
          if (!quick) _slide.forward(from: 0);
        }
        _hole = to;
      });
      if (quick) _slide.value = 1;
    }
    // Photos arrive and move things.
    _look = Timer(const Duration(milliseconds: 260), _measure);
  }

  void _next() => _i == _stops.length - 1 ? _finish() : _step(1);
  void _step(int by) {
    _i += by;
    _open();
  }

  /// Back on the phone goes back a step. From the first one it closes the tour.
  bool _back() {
    _i == 0 ? _finish() : _step(-1);
    return true;
  }

  /// They've seen it, or don't want to.
  void _finish() {
    _store.tours[_name!] = _seen;
    _store.keep();
    _leave(back: true);
  }

  void _leave({bool back = false}) {
    _look?.cancel();
    _nav.guide = null;
    _name = null;
    _hole = _was = null;
    _nav.endVisits(back: back);
    // This can be while the pages are being drawn.
    if (back) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_name == null) return const SizedBox();
    return SkinScope(
      skin: Skin.market,
      child: BlockSemantics(
        child: FadeTransition(
          opacity: calm(context) ? const AlwaysStoppedAnimation(1) : _appear,
          child: LayoutBuilder(builder: (context, b) {
            final size = b.biggest, safe = MediaQuery.paddingOf(context);
            return AnimatedBuilder(
              animation: _slide,
              builder: (context, _) {
                final t = slideCurve.transform(_slide.value);
                return CustomMultiChildLayout(
                  delegate: _Beside(hole: _hole, safe: safe),
                  children: [
                    LayoutId(id: _Part.dim, child: _dim(size, t, safe)),
                    if (_ready)
                      LayoutId(
                        id: _Part.words,
                        child: Opacity(opacity: Curves.easeOut.transform(_slide.value), child: _words(size, safe)),
                      ),
                    if (_ready && _hole != null)
                      LayoutId(
                        id: _Part.tip,
                        child: Opacity(
                          opacity: Curves.easeOut.transform(_slide.value),
                          child: IgnorePointer(
                            child: Transform.rotate(angle: math.pi / 4, child: const ColoredBox(color: C.page)),
                          ),
                        ),
                      ),
                  ],
                );
              },
            );
          }),
        ),
      ),
    );
  }

  /// Everything is dark, except what this is about. Tapping that goes on too.
  Widget _dim(Size size, double t, EdgeInsets safe) {
    final to = _hole, lit = to == null ? null : Rect.lerp(_was ?? to.inflate(26), to, t);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: (d) => (_hole?.contains(d.localPosition) ?? false) ? _next() : null,
      child: CustomPaint(size: Size.infinite, painter: _Dark(lit)),
    );
  }

  Widget _words(Size size, EdgeInsets safe) {
    final s = _stop, last = _i == _stops.length - 1;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'Tour',
      child: CustomPaint(
        painter: const _Card(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 12),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.35,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Flexible(
                child: SingleChildScrollView(
                  key: ValueKey(_i),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (_hole == null && s.icon != null) ...[
                      Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: C.sand, borderRadius: rounded(15)),
                        child: Ic(s.icon!, size: 25, color: C.link),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Semantics(header: true, liveRegion: true, child: heading(s.title, 19, ls: -.4, lh: 1.2)),
                    const SizedBox(height: 4),
                    tx(s.text, 15.5, 400, C.soft, 0, 1.4),
                  ]),
                ),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Semantics(
                  label: '${_i + 1} of ${_stops.length}',
                  child: Row(spacing: 5, children: [
                    for (var n = 0; n < _stops.length; n++)
                      Container(
                        width: n == _i ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(color: n == _i ? F.orange : C.wash, borderRadius: rounded(3)),
                      ),
                  ]),
                ),
                const Spacer(),
                if (!last) ...[
                  Lk('Skip', size: 15.5, color: C.soft, pad: 12, label: 'Skip the tour', onTap: _finish),
                  const SizedBox(width: 4),
                ],
                Btn(s.end, height: 44, size: 15.5, pad: 18, onTap: _next),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

enum _Part { dim, words, tip }

/// Puts the words under what they're about, or above it when there's more room there.
class _Beside extends MultiChildLayoutDelegate {
  _Beside({required this.hole, required this.safe});
  final Rect? hole;
  final EdgeInsets safe;

  @override
  void performLayout(Size size) {
    layoutChild(_Part.dim, BoxConstraints.tight(size));
    positionChild(_Part.dim, Offset.zero);
    if (!hasChild(_Part.words)) return;
    final wide = math.min(size.width - 40, 340.0), top = safe.top + 10, floor = size.height - safe.bottom - 12;
    final h = hole, under = h == null ? 0.0 : floor - h.bottom - 16, over = h == null ? 0.0 : h.top - 16 - top;
    final words = layoutChild(_Part.words, BoxConstraints(minWidth: wide, maxWidth: wide, maxHeight: floor - top));
    final left = h == null ? (size.width - wide) / 2 : (h.center.dx - wide / 2).clamp(14.0, math.max(14.0, size.width - wide - 14)).toDouble();
    final double y;
    var tip = 0.0;
    if (h == null) {
      y = top + (floor - top - words.height) / 2;
    } else if (words.height <= under) {
      y = tip = h.bottom + 16;
    } else if (words.height <= over) {
      y = h.top - 16 - words.height;
      tip = h.top - 16;
    } else if (under >= over) {
      // Something tall. The words cover the end of it.
      y = tip = floor - words.height;
    } else {
      y = top;
      tip = top + words.height;
    }
    positionChild(_Part.words, Offset(left, y));
    if (!hasChild(_Part.tip)) return;
    layoutChild(_Part.tip, const BoxConstraints.tightFor(width: 17, height: 17));
    final x = h == null ? 0.0 : h.center.dx.clamp(left + 30, left + wide - 30).toDouble();
    positionChild(_Part.tip, Offset(x - 8.5, tip - 8.5));
  }

  @override
  bool shouldRelayout(_Beside o) => o.hole != hole || o.safe != safe;
}

class _Dark extends CustomPainter {
  const _Dark(this.lit);
  final Rect? lit;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = Paint()..color = const Color(0xB31C0A0C), r = lit;
    if (r == null) return canvas.drawRect(Offset.zero & size, dark);
    final hole = RRect.fromRectAndRadius(r, Radius.circular(math.min(20, r.shortestSide / 2)));
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRRect(hole),
        dark,
      )
      ..drawRRect(
        hole,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = F.orange,
      );
  }

  @override
  bool shouldRepaint(_Dark o) => o.lit != lit;
}

/// What the words are written on.
class _Card extends CustomPainter {
  const _Card();

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24));
    canvas
      ..drawShadow(Path()..addRRect(r), const Color(0xFF000000), 10, false)
      ..drawRRect(r, Paint()..color = C.page);
  }

  @override
  bool shouldRepaint(_Card o) => false;
}
