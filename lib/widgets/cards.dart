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

/// A small tile with an item on it, for lists.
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
    final photo = Opacity(
      opacity: dim ? .45 : 1,
      child: Tile(
        photo: p.photos(item.colour).first,
        width: w,
        height: h,
        r: w > 66 ? 16 : 13,
        child: p.full
            ? SizedBox.expand(child: Image.asset('assets/img/${p.images.first}.webp', fit: BoxFit.cover, excludeFromSemantics: true))
            : ItemPic(item, maxW: w * .82, maxH: h * .78),
      ),
    );
    if (more == 0) return photo;
    return Stack(clipBehavior: Clip.none, children: [
      photo,
      Positioned(
        right: -5,
        bottom: -4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: C.ink,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: C.page, width: 2),
          ),
          child: tx('+$more', 13, 700, C.page, 0, 1.2),
        ),
      ),
    ]);
  }
}

/// The heart in the corner of a photo.
class SaveBtn extends StatelessWidget {
  const SaveBtn(this.id, {super.key, this.label, this.onTap});
  final String id;

  /// Read out in place of "Save" and the name.
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, on = context.store.saved.contains(id);
    return Tap(
      onTap: onTap ?? () => nav.toggleSaved(id),
      label: label ?? 'Save ${products[id]!.name}',
      selected: label == null ? on : null,
      child: SizedBox.square(
        dimension: 46,
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Color(0xE6FFFEFC), shape: BoxShape.circle),
            child: Ic('heart', size: 20, color: on ? C.heart : C.tileInk, fill: on),
          ),
        ),
      ),
    );
  }
}

/// A product in a grid: its photo, price and name. Other photos can be swiped to.
class ProductCard extends StatefulWidget {
  const ProductCard(this.id, {super.key, this.height = 178, this.under = Under.rating});
  final String id;
  final double height;

  /// What the last line says.
  final Under under;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

enum Under { rating, shop, nothing }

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
                maxW: b.maxWidth * math.min(_share(p, n), .84),
                maxH: widget.height * .76,
                shadow: .17,
                drop: 6,
              ),
            ),
          );
    return Stack(children: [
      Tap(
        onTap: () => nav.go('product', [p.id]),
        label: '${p.name}, ${naira(p.price)}',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tile(
            photo: photos[math.min(_at, photos.length - 1)],
            height: widget.height,
            r: 20,
            child: Stack(fit: StackFit.expand, children: [
              if (photos.length == 1)
                photo(photos.first)
              else
                PageView(
                  onPageChanged: (i) => setState(() => _at = i),
                  children: [for (final n in photos) photo(n)],
                ),
              // Only for someone who has started to swipe.
              if (_at > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 10,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 5, children: [
                    for (var i = 0; i < photos.length; i++)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _at ? C.plateInk : const Color(0x402E1A18),
                          shape: BoxShape.circle,
                        ),
                      ),
                  ]),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              tx(naira(p.price), 17.5, 750, null, -.3, 1.25),
              const SizedBox(height: 1),
              tx(p.name, 15.5, 450, C.soft, 0, 1.3),
              if (p.sold || p.condition != 'New')
                small(
                  p.sold
                      ? 'Sold out'
                      : p.condition + (p.sizes.length == 1 ? ', size ${p.sizes.first} only' : ''),
                  size: 14,
                ),
              if (widget.under == Under.rating)
                Rate(p.rating, '${p.count}', size: 14)
              else if (widget.under == Under.shop)
                small(shops[p.shop]!.name, size: 14),
            ]),
          ),
        ]),
      ),
      Positioned(right: 3, top: 3, child: SaveBtn(p.id)),
    ]);
  }
}

/// The shop's own picture, or a drawing of a shop with its name on the sign.
class ShopPhoto extends StatelessWidget {
  const ShopPhoto(this.id, {super.key, required this.width, required this.height, this.r = 0});
  final String id;
  final double width, height, r;

  static const _sign = Rect.fromLTRB(264, 128, 696, 205);

  @override
  Widget build(BuildContext context) {
    final s = shops[id]!, name = s.photo ?? 's-shop';
    final k = FillPic.scale(name, width, height), all = imgSizes[name]! * k;
    final photo = FillPic(name, width: width, height: height);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: rounded(r),
        child: s.photo != null || width < 150
            ? photo
            : Stack(children: [
                photo,
                Positioned.fromRect(
                  rect: Rect.fromLTRB(_sign.left * k, _sign.top * k, _sign.right * k, _sign.bottom * k)
                      .shift(Offset((width - all.width) / 2, (height - all.height) / 2))
                      .deflate(8 * k),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(s.name, style: ts(64 * k, w: 750, ls: -1.2 * k, lh: 1, c: C.main), textScaler: TextScaler.noScaling),
                  ),
                ),
              ]),
      ),
    );
  }
}

