import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../actions.dart';
import '../data/models.dart' show Order;
import '../logic/account.dart';
import '../logic/chats.dart';
import '../logic/food.dart';
import '../logic/orders.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/cards.dart' show Signed;
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/pic.dart' hide Cover;
import '../widgets/dishes.dart';
import 'account.dart' show Working;
import 'shopping.dart' show SearchBox;

/// Chooses where food is brought: from the saved addresses, or by typing one.
void pickWhere(BuildContext context) {
  final nav = context.nav, store = context.store;
  if (store.addresses.isNotEmpty) {
    nav.sheet((_) => AddressSheet(onPicked: () {}));
  } else {
    nav.go('fwhere');
  }
}

class FoodHomePage extends StatefulWidget {
  const FoodHomePage({super.key});
  @override
  State<FoodHomePage> createState() => _FoodHomePageState();
}

class _FoodHomePageState extends PageState<FoodHomePage> {
  String _kind = foodKinds.first.$1;

  @override
  Widget build(BuildContext context) {
    final all = _kind == foodKinds.first.$1, coming = store.foodComing;
    final eaten = store.ordersOf(food: true).where((o) => o.done && kitchens.containsKey(o.shop)).firstOrNull;
    final cheap = [
      for (final d in dishes.values)
        if (d.price <= 1000 && store.canCook(d)) d,
    ];
    return Pg(
      top: const _Where(),
      body: Scroll([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 15),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(fit: BoxFit.scaleDown, child: foodHead('What are you eating?', 38)),
          ),
        ),
        SearchLink('Search food or a kitchen', onTap: () {
          nav.typing = true;
          nav.tab('fsearch');
        }),
        if (coming != null) _Coming(coming),
        const SizedBox(height: 18),
        _Kinds(_kind, onPick: (k) => setState(() => _kind = k)),
        const SizedBox(height: 20),
        DishWheel(store.foodOf(_kind), key: ValueKey(_kind)),
        if (all && coming == null && eaten != null) _Again(eaten),
        FoodHd(all ? 'Kitchens near you' : 'Who makes it'),
        for (final k in store.kitchensFor(_kind)) KitchenCard(k),
        if (all && cheap.isNotEmpty) ...[
          const FoodHd('Small and cheap', top: 14),
          HRow(gap: 16, [for (final d in cheap) DishBit(d)]),
        ],
        const SizedBox(height: 26),
      ]),
    );
  }
}

/// Where the food is going, and the way to the other side.
class _Where extends StatelessWidget {
  const _Where();

