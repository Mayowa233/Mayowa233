import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../logic/chats.dart';
import '../logic/search.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/board.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/icons.dart';
import '../widgets/pic.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends PageState<HomePage> {
  static const _few = 8;
  final _scroll = ScrollController();
  String _show = 'All';

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _open(String name) {
    setState(() => _show = name);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _list(String name) => nav.go('list', [name]);

  @override
  Widget build(BuildContext context) => Pg(
        top: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 14, 10),
          child: Row(children: [
            Expanded(
              child: Semantics(
                label: 'Malete Marketplace',
                excludeSemantics: true,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(children: [
                      const Logo(size: 32),
                      const SizedBox(width: 10),
                      heading('Malete', 36, ls: -1.3, lh: 1.1),
                    ]),
                  ),
                ),
              ),
            ),
            Ib('msg', 'Messages, ${store.unreadMessages} new',
                badge: store.unreadMessages, onTap: () => nav.go('messages')),
            const SizedBox(width: 9),
            Ib('bell', 'Notifications, ${store.unreadNotes} new',
                size: 23, badge: store.unreadNotes, onTap: () => nav.go('notes')),
            const SizedBox(width: 9),
            const SwitchBtn(),
          ]),
        ),
        body: CustomScrollView(controller: _scroll, primary: false, slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: SearchLink('Search shoes, gadgets, drinks', onTap: () => nav.go('search')),
            ),
          ),
          PinnedHeaderSliver(
            child: Afloat([
              for (final c in ['All', for (final c in categories) c.name])
                Pill(c, on: c == _show, onTap: () => _open(c)),
            ]),
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _show == 'All' ? _all() : _only(_show),
            ),
          ),
          const UnderBar(),
        ]),
      );

  List<Widget> _all() => [
        _Feature(onTap: () => _list('Shoes')),
        Hd('New today', onTap: () => _list('New today')),
        Grid2([
          for (final i in const ['cush', 'buds', 'mini', 'teal']) ProductCard(i, rating: false),
        ]),
        Hd('Shops in Malete', top: 6, onTap: () => nav.go('shops')),
        HRow([for (final s in const ['campus', 'tobi', 'fola']) ShopCard(s, width: 312)]),
        _Shelf(onTap: () => _list('Under ₦5,000')),
        const Hd('More to explore'),
        Grid2([
          for (final i in const ['head', 'sun', 'pack', 'navy']) ProductCard(i, rating: false),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: small('Shops, prices and reviews are samples.', align: TextAlign.center),
        ),
      ];

  /// The best few of one category, without leaving the page.
  List<Widget> _only(String name) {
    final items = itemsIn(name);
    return [
      Hd(name, top: 8, onTap: () => _list(name)),
      Grid2([
        for (final p in items.take(_few)) ProductCard(p.id, key: ValueKey(p.id), rating: false),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Btn(
          items.length > _few ? 'See all ${items.length}' : 'Filter by price and size',
          style: BtnStyle.soft,
          onTap: () => _list(name),
        ),
      ),
    ];
  }
}

/// The one big thing at the top: a shop front with its cloth out and its lamp on.
class _Feature extends StatelessWidget {
  const _Feature({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        label: 'Bright shoes, just in. From ₦9,500 at Fola Wears',
        child: Column(children: [
          Container(
            height: (MediaQuery.sizeOf(context).height * .29).clamp(196, 250),
            clipBehavior: Clip.hardEdge,
            decoration: const BoxDecoration(gradient: tile),
            child: LayoutBuilder(
              builder: (_, b) => Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  right: -b.maxWidth * .05,
                  bottom: 14,
                  child: Pic(
                    'slip-y3',
                    maxW: b.maxWidth * .88,
                    maxH: b.maxHeight - 34,
                    shadow: .5,
                    drop: 14,
                  ),
                ),
                const Positioned(left: -8, right: -8, top: 0, child: Awning()),
              ]),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 13, 16, 14),
            color: C.panel,
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: tx('Bright shoes, just in', 25, 700, C.ink, -.8, 1.15),
                  ),
                  const SizedBox(height: 2),
                  tx('From ₦9,500 at Fola Wears', 16, 450, C.soft, 0, 1.3),
                ]),
              ),
              const SizedBox(width: 12),
              const Ic('right', size: 24, color: C.lamp),
            ]),
          ),
        ]),
      );
}

/// Small things standing on a shelf.
class _Shelf extends StatelessWidget {
  const _Shelf({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(20, 34, 20, 0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: C.panel, borderRadius: doorway(32, 14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Hd('Under ₦5,000', top: 16, onTap: onTap),
          HRow(gap: 26, pad: const EdgeInsets.fromLTRB(22, 8, 22, 26), [
            for (final (id, h) in const [
              ('carrot', 126.0),
              ('mug', 78.0),
              ('orange', 126.0),
              ('hat', 56.0),
              ('case', 122.0),
            ])
              Tap(
                onTap: () => context.nav.go('product', [id]),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 88),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      height: 132,
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        widthFactor: 1,
                        child: Pic(products[id]!.images.first, maxH: h),
                      ),
                    ),
                    const SizedBox(height: 14),
                    tx(products[id]!.name, 15.5, 450, C.soft, 0, 1.3),
                    const SizedBox(height: 1),
                    tx(naira(products[id]!.price), 18, 700, null, -.4),
                  ]),
                ),
              ),
          ]),
        ]),
      );
}
