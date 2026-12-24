import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../logic/account.dart';
import '../logic/cart.dart';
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

/// The total and the button that moves things on.
class PayBar extends StatelessWidget {
  const PayBar(this.label, {super.key, required this.onTap, this.overTabs = false});
  final String label;
  final VoidCallback onTap;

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
            borderRadius: doorway(24),
            boxShadow: const [
              BoxShadow(color: Color(0x80100820), blurRadius: 18, offset: Offset(0, 6)),
            ],
          ),
          child: Btn('$label, $total', onTap: onTap),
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

/// Delivery, Payment, Done. Also used for the four stages of an order.
class Steps extends StatelessWidget {
  const Steps(this.names, this.at, {super.key, this.pad = const EdgeInsets.fromLTRB(20, 2, 20, 10), this.size = 13.5, this.bold = false});
  final List<String> names;
  final int at;
  final EdgeInsets pad;
  final double size;

  /// Makes only the present stage stand out.
  final bool bold;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '${names[at]}, step ${at + 1} of ${names.length}',
        excludeSemantics: true,
        child: Padding(
          padding: pad,
          child: Row(spacing: 6, children: [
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
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: tx(
                      n,
                      size,
                      bold ? (i == at ? 700 : 500) : (i <= at ? 650 : 500),
                      i == at || !bold && i <= at
                          ? context.skin.link
                          : i <= at
                              ? C.ink
                              : C.mute,
                    ),
                  ),
                ]),
              ),
          ]),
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
    final rows = [
      for (final g in store.groups(store.cart))
        Box(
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
            for (final i in g.items)
              i.undo != null ? _Undo(i) : i.gone ? _GoneRow(i) : _CartRow(i),
          ]),
        ),
    ];
    final savedIds = [
      for (final id in store.saved)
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
                  child: ProductCard(id, key: ValueKey(id), height: 164, rating: false),
                ),
            ]),
          ];
    return Pg(
      top: isTab ? TabBarTitle('Cart', right: count) : Bar('Cart', right: [count]),
      body: Scroll(n > 0
          ? [
              ...rows,
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Money(
                    [
                      ('Items ($n)', naira(store.subtotal)),
                      ('Delivery in Malete', store.feeText),
                    ],
                    'Total',
                    naira(store.total),
                  ),
                  const SizedBox(height: 8),
                  if (store.groups().any((g) => !g.large))
                    small(
                      '${naira(deliveryFee)} for each shop. You can switch to free pickup on the next page.',
                    ),
                  if (store.anyLarge)
                    small(
                      'Large items don’t fit on our bikes, so you pay no delivery here. You agree on that with the shop after you buy.',
                    ),
                ]),
              ),
              ...fromSaved,
              const SizedBox(height: 8),
            ]
          : [
              ...rows,
              Empty(
                top: rows.isEmpty ? 44 : 20,
                title: 'Your cart is empty',
                text: 'When you find something you like, add it here and pay for everything together.',
                buttons: [Btn('Start shopping', onTap: () => nav.tab('home'))],
              ),
              ...fromSaved,
            ]),
      bottom: n > 0
          ? PayBar('Checkout', overTabs: true, onTap: () => nav.go('details'))
          : null,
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
          '${item.size != null ? 'Size ${item.size} sold out' : 'Sold out'} after you added it. You won’t be charged for it.',
          c: C.red,
        ),
        Wrap(spacing: 16, children: [
          if (item.size != null)
            Lk('Choose another size', onTap: () => nav.go('product', [p.id])),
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
          child: Thumb(item, w: slim ? 80 : 92, h: slim ? 94 : 104, dim: dim),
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
    final p = products[item.id]!, store = context.store, max = p.maxQuantity;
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
      Text.rich(TextSpan(children: [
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
            top: 20,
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
class Who extends StatelessWidget {
  const Who({super.key});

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
          Text(
            'When you’ve paid, we ask $shop in your chat if they can deliver it. You agree on the fee together, or you pick it up.',
            style: tipStyle,
          ),
        ]),
      );
}

List<String> _steps(Store s) => [s.anyDelivery ? 'Delivery' : 'Pickup', 'Payment', 'Done'];

class DetailsPage extends StatefulWidget {
  const DetailsPage({super.key});
  @override
  State<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends PageState<DetailsPage> with Fields {
  bool? _edit;
  User? _user;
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
    // Logging in, or adding an address, fills the form in. Show that instead of the boxes.
    if (_edit == null || store.user != _user || f.addressId != _address) {
      _edit = !f.ready;
      for (final k in ['name', 'phone', 'address', 'landmark', 'note']) {
        final c = text(k, f[k]);
        if (c.text != f[k]) c.text = f[k];
      }
    }
    _user = store.user;
    _address = f.addressId;
  }

  @override
  void submit() {
    final messages = {
      'name': 'Enter your full name',
      'phone': phoneMessage,
      'address': store.deliveries > 0 ? 'Tell the driver where to bring it' : 'Say where you live',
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
    if (store.user != null && store.anyDelivery && store.addresses.isNotEmpty) {
      nav.sheet((_) => AddressSheet(onPicked: () => setState(() => _edit = false)));
    } else {
      setState(() => _edit = true);
    }
  }

  Widget _box(String k, String label, FieldKind kind, {String? hint, String? placeholder, String tag = 'required'}) =>
      field(
        k,
        label,
        kind: kind,
        hint: hint,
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
    final left = bikes ? store.timeLeftToday() : null, who = bikes ? 'driver' : 'shop';
    final editing = _edit!;
    return Pg(
      top: Column(children: [const Bar('Checkout'), Steps(_steps(store), 0)]),
      body: Scroll([
        const Hd('How do you want to get it?', top: 18),
        if (left != null)
          Tip(
            icon: 'clock',
            size: 19,
            child: rich(['Order in the next ', B(left), ' to get it today'], style: tipStyle),
          ),
        for (final g in store.groups())
          Box(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
                child: Row(spacing: 5, children: [
                  for (final i in g.items.take(3)) Thumb(i, w: 42, h: 46),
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
                  lines: [store.slotText(g.shop.id, Way.delivery)],
                  trail: tx(naira(deliveryFee), 16, 650),
                  onTap: () => store.setWay(g.shop.id, Way.delivery),
                ),
                const SizedBox(height: 8),
                Option(
                  on: store.wayFor(g) == Way.pickup,
                  title: 'Pick up',
                  lines: [store.slotText(g.shop.id, Way.pickup), g.shop.area],
                  trail: tx('Free', 16, 650),
                  onTap: () => store.setWay(g.shop.id, Way.pickup),
                ),
              ],
            ]),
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
                _box(
                  'phone',
                  'Phone number',
                  FieldKind.phone,
                  hint: bikes
                      ? 'The driver calls this number when they’re close.'
                      : deliver
                          ? 'The shop calls this number about delivery.'
                          : 'The shop calls this number when it’s ready.',
                ),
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
                    _box('note', 'Note for the $who', FieldKind.text, tag: 'optional')
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Lk('Add a note for the $who', onTap: () {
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
          const Who(),
        if (store.user == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                tx('Have an account?', 16, 400, C.mute),
                Lk('Log in to fill this in', size: 16, onTap: () => nav.go('login')),
              ],
            ),
          )
        else
          const SizedBox(height: 20),
      ]),
      bottom: PayBar('Go to payment', onTap: submit),
    );
  }
}

/// One line in an order: picture, name, choice and price.
class ItemLine extends StatelessWidget {
  const ItemLine(this.item, {super.key, this.onTap, this.w = 52, this.h = 56});
  final CartItem item;
  final VoidCallback? onTap;
  final double w, h;

  @override
  Widget build(BuildContext context) {
    final p = products[item.id]!, store = context.store;
    final choice = [
      store.choiceText(item),
      if (item.quantity > 1) 'Quantity ${item.quantity}',
    ].where((s) => s.isNotEmpty).join('. ');
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        Thumb(item, w: w, h: h),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tx(p.name, 15.5, 400, null, 0, 1.3),
            small(choice.isEmpty ? p.condition : choice, size: 14),
          ]),
        ),
        const SizedBox(width: 8),
        tx(naira(store.priceOf(item)), w > 52 ? 16.5 : 15.5, 650),
      ]),
    );
    return onTap == null ? row : Tap(onTap: onTap, child: row);
  }
}

