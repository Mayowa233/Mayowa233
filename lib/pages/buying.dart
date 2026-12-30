import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../data/times.dart';
import '../logic/account.dart';
import '../logic/cart.dart';
import '../logic/orders.dart';
import '../logic/phone.dart';
import '../logic/store.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/fields.dart';
import '../widgets/board.dart';
import '../widgets/icons.dart';
import '../widgets/dishes.dart';

/// The total and the button that moves things on.
class PayBar extends StatelessWidget {
  const PayBar(this.label, {super.key, required this.onTap, this.overTabs = false});
  final String label;
  final VoidCallback? onTap;

  /// The cart has the tabs under it. Two bars would be too much, so there it's only the button.
  final bool overTabs;

  @override
  Widget build(BuildContext context) {
    final total = naira(context.store.total);
    if (overTabs) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.paddingOf(context).bottom + 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: rounded(16),
            boxShadow: const [
              BoxShadow(color: Color(0x33301410), blurRadius: 18, offset: Offset(0, 6)),
            ],
          ),
          child: Btn(onTap == null ? label : '$label, $total', onTap: onTap),
        ),
      );
    }
    final narrow = MediaQuery.sizeOf(context).width <= 350;
    return Foot([
      SizedBox(width: narrow ? 4 : 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        tx('Total', 13.5, 500, null, 0, 1.25),
        tx(total, 21, 700, null, -.5, 1.2),
      ]),
      SizedBox(width: narrow ? 0 : 6),
      Expanded(child: Btn(label, onTap: onTap)),
    ]);
  }
}

/// Delivery, Pay, Done. Also used for the stages of an order. It's always one row: a long name gets smaller.
class Steps extends StatelessWidget {
  const Steps(this.names, this.at, {super.key, this.pad = const EdgeInsets.fromLTRB(20, 2, 20, 10), this.size = 13.5, this.bold = false});
  final List<String> names;
  final int at;
  final EdgeInsets pad;
  final double size;

  /// Makes only the present stage stand out.
  final bool bold;

  static const _gap = 6.0;

  /// The largest size, up to [size], at which every name fits its own part of the row.
  double _fit(BuildContext context, double width) {
    var most = 0.0;
    for (final n in names) {
      final p = TextPainter(
        text: TextSpan(text: n, style: ts(size, w: 700)),
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: TextDirection.ltr,
      )..layout();
      most = math.max(most, p.width);
      p.dispose();
    }
    final each = (width - _gap * (names.length - 1)) / names.length - 1;
    return most > each ? size * each / most : size;
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${names[at]}, step ${at + 1} of ${names.length}',
        excludeSemantics: true,
        child: Padding(
          padding: pad,
          child: LayoutBuilder(builder: (context, box) {
            final fits = _fit(context, box.maxWidth);
            return Row(spacing: _gap, children: [
              for (final (i, n) in names.indexed)
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    AnimatedContainer(
                      duration: Duration(milliseconds: calm(context) ? 0 : 300),
                      height: 5,
                      decoration: BoxDecoration(
                        color: i <= at ? context.skin.link : context.skin.line,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      n,
                      maxLines: 1,
                      softWrap: false,
                      style: ts(
                        fits,
                        w: bold ? (i == at ? 700 : 500) : (i <= at ? 650 : 500),
                        c: i == at || !bold && i <= at
                            ? context.skin.link
                            : context.skin.tint(i <= at ? C.ink : C.mute),
                      ),
                    ),
                  ]),
                ),
            ]);
          }),
        ),
      );
}

