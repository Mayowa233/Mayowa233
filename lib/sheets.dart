import 'package:flutter/widgets.dart';

import 'actions.dart';
import 'data/catalog.dart';
import 'data/models.dart';
import 'data/terms.dart';
import 'logic/account.dart';
import 'logic/cart.dart';
import 'logic/food.dart';
import 'logic/orders.dart';
import 'logic/search.dart';
import 'logic/server.dart';
import 'logic/text.dart';
import 'nav.dart';
import 'theme.dart';
import 'widgets/cards.dart';
import 'widgets/choices.dart';
import 'widgets/common.dart';
import 'widgets/fields.dart';
import 'widgets/icons.dart';

Widget _heading(String s, {bool first = false}) => Padding(
      padding: EdgeInsets.only(top: first ? 6 : 20, bottom: 10),
      child: Semantics(header: true, child: tx(s, 17, 650, null, 0, 1.3)),
    );

/// Choose a size without leaving the page.
class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet(this.id, {super.key});
  final String id;
  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends PageState<QuickAddSheet> {
  bool _missing = false;

  @override
  Widget build(BuildContext context) {
    final p = products[widget.id]!, k = store.pick(p.id);
    return SheetBody(
      title: 'Choose yours',
      foot: [
        Btn('Add to cart', onTap: () {
          if (!nav.addNow(p.id)) setState(() => _missing = true);
        }),
      ],
      children: [
        const SizedBox(height: 4),
        ItemSummary(CartItem(id: p.id), lines: [
          tx(naira(p.price), 16.5, 650),
          tx(shops[p.shop]!.name, 16, 400, C.mute),
        ]),
        const SizedBox(height: 4),
        Choices(p.id, missing: _missing && k.size == null, soldOutNote: false),
      ],
    );
  }
}

class AddedSheet extends StatelessWidget {
  const AddedSheet(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, k = store.pick(id);
    final item = CartItem(id: id, size: k.size);
    final choice = store.choiceText(item), shop = shops[products[id]!.shop]!;
    return SheetBody(
      title: 'Added to cart',
      titleIcon: 'chk',
      titleColor: C.green,
      foot: [
        Btn('Keep shopping', style: BtnStyle.soft, onTap: nav.close),
        Btn('View cart (${store.cartCount})', onTap: () => nav.go('cart')),
      ],
      children: [
        const SizedBox(height: 8),
        ItemSummary(item, lines: [
          tx(choice.isEmpty ? shops[products[id]!.shop]!.name : choice, 16, 400, C.mute),
          tx(naira(products[id]!.price), 16.5, 650),
        ]),
        if (!shop.open) ClosedNote(shop.id, shop.hours, pad: const EdgeInsets.only(top: 12)),
        const SizedBox(height: 10),
      ],
    );
  }
}

class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key, required this.items, required this.start, required this.within, required this.onApply});
  final List<Product> items;
  final Filters start;

  /// The chip chosen on the page, which stays in force.
  final bool Function(Product) within;
  final void Function(Filters) onApply;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends PageState<FilterSheet> {
  late final Filters _f = widget.start.copy();

  @override
  Widget build(BuildContext context) {
    final all = widget.items;
    final sizes = {for (final p in all) if (p.sized) ...p.sizes}.toList()
      ..sort((a, b) => (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0));
    final sellers = {for (final p in all) p.shop};
    final n = all.where((p) => _f.matches(p) && widget.within(p)).length;
    int count(Filters only) => all.where(only.matches).length;
    Widget check<T>(Set<T> set, T v, String text, Filters only) {
      final c = count(only);
      return CheckRow(
        text,
        on: set.contains(v),
        count: c,
        onTap: c == 0 && !set.contains(v) ? null : () => setState(() => toggle(set, v)),
      );
    }

    return SheetBody(
      title: 'Filter',
      right: Lk('Clear', pad: 8, onTap: () => setState(_f.clear)),
      foot: [
        Btn(
          n == 0 ? 'No items match' : 'Show ${plural(n, 'item')}',
          onTap: n == 0
              ? null
              : () {
                  widget.onApply(_f);
                  nav.close();
                },
        ),
      ],
      children: [
        _heading('Price', first: true),
        for (final (i, b) in priceBands.indexed) check(_f.prices, i, b.$1, Filters(prices: {i})),
        if (sizes.isNotEmpty) ...[
          _heading('Size'),
          SizeGrid(
            sizes: sizes,
            across: 5,
            on: _f.sizes.contains,
            onTap: (z) => setState(() => toggle(_f.sizes, z)),
          ),
        ],
        _heading('Condition'),
        for (final c in const ['New', 'Fairly used'])
          check(_f.conditions, c, c, Filters(conditions: {c})),
        _heading('Rating'),
        Wrap(spacing: 8, children: [
          for (final r in const [4.5, 4.0])
            Pill(
              '${r == 4 ? '4' : r} and up',
              on: _f.rating == r,
              lead: const StarIcon(size: 16),
              onTap: () => setState(() => _f.rating = _f.rating == r ? 0 : r),
            ),
        ]),
        _heading('Shop'),
        for (final s in sellers) check(_f.shops, s, shops[s]!.name, Filters(shops: {s})),
      ],
    );
  }
}

