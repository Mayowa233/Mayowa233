import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../actions.dart';
import '../logic/food.dart';
import '../logic/text.dart';
import '../data/models.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/dishes.dart';
import '../widgets/reviews.dart';
import '../widgets/viewer.dart';
import 'food.dart' show Cover;

/// One kitchen and everything it makes. Its photo folds away as the page moves up.
class KitchenPage extends StatefulWidget {
  const KitchenPage(this.id, {super.key});
  final String id;
  @override
  State<KitchenPage> createState() => _KitchenPageState();
}

class _KitchenPageState extends PageState<KitchenPage> {
  late final kitchen = kitchens[widget.id]!;
  late final _sections = <String, List<Dish>>{};
  late final _keys = <String, GlobalKey>{};
  final _scroll = ScrollController();
  late String _at;

  @override
  void initState() {
    super.initState();
    for (final d in dishes.values) {
      if (d.kitchen == widget.id) _sections.putIfAbsent(d.section, () => []).add(d);
    }
    for (final s in _sections.keys) {
      _keys[s] = GlobalKey();
    }
    _at = _sections.keys.first;
    _scroll.addListener(_follow);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Where the page has to be for a section to start just under the chips.
  double _offsetOf(String s) {
    final box = _keys[s]!.currentContext!.findRenderObject()!;
    return RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
  }

  bool _jumping = false;

  /// Lights the chip of the section on screen.
  void _follow() {
    if (_jumping) return;
    var now = _sections.keys.first;
    for (final s in _sections.keys) {
      if (_offsetOf(s) <= _scroll.offset + 40) now = s;
    }
    if (_scroll.offset >= _scroll.position.maxScrollExtent) now = _sections.keys.last;
    if (now != _at) setState(() => _at = now);
  }

  Future<void> _open(String s) async {
    setState(() => _at = s);
    final to = math.min(_offsetOf(s), _scroll.position.maxScrollExtent);
    _jumping = true;
    if (calm(context)) {
      _scroll.jumpTo(to);
    } else {
      await _scroll.animateTo(to, duration: const Duration(milliseconds: 380), curve: slideCurve);
    }
    _jumping = false;
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).top, tall = MediaQuery.sizeOf(context).height;
    return Material(
      color: F.page,
      child: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        child: Stack(alignment: Alignment.bottomCenter, children: [
          CustomScrollView(controller: _scroll, primary: false, slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _Front(kitchen, safe, math.max(safe + 150, tall * .32)),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                foodHead(kitchen.name, 38),
                const SizedBox(height: 7),
                FoodFacts(kitchen, size: 16.5, onStars: () => nav.go('reviews', [kitchen.id, '', 'kitchen'])),
                const SizedBox(height: 5),
                ft('${kitchen.kind}. ${kitchen.area}.', 16, 400, F.mute, 1.45),
                const SizedBox(height: 22),
                foodHead('Menu', 28),
              ]),
            ),
          ),
          if (_sections.length > 1)
            PinnedHeaderSliver(
              child: Afloat([
                for (final s in _sections.keys) Pill(s, on: s == _at, onTap: () => _open(s)),
              ]),
            ),
          SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, e) in _sections.entries.indexed) ...[
                if (_sections.length > 1)
                  FoodHd(e.key, key: _keys[e.key], top: i == 0 ? 10 : 26)
                else
                  SizedBox(key: _keys[e.key], height: 4),
                for (final d in e.value) DishRow(d),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 34, 20, 24),
                child: ft('${kitchen.hours}.', 15, 400, F.mute, 1.45),
              ),
            ]),
          ),
          const UnderBar(),
          ]),
          const PhoneKeys(),
        ]),
      ),
    );
  }
}

/// The photo, which shrinks to a bar with the kitchen's name in it.
class _Front extends SliverPersistentHeaderDelegate {
  const _Front(this.kitchen, this.safe, this.maxExtent);
  final Kitchen kitchen;
  final double safe;
  @override
  final double maxExtent;
  @override
  double get minExtent => safe + 62;