class CartPage extends StatelessWidget {
  const CartPage({super.key, required this.isTab});
  final bool isTab;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, n = store.cartCount;
    final count = Padding(
      padding: const EdgeInsets.only(right: 12),
      child: tx(n > 0 ? plural(n, 'item') : '', 16, 400, C.mute),
    );
    final all = store.groups(store.cart), ready = store.ready, trips = store.groups().length;
    final shut = all.where((g) => !g.shop.open).toList()..sort((a, b) => byOpening(a.shop.opensAt, b.shop.opensAt));
    Widget box(Parcel g) => Box(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      pad: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Tap(
          onTap: () => nav.go('shop', [g.shop.id]),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(children: [
              Expanded(child: ShopName(g.shop.id)),
              const Ic('right', size: 19, color: C.mute),
            ]),
          ),
        ),
        if (!g.shop.open) ClosedNote(g.shop.id, g.shop.hours, pad: const EdgeInsets.only(bottom: 8)),
        for (final i in g.items)
          i.undo != null ? _Undo(i) : i.gone ? _GoneRow(i) : _CartRow(i),
        if (trips > 1 && g.items.any(ready.contains)) _WayLine(g),
      ]),
    );
    final rows = [
      for (final g in all)
        if (g.shop.open) box(g),
    ];
    final later = [
      if (shut.isNotEmpty && ready.isNotEmpty) const Hd('Closed now', top: 26),
      for (final g in shut) box(g),
    ];
    final savedIds = [
      for (final id in store.savedItems)
        if (!store.inCart(id)) id,
    ].take(5).toList();
    final fromSaved = savedIds.isEmpty
        ? <Widget>[]
        : [
            const Hd('From your saved items'),
            HRow(pad: const EdgeInsets.fromLTRB(20, 0, 20, 26), [
              for (final id in savedIds)
                SizedBox(
                  width: 164,
                  child: ProductCard(id, key: ValueKey(id), height: 158),
                ),
            ]),
          ];
    return Pg(
      top: isTab ? TabBarTitle('Cart', right: count) : Bar('Cart', right: [count]),
      body: Scroll(n > 0
          ? [
              ...rows,
              if (ready.isNotEmpty) Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Money(
                    [
                      ('Items (${store.readyCount})', naira(store.subtotal)),
                      (_delivery(store), store.feeText),
                    ],
                    'Total',
                    naira(store.total),
                  ),
                  const SizedBox(height: 8),
                  if (store.anyLarge)
                    small('For large items, you agree on delivery with the shop.'),
                ]),
              ),
              ...later,
              ...fromSaved,
              const SizedBox(height: 8),
            ]
          : [
              ...rows,
              ...later,
              Empty(
                top: all.isEmpty ? 44 : 20,
                title: 'Your cart is empty',
                text: 'Add something you like and it shows here.',
                buttons: [Btn('Start shopping', onTap: () => nav.tab('home'))],
              ),
              ...fromSaved,
            ]),
      bottom: n > 0
          ? ready.isEmpty || store.early
              ? PayBar(store.early ? opensLater : store.closedShops.first.hours, overTabs: true, onTap: null)
              : PayBar('Checkout', overTabs: true, onTap: () => nav.loggedIn(() => nav.go('details')))
          : null,
    );
  }
}

/// On the button to pay, before launch day.
const opensLater = 'Opens on launch day';

/// Delivery from 2 shops
String _delivery(Store s) => s.deliveries > 1 ? 'Delivery from ${s.deliveries} shops' : 'Delivery';

/// How one shop's things come, and what that costs.
class _WayLine extends StatelessWidget {
  const _WayLine(this.group);
  final Parcel group;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final (icon, name, price) = switch (store.wayFor(group)) {
      Way.delivery => ('truck', 'Delivery', naira(store.deliveryFee)),
      Way.pickup => ('bag', 'Pick up', 'Free'),
      Way.seller => ('truck', 'Delivery', 'Agree with the shop'),
    };
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: context.skin.line))),
      child: Row(spacing: 10, children: [
        Ic(icon, size: 21, color: C.mute),
        Expanded(child: tx(name, 15.5, 500)),
        tx(price, 15.5, 650),
      ]),
    );
  }
}

/// Every shop they were buying from closed while they were here.
class _AllClosed extends StatelessWidget {
  const _AllClosed();

  @override
  Widget build(BuildContext context) {
    final l = context.store.closedShops, s = l.firstOrNull;
    return Pg(
      top: const Bar('Checkout'),
      body: Scroll([
        if (s != null)
          Empty(
            title: '${listed([for (final x in l) x.name])} ${l.length > 1 ? 'are' : 'is'} closed',
            text: '${s.opensAt == null || l.length > 1 ? '' : 'They open ${atText(s.opensAt!)}. '}Your items are still in your cart.',
            buttons: [Btn('Back to your cart', onTap: () => context.nav.go('cart'))],
          ),
      ]),
    );
  }
}

class _Undo extends StatelessWidget {
  const _Undo(this.item);
  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 2, bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(color: C.field, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          Expanded(
            child: tx(
              '${products[item.id]!.name} ${item.undo == 'removed' ? 'removed' : 'moved to saved'}',
              15,
            ),
          ),
          Lk('Undo', onTap: () => store.undoItem(item)),
        ]),
      ),
    );
  }
}