class PaymentPage extends StatelessWidget {
  const PaymentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, gs = store.groups();
    if (gs.isEmpty) return const Pg(top: Bar('Checkout'), body: SizedBox());
    return Pg(
      top: Column(children: [const Bar('Checkout'), Steps(_steps(store), 1)]),
      body: Scroll([
        const Hd('Pay by bank transfer', top: 18),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
          child: tx(
            'Next, we’ll show you an account number made for this order. Send the money from any bank app.',
            16,
            400,
            C.soft,
            0,
            1.45,
          ),
        ),
        Tip(
          icon: 'shield',
          size: 22,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Text(
            'We keep your money until 2 days after you get your order. If something is wrong with it, tell us before then.',
            style: tipStyle,
          ),
        ),
        Hd('Check your order', link: 'Edit cart', onTap: () => nav.go('cart')),
        for (final g in gs)
          _ShopPart(
            shop: g.shop.id,
            onChange: nav.back,
            children: [
              _IconLine(
                store.wayFor(g) == Way.pickup ? 'bag' : 'truck',
                switch (store.wayFor(g)) {
                  Way.delivery => 'Delivery. ${store.slotText(g.shop.id, Way.delivery)}',
                  Way.pickup =>
                    'Pick up. ${store.slotText(g.shop.id, Way.pickup)}. ${g.shop.area}',
                  Way.seller => 'Too big for our bikes. You and the shop agree on delivery in your chat.',
                },
              ),
              for (final i in g.items) ItemLine(i),
            ],
          ),
        Hd(
          store.deliveries > 0 ? 'Delivering to' : store.anyDelivery ? 'For' : 'Collecting',
          link: 'Change',
          onTap: nav.back,
        ),
        const Who(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Money(
            [
              ('Items (${store.cartCount})', naira(store.subtotal)),
              (
                store.deliveries > 1 ? 'Delivery from ${store.deliveries} shops' : 'Delivery',
                store.feeText,
              ),
            ],
            'Total to pay',
            naira(store.total),
          ),
        ),
        const Facts(
          margin: EdgeInsets.fromLTRB(20, 0, 20, 26),
          [('ret', 'Check it before you give your code', 'If it’s wrong or damaged, don’t take it')],
        ),
      ]),
      bottom: PayBar(
        'Get account number',
        onTap: () => nav.go('transfer'),
      ),
    );
  }
}