  @override
  Widget build(BuildContext context, double gone, bool over) {
    final t = (gone / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final title = ((t - .82) / .18).clamp(0.0, 1.0);
    return ClipRect(
      child: ColoredBox(
        color: F.page,
        child: Stack(fit: StackFit.expand, children: [
          ExcludeSemantics(
            child: Opacity(
              opacity: 1 - t,
              child: LayoutBuilder(
                builder: (_, b) => OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: maxExtent,
                  child: Transform.translate(
                    offset: Offset(0, -gone * .3),
                    child: Cover(kitchen, width: b.maxWidth, height: maxExtent, radius: 0),
                  ),
                ),
              ),
            ),
          ),
          // The photo melts into the page, and stays dark behind the clock.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x804B1A1E), Color(0x004B1A1E), Color(0x004B1A1E), F.page],
                stops: [0, .32, .52, 1],
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            top: safe + 8,
            child: Row(spacing: 13, children: [
              const BackBtn(over: true),
              Expanded(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: title,
                    child: Text(kitchen.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: fs(23)),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  bool shouldRebuild(_Front o) =>
      o.kitchen != kitchen || o.safe != safe || o.maxExtent != maxExtent;
}

/// One dish in the biggest circle that fits, and how to have it.
/// With [line] it changes something that's already in the order.
class DishPage extends StatefulWidget {
  const DishPage(this.id, {super.key, this.line});
  final String id;
  final int? line;
  @override
  State<DishPage> createState() => _DishPageState();
}

class _DishPageState extends PageState<DishPage> {
  late final dish = dishes[widget.id]!;
  FoodLine? _old;
  late Set<String> _picks;
  late Pepper _pepper;
  int _n = 1;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final i = widget.line;
    _old = i != null && i < store.food.length ? store.food[i] : null;
    final start = _old ?? store.plain(dish);
    _picks = {...start.picks};
    _pepper = start.pepper;
    _n = start.quantity;
  }

  FoodLine get _line => FoodLine(dish: dish.id, picks: {..._picks}, pepper: _pepper, quantity: _n);

  void _pick(Ask a, String name) => setState(() {
        if (a.must) {
          _picks
            ..removeAll([for (final (n, _) in a.options) n])
            ..add(name);
        } else if (!_picks.remove(name)) {
          _picks.add(name);
        }
      });

  void _save() {
    final old = _old;
    if (old != null) {
      store.changeFood(old, _line);
      nav.back();
      return;
    }
    nav.addLine(_line, then: () => nav.back());
  }

  @override
  Widget build(BuildContext context) {
    final k = kitchens[dish.kitchen]!, can = !dish.gone;
    final screen = MediaQuery.sizeOf(context), wide = math.min(screen.width, 560.0);
    final size = math.min(wide * .8, screen.height * .4);
    final sum = naira(store.priceOfLine(_line));
    final safe = MediaQuery.paddingOf(context).top;
    return Pg(
      full: true,
      body: Stack(children: [
        Scroll([
          Padding(
            padding: EdgeInsets.fromLTRB(0, safe + 20, 0, 34),
            child: Center(
              // Light in the kitchen's own colour, behind the photo.
              child: Glow(
                k.glow.withValues(alpha: .5),
                radius: size * .84,
                child: Play(
                  ms: 720,
                  curve: slideCurve,
                  builder: (_, t) => Transform.scale(
                    scale: .82 + .18 * t,
                    child: Tap(
                      label: 'View larger photo',
                      onTap: dish.hasPhoto ? () => showPhotos(context.nav, [dish.picture], 0) : null,
                      child: RoundPic(dish.picture, size: size, dim: !can, tall: dish.drink),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
                Expanded(child: foodHead(dish.name, 34)),
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(naira(dish.price), style: fs(25, w: 700, ls: -.2)),
                ),
              ]),
              if (dish.count == 0)
                const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Rated(0, 0, size: 17))
              else
                Tap(
                  onTap: () => nav.go('reviews', [dish.id]),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 46),
                    child: Center(widthFactor: 1, heightFactor: 1, child: Rated(dish.rating, dish.count, size: 17, word: 'review')),
                  ),
                ),
              if (dish.about.isNotEmpty) ft(dish.about, 17, 400, F.soft, 1.45),
              Tap(
                onTap: () => nav.go('kitchen', [k.id]),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(children: [
                    Flexible(child: ft(k.name, 16.5, 650, F.link, 1.3)),
                    const SizedBox(width: 3),
                    const Ic('right', size: 17, color: F.link, width: 2.4),
                  ]),
                ),
              ),
              if (!k.open) ft(k.opens!, 16, 600, C.amber),
            ]),
          ),
          for (final a in dish.asks) ...[
            FoodHd(a.title, top: 18, hint: a.must ? null : 'Only if you want to'),
            _Picks(a, _picks, onPick: (n) => _pick(a, n)),
          ],
          if (dish.hot) ...[
            const FoodHd('How much pepper?', top: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: PickOne(
                [for (final p in Pepper.values) p.label],
                _pepper.index,
                onPick: (i) => setState(() => _pepper = Pepper.values[i]),
              ),
            ),
          ],
          ReviewsFor(
            key: ValueKey('reviews ${dish.id}'),
            item: dish.id,
            builder: (l) => l.isEmpty
                ? const []
                : [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 30, 20, 4),
                      child: Row(children: [
                        Expanded(child: foodHead('Reviews', 25)),
                        Lk('See all ${dish.count}', onTap: () => nav.go('reviews', [dish.id])),
                      ]),
                    ),
                    ReviewSummary(
                      dish.rating,
                      dish.count,
                      l,
                      onStars: (n) => nav.go('reviews', [dish.id, '$n']),
                    ),
                    ReviewCard(l.first),
                  ],
          ),
          const SizedBox(height: 34),
        ]),
        Positioned(left: 14, top: safe + 8, child: const BackBtn(over: true)),
      ]),
      bottom: Foot([
        if (can) ...[
          HowMany(_n, onStep: (by) => setState(() => _n += by)),
          Expanded(
            child: Btn(_old != null ? 'Save, $sum' : 'Add, $sum', onTap: _save),
          ),
        ] else
          const Expanded(child: Btn('Finished for today', onTap: null)),
      ]),
    );
  }
}

/// What can be chosen, and what each adds to the price.
class _Picks extends StatelessWidget {
  const _Picks(this.ask, this.picked, {required this.onPick});
  final Ask ask;
  final Set<String> picked;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 20),
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
    decoration: BoxDecoration(color: F.panel, borderRadius: rounded(20)),
    child: Column(children: [
      for (final (name, more) in ask.options)
        Tap(
          onTap: () => onPick(name),
          checked: picked.contains(name),
          radio: ask.must,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Row(children: [
              Expanded(child: ft(name, 17, picked.contains(name) ? 650 : 450)),
              if (more > 0) ft('+${naira(more)}', 16, 500, F.mute),
              const SizedBox(width: 14),
              _Mark(picked.contains(name)),
            ]),
          ),
        ),
    ]),
  );
}

class _Mark extends StatelessWidget {
  const _Mark(this.on);
  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: Duration(milliseconds: calm(context) ? 0 : 160),
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: on ? F.orange : F.orange.withValues(alpha: 0),
      shape: BoxShape.circle,
      border: Border.all(color: on ? F.orange : F.outline, width: 2),
    ),
    child: on ? const Ic('chk', size: 16, color: F.on, width: 3.2) : null,
  );
}