class _GoneRow extends StatelessWidget {
  const _GoneRow(this.item);
  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final p = products[item.id]!, store = context.store, nav = context.nav;
    return _RowShell(
      item: item,
      dim: true,
      children: [
        tx(p.name, 16, 550, C.mute, 0, 1.25),
        small(store.choiceText(item)),
        const SizedBox(height: 4),
        small(
          item.size != null ? '${cap(p.sizeText(item.size!))} is sold out' : 'Sold out',
          c: C.red,
        ),
        Wrap(spacing: 16, children: [
          if (item.size != null)
            Lk(p.sized ? 'Choose another size' : 'Choose another', onTap: () => nav.go('product', [p.id])),
          Lk('Remove', label: 'Remove ${p.name}', onTap: () => store.removeItem(item)),
        ]),
      ],
    );
  }
}

class _RowShell extends StatelessWidget {
  const _RowShell({required this.item, required this.children, this.dim = false});
  final CartItem item;
  final List<Widget> children;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final slim = MediaQuery.sizeOf(context).width <= 380;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tap(
          onTap: () => context.nav.go('product', [item.id]),
          label: products[item.id]!.name,
          child: Thumb(context.store.photoOf(item), w: slim ? 80 : 92, h: slim ? 94 : 104, dim: dim),
        ),
        SizedBox(width: slim ? 12 : 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      ]),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow(this.item);
  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final p = products[item.id]!, store = context.store, max = p.maxOf(item.size);
    final choice = store.choiceText(item);
    Widget step(String icon, String label, VoidCallback? onTap) => Tap(
          onTap: onTap,
          label: '$label ${p.name}',
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: Ic(
                icon,
                size: 20,
                width: 2.2,
                color: onTap == null ? C.outline : C.ink,
              ),
            ),
          ),
        );
    return _RowShell(item: item, children: [
      tx(p.name, 16, 550, null, 0, 1.25),
      small(choice.isEmpty ? p.condition : choice),
      const SizedBox(height: 2),
      Says(TextSpan(children: [
        TextSpan(text: naira(store.priceOf(item)), style: ts(18, w: 700, ls: -.3)),
        if (item.quantity > 1)
          TextSpan(text: '  ${naira(p.price)} each', style: ts(14, w: 450, c: C.mute)),
      ])),
      const SizedBox(height: 6),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [
          Board(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              step(
                'minus',
                'One less',
                item.quantity < 2 ? null : () => store.changeQuantity(item, -1),
              ),
              Semantics(
                liveRegion: true,
                label: 'Quantity ${item.quantity}',
                excludeSemantics: true,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 20),
                  child: tx('${item.quantity}', 16.5, 650, null, 0, 1.4, TextAlign.center),
                ),
              ),
              step(
                'plus',
                'One more',
                item.quantity >= max ? null : () => store.changeQuantity(item, 1),
              ),
            ]),
          ),
          Row(mainAxisSize: MainAxisSize.min, spacing: 14, children: [
            Lk('Save', label: 'Save ${p.name} for later', onTap: () => store.saveForLater(item)),
            Lk('Remove', label: 'Remove ${p.name}', onTap: () => store.removeItem(item)),
          ]),
        ],
      ),
      if (item.quantity >= max)
        Padding(padding: const EdgeInsets.only(top: 4), child: small('Only $max left', size: 14)),
    ]);
  }
}

/// Who gets the order and where, as typed at checkout.
class ForWhom extends StatelessWidget {
  const ForWhom({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, f = store.form;
    return WhoBox(f.name, [
      f.phone,
      if (store.anyDelivery) ...[
        f.address,
        f.landmark,
        if ((f.note ?? '').isNotEmpty) 'Note: ${f.note}',
      ],
    ]);
  }
}

class WhoBox extends StatelessWidget {
  const WhoBox(this.name, this.lines, {super.key, this.right, this.margin = formPad});
  final String name;
  final List<String> lines;
  final Widget? right;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Box(
        margin: margin,
        pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx(name, 16, 650, null, 0, 1.45),
              for (final l in lines)
                if (l.isNotEmpty) tx(l, 15.5, 400, C.soft, 0, 1.45),
            ]),
          ),
          ?right,
        ]),
      );
}

