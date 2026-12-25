import 'package:flutter/widgets.dart';

import '../logic/chats.dart';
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
            Ib('bell', 'Notifications, ${store.unreadNotes} new',
                bare: true, size: 23, badge: store.unreadNotes, onTap: () => nav.go('notes')),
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
          _Feature(onTap: () => _list('Shoes')),
          Hd('Shops in Malete', top: 30, link: 'See all', onTap: () => nav.go('shops')),
          HRow([for (final s in const ['campus', 'fola', 'tobi', 'step']) ShopCard(s, width: 284)]),
          Hd('New today', top: 30, link: 'See all', onTap: () => _list('New today')),
          Grid2([
            for (final i in const ['cush', 'buds', 'mini', 'teal'])
              ProductCard(i, under: Under.shop),
          ]),
          Hd('Under ₦5,000', top: 4, link: 'See all', onTap: () => _list('Under ₦5,000')),
          HRow([
            for (final i in const ['carrot', 'mug', 'orange', 'hat', 'case'])
              SizedBox(width: 138, child: ProductCard(i, height: 138, under: Under.nothing)),
          ]),
          const Hd('More to explore'),
          Grid2([
            for (final i in const ['head', 'sun', 'pack', 'navy'])
              ProductCard(i, under: Under.shop),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: small('Shops, prices and reviews are samples.', align: TextAlign.center),
          ),
        ]),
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