  @override
  Widget build(BuildContext context) {
    final to = context.store.form.address.trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Row(children: [
        const BackBtn(),
        const SizedBox(width: 12),
        Expanded(
          child: Tap(
            onTap: () => pickWhere(context),
            label: to.isEmpty ? 'Add your address' : 'Bring it to $to. Change',
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ft('Bring it to', 14, 500, F.mute, 1.25),
                  Row(children: [
                    Flexible(child: ft(to.isEmpty ? 'Add your address' : to, 17, 650, F.ink, 1.3, null, 1)),
                    const SizedBox(width: 4),
                    const RotatedBox(
                      quarterTurns: 1,
                      child: Ic('right', size: 18, color: F.link, width: 2.6),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        const SwitchBtn(),
      ]),
    );
  }
}

/// Kinds of food in small circles. The page below changes without leaving it.
class _Kinds extends StatelessWidget {
  const _Kinds(this.at, {required this.onPick});
  final String at;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => HRow(
    gap: 10,
    pad: const EdgeInsets.symmetric(horizontal: 14),
    [
      for (final (name, dish) in foodKinds)
        if (dishes.values.any((d) => d.kinds.contains(name)))
        Tap(
          onTap: () => onPick(name),
          selected: name == at,
          child: SizedBox(
            width: 82,
            child: Column(children: [
              AnimatedContainer(
                duration: Duration(milliseconds: calm(context) ? 0 : 220),
                curve: slideCurve,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: name == at ? F.orange : F.orange.withValues(alpha: 0),
                    width: 3,
                  ),
                ),
                child: RoundPic(sampleDishes[dish]!.picture, size: 62),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: ft(name, 15, name == at ? 700 : 500, name == at ? F.ink : F.mute, 1.25),
              ),
            ]),
          ),
        ),
    ],
  );
}

/// Dishes in big circles that roll past by themselves, until someone touches them.
class DishWheel extends StatefulWidget {
  const DishWheel(this.dishes, {super.key});
  final List<Dish> dishes;

  @override
  State<DishWheel> createState() => _DishWheelState();
}

class _DishWheelState extends State<DishWheel> {
  int get _n => widget.dishes.length;

  /// With three or more it goes round and round, so there's always one on each side.
  bool get _round => _n > 2;
  late int _at = _round ? _n * 400 : 0;
  late final _pages = PageController(initialPage: _at, viewportFraction: .555);

  Dish _dish(int i) => widget.dishes[i % _n];

  /// How long a dish stays in the middle, and how long it stays after someone has touched it.
  static const _stay = Duration(milliseconds: 3200), _rest = Duration(seconds: 7);
  Timer? _next;
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _wait(_stay);
  }

  void _wait(Duration time) {
    _next?.cancel();
    if (_n > 1) _next = Timer(time, _roll);
  }

  void _roll() {
    if (!mounted) return;
    _wait(_stay);
    // It stands still when another page is in front, and for people who want less movement or use a screen reader.
    if (_held || calm(context) || MediaQuery.accessibleNavigationOf(context)) return;
    if (!TickerMode.valuesOf(context).enabled || !_pages.hasClients || _pages.position.isScrollingNotifier.value) return;
    _pages.animateToPage(
      _round ? _at + 1 : (_at + 1) % _n,
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOutCubic,
    );
  }

  void _hold(bool on) {
    _held = on;
    on ? _next?.cancel() : _wait(_rest);
  }

  @override
  void dispose() {
    _next?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _show(int i) => calm(context)
      ? _pages.jumpToPage(i)
      : _pages.animateToPage(i, duration: const Duration(milliseconds: 420), curve: slideCurve);

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context), width = math.min(screen.width, 560.0);
    final size = math.min(width * .7, math.max(180.0, screen.height * .275)), d = _dish(_at);
    final can = !d.gone, k = kitchens[d.kitchen]!;
    return Column(children: [
      SizedBox(
        height: size * 1.03,
        child: Listener(
          onPointerDown: (_) => _hold(true),
          onPointerUp: (_) => _hold(false),
          onPointerCancel: (_) => _hold(false),
          child: PageView.builder(
            controller: _pages,
            clipBehavior: Clip.none,
            itemCount: _round ? null : _n,
            onPageChanged: (i) => setState(() => _at = i),
            itemBuilder: (context, i) => AnimatedBuilder(
              animation: _pages,
              builder: (context, _) {
                final here = _pages.position.haveDimensions ? _pages.page! : _at.toDouble();
                final off = (i - here).clamp(-1.6, 1.6), far = off.abs();
                return Align(
                  alignment: Alignment.topCenter,
                  child: Transform.translate(
                    offset: Offset(0, size * .13 * far * far),
                    child: Transform.scale(
                      scale: 1 - .3 * far.clamp(0, 1),
                      child: Opacity(
                        opacity: 1 - .4 * far.clamp(0, 1),
                        child: Tap(
                          onTap: () => i == _at ? context.nav.go('dish', [_dish(i).id]) : _show(i),
                          label: i == _at ? 'See ${_dish(i).name}' : _dish(i).name,
                          child: RoundPic(_dish(i).picture, size: size, dim: _dish(i).gone),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      AnimatedSwitcher(
        duration: Duration(milliseconds: calm(context) ? 0 : 260),
        transitionBuilder: (child, t) => FadeTransition(
          opacity: t,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, .1), end: Offset.zero).animate(t),
            child: child,
          ),
        ),
        child: Padding(
          key: ValueKey(d.id),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(d.name, style: fs(30))),
            const SizedBox(height: 5),
            ft(k.sample ? 'Sample' : '${k.name}, ${uncap(k.time)}', 16, k.open ? 400 : 600, k.open ? F.mute : C.amber, 1.35, TextAlign.center),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 16, children: [
              Text(naira(d.price), style: fs(27, w: 700, ls: -.2)),
              if (can)
                Tap(
                  onTap: () => context.nav.addDish(d),
                  label: 'Add ${d.name}',
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 50),
                    padding: const EdgeInsets.fromLTRB(18, 0, 22, 0),
                    decoration: BoxDecoration(
                      color: F.orange,
                      borderRadius: rounded(14),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
                      const Ic('plus', size: 19, color: F.on, width: 2.8),
                      ft('Add', 17, 700, F.on, 1.2),
                    ]),
                  ),
                )
              else
                ft('Finished for today', 16, 600, C.amber),
            ]),
          ]),
        ),
      ),
    ]);
  }
}