/// What happens with an item that's too big for a bike.
class LargeNote extends StatelessWidget {
  const LargeNote(this.shop, {super.key, this.margin = EdgeInsets.zero});
  final String shop;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Tip(
        icon: 'truck',
        size: 22,
        margin: margin,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          tx('Too big for our bikes', 16, 650),
          Text('You and $shop agree on delivery after you pay, or you pick it up.', style: tipStyle),
        ]),
      );
}

List<String> _steps(Store s) => [s.anyDelivery ? 'Delivery' : 'Pickup', 'Pay', 'Done'];

class DetailsPage extends StatefulWidget {
  const DetailsPage({super.key});
  @override
  State<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends PageState<DetailsPage> with Fields {
  bool? _edit;
  int? _address;

  @override
  List<String> get fieldOrder => [
        'name',
        'phone',
        if (store.anyDelivery) ...['address', 'landmark', if (store.form.note != null) 'note'],
      ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final f = store.form;
    if (f.name.isEmpty) f.name = store.who?.name ?? '';
    if (f.phone.isEmpty) f.phone = phoneText(store.who?.phone ?? '');
    // Adding an address fills the form in. Show that instead of the boxes.
    if (_edit == null || f.addressId != _address) {
      _edit = !f.ready || store.badFields().isNotEmpty;
      for (final k in ['name', 'phone', 'address', 'landmark', 'note']) {
        final c = text(k, f[k]);
        if (c.text != f[k]) c.text = f[k];
      }
    }
    _address = f.addressId;
  }

  @override
  void submit() {
    final messages = {
      'name': 'Enter your full name',
      'phone': phoneMessage,
      'address': store.deliveries > 0 ? 'Say where the biker should bring it' : 'Say where you live',
    };
    final bad = store.badFields();
    if (bad.isNotEmpty) {
      setState(() => _edit = true);
      check({for (final k in bad) k: messages[k]});
      return;
    }
    store.form.ready = true;
    store.changed();
    setState(() => _edit = false);
    nav.go('payment');
  }

  void _change() {
    if (store.anyDelivery && store.addresses.isNotEmpty) {
      nav.sheet((_) => AddressSheet(onPicked: () => setState(() => _edit = false)));
    } else {
      setState(() => _edit = true);
    }
  }

  Widget _box(String k, String label, FieldKind kind, {String? placeholder, String? tag}) =>
      field(
        k,
        label,
        kind: kind,
        placeholder: placeholder,
        tag: tag,
        start: store.form[k],
        onChanged: (v) {
          store.form[k] = v;
          store.keep();
        },
      );

  @override
  Widget build(BuildContext context) {
    final deliver = store.anyDelivery, bikes = store.deliveries > 0;
    final editing = _edit!, shut = store.closedShops;
    if (store.ready.isEmpty) return const _AllClosed();
    return Pg(
      top: Column(children: [const Bar('Checkout'), Steps(_steps(store), 0)]),
      body: Scroll([
        const Hd('How do you want to get it?', top: 18),
        for (final g in store.groups())
          Box(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
                child: Row(spacing: 5, children: [
                  for (final i in g.items.take(3)) Thumb(store.photoOf(i), w: 42, h: 46),
                  const SizedBox(width: 1),
                  Expanded(child: tx(g.shop.name, 16.5, 650)),
                ]),
              ),
              if (g.large)
                LargeNote(g.shop.name)
              else ...[
                Option(
                  on: store.wayFor(g) == Way.delivery,
                  title: 'Delivery',
                  lines: const ['Brought to your address'],
                  trail: tx(naira(store.deliveryFee), 16, 650),
                  onTap: () => store.setWay(g.shop.id, Way.delivery),
                ),
                if (g.shop.pickup) ...[
                  const SizedBox(height: 8),
                  Option(
                    on: store.wayFor(g) == Way.pickup,
                    title: 'Pick up',
                    lines: [g.shop.area],
                    trail: tx('Free', 16, 650),
                    onTap: () => store.setWay(g.shop.id, Way.pickup),
                  ),
                ],
              ],
            ]),
          ),
        if (shut.isNotEmpty)
          Tip(
            icon: 'clock',
            size: 22,
            child: Text(
              '${listed([for (final s in shut) s.name])} ${shut.length > 1 ? 'are closed. Their' : 'is closed. Its'} items stay in your cart.',
              style: tipStyle,
            ),
          ),
        Hd(
          bikes ? 'Where should it go?' : deliver ? 'Who is it for?' : 'Who is collecting?',
          link: 'Change',
          onTap: editing ? null : _change,
        ),
        if (editing)
          Padding(
            padding: formPad,
            child: AutofillGroup(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _box('name', 'Full name', FieldKind.name),
                _box('phone', 'Phone number', FieldKind.phone),
                if (deliver) ...[
                  _box('address', 'Hostel or house address', FieldKind.address),
                  _box(
                    'landmark',
                    'Nearest landmark',
                    FieldKind.text,
                    tag: 'optional',
                    placeholder: 'Such as a shop, gate or mosque',
                  ),
                  if (store.form.note != null)
                    _box('note', 'Note for the ${bikes ? 'biker' : 'shop'}', FieldKind.text, tag: 'optional')
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Lk('Add a note', onTap: () {
                        store.form.note = '';
                        store.changed();
                        after(50, () => focusField('note'));
                      }),
                    ),
                ],
              ]),
            ),
          )
        else
          const ForWhom(),
        const SizedBox(height: 20),
      ]),
      bottom: PayBar('Continue', onTap: submit),
    );
  }
}

