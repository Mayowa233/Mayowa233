import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../logic/chats.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/icons.dart';
import '../widgets/pic.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store;
    final wide = MediaQuery.sizeOf(context).width, narrow = wide <= 350;
    void list(String name) => nav.go('list', [name]);
    return Pg(
      top: Padding(
        padding: EdgeInsets.fromLTRB(narrow ? 16 : 20, 8, 12, 8),
        child: Row(children: [
          if (!narrow) ...[const Logo(), const SizedBox(width: 8)],
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: heading('Malete Marketplace', 21, ls: -.5),
              ),
            ),
          ),
          Ib('msg', 'Messages, ${store.unreadMessages} new',
              badge: store.unreadMessages, onTap: () => nav.go('messages')),
          Ib('bell', 'Notifications, ${store.unreadNotes} new',
              size: 26, badge: store.unreadNotes, onTap: () => nav.go('notes')),
        ]),
      ),
      body: Scroll([
        SearchLink('Search shoes, gadgets, drinks', onTap: () => nav.go('search')),
        _Banners(width: wide),
        const CategoryDoors(),
        Hd('New today', onTap: () => list('New today')),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: const [
              Expanded(
                flex: 56,
                child: ProductCard('cush', height: 334, colours: false, rating: false),
              ),
              SizedBox(width: 14),
              Expanded(
                flex: 40,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProductCard('buds', height: 122, scale: .9, colours: false, rating: false),
                    SizedBox(height: 14),
                    ProductCard('mini', height: 122, scale: .84, colours: false, rating: false),
                  ],
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 26),
        ColoredBox(
          color: C.ink,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 8),
              child: Row(children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: tx('Under ₦5,000', 22, 700, C.white, -.6, 1.15),
                  ),
                ),
                Lk('See all', color: const Color(0xFFC9C1EC), onTap: () => list('Under ₦5,000')),
              ]),
            ),
            HRow(gap: 26, pad: const EdgeInsets.fromLTRB(24, 4, 24, 24), [
              for (final (id, h) in const [
                ('carrot', 126.0),
                ('mug', 78.0),
                ('orange', 126.0),
                ('hat', 56.0),
                ('case', 122.0),
              ])
                Tap(
                  onTap: () => nav.go('product', [id]),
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
                      const SizedBox(height: 12),
                      tx(products[id]!.name, 15, 400, const Color(0xFFD9D6E2)),
                      tx(naira(products[id]!.price), 17, 700, C.white),
                    ]),
                  ),
                ),
            ]),
          ]),
        ),
        Hd('Shops in Malete', onTap: () => nav.go('shops')),
        HRow([for (final s in const ['campus', 'tobi', 'fola']) ShopCard(s, width: 300)]),
        const Hd('More to explore'),
        Grid2([
          for (final i in const ['teal', 'head', 'sun', 'pack']) ProductCard(i, rating: false),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: small('Shops, prices and reviews are samples.', size: 13.5, align: TextAlign.center),
        ),
      ]),
    );
  }
}

/// The two large banners. They snap into place when swiped.
class _Banners extends StatelessWidget {
  const _Banners({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    // Wide enough to read, narrow enough to show that there is another one.
    final w = (width - 56).clamp(250.0, 334.0);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: _Snap(w + 12),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(spacing: 12, children: [
        _banner(
          w,
          title: 'Bright shoes, just in',
          text: 'From ₦9,500\nat Fola Wears',
          button: 'See shoes',
          color: C.violet,
          onTap: () => nav.go('list', ['Shoes']),
          art: [
            Positioned(
              right: -46,
              top: 0,
              child: Drawing(const Size(230, 214), (c) {
                Paint p(int color) => Paint()
                  ..color = Color(color)
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 22;
                c.drawPath(svgPath('M112 222V92a58 58 0 0 1 116 0V222'), p(0xFF473B82));
                c.drawPath(svgPath('M6 222V92a58 58 0 0 1 116 0V222'), p(0xFF6D60AE));
              }),
            ),
            const Positioned(
              right: 8,
              bottom: 16,
              child: Pic('slip-y3', maxW: 196, shadow: .35, drop: 12),
            ),
          ],
        ),
        _banner(
          w,
          title: 'Sound for your room',
          text: '₦12,000 for three\nat Tobi Gadgets',
          button: 'See speakers',
          color: C.ink,
          onTap: () => nav.go('product', ['spk']),
          art: const [
            Positioned(
              right: 18,
              bottom: 22,
              child: Pic('mini-speakers', maxW: 158, shadow: .35, drop: 12),
            ),
          ],
        ),
      ]),
    );
  }

  Widget _banner(
    double w, {
    required String title,
    required String text,
    required String button,
    required Color color,
    required VoidCallback onTap,
    required List<Widget> art,
  }) =>
      Tap(
        onTap: onTap,
        child: Container(
          width: w,
          height: 214,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22)),
          child: Stack(children: [
            ...art,
            Padding(
              padding: const EdgeInsets.all(20),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.1,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 170),
                    child: tx(title, 25, 700, C.white, -.7, 1.06),
                  ),
                  const SizedBox(height: 8),
                  tx(text, 14.5, 400, const Color(0xFFE7E3F6), 0, 1.35),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                    decoration: BoxDecoration(
                      color: C.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: tx(button, 15, 650),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      );
}

/// Stops scrolling at the start of an item.
class _Snap extends ScrollPhysics {
  const _Snap(this.step, {super.parent});
  final double step;

  @override
  _Snap applyTo(ScrollPhysics? ancestor) => _Snap(step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (position.outOfRange) return super.createBallisticSimulation(position, velocity);
    final tolerance = toleranceFor(position);
    var page = position.pixels / step;
    if (velocity.abs() > tolerance.velocity) page += velocity > 0 ? .5 : -.5;
    final to = (page.round() * step).clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((to - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, to, velocity, tolerance: tolerance);
  }

  @override
  bool get allowImplicitScrolling => false;
}
