import 'package:material_ui/material_ui.dart';

import '../actions.dart';
import '../data/models.dart';
import '../logic/account.dart';
import '../logic/cart.dart' show CartLogic;
import '../logic/food.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/fields.dart';
import '../widgets/icons.dart';
import '../widgets/dishes.dart';
import 'buying.dart' show Buys, opensLater;
import 'eating.dart' show EmptyFood;
import 'food.dart' show pickWhere;

/// The whole order on one page: what's in it, where it goes and what it costs.
class BasketPage extends StatefulWidget {
  const BasketPage({super.key});
  @override
  State<BasketPage> createState() => _BasketPageState();
}

class _BasketPageState extends PageState<BasketPage> with Fields, Buys {
  @override
  List<String> get fieldOrder => [for (final p in store.readyPots) 'note ${p.kitchen.id}'];

  @override
  void submit() => FocusManager.instance.primaryFocus?.unfocus();

  void _step(FoodLine l, int by) {
    final last = l.quantity == 1 && by < 0, at = store.food.indexOf(l);
    store.stepFood(l, by);
    if (!last) return;
    nav.toast('${dishes[l.dish]!.name} taken out', action: 'Undo', onAction: () {
      store.food.insert(at.clamp(0, store.food.length), l..quantity = 1);
      store.changed();
    });
  }

  void _more(Kitchen k) =>
      nav.under?.name == 'kitchen' && nav.under?.arg(0) == k.id ? nav.back() : nav.go('kitchen', [k.id]);

  /// What comes from one kitchen, and how. With only one, the page is all about it.
  List<Widget> _pot(Pot p, {required bool only, required bool first}) {
    final k = p.kitchen, more = only && k.open ? store.goesWith(k).take(6).toList() : const <Dish>[];
    final can = p.lines.any(store.foodReady.contains), bring = store.foodWay(k) == Way.delivery;
    return [
      if (!first)
        Container(height: 1, margin: const EdgeInsets.fromLTRB(20, 26, 20, 14), color: context.skin.line),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
        child: Row(spacing: 12, children: [
          Expanded(child: only ? ft('From ${k.name}', 16.5, 500, F.soft) : foodHead(k.name, 23)),
          Lk('Add more', label: 'Add more from ${k.name}', onTap: () => _more(k)),
        ]),
      ),
      if (!k.open) ClosedNote(k.id, k.opens!, pad: const EdgeInsets.fromLTRB(20, 0, 20, 8)),
      for (final l in p.lines)
        _Line(
          l,
          key: ObjectKey(l),
          onStep: (by) => _step(l, by),
          onChange: () => nav.go('dish', [l.dish, '${store.food.indexOf(l)}']),
        ),
      if (more.isNotEmpty) ...[
        const FoodHd('Goes well with it', top: 22),
        HRow(gap: 16, [for (final d in more) DishBit(d, width: 104)]),
      ],
      if (can) ...[
        if (only) const FoodHd('How do you want it?', top: 30),
        if (k.pickup)
          Padding(
            padding: only ? formPad : const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: PickOne(
              const ['Bring it to me', 'I’ll collect it'],
              bring ? 0 : 1,
              onPick: (i) => store.setWay(k.id, i == 0 ? Way.delivery : Way.pickup),
            ),
          ),
        if (!only) ...[
          if (!bring)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(spacing: 9, children: [
                const Ic('shop', size: 20, color: F.mute),
                Expanded(child: ft(k.area, 15.5, 400, F.soft)),
              ]),
            ),
          _note(k, 'Tell ${k.name} something'),
        ],
      ],
    ];
  }

  Widget _note(Kitchen k, String label) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: field(
          'note ${k.id}',
          label,
          tag: 'optional',
          placeholder: 'Such as no onions',
          start: store.foodNotes[k.id] ?? '',
          onChanged: (v) {
            store.foodNotes[k.id] = v;
            store.keep();
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final pots = store.pots, ready = store.readyPots, only = pots.length == 1;
    if (pots.isEmpty) {
      return Pg(
        top: const Bar('Your order'),
        body: Scroll([
          EmptyFood(
            title: 'Nothing here yet',
            text: 'Add something and it shows here.',
            button: Btn('Find something to eat', onTap: () => nav.tab('fhome')),
          ),
        ]),
      );
    }
    final f = store.form, bring = store.foodBrought, missing = store.foodMissing, total = store.foodTotal;
    final open = [for (final p in pots) if (p.kitchen.open) p], shut = [for (final p in pots) if (!p.kitchen.open) p];
    return Pg(
      top: const Bar('Your order'),
      body: Scroll([
        for (final (i, p) in open.indexed) ..._pot(p, only: only, first: i == 0),
        if (ready.isNotEmpty) ...[
          if (!only) FoodHd(bring ? 'Where should it go?' : 'Who is collecting?', top: 32),
          if (only) const SizedBox(height: 12),
          Tap(
            onTap: () => bring ? pickWhere(context) : nav.go('fwhere'),
            child: Box(
              margin: formPad,
              pad: const EdgeInsets.fromLTRB(18, 14, 16, 14),
              child: Row(spacing: 14, children: [
                Ic(bring ? 'pin' : 'shop', size: 24, color: F.link),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ft(
                      !bring
                          ? only
                              ? '${ready.first.kitchen.name}, ${uncap(ready.first.kitchen.area)}'
                              : 'You’ll collect it'
                          : f.address.trim().isEmpty
                              ? only
                                  ? 'Where should it go?'
                                  : 'Add your address'
                              : f.address,
                      16.5,
                      650,
                    ),
                    ft(
                      missing.isNotEmpty
                          ? (bring ? 'Add your address and phone number' : 'Add your name and phone number')
                          : '${f.name}, ${phoneText(f.phone)}',
                      15,
                      400,
                      F.mute,
                    ),
                  ]),
                ),
                const Ic('right', size: 19, color: F.mute),
              ]),
            ),
          ),
          if (only) _note(ready.first.kitchen, 'Tell the kitchen something'),
          const SizedBox(height: 4),
          walletRow(total),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 26),
            child: Money([
              ('Food', naira(store.foodSubtotal)),
              (
                store.foodTrips > 1 ? 'Delivery from ${store.foodTrips} kitchens' : bring ? 'Delivery' : 'You collect',
                bring ? naira(store.foodFee) : 'Free',
              ),
              ...walletLine(total),
            ], 'To pay', naira(total - walletPart(total))),
          ),
        ],
        if (shut.isNotEmpty) ...[
          if (ready.isNotEmpty) const FoodHd('Closed now', top: 14),
          for (final (i, p) in shut.indexed) ..._pot(p, only: only, first: i == 0),
          const SizedBox(height: 26),
        ],
      ]),
      bottom: Foot([
        Expanded(
          child: ready.isEmpty || store.early
              ? Btn(store.early ? opensLater : open.isEmpty ? shut.first.kitchen.opens! : 'Finished for today', onTap: null)
              : Btn(
                  missing.isEmpty ? payText(total) : 'Continue',
                  busy: buying,
                  onTap: () => nav.loggedIn(() => missing.isEmpty
                      ? buy(() => store.orderFood(wallet: fromWallet), after: 'forders')
                      : nav.go('fwhere', ['pay'])),
                ),
        ),
      ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.line, {super.key, required this.onStep, required this.onChange});
  final FoodLine line;
  final ValueChanged<int> onStep;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final store = context.store, d = dishes[line.dish]!, how = store.lineText(line);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 15, children: [
        RoundPic(d.picture, size: MediaQuery.sizeOf(context).width <= 350 ? 70 : 84),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
              Expanded(child: Text(d.name, style: fs(20, w: 700, ls: -.2, lh: 1.15))),
              ft(naira(store.priceOfLine(line)), 17, 650, F.ink, 1.3),
            ]),
            if (how.isNotEmpty) ...[const SizedBox(height: 3), ft(how, 15, 400, F.mute)],
            if (d.gone) ...[const SizedBox(height: 3), ft('Finished for today', 15, 600, C.amber)],
            const SizedBox(height: 7),
            Wrap(
              spacing: 18,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                HowMany(line.quantity, least: 0, what: ' ${d.name}', onStep: onStep),
                if (d.asks.isNotEmpty || d.hot) Lk('Change', label: 'Change ${d.name}', onTap: onChange),
              ],
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Name, phone and address, for people without saved addresses.
class WherePage extends StatefulWidget {
  const WherePage({super.key, this.pay = false});

