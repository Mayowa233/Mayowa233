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
import '../widgets/icons.dart';

/// The total and the button that moves things on.
class PayBar extends StatelessWidget {
  const PayBar(this.label, {super.key, required this.onTap, this.overTabs = false});
  final String label;
  final VoidCallback onTap;

  /// The cart has the tabs under it, which already leave space at the bottom.
  final bool overTabs;

  @override
  Widget build(BuildContext context) {
    final row = Row(spacing: MediaQuery.sizeOf(context).width <= 350 ? 10 : 16, children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        small('Total', size: 14),
        tx(naira(context.store.total), 21, 700, null, -.5, 1.25),
      ]),
      Expanded(child: Btn(label, onTap: onTap)),
    ]);
    return overTabs
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
            child: row,
          )
        : Foot([Expanded(child: row)]);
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
                      color: i <= at ? C.violet : const Color(0xFFE3E0EC),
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
                          ? C.violet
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
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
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
                  width: 150,
                  child: ProductCard(id, key: ValueKey(id), height: 138, colours: false),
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
                      ('Delivery in Malete', store.fee == 0 ? 'Free pickup' : naira(store.fee)),
                    ],
                    'Total',
                    naira(store.total),
                  ),
                  const SizedBox(height: 8),
                  small(
                    '${naira(deliveryFee)} for each shop. You can switch to free pickup on the next page.',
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
          : const SizedBox(),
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
        decoration: BoxDecoration(color: C.field, borderRadius: BorderRadius.circular(14)),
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
      padding: const EdgeInsets.only(top: 4, bottom: 14),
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
                color: onTap == null ? const Color(0xFFB4B1BF) : C.ink,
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
          DecoratedBox(
            decoration: BoxDecoration(color: C.field, borderRadius: BorderRadius.circular(13)),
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
        line: false,
        color: C.panel,
        radius: 16,
        margin: margin,
        pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
    const messages = {
      'name': 'Enter your full name',
      'phone': phoneMessage,
      'address': 'Tell the rider where to bring it',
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
    final deliver = store.anyDelivery, left = deliver ? store.timeLeftToday() : null;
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
              Option(
                on: store.wayFor(g.shop.id) == Way.delivery,
                title: 'Delivery',
                lines: [store.slotText(g.shop.id, Way.delivery)],
                trail: tx(naira(deliveryFee), 16, 650),
                onTap: () => store.setWay(g.shop.id, Way.delivery),
              ),
              const SizedBox(height: 8),
              Option(
                on: store.wayFor(g.shop.id) == Way.pickup,
                title: 'Pick up',
                lines: [store.slotText(g.shop.id, Way.pickup), g.shop.area],
                trail: tx('Free', 16, 650),
                onTap: () => store.setWay(g.shop.id, Way.pickup),
              ),
            ]),
          ),
        Hd(
          deliver ? 'Where should it go?' : 'Who is collecting?',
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
                  hint: deliver
                      ? 'The rider calls this number when they’re close.'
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
                    _box('note', 'Note for the rider', FieldKind.text, tag: 'optional')
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Lk('Add a note for the rider', onTap: () {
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

String _payName(Store s, PayBy p) => switch (p) {
      PayBy.bank => 'Bank transfer',
      PayBy.card => 'Debit card',
      PayBy.later => s.mixedWays
          ? 'Pay when you get it'
          : s.anyDelivery
              ? 'Pay on delivery'
              : 'Pay when you collect',
    };

String _payNote(Store s, PayBy p) => switch (p) {
      PayBy.bank => 'Send to a one-time account number',
      PayBy.card => 'Pay with your bank card',
      PayBy.later => s.mixedWays
          ? 'At the door or at the shop'
          : s.anyDelivery
              ? 'Pay when it reaches you'
              : 'Pay at the shop',
    };

const _payHelp = {
  PayBy.bank:
      'We’ll show you an account number made for this order. Your order goes through as soon as the money arrives.',
  PayBy.later:
      'Check the item first, then pay with cash or a transfer. Please have the amount ready.',
  PayBy.card:
      'You’ll enter your card details on a secure payment page, then come straight back here.',
};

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
    final store = context.store, nav = context.nav, gs = store.groups(), pay = store.pay;
    if (gs.isEmpty) return const Pg(top: Bar('Checkout'), body: SizedBox());
    return Pg(
      top: Column(children: [const Bar('Checkout'), Steps(_steps(store), 1)]),
      body: Scroll([
        const Hd('How do you want to pay?', top: 18),
        for (final m in PayBy.values)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Option(
              on: pay == m,
              title: _payName(store, m),
              lines: [_payNote(store, m)],
              trail: Ic(
                const {PayBy.bank: 'bank', PayBy.later: 'cash', PayBy.card: 'cardi'}[m]!,
                size: 25,
                color: pay == m ? C.violet : C.mute,
              ),
              onTap: () {
                store.pay = m;
                store.changed();
              },
              extra: pay != m
                  ? null
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const SizedBox(height: 8),
                      tx(_payHelp[m]!, 14.5),
                      if (m == PayBy.later && gs.length > 1) ...[
                        const SizedBox(height: 10),
                        for (final g in gs)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            decoration: const BoxDecoration(
                              border: Border(top: BorderSide(color: Color(0xFFDCD6EE))),
                            ),
                            child: Row(children: [
                              Expanded(child: tx(g.shop.name, 14.5)),
                              tx(naira(store.dueTo(g)), 15, 650),
                            ]),
                          ),
                      ],
                    ]),
            ),
          ),
        Hd('Check your order', link: 'Edit cart', onTap: () => nav.go('cart')),
        for (final g in gs)
          _ShopPart(
            shop: g.shop.id,
            onChange: nav.back,
            children: [
              _IconLine(
                store.wayFor(g.shop.id) == Way.delivery ? 'truck' : 'bag',
                store.wayFor(g.shop.id) == Way.delivery
                    ? 'Delivery. ${store.slotText(g.shop.id, Way.delivery)}'
                    : 'Pick up. ${store.slotText(g.shop.id, Way.pickup)}. ${g.shop.area}',
              ),
              for (final i in g.items) ItemLine(i),
            ],
          ),
        Hd(
          store.anyDelivery ? 'Delivering to' : 'Collecting',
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
                store.deliveries > 0 ? naira(store.fee) : 'Free pickup',
              ),
            ],
            pay == PayBy.later ? 'To pay when you get it' : 'Total to pay',
            naira(store.total),
          ),
        ),
        const Facts(
          margin: EdgeInsets.fromLTRB(20, 0, 20, 26),
          [('ret', '3 days to return it', 'If it isn’t what the shop described')],
        ),
      ]),
      bottom: PayBar(
        switch (pay) {
          PayBy.later => 'Place order',
          PayBy.bank => 'Get account number',
          PayBy.card => 'Pay ${naira(store.total)}',
        },
        onTap: () => pay == PayBy.bank ? nav.go('transfer') : finishOrder(context),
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
          Ic(icon, size: 20, color: C.violet),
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
            first ? null : const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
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
  const TransferPage({super.key});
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
        finishOrder(context);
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
    final total = naira(store.total), waiting = _state == _Sent.waiting;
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
              right: CopyBtn(() => nav.copy('${store.total}', 'Amount'), what: 'amount'),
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
            color: warn ? C.sand : C.panel,
            borderRadius: BorderRadius.circular(18),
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
    final parts = o.parts, later = o.pay == PayBy.later;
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
              '${parts.length > 1 ? (parts.length == 2 ? 'Both shops have' : 'The shops have') : 'The shop has'}'
              ' your order and will start packing it.',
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
              later ? 'To pay' : 'Paid',
              naira(o.total),
              right: small(
                later
                    ? parts.length > 1
                        ? 'in ${parts.length} parts'
                        : o.delivery
                            ? 'on delivery'
                            : 'at the shop'
                    : o.pay == PayBy.bank
                        ? 'by transfer'
                        : 'by card',
                size: 15,
              ),
            ),
          ]),
        ),
        const Hd('What happens next'),
        for (final p in parts)
          _ShopPart(shop: p.shop, children: [
            _IconLine(
              p.way == Way.delivery ? 'truck' : 'bag',
              p.way == Way.delivery ? p.when : '${p.when}. ${shops[p.shop]!.area}',
              title: p.way == Way.delivery ? 'Arrives' : 'Ready to collect',
            ),
            if (later)
              _IconLine(
                'cash',
                p.way == Way.delivery
                    ? 'When it arrives, after you check it'
                    : 'At the shop, after you check it',
                title: 'Pay ${naira(p.due)}',
              ),
            if (p.way == Way.pickup)
              Container(
                margin: const EdgeInsets.only(top: 2, bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration:
                    BoxDecoration(color: C.lilac, borderRadius: BorderRadius.circular(13)),
                child: Row(children: [
                  Expanded(child: tx('Show this code at the shop', 15, 400, C.soft)),
                  tx(p.code, 24, 700, C.violet, 3),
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
            line: false,
            color: C.panel,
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
