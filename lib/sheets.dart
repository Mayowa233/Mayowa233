import 'package:flutter/widgets.dart';

import 'actions.dart';
import 'data/catalog.dart';
import 'data/models.dart';
import 'logic/account.dart';
import 'logic/cart.dart';
import 'logic/food.dart';
import 'logic/orders.dart';
import 'logic/search.dart';
import 'logic/text.dart';
import 'nav.dart';
import 'theme.dart';
import 'widgets/cards.dart';
import 'widgets/choices.dart';
import 'widgets/common.dart';
import 'widgets/icons.dart';

Widget _heading(String s, {bool first = false}) => Padding(
      padding: EdgeInsets.only(top: first ? 6 : 20, bottom: 10),
      child: Semantics(header: true, child: tx(s, 17, 650, null, 0, 1.3)),
    );

/// Choose a size and colour without leaving the page.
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
        ItemSummary(CartItem(id: p.id, colour: k.colour), lines: [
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
    final item = CartItem(id: id, colour: k.colour, size: k.size);
    final choice = store.choiceText(item);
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
        const SizedBox(height: 10),
      ],
    );
  }
}

class LogInToChatSheet extends StatelessWidget {
  const LogInToChatSheet(this.shop, this.about, {super.key});
  final String shop;
  final About? about;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    void to(String page) {
      nav.go(page);
      nav.nextTalk = (shop: shop, about: about);
    }

    return SheetBody(
      title: 'Log in to message ${shops[shop]!.name}',
      stackFoot: true,
      foot: [
        Btn('Log in', onTap: () => to('login')),
        Btn('Create account', style: BtnStyle.soft, onTap: () => to('signup')),
      ],
      children: [
        tx('That way their reply can reach you, even if you change phones.', 16.5, 400, C.soft),
        const SizedBox(height: 14),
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
    final sizes = {for (final p in all) ...p.sizes}.toList()
      ..sort((a, b) => (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0));
    final colours = {for (final p in all) ...p.colours};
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
        _heading('Colour'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in colours)
            Pill(
              c,
              on: _f.colours.contains(c),
              onTap: () => setState(() => toggle(_f.colours, c)),
              lead: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: Color(colourHex[c]!),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x402E1A18)),
                ),
              ),
            ),
        ]),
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

class CancelSheet extends StatefulWidget {
  const CancelSheet(this.order, {super.key, required this.onCancel});
  final Order order;
  final VoidCallback onCancel;
  @override
  State<CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends PageState<CancelSheet> {
  String? _why;

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final others = store.partsOf(o).any((x) => !x.cancelled);
    final also = others ? ' The other shop’s part of this order stays as it is.' : '';
    return SheetBody(
      title: 'Cancel this order?',
      foot: [
        Btn('Keep order', style: BtnStyle.soft, onTap: nav.close),
        Btn('Cancel order', style: BtnStyle.danger, onTap: () {
          nav.close();
          widget.onCancel();
        }),
      ],
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 14),
          child: Row(children: [
            Thumb(o.items.first, w: 52, h: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tx(store.orderName(o), 15.5, 400, null, 0, 1.3),
                small(shops[o.shop]!.name, size: 14),
              ]),
            ),
            tx(naira(store.totalOf(o)), 15.5, 650),
          ]),
        ),
        Tip(
          icon: 'ret',
          margin: EdgeInsets.zero,
          child: rich(
            [
              B(naira(store.totalOf(o))),
              ' goes back to the account you paid from, within 24 hours.$also',
            ],
            style: tipStyle,
          ),
        ),
        _heading('Why are you cancelling? (optional)'),
        for (final w in const [
          'Wrong size, colour or item',
          'It will take too long',
          'I found it somewhere else',
          'I changed my mind',
        ])
          CheckRow(
            w,
            round: true,
            on: _why == w,
            onTap: () => setState(() => _why = _why == w ? null : w),
          ),
      ],
    );
  }
}

/// Something is wrong with an order the buyer already has.
class OtherKitchenSheet extends StatelessWidget {
  const OtherKitchenSheet(this.line, this.then, {super.key});
  final FoodLine line;
  final VoidCallback? then;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, k = store.foodKitchen;
    return SheetBody(
      title: 'Start a new order?',
      foot: [
        Btn('Start a new order', onTap: () {
          store.emptyFood();
          nav.addLine(line, then: then);
        }),
        Btn('Keep what I have', style: BtnStyle.soft, onTap: nav.close),
      ],
      children: [
        tx(
          k == null
              ? ''
              : 'You already have food from ${k.name}. One order comes from one kitchen, so it all reaches you hot.',
          16.5,
          400,
          C.soft,
          0,
          1.45,
        ),
        const SizedBox(height: 8),
      ],
    );
  }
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
              'We won’t pay ${shops[widget.order.shop]!.name} until this is sorted out. '
              'We’ll compare it with the shop’s video and call you.',
              16,
              400,
              C.soft,
              0,
              1.45,
            ),
          ),
          for (final w in const [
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

class NotifySheet extends StatelessWidget {
  const NotifySheet({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return SheetBody(title: 'Tell me about', children: [
      if (store.push != true)
        Container(
          margin: const EdgeInsets.only(top: 4, bottom: 8),
          padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
          decoration: BoxDecoration(color: context.skin.warn, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            Expanded(child: tx('Notifications are off on this phone', 15, 400, null, 0, 1.35)),
            Lk('Turn on', pad: 10, onTap: () {
              store.push = true;
              store.changed();
            }),
          ]),
        ),
      for (final (k, t, x) in const [
        ('orders', 'Your orders', 'Packed, on the way and delivered'),
        ('messages', 'Messages', 'Replies from shops and drivers'),
        ('saved', 'Things you saved', 'Price drops and back in stock'),
        ('shops', 'Shops you follow', 'When they add something new'),
        ('quiet', 'Quiet at night', 'Only deliveries from 10 pm to 7 am'),
      ])
        Toggle(t, x, on: store.tellAbout[k]!, onTap: () {
          store.tellAbout[k] = !store.tellAbout[k]!;
          store.changed();
        }),
    ]);
  }
}

class SendPhotoSheet extends StatelessWidget {
  const SendPhotoSheet({super.key, required this.onPick});
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) => SheetBody(title: 'Send a photo', pad: 0, children: [
        RowLink('Take a photo', icon: 'cam', arrow: false, onTap: onPick),
        RowLink('Choose from your phone', icon: 'zoom', arrow: false, onTap: onPick),
      ]);
}

class ChatMenuSheet extends StatelessWidget {
  const ChatMenuSheet(this.chat, {super.key});
  final Chat chat;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store;
    return SheetBody(title: chat.name, pad: 0, children: [
      RowLink('Visit shop', icon: 'shop', arrow: false, onTap: () => nav.go('shop', [chat.id])),
      RowLink(
        chat.muted ? 'Tell me about new messages' : 'Mute this chat',
        icon: chat.muted ? 'bell' : 'mute',
        arrow: false,
        onTap: () {
          chat.muted = !chat.muted;
          store.changed();
          nav.close();
          nav.toast(chat.muted
              ? 'Muted. Messages still arrive here.'
              : 'You’ll hear about new messages');
        },
      ),
      RowLink(
        'Report this shop',
        icon: 'shield',
        arrow: false,
        onTap: () => nav.later('Report a problem'),
      ),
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
