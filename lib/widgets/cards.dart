import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../logic/cart.dart';
import '../logic/chats.dart';
import '../logic/samples.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import 'common.dart';
import 'doors.dart';
import 'icons.dart';
import 'pic.dart';

/// A coloured tile with a rounded, door-shaped top.
class Arch extends StatelessWidget {
  const Arch({
    super.key,
    this.width,
    required this.height,
    required this.color,
    required this.child,
    this.top,
    this.bottom = 9,
    this.lower = 6,
    this.align = Alignment.center,
    this.light,
  });
  final double? width, top;
  final double height, bottom, lower;
  final Color color;

  /// The light inside, if it isn't a soft lamp in the tile's own colour.
  final Gradient? light;
  final Widget? child;
  final Alignment align;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        padding: EdgeInsets.only(top: lower),
        alignment: align,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: light ?? lamp(color),
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(top ?? (width ?? height) / 2),
            bottom: Radius.circular(bottom),
          ),
        ),
        child: child,
      );
}

/// A small arch with an item in it, for lists.
class Thumb extends StatelessWidget {
  const Thumb(this.item, {super.key, required this.w, required this.h, this.dim = false, this.more = 0});
  final CartItem item;
  final double w, h;
  final bool dim;

  /// How many other items there are.
  final int more;

  @override
  Widget build(BuildContext context) {
    final p = products[item.id]!;
    final arch = Opacity(
      opacity: dim ? .45 : 1,
      child: Arch(
        width: w,
        height: h,
        color: p.tone.color,
        lower: p.full ? 0 : h * .09,
        child: p.full
            ? SizedBox.expand(child: Image.asset('assets/img/${p.images.first}.webp', fit: BoxFit.cover, excludeFromSemantics: true))
            : ItemPic(item, maxW: w * .77, maxH: h * .67),
      ),
    );
    if (more == 0) return arch;
    return Stack(clipBehavior: Clip.none, children: [
      arch,
      Positioned(
        right: -5,
        bottom: -4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: C.raised,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: C.page, width: 2),
          ),
          child: tx('+$more', 13, 700, C.ink, 0, 1.2),
        ),
      ),
    ]);
  }
}

/// The round heart on a product photo.
class SaveBtn extends StatelessWidget {
  const SaveBtn(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, on = context.store.saved.contains(id);
    return Tap(
      onTap: () => nav.toggleSaved(id),
      label: 'Save ${products[id]!.name}',
      selected: on,
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: C.lift, shape: BoxShape.circle),
            child: Ic('heart', size: 19, color: on ? C.link : C.ink, fill: on),
          ),
        ),
      ),
    );
  }
}

/// A product in a grid. Photos can be swiped.
class ProductCard extends StatefulWidget {
  const ProductCard(this.id, {super.key, this.height = 172, this.scale = 1, this.colours = true, this.rating = true, this.shop = true});
  final String id;
  final double height, scale;

  /// Which details to show under the photo.
  final bool colours, rating, shop;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  int _at = 0;

  /// How wide a photo is, as a share of its tile. Seen from below, shoes are narrower.
  double _share(Product p, String photo) => p.codes.isNotEmpty && photo.endsWith('2')
      ? .44
      : p.codes.isNotEmpty && photo.endsWith('4')
          ? .66
          : p.width / 100;

