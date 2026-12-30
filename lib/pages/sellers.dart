import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../logic/food.dart';
import '../logic/picks.dart';
import '../logic/search.dart';
import '../logic/server.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/fetching.dart';
import 'food.dart' show Cover;
import 'shopping.dart' show SearchBox;

/// A shop or a kitchen, in a list of them.
class Seller {
  Seller.shop(Shop s)
      : id = s.id,
        name = s.name,
        kind = s.kind,
        area = s.area,
        open = s.open,
        verified = s.verified,
        rating = s.rating,
        count = s.count,
        when = s.open ? '' : s.hours,
        food = false;

  Seller.kitchen(Kitchen k)
      : id = k.id,
        name = k.name,
        kind = k.kind,
        area = k.area,
        open = k.open,
        verified = k.verified,
        rating = k.rating,
        count = k.count,
        when = k.open ? '' : k.time,
        food = true;

  final String id, name, kind, area;

  /// When it opens, while it's closed.
  final String when;
  final bool open, verified, food;
  final double rating;
  final int count;
}

/// Its picture, its name and how it's doing. Opens its page.
class SellerRow extends StatelessWidget {
  const SellerRow(this.seller, {super.key});
  final Seller seller;

  @override
  Widget build(BuildContext context) {
    final s = seller;
    return Tap(
      onTap: () => context.nav.go(s.food ? 'kitchen' : 'shop', [s.id]),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        child: Row(spacing: 14, children: [
          ExcludeSemantics(
            child: s.food ? Cover(kitchens[s.id]!, width: 72, height: 72, radius: 20) : ShopFace(s.id, size: 72),
          ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisSize: MainAxisSize.min, spacing: 5, children: [
                Flexible(child: tx(s.name, 17.5, 650, null, 0, 1.25)),
                if (s.verified) const Verified(size: 18),
              ]),
              const SizedBox(height: 3),
              tx([s.kind, s.area].where((x) => x.isNotEmpty).join('. '), 14.5, 400, C.mute, 0, 1.35, null, 1),
              const SizedBox(height: 3),
              Wrap(spacing: 12, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Rated(s.rating, s.count, size: 14.5),
                s.open
                    ? tx('Open now', 14.5, 650, C.green, 0, 1.35)
                    : tx(s.when.isEmpty ? 'Closed' : s.when, 14.5, 400, C.mute, 0, 1.35),
              ]),
            ]),
          ),
          const Ic('right', size: 20, width: 2.2, color: C.mute),
        ]),
      ),
    );
  }
}

/// Every shop in the Marketplace, or every kitchen in Food.
class SellersPage extends StatefulWidget {
  const SellersPage({super.key, this.food = false});
  final bool food;
  @override
  State<SellersPage> createState() => _SellersPageState();
}

class _SellersPageState extends PageState<SellersPage> {
  final _text = TextEditingController(), _focus = FocusNode(), _scroll = ScrollController();
  String _show = 'All';

  /// Nothing moves while somebody is looking.
  late final _draw = store.draw;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _typed(String _) {
    _top();
    setState(() {});
  }

  /// Only those that would change something.
  Map<String, bool Function(Seller)> _groups(List<Seller> all) {
    final kinds = <String, int>{};
    for (final s in all) {
      if (s.kind.isNotEmpty) kinds.update(s.kind, (n) => n + 1, ifAbsent: () => 1);
    }
    bool some(bool Function(Seller) f) => all.any(f) && !all.every(f);
    return {
      'All': (_) => true,
      if (some((s) => s.open)) 'Open now': (s) => s.open,
      if (some((s) => s.verified)) 'Verified': (s) => s.verified,
      if (kinds.length > 1)
        for (final k in kinds.keys.toList()..sort((a, b) => kinds[b] != kinds[a] ? kinds[b]!.compareTo(kinds[a]!) : a.compareTo(b))) k: (s) => s.kind == k,
    };
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food, typed = _text.text.trim(), what = food ? 'kitchen' : 'shop';
    final all = food
        ? [for (final k in store.pickKitchens(foodKinds.first.$1, _draw)) Seller.kitchen(k)]
        : [for (final s in store.pickShops(null, _draw)) Seller.shop(s)];
    final groups = _groups(all), show = groups.containsKey(_show) ? _show : 'All';
    final list = sellersLike(typed, all.where(groups[show]!));
    return Pg(
      top: Column(children: [
        TabBarTitle(food ? 'Kitchens' : 'Shops'),
        if (all.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: SearchBox(
              controller: _text,
              focus: _focus,
              hint: 'Search ${what}s',
              lead: Ic('se', size: 21, color: food ? F.mute : C.mute),
              onChanged: _typed,
              onSubmitted: _typed,
              trail: typed.isEmpty
                  ? null
                  : Tap(
                      label: 'Clear',
                      onTap: () {
                        _text.clear();
                        _typed('');
                        _focus.requestFocus();
                      },
                      child: SizedBox.square(
                        dimension: 48,
                        child: Center(child: Ic('x', size: 19, width: 2.2, color: food ? F.soft : C.mute)),
                      ),
                    ),
            ),
          ),
      ]),
      body: CustomScrollView(controller: _scroll, primary: false, slivers: [
        if (groups.length > 1)
          PinnedHeaderSliver(
            child: Afloat([
              for (final g in groups.keys)
                Pill(g, on: g == show, onTap: () {
                  _top();
                  setState(() => _show = g);
                }),
            ]),
          ),
        if (list.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 3),
              child: Semantics(liveRegion: true, child: small(plural(list.length, what))),
            ),
          ),
          SliverList.builder(itemCount: list.length, itemBuilder: (_, i) => SellerRow(list[i], key: ValueKey(list[i].id))),
        ] else
          SliverToBoxAdapter(
            child: !store.stocked
                ? store.lost ? Unreachable(onTry: store.refresh) : const Bones()
                : all.isEmpty
                    ? Empty(
                        title: 'No ${what}s yet',
                        buttons: [Btn(store.who?.shop ?? false ? 'Go to my shop' : 'Open a $what', onTap: () => nav.work(Side.shop))],
                      )
                    : Empty(
                        art: null,
                        title: typed.isEmpty ? 'None right now' : 'No $what called “$typed”',
                        text: typed.isEmpty ? null : 'Check the spelling, or try a shorter word.',
                        buttons: [
                          Btn('See all ${what}s', style: BtnStyle.soft, onTap: () {
                            _text.clear();
                            _focus.unfocus();
                            _top();
                            setState(() => _show = 'All');
                          }),
                        ],
                      ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        const UnderBar(),
      ]),
    );
  }
}

/// Those called [typed], then those that sell it or are there.
List<Seller> sellersLike(String typed, Iterable<Seller> from) {
  if (typed.trim().isEmpty) return from.toList();
  final all = from.toList(), more = named(typed, all, (s) => '${s.name} ${s.kind} ${s.area}');
  final first = named(typed, all, (s) => s.name).where(more.contains).toList();
  return [...first, ...more.where((s) => !first.contains(s))];
}