class SortSheet extends StatelessWidget {
  const SortSheet({super.key, required this.now, required this.onPick});
  final String now;
  final void Function(String) onPick;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    return SheetBody(title: 'Sort by', children: [
      for (final s in sorts)
        CheckRow(s, round: true, on: s == now, onTap: () {
          onPick(s);
          nav.close();
        }),
    ]);
  }
}

class CancelSheet extends StatelessWidget {
  const CancelSheet(this.order, {super.key, required this.onCancel});
  final Order order;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final o = order, nav = context.nav;
    return SheetBody(
      title: 'Cancel this order?',
      foot: [
        Btn('Keep it', style: BtnStyle.soft, onTap: nav.close),
        Btn('Cancel order', style: BtnStyle.danger, onTap: () {
          nav.close();
          onCancel();
        }),
      ],
      children: [
        rich([B(naira(o.total)), ' goes to your wallet right away.'], style: ts(16.5, c: C.soft, lh: 1.45)),
        const SizedBox(height: 14),
      ],
    );
  }
}

/// The name on the account the money came from, so it can be found.
class SentSheet extends StatefulWidget {
  const SentSheet(this.payment, {super.key});
  final Payment payment;
  @override
  State<SentSheet> createState() => _SentSheetState();
}

class _SentSheetState extends PageState<SentSheet> with Fields {
  @override
  List<String> get fieldOrder => const ['sender'];

  @override
  Future<void> submit() async {
    final name = value('sender');
    if (!check({'sender': name.length > 1 ? null : 'Enter the name on the account'})) return;
    if (await attempt(() => store.saySent(widget.payment, name))) nav.close();
  }

  @override
  Widget build(BuildContext context) => SheetBody(
        title: 'Whose account did you send it from?',
        foot: [Btn('Done', busy: busy, onTap: submit)],
        children: [
          const SizedBox(height: 6),
          field('sender', 'Name on the account', kind: FieldKind.name, start: store.who?.name ?? ''),
        ],
      );
}

/// Stars and a few words about an order.
class RateSheet extends StatefulWidget {
  const RateSheet(this.order, {super.key, this.stars = 0});
  final Order order;
  final int stars;
  @override
  State<RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends PageState<RateSheet> with Fields {
  late int _stars = widget.stars;

  @override
  List<String> get fieldOrder => const ['words'];

  @override
  Future<void> submit() async {
    if (_stars == 0) return;
    if (await attempt(() => store.rate(widget.order, _stars, value('words')))) {
      nav.close();
      nav.toast('Thank you');
      // Its stars are on the front pages too.
      store.pullFront().ignore();
    }
  }

  @override
  Widget build(BuildContext context) => SheetBody(
        title: 'How was it?',
        foot: [Btn('Send', busy: busy, onTap: _stars == 0 ? null : submit)],
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 18),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 1; i < 6; i++)
                Tap(
                  onTap: () => setState(() => _stars = i),
                  label: plural(i, 'star'),
                  selected: i <= _stars,
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: StarIcon(size: 38, amount: i <= _stars ? 1 : 0),
                  ),
                ),
            ]),
          ),
          field('words', 'What did you like, or not?', tag: 'optional', max: 400),
        ],
      );
}