/// Places the order and shows the page that says so.
void finishOrder(BuildContext context) {
  final nav = context.nav;
  // Tapped twice, quickly.
  if (context.store.live.isEmpty) return;
  context.store.placeOrder();
  nav.tab('placed');
}

class _ShopPart extends StatelessWidget {
  const _ShopPart({required this.shop, required this.children, this.onChange});
  final String shop;
  final List<Widget> children;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) => Box(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        pad: const EdgeInsets.fromLTRB(16, 6, 16, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(children: [
              Expanded(child: tx(shops[shop]!.name, 16.5, 650)),
              if (onChange != null) Lk('Change', onTap: onChange),
            ]),
          ),
          ...children,
        ]),
      );
}

class _IconLine extends StatelessWidget {
  const _IconLine(this.icon, this.text, {this.title});
  final String icon, text;
  final String? title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Ic(icon, size: 20, color: C.link),
          const SizedBox(width: 9),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (title != null) tx(title!, 15, 650),
              tx(text, 15, 400, C.soft),
            ]),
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

enum _Sent { waiting, checking, late }

class TransferPage extends StatefulWidget {
  const TransferPage({super.key, this.total, this.onPaid = finishOrder});

  /// What to send. Null for what's in the cart.
  final int? total;
  final void Function(BuildContext) onPaid;

  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends PageState<TransferPage> {
  late final DateTime _end;
  _Sent _state = _Sent.waiting;
  int _left = 1800;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _end = store.now().add(const Duration(minutes: 30));
    every(1000, () {
      if (!mounted) return;
      setState(() => _left = (_end.difference(store.now()).inMilliseconds / 1000).round().clamp(0, 1800));
    });
  }