  @override
  Widget build(BuildContext context) {
    final p = products[widget.id]!, nav = context.nav;
    final photos = p.variants.isNotEmpty && !p.mixed ? p.variants : p.photos();
    Widget photo(String n) => p.full
        ? SizedBox.expand(
            child: Image.asset('assets/img/$n.webp', fit: BoxFit.cover, excludeFromSemantics: true),
          )
        : LayoutBuilder(
            builder: (_, b) => Center(
              child: Pic(
                n,
                maxW: b.maxWidth * _share(p, n) * widget.scale,
                maxH: widget.height * .92,
                shadow: .14,
              ),
            ),
          );
    return Stack(children: [
      Tap(
        onTap: () => nav.go('product', [p.id]),
        label: '${p.name}, ${naira(p.price)}',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            height: widget.height,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: lamp(p.tone.color),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(fit: StackFit.expand, children: [
              if (photos.length == 1)
                photo(photos.first)
              else
                PageView(
                  onPageChanged: (i) => setState(() => _at = i),
                  children: [for (final n in photos) photo(n)],
                ),
              if (photos.length > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 9,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 5, children: [
                    for (var i = 0; i < photos.length; i++)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _at ? C.ink : const Color(0x55E9E6EF),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ]),
                ),
            ]),
          ),
          if (widget.colours && p.choosesColour)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Row(spacing: 6, children: [
                for (final c in p.colours)
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Color(colourHex[c]!),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x40FFFFFF)),
                    ),
                  ),
              ]),
            ),
          const SizedBox(height: 9),
          tx(p.name, 15, 450, null, 0, 1.25),
          const SizedBox(height: 2),
          tx(naira(p.price), 17, 700, null, -.2),
          if (widget.rating)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Rate(p.rating, '${p.count}', size: 13.5),
            ),
          if (p.sold || p.condition != 'New')
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: small(
                p.sold
                    ? 'Sold out'
                    : p.condition + (p.sizes.length == 1 ? ', size ${p.sizes.first} only' : ''),
                size: 13.5,
                c: C.ink,
                w: 600,
              ),
            )
          else if (widget.shop)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: small(shops[p.shop]!.name, size: 13.5),
            ),
        ]),
      ),
      Positioned(right: 4, top: 4, child: SaveBtn(p.id)),
    ]);
  }
}

/// A shop with three things from its window.
class ShopCard extends StatelessWidget {
  const ShopCard(this.id, {super.key, this.width, this.details = const [], this.visit = true, this.button});
  final String id;
  final double? width;
  final List<Widget> details;
  final bool visit;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final s = shops[id]!, nav = context.nav, tall = details.isNotEmpty ? 112.0 : 104.0;
    void open() => nav.go('shop', [id]);
    // With a button inside, each part is tapped on its own so both can be read out.
    Widget part(Widget child) => button == null ? child : Tap(onTap: open, child: child);
    final card = Container(
        width: width,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: C.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ExcludeSemantics(child: part(Row(spacing: 6, children: [
            for (final (i, d) in s.display.indexed)
              Expanded(
                child: Arch(
                  height: tall,
                  top: 46,
                  bottom: 8,
                  lower: 12,
                  color: [Tone.sky, Tone.sand, Tone.lilac][i].color,
                  child: LayoutBuilder(
                    builder: (_, b) => Pic(
                      products[d]!.photos().first,
                      maxW: b.maxWidth * math.min(products[d]!.width, 86) * .0086,
                      maxH: tall - 20,
                      shadow: .15,
                      drop: 4,
                    ),
                  ),
                ),
              ),
          ]))),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 11, 4, 3),
            child: Row(children: [
              Expanded(
                child: part(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ShopName(id, size: 17),
                  small(s.kind, size: 14),
                ])),
              ),
              if (button != null)
                button!
              else if (visit)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(
                    color: C.lilac,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: tx('Visit', 15, 650, C.link),
                ),
            ]),
          ),
          if (details.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
              child: Wrap(spacing: 14, runSpacing: 2, children: details),
            ),
        ]),
    );
    return button == null ? Tap(onTap: open, child: card) : card;
  }
}

/// A shop's name, with a tick if it was checked.
class ShopName extends StatelessWidget {
  const ShopName(this.id, {super.key, this.size = 16.5, this.tick = 18, this.w = 650});
  final String id;
  final double size, tick;
  final int w;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, spacing: 5, children: [
        Flexible(child: tx(shops[id]!.name, size, w, null, size > 20 ? -.7 : 0, 1.25)),
        if (shops[id]!.verified) Verified(size: tick),
      ]);
}