/// One line in an order: picture, name, choice and price.
class ItemLine extends StatelessWidget {
  const ItemLine(this.photo, this.name, this.note, this.price, {super.key, this.onTap, this.w = 52, this.h = 56, this.round = false});

  /// Something in the cart.
  factory ItemLine.cart(Store store, CartItem i) => ItemLine(
        store.photoOf(i),
        products[i.id]!.name,
        [store.choiceText(i), if (i.quantity > 1) '${i.quantity} of them'].where((s) => s.isNotEmpty).join(', '),
        store.priceOf(i),
      );

  final String photo, name, note;
  final int price;
  final VoidCallback? onTap;
  final double w, h;
  final bool round;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        Thumb(photo, w: w, h: h, round: round),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tx(name, 15.5, 400, null, 0, 1.3),
            if (note.isNotEmpty) small(note, size: 14),
          ]),
        ),
        const SizedBox(width: 8),
        tx(naira(price), w > 52 ? 16.5 : 15.5, 650),
      ]),
    );
    return onTap == null ? row : Tap(onTap: onTap, child: row);
  }
}

/// Places an order, then opens what's next: the account to send money to, or the order itself.
mixin Buys<T extends StatefulWidget> on PageState<T> {
  bool buying = false;

  /// Paid for, and the next page is coming in.
  bool bought = false;

  /// Pays with what's in the wallet first.
  bool fromWallet = true;
  int walletPart(int total) => fromWallet ? store.fromWallet(total) : 0;

  /// What the button says.
  String payText(int total) {
    final rest = total - walletPart(total);
    return rest == 0 ? 'Pay from wallet' : 'Pay ${naira(rest)}';
  }

  Future<void> buy(Future<Bought> Function() job, {required String after}) async {
    if (buying) return;
    setState(() => buying = true);
    Bought? b;
    final here = nav.staying(), ok = await nav.attempt(() async => b = await job());
    if (ok && !here()) {
      // They went somewhere else while we waited, so they hear about it there.
      final id = b!.id;
      nav.toast(b!.sum > 0 ? 'Your order is waiting for your transfer' : 'Your order is placed', action: 'Open', onAction: () => nav.go('transfer', ['$id']));
    }
    if (!mounted) return;
    if (!ok || !here()) return setState(() => buying = false);
    bought = true;
    // Not before the next page is there, or a second tap would buy again.
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() => buying = false) : null);
    nav
      ..tab(after)
      ..go('transfer', ['${b!.id}']);
    Phone.askAlerts().ignore();
  }

  Widget walletRow(int total) {
    final has = store.mine?.wallet ?? 0;
    if (has == 0) return const SizedBox();
    return Box(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
      pad: const EdgeInsets.symmetric(horizontal: 4),
      child: Toggle(
        'Use your wallet',
        'You have ${naira(has)}',
        icon: 'cash',
        on: fromWallet,
        onTap: () => setState(() => fromWallet = !fromWallet),
      ),
    );
  }

  /// The last line of the sums, when the wallet pays a part.
  List<(String, String)> walletLine(int total) =>
      [if (walletPart(total) > 0) ('From your wallet', '−${naira(walletPart(total))}')];
}

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key});
  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends PageState<PaymentPage> with Buys {
  @override
  Widget build(BuildContext context) {
    final gs = store.groups(), total = store.total;
    if (gs.isEmpty) return bought ? const Pg(top: Bar('Checkout'), body: SizedBox()) : const _AllClosed();
    return Pg(
      top: Column(children: [const Bar('Checkout'), Steps(_steps(store), 1)]),
      body: Scroll([
        Hd('Check your order', top: 18, link: 'Edit cart', onTap: () => nav.go('cart')),
        for (final g in gs)
          _ShopPart(
            shop: g.shop.id,
            children: [
              _IconLine(
                store.wayFor(g) == Way.pickup ? 'bag' : 'truck',
                switch (store.wayFor(g)) {
                  Way.delivery => 'Delivery, ${naira(store.deliveryFee)}',
                  Way.pickup => 'Pick up, ${uncap(g.shop.area)}',
                  Way.seller => 'You agree on delivery with the shop',
                },
              ),
              for (final i in g.items) ItemLine.cart(store, i),
            ],
          ),
        Hd(
          store.deliveries > 0 ? 'Delivering to' : store.anyDelivery ? 'For' : 'Collecting',
          link: 'Change',
          onTap: nav.back,
        ),
        const ForWhom(),
        const SizedBox(height: 18),
        walletRow(total),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Money(
            [
              ('Items (${store.readyCount})', naira(store.subtotal)),
              (_delivery(store), store.feeText),
              ...walletLine(total),
            ],
            'To pay',
            naira(total - walletPart(total)),
          ),
        ),
      ]),
      bottom: Foot([
        Expanded(
          child: Btn(
            payText(total),
            busy: buying,
            onTap: () => buy(() => store.buyCart(wallet: fromWallet), after: 'home'),
          ),
        ),
      ]),
    );
  }
}

