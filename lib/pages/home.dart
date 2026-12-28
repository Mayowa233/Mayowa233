import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../data/menu.dart' show dishes;
import '../data/models.dart';
import '../logic/chats.dart';
import '../logic/orders.dart';
import '../logic/picks.dart';
import '../logic/search.dart';
import '../logic/server.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../tour.dart' show Spot;
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/fetching.dart';
import '../widgets/icons.dart';
import '../widgets/pic.dart';
import '../widgets/reviews.dart';
import '../widgets/roller.dart';
import 'version.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends PageState<HomePage> {
  void _list(String name) => nav.go('list', [name]);

  @override
  void initState() {
    super.initState();
    every(60000, () => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final fresh = newest(4), rate = store.toRate(food: false);
    final picks = store.pickItems(), top = picks.take(6).toList();
    final cheap = store.pickItems((p) => p.price < 5000).take(6);
    // What the slider doesn't have comes first.
    final more = [...picks.skip(6), ...top].where((p) => !fresh.contains(p)).take(6);
    return Pg(
        top: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(children: [
            const BackBtn(),
            const SizedBox(width: 11),
            Expanded(
              child: Semantics(
                label: 'Malete Marketplace',
                excludeSemantics: true,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: heading('Malete', 28, ls: -.9, lh: 1.1),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Spot(
              'msg',
              child: Ib('msg', 'Messages, ${store.unreadMessages} new',
                  bare: true, badge: store.unreadMessages, onTap: () => nav.go('messages')),
            ),
            Spot(
              'bell',
              child: Ib('bell', 'Notifications, ${store.unreadBells} new',
                  bare: true, size: 23, badge: store.unreadBells, onTap: () => nav.go('notes')),
            ),
            const SizedBox(width: 6),
            const Spot('switch', child: SwitchBtn()),
          ]),
        ),
        body: Scroll(fresh: true, [
          const SizedBox(height: 4),
          const NewVersion(),
          if (!store.stocked) store.lost ? Unreachable(onTry: store.refresh) : const Bones()
          else if (products.isEmpty) const _Soon()
          else ...[
          Spot('search', child: SearchLink('Search shoes, gadgets, drinks', onTap: () => nav.go('search'))),
          const SizedBox(height: 18),
          const Spot('kinds', child: CategoryRow()),
          const SizedBox(height: 20),
          if (rate != null) ...[RateCard(rate, key: ValueKey(rate.id)), const SizedBox(height: 20)],
          if (top.isNotEmpty) Spot('items', child: ItemWheel(top)),
          const _Shops(),
          if (fresh.isNotEmpty) ...[
            Hd('Just in', top: 30, link: 'See all', onTap: () => _list('New today')),
            Grid2([for (final p in fresh) ProductCard(p.id, shop: true)]),
          ],
          if (cheap.isNotEmpty) ...[
            Hd('Under ₦5,000', top: 4, link: 'See all', onTap: () => _list('Under ₦5,000')),
            HRow([
              for (final p in cheap)
                SizedBox(width: 138, child: ProductCard(p.id, height: 138)),
            ]),
          ],
          if (more.isNotEmpty) ...[
            const Hd('More to explore'),
            Grid2([for (final p in more) ProductCard(p.id, shop: true)]),
          ],
          ],
          const SizedBox(height: 8),
        ]),
      );
  }
}

class _Shops extends StatelessWidget {
  const _Shops();

  @override
  Widget build(BuildContext context) {
    final l = context.store.pickShops().take(6);
    if (l.isEmpty) return const SizedBox();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Hd('Shops in Malete', top: 30, link: 'See all', onTap: () => context.nav.go('shops')),
      HRow([for (final s in l) ShopCard(s.id, width: 284)]),
    ]);
  }
}

/// Before the first shop has something on sale.
class _Soon extends StatelessWidget {
  const _Soon();

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, mine = context.store.who?.shop ?? false;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: ClipRRect(
          borderRadius: rounded(24),
          child: const Street(items: ['backpack', 'slip-y3'], side: ['sunglasses', 'headphones']),
        ),
      ),
      Empty(
        art: null,
        top: 26,
        title: 'New shops are on the way',
        text: 'Shoes, bags, gadgets and more from around Malete.',
        buttons: [
          Btn(mine ? 'Go to my shop' : 'Open a shop', onTap: () => nav.work(Side.shop)),
          if (dishes.isNotEmpty) Btn('Order food', style: BtnStyle.soft, onTap: () => nav.cross(Side.food)),
        ],
      ),
      const _Shops(),
    ]);
  }
}

/// Big things from the shops, rolling past by themselves.
class ItemWheel extends StatefulWidget {
  const ItemWheel(this.items, {super.key});
  final List<Product> items;

  @override
  State<ItemWheel> createState() => _ItemWheelState();
}

class _ItemWheelState extends State<ItemWheel> with Rolling<ItemWheel, Product> {
  @override
  List<Product> get things => widget.items;
  @override
  String idOf(Product p) => p.id;
  @override
  double get share => 1;
  @override
  Duration get stay => const Duration(milliseconds: 4200);

  @override
  Widget build(BuildContext context) {
    // Room for three lines of a name, however big the letters are.
    final tall = 186.0 * MediaQuery.textScalerOf(context).scale(10).clamp(10, 15) / 10;
    return Column(children: [
      SizedBox(height: tall, child: roller((context, i) => _Slide(thing(i)))),
      if (count > 1)
        Padding(
          padding: const EdgeInsets.only(top: 11),
          child: ExcludeSemantics(
            child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 6, children: [
              for (var i = 0; i < count; i++)
                AnimatedContainer(
                  duration: Duration(milliseconds: calm(context) ? 0 : 260),
                  width: i == place ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(color: i == place ? C.main : C.line, borderRadius: rounded(3)),
                ),
            ]),
          ),
        ),
    ]);
  }
}

/// One of them: what it is on the left, how it looks on the right.
class _Slide extends StatelessWidget {
  const _Slide(this.p);
  final Product p;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Tap(
          onTap: () => context.nav.go('product', [p.id]),
          label: '${p.name}, ${naira(p.price)}, ${p.count == 0 ? 'no reviews yet' : '${p.rating.toStringAsFixed(1)} stars'}',
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: C.door, borderRadius: rounded(24)),
            child: LayoutBuilder(
              builder: (_, b) => Stack(children: [
                Positioned(right: 0, top: 0, bottom: 0, width: b.maxWidth * .47, child: Cover(p.photos.first)),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: b.maxWidth * .53,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(
                            p.name,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: ts(22, w: 750, c: C.on, ls: -.6, lh: 1.12),
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(spacing: 6, children: [
                            const StarIcon(size: 16),
                            tx(p.count == 0 ? 'New' : '${p.rating.toStringAsFixed(1)} (${p.count})', 15.5, 650, C.on, 0, 1.3),
                          ]),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(fit: BoxFit.scaleDown, child: tx(naira(p.price), 18, 700, C.on, -.3, 1.3)),
                        const SizedBox(height: 1),
                        tx(shops[p.shop]!.name, 14, 450, C.on, 0, 1.3, null, 1),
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