/// Food that's being made or brought now.
class _Coming extends StatelessWidget {
  const _Coming(this.order);
  final Order order;

  @override
  Widget build(BuildContext context) {
    final (title, text) = context.store.aboutOrder(order);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Tap(
        onTap: () => context.nav.go('order', [order.id]),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
          decoration: BoxDecoration(color: F.chosen, borderRadius: rounded(20)),
          child: Row(spacing: 14, children: [
            RoundPic(order.lines.first.photo, size: 74),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: fs(20, w: 700, ls: -.2, lh: 1.15)),
                const SizedBox(height: 3),
                ft(text, 15, 500, F.soft, 1.35, null, 2),
              ]),
            ),
            const Ic('right', size: 20, color: F.mute),
          ]),
        ),
      ),
    );
  }
}

/// The last thing they ate, one tap away.
class _Again extends StatelessWidget {
  const _Again(this.order);
  final Order order;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 34, 20, 0),
      child: Tap(
        onTap: () => context.nav.eatAgain(order),
        label: 'Order again: ${store.orderName(order)}',
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 18, 12),
          decoration: BoxDecoration(color: F.panel, borderRadius: rounded(20)),
          child: Row(spacing: 14, children: [
            RoundPic(order.lines.first.photo, size: 70),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Order this again', style: fs(20, w: 700, ls: -.2, lh: 1.15)),
                const SizedBox(height: 3),
                ft('${store.orderName(order)}, ${order.shopName}', 15, 400, F.mute),
              ]),
            ),
            const Ic('ret', size: 22, color: F.link, width: 2),
          ]),
        ),
      ),
    );
  }
}

/// A kitchen: a photo of its food, with the dish it's known for in a circle in front.
class KitchenCard extends StatelessWidget {
  const KitchenCard(this.kitchen, {super.key});
  final Kitchen kitchen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final w = box.maxWidth - 40, h = w * .52, known = dishes[kitchen.known]!;
    // One photo isn't shown twice.
    final round = kitchen.cover == null ? 0.0 : math.min(w * .28, 116.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      child: Tap(
        onTap: () => context.nav.go('kitchen', [kitchen.id]),
        child: Stack(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Cover(kitchen, width: w, height: h),
              if (kitchen.sample) const Positioned(left: 12, top: 12, child: SampleTag()),
            ]),
            Padding(
              padding: EdgeInsets.only(top: 13, left: 2, right: round == 0 ? 0 : round + 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(kitchen.name, style: fs(24, w: 700, ls: -.3, lh: 1.12)),
                const SizedBox(height: 3),
                ft(kitchen.kind, 15.5, 400, F.mute),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 5, left: 2),
              child: FoodFacts(kitchen),
            ),
          ]),
          if (round > 0)
            Positioned(right: 12, top: h - round * .56, child: RoundPic(known.picture, size: round)),
        ]),
      ),
    );
  });
}

/// The kitchen's photo, or one of its food, or our drawing. Darker while it's closed.
class Cover extends StatelessWidget {
  const Cover(this.kitchen, {super.key, required this.width, required this.height, this.radius = 20});
  final Kitchen kitchen;
  final double width, height, radius;

  @override
  Widget build(BuildContext context) {
    final known = dishes[kitchen.known]!, photo = kitchen.cover ?? (known.hasPhoto ? known.picture : null);
    return ClipRRect(
      borderRadius: rounded(radius),
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(
          kitchen.open ? const Color(0x1F4B1A1E) : const Color(0xA84B1A1E),
          BlendMode.srcATop,
        ),
        child: photo == null
            ? Signed('c-kitchen', kitchen.name, width: width, height: height)
            : FillPic(photo, width: width, height: height),
      ),
    );
  }
}

class FoodSearchPage extends StatefulWidget {
  const FoodSearchPage({super.key});
  @override
  State<FoodSearchPage> createState() => _FoodSearchPageState();
}

class _FoodSearchPageState extends PageState<FoodSearchPage> {
  final _text = TextEditingController(), _focus = FocusNode();