  void _check() {
    final again = _state == _Sent.late;
    setState(() => _state = _Sent.checking);
    after(1900, () {
      // Samples always arrive, unless there is no network to hear about it.
      if (store.offline && !again) {
        setState(() => _state = _Sent.late);
      } else {
        widget.onPaid(context);
      }
    });
  }

  Widget _status() {
    final (title, text) = switch (_state) {
      _Sent.waiting => (
          'Waiting for your transfer',
          'This page updates by itself when it arrives.',
        ),
      _Sent.checking => ('Checking with the bank', 'This usually takes less than a minute.'),
      _Sent.late => (
          'We haven’t seen it yet',
          'Some banks take up to 10 minutes. Please don’t send it again. We’ll text ${store.form.phone} when it arrives.',
        ),
    };
    return StatusBox(
      lead: _state == _Sent.late
          ? const Ic('clock', size: 26, color: C.amber)
          : const Spinner(),
      title: title,
      text: text,
      warn: _state == _Sent.late,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sum = widget.total ?? store.total, total = naira(sum);
    final waiting = _state == _Sent.waiting;
    return Pg(
      top: const Bar('Bank transfer'),
      body: Scroll([
        if (!waiting) _status(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(children: [
            tx(waiting ? 'Send exactly' : 'Amount', 16, 400, C.mute),
            tx(total, 46, 700, null, -1.8, 1.15),
            tx('from any bank app', 16, 400, C.mute),
          ]),
        ),
        Box(
          margin: formPad,
          pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [
            LabelRow(
              'Account number',
              '0123 456 789',
              big: true,
              first: true,
              right: CopyBtn(() => nav.copy('0123456789', 'Account number'), what: 'account number'),
            ),
            const LabelRow('Bank', 'Sample Bank'),
            const LabelRow('Account name', 'Malete Marketplace'),
            LabelRow(
              'Amount',
              total,
              right: CopyBtn(() => nav.copy('$sum', 'Amount'), what: 'amount'),
            ),
          ]),
        ),
        Tip(
          icon: 'clock',
          size: 19,
          margin: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          child: rich(
            ['This account is only for this order and closes in ', B(minSec(_left))],
            style: tipStyle,
          ),
        ),
        if (waiting) _status(),
      ]),
      bottom: Foot([
        if (_state == _Sent.late)
          Expanded(child: Btn('Get help', style: BtnStyle.soft, onTap: nav.talkToUs)),
        Expanded(
          child: Btn(
            switch (_state) {
              _Sent.waiting => 'I’ve sent the money',
              _Sent.checking => 'Checking…',
              _Sent.late => 'Check again',
            },
            onTap: _state == _Sent.checking ? null : _check,
          ),
        ),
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
            color: warn ? C.sand : context.skin.panel,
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

class PlacedPage extends StatelessWidget {
  const PlacedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, o = store.placed;
    if (o == null) return const SizedBox();
    final parts = o.parts, from = {for (final p in parts) p.shop}.length;
    final first = parts.first.items.first;
    final second =
        parts.length > 1 ? parts[1].items.first : parts.first.items.elementAtOrNull(1);
    void track() {
      final mine = store.mine.where((x) => x.number == o.number).toList();
      mine.length == 1 ? nav.go('order', [mine.first.key]) : nav.go('orders');
    }

    return Pg(
      body: Scroll([
        const SizedBox(height: 26),
        PlacedDoors(first, second),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
          child: Column(children: [
            heading('Order placed', 32, ls: -1, align: TextAlign.center),
            const SizedBox(height: 4),
            tx(
              'Thank you, ${firstName(o.name)}. '
              '${from > 1 ? (from == 2 ? 'Both shops have' : 'The shops have') : 'The shop has'}'
              ' your order and will get it ready.',
              16.5,
              400,
              C.mute,
              0,
              1.45,
              TextAlign.center,
            ),
          ]),
        ),
        Box(
          margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [
            LabelRow(
              'Order number',
              o.number,
              first: true,
              right: CopyBtn(() => nav.copy(o.number, 'Order number'), what: 'order number'),
            ),
            LabelRow(
              'Paid',
              naira(o.total),
              right: small('by transfer', size: 15),
            ),
          ]),
        ),
        const Hd('What happens next'),
        for (final p in parts)
          _ShopPart(shop: p.shop, children: [
            _IconLine(
              p.way == Way.pickup ? 'bag' : 'truck',
              switch (p.way) {
                Way.delivery => p.when,
                Way.pickup => '${p.when}. ${shops[p.shop]!.area}',
                Way.seller =>
                  'It’s too big for our bikes, so we asked the shop in your chat if they can deliver it.',
              },
              title: switch (p.way) {
                Way.delivery => 'Arrives',
                Way.pickup => 'Ready to collect',
                Way.seller => 'Agree on delivery',
              },
            ),
            if (p.way == Way.seller)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Btn(
                  'Open the chat',
                  icon: 'msg',
                  height: 48,
                  size: 16,
                  style: BtnStyle.soft,
                  onTap: () => nav.talkToShop(
                    p.shop,
                    About.order('${o.number}${p.shop}-large'),
                  ),
                ),
              ),
            if (p.way == Way.pickup)
              Container(
                margin: const EdgeInsets.only(top: 2, bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration:
                    BoxDecoration(color: C.lilac, borderRadius: BorderRadius.circular(20)),
                child: Row(children: [
                  Expanded(child: tx('Your code for the shop', 15, 400, C.soft)),
                  tx(p.code, 24, 700, C.link, 3),
                ]),
              ),
            Row(spacing: 8, children: [
              for (final i in p.items.take(3)) Thumb(i, w: 52, h: 56),
              Expanded(
                child: tx(
                  p.items.length == 1 && p.items.first.quantity == 1
                      ? products[p.items.first.id]!.name
                      : '${p.items.fold(0, (n, i) => n + i.quantity)} items',
                  15,
                  400,
                  C.soft,
                ),
              ),
            ]),
          ]),
        Tip(
          icon: 'shield',
          margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Text(
            'Check your order when you get it, then give your 4-digit code. The shop is paid 2 days later.',
            style: tipStyle,
          ),
        ),
        Tip(
          icon: 'msg',
          margin: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: rich(['We’ll text updates to ', B(phoneText(o.phone))], style: tipStyle),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 26),
          child: Two([
            Btn('Track order', height: 50, size: 16, onTap: track),
            Btn(
              'Keep shopping',
              height: 50,
              size: 16,
              style: BtnStyle.soft,
              onTap: () => nav.tab('home'),
            ),
          ]),
        ),
        if (store.user == null)
          Box(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            pad: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              heading('Save your details for next time', 19, ls: -.4, lh: 1.25),
              const SizedBox(height: 5),
              tx(
                o.delivery
                    ? 'Add a password and your name, phone and address will be ready on your next order.'
                    : 'Add a password and your name and phone will be ready on your next order.',
                15.5,
                400,
                C.mute,
                0,
                1.45,
              ),
              const SizedBox(height: 15),
              Btn(
                'Create an account',
                height: 50,
                size: 16,
                style: BtnStyle.soft,
                onTap: () => nav.go('signup', ['order']),
              ),
            ]),
          ),
      ]),
    );
  }
}
