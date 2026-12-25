import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/stock.dart';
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
  void _list(String name) => nav.go('list', [name]);

  @override
  Widget build(BuildContext context) {
    final fresh = newest(4), first = fresh.firstOrNull;
    final cheap = itemsIn('Under ₦5,000').where((p) => !p.sold).take(6).toList();
    final more = favourites(4, not: {for (final p in fresh) p.id});
    final open = shops.values.toList()
      ..sort((a, b) => a.open == b.open ? b.rating.compareTo(a.rating) : a.open ? -1 : 1);
    return Pg(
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
                      const Logo(size: 29),
                      const SizedBox(width: 9),
                      heading('Malete', 29, ls: -1, lh: 1.1),
                    ]),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Ib('msg', 'Messages, ${store.unreadMessages} new',
                bare: true, badge: store.unreadMessages, onTap: () => nav.go('messages')),
            Ib('bell', 'Notifications, ${store.unreadBells} new',
                bare: true, size: 23, badge: store.unreadBells, onTap: () => nav.go('notes')),
            const SizedBox(width: 6),
            const SwitchBtn(),
          ]),
        ),
        body: Scroll([
          const SizedBox(height: 4),
          SearchLink('Search shoes, gadgets, drinks', onTap: () => nav.go('search')),
          const SizedBox(height: 18),
          const CategoryRow(),
          const SizedBox(height: 20),
          if (samplesInShop)
            _Feature(onTap: () => _list('Shoes'))
          else if (first != null)
            _New(first),
          Hd('Shops in Malete', top: 30, link: 'See all', onTap: () => nav.go('shops')),
          HRow([for (final s in open.take(6)) ShopCard(s.id, width: 284)]),
          if (fresh.isNotEmpty) ...[
            Hd('Just in', top: 30, link: 'See all', onTap: () => _list('New today')),
            Grid2([for (final p in fresh) ProductCard(p.id, under: Under.shop)]),
          ],
          if (cheap.isNotEmpty) ...[
            Hd('Under ₦5,000', top: 4, link: 'See all', onTap: () => _list('Under ₦5,000')),
            HRow([
              for (final p in cheap)
                SizedBox(width: 138, child: ProductCard(p.id, height: 138, under: Under.nothing)),
            ]),
          ],
          if (more.isNotEmpty) ...[
            const Hd('More to explore'),
            Grid2([for (final p in more) ProductCard(p.id, under: Under.shop)]),
          ],
          const SizedBox(height: 8),
        ]),
      );
  }
}

/// The newest thing in the shops, big.
class _New extends StatelessWidget {
  const _New(this.p);
  final Product p;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Tap(
          onTap: () => context.nav.go('product', [p.id]),
          label: 'Just in: ${p.name}, ${naira(p.price)}',
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: C.door, borderRadius: rounded(24)),
            child: LayoutBuilder(
              builder: (_, b) => Stack(alignment: Alignment.centerLeft, children: [
                Positioned(right: 0, top: 0, bottom: 0, width: b.maxWidth * .47, child: Cover(p.images.first)),
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: 176, maxWidth: b.maxWidth * .53),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 14, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        tx('Just in', 15, 650, C.on),
                        Text(
                          p.name,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: ts(23, w: 750, c: C.on, ls: -.6, lh: 1.12),
                        ),
                        const SizedBox(height: 5),
                        tx(naira(p.price), 16, 600, C.on),
                        const SizedBox(height: 13),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(color: C.plate, borderRadius: rounded(12)),
                          child: tx('See it', 15, 700, C.plateInk, 0, 1.3),
                        ),
                      ],
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}

/// The one big thing on the page.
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
            constraints: const BoxConstraints(minHeight: 176),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: C.door, borderRadius: rounded(24)),
            child: LayoutBuilder(
              builder: (_, b) => Stack(alignment: Alignment.centerLeft, children: [
                Positioned(
                  right: -b.maxWidth * .08,
                  bottom: 14,
                  child: Pic('slip-y3', maxW: b.maxWidth * .61, maxH: 150, shadow: .3, drop: 10),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 0, 20),
                  child: SizedBox(
                    width: b.maxWidth * .47,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      // Two lines, however narrow the phone is.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: tx('Bright shoes,\njust in', 24, 750, C.on, -.7, 1.1),
                      ),
                      const SizedBox(height: 5),
                      tx('From ₦9,500', 15.5, 550, C.on, 0, 1.3),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                        decoration: BoxDecoration(color: C.plate, borderRadius: rounded(12)),
                        child: tx('Shop shoes', 15, 700, C.plateInk, 0, 1.3),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
}