  static const _ideas = ['Jollof', 'Amala', 'Shawarma', 'Pizza', 'Zobo'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!nav.typing) return;
    nav.typing = false;
    after(60, _focus.requestFocus);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _use(String s) {
    _text.text = s;
    _focus.unfocus();
    store.rememberFood(s);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final typed = _text.text.trim(), found = store.findFood(typed);
    final nothing = found.dishes.isEmpty && found.kitchens.isEmpty;
    return Pg(
      top: Column(children: [
        const TabBarTitle('Search'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: SearchBox(
            controller: _text,
            focus: _focus,
            hint: 'Jollof, suya, a kitchen',
            lead: const Ic('se', size: 21, color: F.mute),
            onChanged: (_) => setState(() {}),
            onSubmitted: _use,
            trail: typed.isEmpty
                ? null
                : Tap(
                    label: 'Clear',
                    onTap: () {
                      setState(_text.clear);
                      _focus.requestFocus();
                    },
                    child: const SizedBox.square(
                      dimension: 48,
                      child: Center(child: Ic('x', size: 19, width: 2.2, color: F.soft)),
                    ),
                  ),
          ),
        ),
      ]),
      body: Scroll([
        if (typed.length < 2) ...[
          if (store.foodRecent.isNotEmpty) ...[
            const FoodHd('You looked for', top: 16),
            _chips(store.foodRecent),
          ],
          FoodHd('People order', top: store.foodRecent.isEmpty ? 16 : 30),
          _chips(_ideas),
          const FoodHd('All kitchens'),
          for (final k in kitchens.values) KitchenCard(k),
        ] else if (nothing)
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 40, 32, 0),
            child: Column(children: [
              const RoundIcon('se'),
              const SizedBox(height: 26),
              foodHead('Nobody is cooking “$typed”', 27, align: TextAlign.center),
              const SizedBox(height: 8),
              ft('Check the spelling, or try a shorter word.', 16, 400, F.mute, 1.4, TextAlign.center),
              const SizedBox(height: 22),
              _chips(_ideas, middle: true),
            ]),
          )
        else ...[
          const SizedBox(height: 8),
          for (final d in found.dishes) DishRow(d, kitchen: true),
          if (found.kitchens.isNotEmpty) ...[
            FoodHd('Kitchens', top: found.dishes.isEmpty ? 8 : 30),
            for (final k in found.kitchens) KitchenCard(k),
          ],
        ],
        const SizedBox(height: 20),
      ]),
    );
  }

  Widget _chips(List<String> words, {bool middle = false}) => Padding(
    padding: EdgeInsets.symmetric(horizontal: middle ? 0 : 20),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: middle ? WrapAlignment.center : WrapAlignment.start,
      children: [for (final w in words) Pill(w, toggles: false, onTap: () => _use(w))],
    ),
  );
}

class FoodAccountPage extends StatelessWidget {
  const FoodAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store, u = store.who, open = store.foodComing;
    return Pg(
      top: const TabBarTitle('Account'),
      body: Scroll([
        const SizedBox(height: 8),
        if (u == null)
          Box(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            pad: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              foodHead('Log in to order', 25),
              const SizedBox(height: 16),
              Two([
                Btn('Create account', onTap: () => nav.go('signup')),
                Btn('Log in', style: BtnStyle.soft, onTap: () => nav.go('login')),
              ]),
            ]),
          )
        else
          Tap(
            onTap: () => nav.go('edit'),
            label: '${u.name}, ${u.email}. Edit profile',
            child: Box(
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              pad: const EdgeInsets.fromLTRB(16, 16, 18, 16),
              child: Row(spacing: 16, children: [
                Container(
                  width: 62,
                  height: 62,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: F.orange, shape: BoxShape.circle),
                  child: Text(cap(firstName(u.name)).characters.first, style: fs(30, c: F.on, ls: 0)),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u.name, style: fs(23, w: 700, ls: -.3, lh: 1.15)),
                    ft(u.email, 16, 400, F.mute, 1.35, null, 1),
                  ]),
                ),
                const Ic('pen', size: 21, color: F.mute),
              ]),
            ),
          ),
        Group([
          if (u != null) ...[
            RowLink(
              'My orders',
              icon: 'pot',
              sub: open == null ? null : store.aboutOrder(open).$1,
              onTap: () => nav.tab('forders'),
            ),
            RowLink('Wallet', icon: 'cash', sub: naira(store.mine?.wallet ?? 0), onTap: () => nav.go('wallet')),
            RowLink('Messages', icon: 'msg', count: store.unreadMessages, onTap: () => nav.go('messages')),
          ],
          RowLink('My addresses', icon: 'pin', sub: store.mainAddress?.address, onTap: () => nav.go('addresses')),
          RowLink('Settings', icon: 'gear', onTap: () => nav.go('settings')),
          RowLink('Help', icon: 'ask', onTap: () => nav.go('help')),
          if (u != null)
            RowLink('Log out', icon: 'out', arrow: false, onTap: nav.logOut),
        ]),
        const Working(),
      ]),
    );
  }
}