  /// It's for the order being made.
  final bool pay;
  @override
  State<WherePage> createState() => _WherePageState();
}

class _WherePageState extends PageState<WherePage> with Fields {
  /// Collecting it needs no address, but one can still be saved from the home page.
  bool get _needsAddress => store.foodBrought || !widget.pay && store.food.isEmpty;

  @override
  List<String> get fieldOrder => ['name', 'phone', if (_needsAddress) ...['address', 'landmark']];

  @override
  void submit() {
    final f = store.form, name = value('name'), tel = value('phone'), address = value('address');
    final ok = check({
      'name': name.length > 1 ? null : 'Enter your full name',
      'phone': phoneOk(tel) ? null : phoneMessage,
      if (_needsAddress) 'address': address.length > 3 ? null : 'Say where the biker should bring it',
    });
    if (!ok) return;
    f
      ..name = name
      ..phone = phoneText(tel);
    if (_needsAddress) {
      if (f.address != address) f.addressId = null;
      f
        ..address = address
        ..landmark = value('landmark')
        ..ready = true;
    }
    store.changed();
    nav.back();
  }

  @override
  Widget build(BuildContext context) {
    final f = store.form;
    return Pg(
      top: Bar(_needsAddress ? 'Where should it go?' : 'Who is collecting?'),
      body: Scroll([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
          child: AutofillGroup(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              field('name', 'Full name', kind: FieldKind.name, start: f.name.isEmpty ? store.who?.name ?? '' : f.name),
              field(
                'phone',
                'Phone number',
                kind: FieldKind.phone,
                start: f.phone.isEmpty ? phoneText(store.who?.phone ?? '') : f.phone,
              ),
              if (_needsAddress) ...[
                field('address', 'Hostel or house address', kind: FieldKind.address, start: f.address),
                field(
                  'landmark',
                  'Nearest landmark',
                  tag: 'optional',
                  start: f.landmark,
                  placeholder: 'Such as a shop, gate or mosque',
                ),
              ],
            ]),
          ),
        ),
      ]),
      bottom: Foot([Expanded(child: Btn('Save', onTap: submit))]),
    );
  }
}