/// Green "Open now" or grey "Closed".
class OpenText extends StatelessWidget {
  const OpenText(this.shop, {super.key, this.hours = false});
  final Shop shop;
  final bool hours;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          TextSpan(
            text: shop.open ? 'Open now' : 'Closed',
            style: shop.open
                ? const TextStyle(color: C.green, fontWeight: FontWeight(650))
                : const TextStyle(color: C.mute),
          ),
          if (hours)
            TextSpan(text: ', ${shop.hours.toLowerCase()}', style: const TextStyle(color: C.mute)),
        ]),
        style: ts(hours ? 15.5 : 14.5, lh: 1.35),
      );
}

/// The shop's picture: one thing it sells, in an arch.
class ShopFace extends StatelessWidget {
  const ShopFace(this.id, {super.key, this.size = 56});
  final String id;
  final double size;

  @override
  Widget build(BuildContext context) => Arch(
        width: size,
        height: size * 1.1,
        color: shops[id]!.tone.color,
        lower: size * .1,
        child: Pic(
          products[shops[id]!.display.first]!.photos().first,
          maxW: size * .76,
          maxH: size * .68,
        ),
      );
}

/// Who a chat is with: a shop, the rider, or us.
class ChatFace extends StatelessWidget {
  const ChatFace(this.chat, {super.key, this.size = 54});
  final Chat chat;
  final double size;

  @override
  Widget build(BuildContext context) => switch (chat.kind) {
        ChatKind.shop => ShopFace(chat.id, size: size),
        ChatKind.rider => Arch(
            width: size,
            height: size * 1.1,
            color: Tone.sky.color,
            align: Alignment.bottomCenter,
            child: RiderFace(width: size * .9),
          ),
        ChatKind.help => Arch(
            width: size,
            height: size * 1.1,
            color: Tone.lilac.color,
            child: Logo(size: size * .6),
          ),
      };
}

/// Shop, rating and a button, on the product and order pages.
class ShopStrip extends StatelessWidget {
  const ShopStrip(this.id, {super.key, required this.button, required this.onTap, this.rating = true});
  final String id, button;
  final VoidCallback onTap;
  final bool rating;

  @override
  Widget build(BuildContext context) {
    final s = shops[id]!;
    return Row(children: [
      ShopFace(id),
      const SizedBox(width: 13),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ShopName(id, size: 17),
          if (rating) Rate(s.rating, '${s.count} shop reviews', size: 14.5),
          small(s.replies),
        ]),
      ),
      const SizedBox(width: 8),
      Pill(button, onTap: onTap, soft: true),
    ]);
  }
}

/// Doors to the first six categories.
class CategoryDoors extends StatelessWidget {
  const CategoryDoors({super.key, this.pad = const EdgeInsets.fromLTRB(20, 22, 20, 0)});
  final EdgeInsets pad;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    return HRow(pad: pad, [
      for (final c in categories.take(6))
        Tap(
          onTap: () => nav.go('list', [c.name]),
          child: SizedBox(
            width: 76,
            child: Column(children: [
              Arch(
                width: 76,
                height: 94,
                bottom: 10,
                lower: 0,
                color: c.tone.color,
                align: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 11),
                  child: Pic(
                    c.image,
                    maxW: const {'Drinks': 27.0, 'Shoes': 70.0, 'Bags': 68.0}[c.name] ?? 66,
                    maxH: 76,
                    shadow: .16,
                    drop: 4,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              tx(c.name, 14, 550, null, 0, 1.3, TextAlign.center),
            ]),
          ),
        ),
    ]);
  }
}