class _ShopPart extends StatelessWidget {
  const _ShopPart({required this.shop, required this.children});
  final String shop;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Box(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        pad: const EdgeInsets.fromLTRB(16, 6, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Align(alignment: Alignment.centerLeft, child: tx(shops[shop]!.name, 16.5, 650)),
          ),
          ...children,
        ]),
      );
}

class _IconLine extends StatelessWidget {
  const _IconLine(this.icon, this.text);
  final String icon, text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Ic(icon, size: 20, color: C.link),
          const SizedBox(width: 9),
          Expanded(
            child: tx(text, 15, 400, C.soft),
          ),
        ]),
      );
}

/// Grey label, bold value and something on the right.
class LabelRow extends StatelessWidget {
  const LabelRow(this.label, this.value, {super.key, this.right, this.big = false, this.first = false});
  final String label, value;
  final Widget? right;
  final bool big, first;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 66),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration:
            first ? null : BoxDecoration(border: Border(top: BorderSide(color: context.skin.line))),
        child: Row(children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                small(label),
                if (big)
                  FittedBox(fit: BoxFit.scaleDown, child: tx(value, 25, 700, null, .2, 1.3))
                else
                  tx(value, 17, 650),
              ],
            ),
          ),
          if (right != null) ...[const SizedBox(width: 8), right!],
        ]),
      );
}

/// Paying for an order: where to send the money, then that we're checking, then that it's done.
class TransferPage extends StatefulWidget {
  const TransferPage(this.id, {super.key});

