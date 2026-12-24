import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../logic/chats.dart';
import '../logic/search.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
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
                Pill(c, over: true, on: c == _show, onTap: () => _open(c)),
            ]),
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _show == 'All' ? _all() : _only(_show),
            ),
          ),
          const UnderGlass(),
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

/// The one big thing at the top: shoes in a lit doorway.
class _Feature extends StatelessWidget {
  const _Feature({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Tap(
          onTap: onTap,
          label: 'Bright shoes, just in. From ₦9,500 at Fola Wears',
          child: Container(
            height: (MediaQuery.sizeOf(context).height * .43).clamp(300, 356),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: C.violet, borderRadius: BorderRadius.circular(36)),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.15,
              child: LayoutBuilder(builder: (_, b) {
                final w = b.maxWidth;
                return Stack(alignment: Alignment.topCenter, children: [
                  Positioned(
                    bottom: 0,
                    child: Arch(
                      width: w * .74,
                      height: b.maxHeight * .66,
                      bottom: 0,
                      lower: 0,
                      light: const RadialGradient(
                        center: Alignment(0, -.1),
                        radius: .8,
                        colors: [Color(0xFF7A6BD6), Color(0xFF493D8F)],
                      ),
                      child: const SizedBox(),
                    ),
                  ),
                  Positioned(
                    bottom: 26,
                    child: Pic('slip-y3', maxW: w * .86, maxH: b.maxHeight * .54, shadow: .4, drop: 16),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 0),
                    child: Column(children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: tx('Bright shoes, just in', 29, 700, C.on, -1, 1.1),
                      ),
                      const SizedBox(height: 6),
                      tx('From ₦9,500 at Fola Wears', 16, 450, C.on, 0, 1.3, TextAlign.center),
                    ]),
                  ),
                ]);
              }),
            ),
          ),
        ),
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
        decoration: BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(36)),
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