/// Something in the Saved tab.
class SavedCard extends StatelessWidget {
  const SavedCard(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final p = products[id]!, nav = context.nav;
    final cut = (oldPrices[id] ?? p.price) - p.price;
    final note = p.sold
        ? 'Sold out'
        : cut > 0
            ? '${naira(cut)} less now'
            : p.left == 1
                ? 'Only 1 left'
                : shops[p.shop]!.name;
    final noteColor = p.sold
        ? C.mute
        : cut > 0
            ? C.green
            : p.left == 1
                ? C.amber
                : C.mute;
    return Stack(clipBehavior: Clip.none, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: Tap(
            onTap: () => nav.go('product', [id]),
            label: '${p.name}, ${p.sold ? 'sold out' : naira(p.price)}',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Opacity(
                opacity: p.sold ? .5 : 1,
                child: Arch(
                  height: MediaQuery.sizeOf(context).width <= 350 ? 150 : 178,
                  top: 90,
                  bottom: 16,
                  lower: 22,
                  color: p.tone.color,
                  child: LayoutBuilder(
                    builder: (_, b) => Center(
                      child: Pic(
                        p.photos().first,
                        maxW: b.maxWidth * math.min(p.width * 1.05, 84) / 100,
                        maxH: 118,
                        shadow: .15,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              tx(p.name, 15.5, 450, p.sold ? C.mute : null, 0, 1.25),
              const SizedBox(height: 2),
              Text.rich(TextSpan(children: [
                TextSpan(
                  text: naira(p.price),
                  style: ts(17.5, w: 700, ls: -.2, c: p.sold ? C.mute : null),
                ),
                if (cut > 0) ...[
                  const TextSpan(text: '  '),
                  TextSpan(
                    text: naira(p.price + cut),
                    style: ts(14.5, w: 450, c: C.mute)
                        .copyWith(decoration: TextDecoration.lineThrough),
                  ),
                ],
              ])),
              small(note, size: 14, c: noteColor, w: noteColor == C.mute ? 400 : 600),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        BuyBtn(id, height: 46, size: 15),
      ]),
      Positioned(
        right: -8,
        top: -8,
        child: Tap(
          onTap: () => nav.unsave(id),
          label: 'Remove ${p.name} from saved',
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: C.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: C.line),
                ),
                child: const Ic('heart', size: 22, color: C.link, fill: true),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// Add to cart, In your cart, or Tell me when it's back.
class BuyBtn extends StatelessWidget {
  const BuyBtn(this.id, {super.key, this.height = 44, this.size = 15});
  final String id;
  final double height, size;

  @override
  Widget build(BuildContext context) {
    final p = products[id]!, nav = context.nav, store = context.store;
    final telling = store.tellMe.contains(id);
    if (p.sold) {
      return Btn(
        telling ? 'We’ll tell you' : 'Tell me when it’s back',
        onTap: () => nav.tellMeWhenBack(id),
        style: telling ? BtnStyle.done : BtnStyle.soft,
        icon: telling ? 'chk' : null,
        height: height,
        size: size,
        pad: 8,
      );
    }
    if (store.inCart(id)) {
      return Btn(
        'In your cart',
        onTap: () => nav.go('cart'),
        style: BtnStyle.done,
        icon: 'chk',
        height: height,
        size: size,
        pad: 8,
      );
    }
    return Btn(
      'Add to cart',
      onTap: () => nav.quickAdd(id),
      style: BtnStyle.soft,
      height: height,
      size: size,
      pad: 10,
    );
  }
}

/// A door picture, a title, a sentence and what to do next.
class Empty extends StatelessWidget {
  const Empty({super.key, required this.title, this.text, this.body, this.buttons = const [], this.art = const EmptyDoors(dashed: true), this.top = 30});
  final String title;
  final String? text;
  final Widget? body, art;
  final List<Widget> buttons;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(32, top, 32, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (art != null) ...[art!, const SizedBox(height: 18)],
          heading(title, 22, ls: -.5, align: TextAlign.center),
          const SizedBox(height: 8),
          if (text != null) tx(text!, 16, 400, C.mute, 0, 1.4, TextAlign.center),
          ?body,
          const SizedBox(height: 18),
          for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(height: 10), b],
        ]),
      );
}

/// Two products people like, for pages with nothing on them.
class Popular extends StatelessWidget {
  const Popular(this.ids, {super.key, this.title = 'Popular this week'});
  final List<String> ids;
  final String title;

  @override
  Widget build(BuildContext context) => Column(children: [
        Hd(title),
        Grid2([for (final i in ids) ProductCard(i)]),
      ]);
}

extension AboutPic on BuildContext {
  /// The small picture of what a chat or notification is about.
  Widget? thumbFor(About? a, {double w = 44, double h = 50}) {
    final i = store.itemFor(a);
    return i == null ? null : Thumb(i, w: w, h: h);
  }
}