  /// The payment.
  final int id;
  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends PageState<TransferPage> {
  @override
  void initState() {
    super.initState();
    // Counts down.
    every(1000, () => mounted ? setState(() {}) : null);
  }

  Future<void> _drop(Payment p) async {
    final here = nav.staying();
    if (await nav.attempt(() => store.dropPayment(p), done: 'Order cancelled') && here()) nav.back();
  }

  @override
  Widget build(BuildContext context) {
    final p = store.paymentBy(widget.id), orders = store.paidWith(widget.id);
    if (p == null) {
      return orders.any((o) => !o.cancelled)
          ? _Placed(orders)
          : Pg(
              top: const Bar('Pay'),
              body: Scroll([
                Empty(
                  title: 'This order was cancelled',
                  text: 'If you already sent the money, it goes into your wallet when it arrives.',
                  buttons: [
                    Btn('See your wallet', onTap: () => nav.swap('wallet')),
                    Btn('Get help', style: BtnStyle.soft, onTap: () => nav.askUs('My transfer')),
                  ],
                ),
              ]),
            );
    }
    final bank = store.mine?.bank, left = p.until.difference(store.now()).inSeconds.clamp(0, 3600);
    return Pg(
      top: Bar(p.said ? 'Checking your transfer' : 'Pay by transfer'),
      body: Scroll([
        if (p.said)
          const StatusBox(
            lead: Spinner(),
            title: 'We’re looking for it',
            text: 'Your order goes to the shop as soon as the money arrives. You can leave this page.',
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(children: [
            tx(p.said ? 'You sent' : 'Send exactly', 16, 400, C.mute),
            tx(naira(p.sum), 46, 700, null, -1.8, 1.15),
            if (p.wallet > 0) tx('and ${naira(p.wallet)} came from your wallet', 16, 400, C.mute),
          ]),
        ),
        if (bank != null)
          Box(
            margin: formPad,
            pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              LabelRow(
                'Account number',
                bank.number,
                big: true,
                first: true,
                right: CopyBtn(() => nav.copy(bank.number, 'Account number'), what: 'account number'),
              ),
              LabelRow('Bank', bank.bank),
              LabelRow('Account name', bank.name),
              LabelRow(
                'Write this as the description',
                p.ref,
                right: CopyBtn(() => nav.copy(p.ref, 'Description'), what: 'description'),
              ),
            ]),
          ),
        if (!p.said)
          Tip(
            icon: 'clock',
            size: 19,
            margin: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: rich(['We’re keeping your order for ', B(minSec(left))], style: tipStyle),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            p.said
                ? Lk('Get help', pad: 12, onTap: () => nav.askUs('Transfer ${p.ref}'))
                : Lk('Cancel order', color: C.red, pad: 12, onTap: () => _drop(p)),
          ]),
        ),
      ]),
      bottom: Foot([
        Expanded(
          child: p.said
              ? Btn('See your order', onTap: () => nav.seeOrders(orders))
              : Btn('I’ve sent the money', onTap: () => nav.sheet((_) => SentSheet(p))),
        ),
      ]),
    );
  }
}

/// Paid. The shops have it now.
class _Placed extends StatelessWidget {
  const _Placed(this.orders);
  final List<Order> orders;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, food = orders.first.food;
    final photos = [for (final o in orders) for (final l in o.lines) l.photo];
    final names = {for (final o in orders) o.shopName}.toList();
    final who = listed(names);
    // Shops that close soon answer in the morning.
    final by = orders.map((o) => o.answerBy).nonNulls.fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
    final soon = by == null || by.difference(store.now()).inMinutes <= 60;
    return Pg(
      top: const Bar(''),
      body: Scroll([
        const SizedBox(height: 6),
        if (food)
          Center(child: RoundPic(photos.first, size: 190))
        else
          PlacedDoors(photos.first, photos.elementAtOrNull(1)),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 22, 28, 22),
          child: Column(children: [
            heading('Order placed', 32, ls: -1, align: TextAlign.center),
            const SizedBox(height: 4),
            tx(
              '$who ${names.length == 1 ? 'has' : 'have'} your order and will answer ${soon ? 'within an hour' : 'before ${byText(by)}'}.',
              16.5,
              400,
              C.mute,
              0,
              1.45,
              TextAlign.center,
            ),
          ]),
        ),
        for (final o in orders)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Box(
              pad: const EdgeInsets.symmetric(horizontal: 4),
              child: RowLink(
                store.orderName(o),
                lead: food ? RoundPic(o.lines.first.photo, size: 54) : Thumb(o.lines.first.photo, w: 54, h: 58),
                sub: '${o.shopName}, ${o.id}',
                minHeight: 78,
                onTap: () => nav.openOrder(o.id),
              ),
            ),
          ),
        const SizedBox(height: 16),
      ]),
      bottom: Foot([
        Expanded(
          child: Btn(food ? 'Order more' : 'Keep shopping', style: BtnStyle.soft, onTap: () => nav.tab('home')),
        ),
        Expanded(child: Btn('Follow it', onTap: () => nav.seeOrders(orders))),
      ]),
    );
  }
}

/// A picture, a bold line and an explanation.
class StatusBox extends StatelessWidget {
  const StatusBox({super.key, required this.lead, required this.title, required this.text, this.warn = false});
  final Widget lead;
  final String title, text;
  final bool warn;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: warn ? context.skin.warn : context.skin.panel,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            lead,
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tx(title, 16.5, 650),
                tx(text, 15, 400, C.soft),
              ]),
            ),
          ]),
        ),
      );
}