class ReportSheet extends StatefulWidget {
  const ReportSheet(this.order, {super.key, required this.onReport});
  final Order order;
  final void Function(String what) onReport;
  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends PageState<ReportSheet> {
  String? _what;

  @override
  Widget build(BuildContext context) => SheetBody(
        title: 'What’s wrong with it?',
        foot: [
          Btn('Report it', onTap: _what == null
              ? null
              : () {
                  nav.close();
                  widget.onReport(_what!);
                }),
        ],
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: tx(
              'Keep it. We’ll call you, and ${widget.order.shopName} isn’t paid until this is sorted out.',
              16,
              400,
              C.soft,
              0,
              1.45,
            ),
          ),
          for (final w in widget.order.food
              ? const ['It’s the wrong food', 'Something is missing', 'It’s cold or spoilt', 'It spilled']
              : const [
                  'It’s the wrong item',
                  'It’s damaged',
                  'It doesn’t work',
                  'It isn’t what the shop described',
                  'Something is missing',
                ])
            CheckRow(w, round: true, on: _what == w, onTap: () => setState(() => _what = w)),
        ],
      );
}

class AddressSheet extends StatelessWidget {
  const AddressSheet({super.key, required this.onPicked});
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, f = store.form;
    return SheetBody(
      title: 'Where should it go?',
      foot: [Btn('Add an address', style: BtnStyle.soft, onTap: () => nav.go('addr'))],
      children: [
        const SizedBox(height: 4),
        for (final a in store.addresses)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Option(
              title: a.label,
              lines: [a.address, if (a.who.isNotEmpty) 'For ${a.who}'],
              on: f.addressId == a.id || f.addressId == null && f.address == a.address,
              onTap: () {
                store.useAddress(a);
                nav.close();
                onPicked();
              },
            ),
          ),
      ],
    );
  }
}

class ChatMenuSheet extends StatelessWidget {
  const ChatMenuSheet(this.chat, {super.key});
  final Chat chat;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, food = kitchens.containsKey(chat.shop);
    return SheetBody(title: chat.name, pad: 0, children: [
      RowLink(
        food ? 'See the kitchen' : 'See the shop',
        icon: food ? 'pot' : 'shop',
        arrow: false,
        onTap: () => nav.go(food ? 'kitchen' : 'shop', [chat.shop]),
      ),
      RowLink('Report this shop', icon: 'shield', arrow: false, onTap: () {
        nav.close();
        nav.askUs('Report ${chat.name}');
      }),
    ]);
  }
}

/// Asked when leaving a form with changes.
class SaveChangesSheet extends StatelessWidget {
  const SaveChangesSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    return SheetBody(
      title: 'Save your changes?',
      foot: [
        Btn('Don’t save', style: BtnStyle.soft, onTap: () => nav.back(drop: true)),
        Btn('Save', onTap: () {
          nav.close();
          nav.top.save?.call();
        }),
      ],
      children: [
        tx('You changed something on this page.', 16.5, 400, C.soft),
        const SizedBox(height: 14),
      ],
    );
  }
}

/// A seller who has a shop on one side, and wants one on the other too.
class OpenOther extends StatelessWidget {
  const OpenOther(this.side, {super.key});
  final Side side;

  @override
  Widget build(BuildContext context) {
    final food = side == Side.food, nav = context.nav;
    return SheetBody(
      title: food ? 'Open a kitchen' : 'Open a shop',
      foot: [
        Btn(food ? 'Set up my kitchen' : 'Set up my shop', onTap: () {
          nav.close();
          nav.openSite('/signup?side=${side.name}', title: food ? 'Open a kitchen' : 'Open a shop');
        }),
      ],
      children: [
        const SizedBox(height: 4),
        Row(spacing: 14, children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: context.skin.chosen, borderRadius: rounded(18)),
            child: Ic(food ? 'pot' : 'shop', size: 27, color: C.link),
          ),
          Expanded(child: tx(food ? 'Sell your cooking in Food, with the same account.' : 'Sell your things in the Marketplace, with the same account.', 16.5, 400, C.soft, 0, 1.4)),
        ]),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// The parts of the terms that matter most to a seller. Shown when the terms have changed since they said yes.
class SellerTerms extends StatelessWidget {
  const SellerTerms({super.key, required this.food});
  final bool food;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    return SheetBody(
      title: 'Selling on Malete',
      stackFoot: true,
      foot: [
        Btn('I agree', onTap: () async {
          if (await nav.attempt(() => nav.store.send('agree'))) nav.close();
        }),
        Btn('Read the full terms', style: BtnStyle.soft, onTap: () => nav.openSite('/terms', title: 'Terms')),
      ],
      children: [
        for (final (icon, text) in sellerTerms(food: food))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(spacing: 14, children: [Ic(icon, size: 23, color: C.link), Expanded(child: tx(text, 16.5, 500, null, 0, 1.35))]),
          ),
        const SizedBox(height: 6),
      ],
    );
  }
}