/// A shop: its picture, its name and what buyers think of it.
class ShopCard extends StatelessWidget {
  const ShopCard(this.id, {super.key, this.width, this.height = 158, this.details = const [], this.button});
  final String id;
  final double? width;
  final double height;
  final List<Widget> details;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final s = shops[id]!, nav = context.nav;
    void open() => nav.go('shop', [id]);
    // With a button inside, each part is tapped on its own so both can be read out.
    Widget part(Widget child) => button == null ? child : Tap(onTap: open, child: child);
    final card = Container(
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: rounded(22),
        border: Border.all(color: C.line, width: 1.2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (_, b) {
          final photo = ShopPhoto(id, width: b.maxWidth, height: height);
          return ExcludeSemantics(child: part(photo));
        }),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 13, 12, 15),
          child: Row(children: [
            Expanded(
              child: part(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ShopName(id, size: 19.5),
                const SizedBox(height: 4),
                Wrap(spacing: 14, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Rate(s.rating, '${s.count} reviews', size: 15.5),
                  OpenText(s),
                ]),
                const SizedBox(height: 3),
                small('${s.kind}. ${s.area}.', size: 14.5),
                for (final d in details) Padding(padding: const EdgeInsets.only(top: 3), child: d),
              ])),
            ),
            const SizedBox(width: 8),
            button ?? const Ic('right', size: 22, width: 2.2, color: C.mute),
          ]),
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
  Widget build(BuildContext context) => Says(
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

/// The shop's picture in a small square, for lists.
class ShopFace extends StatelessWidget {
  const ShopFace(this.id, {super.key, this.size = 56});
  final String id;
  final double size;

  @override
  Widget build(BuildContext context) =>
      ShopPhoto(id, width: size, height: size, r: size * .28);
}

/// Who a chat is with: a shop, the rider, or us.
class ChatFace extends StatelessWidget {
  const ChatFace(this.chat, {super.key, this.size = 54});
  final Chat chat;
  final double size;

  @override
  Widget build(BuildContext context) => switch (chat.kind) {
        ChatKind.shop => ShopFace(chat.id, size: size),
        ChatKind.rider => Tile(
            width: size,
            height: size,
            r: size * .28,
            align: Alignment.bottomCenter,
            child: RiderFace(width: size * .9),
          ),
        ChatKind.help => Tile(
            color: C.deep,
            width: size,
            height: size,
            r: size * .28,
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
      Pill(button, onTap: onTap, toggles: false),
    ]);
  }
}

/// A picture for each of the first categories.
class CategoryRow extends StatelessWidget {
  const CategoryRow({super.key, this.pad = const EdgeInsets.symmetric(horizontal: 20)});
  final EdgeInsets pad;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    return HRow(pad: pad, gap: 11, [
      for (final c in categories)
        Tap(
          onTap: () => nav.go('list', [c.name]),
          child: SizedBox(
            width: 70,
            child: Column(children: [
              Tile(
                photo: c.image,
                width: 68,
                height: 68,
                r: 20,
                child: Pic(
                  c.image,
                  maxW: const {'Shoes': 58.0}[c.name] ?? 52,
                  maxH: 54,
                  shadow: .16,
                  drop: 3,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(fit: BoxFit.scaleDown, child: tx(c.name, 13.5, 550, C.soft, 0, 1.3)),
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
    final tall = MediaQuery.sizeOf(context).width <= 350 ? 150.0 : 178.0;
    return Stack(clipBehavior: Clip.none, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: Tap(
            onTap: () => nav.go('product', [id]),
            label: '${p.name}, ${p.sold ? 'sold out' : naira(p.price)}',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Opacity(
                opacity: p.sold ? .5 : 1,
                child: Tile(
                  photo: p.photos().first,
                  height: tall,
                  r: 20,
                  child: LayoutBuilder(
                    builder: (_, b) => Center(
                      child: Pic(
                        p.photos().first,
                        maxW: b.maxWidth * math.min(p.width, 84) / 100,
                        maxH: tall * .76,
                        shadow: .17,
                        drop: 6,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Says(TextSpan(children: [
                TextSpan(
                  text: naira(p.price),
                  style: ts(17.5, w: 750, ls: -.3, lh: 1.25, c: p.sold ? C.mute : null),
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
              const SizedBox(height: 1),
              tx(p.name, 15.5, 450, p.sold ? C.mute : C.soft, 0, 1.3),
              small(note, size: 14, c: noteColor, w: noteColor == C.mute ? 400 : 600),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        BuyBtn(id, height: 46, size: 15),
      ]),
      Positioned(
        right: 3,
        top: 3,
        child: SaveBtn(
          id,
          label: 'Remove ${p.name} from saved',
          onTap: () => nav.unsave(id),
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
          heading(title, 27, ls: -.9, lh: 1.15, align: TextAlign.center),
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
        Grid2([for (final i in ids) ProductCard(i, under: Under.shop)]),
      ]);
}

extension AboutPic on BuildContext {
  /// The small picture of what a chat or notification is about.
  Widget? thumbFor(About? a, {double w = 44, double h = 50}) {
    final i = store.itemFor(a);
    return i == null ? null : Thumb(i, w: w, h: h);
  }
}
