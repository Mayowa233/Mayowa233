import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Thumb;

import 'data/catalog.dart';
import 'data/menu.dart';
import 'data/models.dart' show Side;
import 'data/terms.dart';
import 'logic/cart.dart';
import 'logic/chats.dart';
import 'logic/desk.dart';
import 'logic/version.dart';
import 'nav.dart';
import 'pages/account.dart';
import 'pages/alerts.dart';
import 'pages/buying.dart';
import 'pages/card.dart';
import 'pages/choose.dart';
import 'pages/desk.dart';
import 'pages/dish.dart';
import 'pages/eating.dart';
import 'pages/food.dart';
import 'pages/food_order.dart';
import 'pages/home.dart';
import 'pages/hours.dart';
import 'pages/inbox.dart';
import 'pages/login.dart';
import 'pages/offline.dart';
import 'pages/orders.dart';
import 'pages/record.dart';
import 'pages/points.dart';
import 'pages/ride.dart';
import 'pages/sellers.dart';
import 'pages/shopping.dart';
import 'pages/support.dart';
import 'pages/version.dart';
import 'pages/wallet.dart';
import 'pages/welcome.dart';
import 'theme.dart';
import 'tour.dart';
import 'widgets/common.dart';
import 'widgets/icons.dart';
import 'widgets/motion.dart';
import 'widgets/dishes.dart';
import 'widgets/fetching.dart';

/// Every page in the app, by name.
Widget pageFor(Entry e, {required bool isTab}) {
  final a = e.arg(0) ?? '', b = e.arg(1) ?? '', c = e.arg(2) ?? '';
  final what = switch (e.name) {
    'product' => products,
    'shop' => shops,
    'kitchen' => kitchens,
    'dish' => dishes,
    _ => null,
  };
  // Opened from an alert before the shops have arrived, or it's not sold any more.
  if (what != null && what[a] == null) return Fetching(_nameOf(e), then: () => what[a] == null ? null : pageFor(e, isTab: isTab));
  return switch (e.name) {
    'home' => const HomePage(),
    'categories' => const CategoriesPage(),
    'list' => ListPage(a, query: b, scope: c),
    'search' => SearchPage(scope: a, text: b),
    'none' => NoResultsPage(a, scope: b),
    'product' => ProductPage(a),
    'reviews' => ReviewsPage(a, stars: int.tryParse(b) ?? 0, kitchen: c == 'kitchen'),
    'offline' => OfflinePage(a),
    'shop' => ShopPage(a),
    'shops' => const SellersPage(),
    'kitchens' => const SellersPage(food: true),
    'cart' => CartPage(isTab: isTab),
    'details' => const DetailsPage(),
    'payment' => const PaymentPage(),
    'transfer' => TransferPage(int.tryParse(a) ?? 0),
    'signup' => SignUpPage(a),
    'login' => LogInPage(a),
    'code' => CodePage(a, role: b),
    'forgot' => ForgotPage(a),
    'newpass' => NewPasswordPage(a),
    'apply' => ApplyPage(a),
    'orders' => const OrdersPage(),
    'order' => OrderPage(a),
    'saved' => const SavedPage(),
    'messages' => const MessagesPage(),
    'chat' => ChatPage(a),
    'notes' => const NotesPage(),
    'account' => const AccountPage(),
    'edit' => const EditProfilePage(),
    'addresses' => const AddressesPage(),
    'addr' => AddressPage(id: e.arg(0)),
    'settings' => const SettingsPage(),
    'password' => const PasswordPage(),
    'delacc' => const DeleteAccountPage(),
    'terms' => const WordsPage('What we all agree to', terms, 'terms'),
    'biker-terms' => const WordsPage('Terms for bikers', bikerTerms, 'biker-terms'),
    'privacy' => const WordsPage('What we keep about you', privacy, 'privacy'),
    'help' => const HelpPage(),
    'support' => SupportPage(a),
    'fhome' => const FoodHomePage(),
    'fsearch' => const FoodSearchPage(),
    'forders' => const FoodOrdersPage(),
    'faccount' => const FoodAccountPage(),
    'kitchen' => KitchenPage(a),
    'dish' => DishPage(a, line: int.tryParse(b)),
    'basket' => const BasketPage(),
    'fwhere' => WherePage(pay: a == 'pay'),
    'wallet' => const WalletPage(),
    'cashout' => const CashOutPage(),
    'alerts' => const AlertsPage(),
    'today' => const TodayPage(),
    'sales' => const SalesPage(),
    'sale' => SalePage(a),
    'record' => RecordPage(a),
    'desk' => const DeskPage(),
    'hours' => const HoursPage(),
    'points' => const PointsPage(),
    'card' => const CardPage(),
    'rides' => const RidesPage(),
    'job' => JobPage(a),
    'earned' => const EarnedPage(),
    'rider' => const RiderPage(),
    'topic' => TopicPage(int.parse(a)),
    'answer' => AnswerPage((topic: int.parse(a), item: int.parse(b))),
    _ => throw ArgumentError('No page called ${e.name}'),
  };
}

/// What the page is about, for the top of it while it waits for a connection.
String _nameOf(Entry e) {
  final a = e.arg(0);
  return switch (e.name) {
        'product' => products[a]?.name,
        'shop' => shops[a]?.name,
        'kitchen' => kitchens[a]?.name,
        'dish' => dishes[a]?.name,
        'list' => a,
        'shops' => 'Shops',
        'kitchens' => 'Kitchens',
        'reviews' => 'Reviews',
        'payment' => 'Checkout',
        'record' => 'Record it',
        _ => null,
      } ??
      '';
}

/// Draws the open pages of both sides, and the messages that appear over them.
class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store, mq = MediaQuery.of(context);
    final banded = store.offline || store.backOnline;
    if (!store.started && store.offline && !store.goOn) {
      return const _Frame(child: NoInternetPage());
    }
    if (!store.started) {
      return _Frame(
        child: WelcomePage(onStart: nav.begin, onWork: nav.begin, back: store.welcomed, who: store.who),
      );
    }
    if (store.tooOld) return const _Frame(child: TooOldPage());
    // For what hangs over the pages. The pages themselves get their own.
    final skin = nav.side == Side.food ? Skin.food : Skin.market;
    final now = nav.side, choosing = nav.choosing, crossing = nav.crossing;
    final keyboard = mq.viewInsets.bottom, floor = floorGap(mq.padding.bottom);
    final top = nav.top;
    return PopScope(
      // Only the welcome, which was drawn above, leaves the app.
      canPop: false,
      onPopInvokedWithResult: (popped, _) => popped ? null : nav.back(),
      child: _Frame(
        dark: banded || !choosing && now == Side.food,
        child: NetBand(child: Builder(builder: (context) {
          return Stack(fit: StackFit.expand, children: [
          if (choosing || crossing != null && crossing.from == null)
            KeyedSubtree(
              key: const ValueKey('choose'),
              child: IgnorePointer(
                ignoring: !choosing,
                child: ExcludeSemantics(excluding: !choosing, child: const ChoosePage()),
              ),
            ),
          // The one you're on goes on top. The other stays as it was, out of sight.
          if (!choosing)
            for (final s in [...Side.values.where((s) => s != now), now])
              if (nav.visited(s))
                _SideHost(
                  key: ValueKey(s),
                  side: s,
                  active: s == now,
                  shown: s == now || crossing?.from == s,
                  crossing: s == now ? crossing : null,
                ),
          Positioned(
            left: 16,
            right: 16,
            bottom: math.max(
              keyboard + 16,
              floor +
                  92 +
                  (const {'addresses', 'cart'}.contains(top.name) || nav.showsBasket(top) ? 72 : 0),
            ),
            child: SkinScope(skin: skin, child: const _Toast()),
          ),
          SkinScope(skin: skin, child: const Working()),
          const NewVersion(),
          const TourHost(),
        ]);
        })),
      ),
    );
  }
}

/// One side of the app, in its own colours.
class _SideHost extends StatelessWidget {
  const _SideHost({
    super.key,
    required this.side,
    required this.active,
    required this.shown,
    required this.crossing,
  });
  final Side side;
  final bool active, shown;
  final Crossing? crossing;

  @override
  Widget build(BuildContext context) {
    final skin = side == Side.food ? Skin.food : Skin.market;
    return Offstage(
      offstage: !shown,
      child: TickerMode(
        enabled: shown,
        child: IgnorePointer(
          ignoring: !active,
          child: ExcludeSemantics(
            excluding: !active,
            child: ExcludeFocus(
              excluding: !active,
              child: _Reveal(
                crossing: crossing,
                color: side == Side.food ? F.orange : C.page,
                child: SkinScope(
                  skin: skin,
                  child: TextSelectionTheme(
                    data: TextSelectionThemeData(
                      cursorColor: skin.link,
                      selectionHandleColor: skin.link,
                      selectionColor: skin.link.withValues(alpha: .35),
                    ),
                    child: ColoredBox(color: skin.page, child: _SideView(side)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The open pages of one side, its tabs, and the food order so far.
class _SideView extends StatelessWidget {
  const _SideView(this.side);
  final Side side;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom, floor = floorGap(mq.padding.bottom);
    final stack = nav.stackOf(side), top = nav.topOf(side), under = nav.underOf(side);
    final at = stack.indexOf(top), tabsShown = Nav.hasTabs(top) && keyboard == 0;
    bool shown(int i) {
      final e = stack[i];
      return i >= at || !top.settled && (e == under || e.replaced);
    }

    final quick = calm(context);
    return Stack(children: [
      Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: ClipRect(
          child: Stack(fit: StackFit.expand, children: [
            for (final (i, e) in stack.indexed)
              _PageHost(
                key: e.key,
                entry: e,
                isTab: i == 0,
                shown: shown(i),
                onTop: i == at,
                leaving: e.leaving,
                // Pages run behind the tabs, and are told how much is covered.
                covered: keyboard > 0
                    ? 0
                    : (Nav.hasTabs(e) ? _tabsHeight + mq.padding.bottom + (side == Side.food ? _markUp : 0) : mq.padding.bottom) +
                        (nav.showsBasket(e) ? BasketBar.height + (Nav.hasTabs(e) ? 8 : 16) : 0),
              ),
          ]),
        ),
      ),
      if (side == Side.food)
        AnimatedPositioned(
          duration: Duration(milliseconds: quick ? 0 : 300),
          curve: slideCurve,
          left: 16,
          right: 16,
          bottom: tabsShown ? mq.padding.bottom + _tabsHeight + _markUp + 6 : floor,
          child: _Rises(
            show: nav.showsBasket(top) && keyboard == 0,
            child: const BasketBar(),
          ),
        ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: _Rises(show: tabsShown, child: _Tabs(side)),
      ),
    ]);
  }
}

/// Something at the bottom that comes up when it's needed, and goes down again.
class _Rises extends StatelessWidget {
  const _Rises({required this.show, required this.child});
  final bool show;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: Duration(milliseconds: calm(context) ? 0 : 260),
        switchInCurve: slideCurve,
        switchOutCurve: slideCurve.flipped,
        transitionBuilder: (child, t) => SlideTransition(
          position: Tween(begin: const Offset(0, 2.6), end: Offset.zero).animate(t),
          child: child,
        ),
        child: show ? child : const SizedBox(width: double.infinity),
      );
}

/// Shows a side through a circle that grows until it fills the screen. Its colour runs ahead.
class _Reveal extends StatefulWidget {
  const _Reveal({required this.crossing, required this.color, required this.child});
  final Crossing? crossing;
  final Color color;
  final Widget child;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 680),
    value: widget.crossing == null ? 1 : 0,
  );
  late Nav _nav;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _nav = context.nav;
    if (widget.crossing != null && _c.value == 0 && !_c.isAnimating) _run();
  }

  @override
  void didUpdateWidget(_Reveal old) {
    super.didUpdateWidget(old);
    if (widget.crossing != null && widget.crossing != old.crossing) _run();
  }

  void _run() {
    final x = widget.crossing;
    _c.forward(from: 0).whenComplete(() {
      if (mounted && _nav.crossing == x) _nav.crossed();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final x = widget.crossing, size = MediaQuery.sizeOf(context);
    // On a wide screen the app is a phone-shaped strip in the middle.
    final at = x == null ? Offset.zero : x.at - Offset(math.max(0, (size.width - 560) / 2), 0);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) => CustomPaint(
        painter: x == null ? null : _Disc(at, x.radius, _c.value, widget.color),
        child: ClipPath(
          clipper: x == null ? null : _Hole(at, _c.value),
          clipBehavior: x == null ? Clip.none : Clip.antiAlias,
          child: child,
        ),
      ),
    );
  }
}

/// Far enough to reach the furthest corner.
double _reach(Offset at, Size s) =>
    Offset(math.max(at.dx, s.width - at.dx), math.max(at.dy, s.height - at.dy)).distance;

class _Disc extends CustomPainter {
  const _Disc(this.at, this.start, this.t, this.color);
  final Offset at;
  final double start, t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final k = Curves.easeInOutCubic.transform((t / .86).clamp(0, 1));
    canvas.drawCircle(at, start + (_reach(at, size) - start) * k, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Disc o) => o.t != t || o.at != at || o.color != color;
}

class _Hole extends CustomClipper<Path> {
  const _Hole(this.at, this.t);
  final Offset at;
  final double t;

  @override
  Path getClip(Size size) {
    final k = Curves.easeInOutCubic.transform(((t - .14) / .86).clamp(0, 1));
    return Path()..addOval(Rect.fromCircle(center: at, radius: _reach(at, size) * k));
  }

  @override
  bool shouldReclip(_Hole o) => o.t != t || o.at != at;
}

/// Keeps the app phone-shaped on wide screens, and lets text boxes work.
class _Frame extends StatelessWidget {
  const _Frame({required this.child, this.dark = false});
  final Widget child;
  final bool dark;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        // The phone's own clock and buttons are dark on the shop, and light on Food.
        value: SystemUiOverlayStyle(
          statusBarColor: const Color(0x00000000),
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: dark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: const Color(0x00000000),
          systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        ),
        child: ColoredBox(
          color: C.road,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Material(color: C.page, child: child),
            ),
          ),
        ),
      );
}

/// One page. Slides in from the right, and back out again.
class _PageHost extends StatefulWidget {
  const _PageHost({
    super.key,
    required this.entry,
    required this.isTab,
    required this.shown,
    required this.onTop,
    required this.leaving,
    required this.covered,
  });
  final Entry entry;
  final bool isTab, shown, onTop, leaving;

  /// How much of the bottom has something floating over it.
  final double covered;
  @override
  State<_PageHost> createState() => _PageHostState();
}

class _PageHostState extends State<_PageHost> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 200),
    value: widget.entry.slide ? 0 : 1,
  );
  late final _t = CurvedAnimation(parent: _c, curve: slideCurve, reverseCurve: slideCurve.flipped);
  late final Widget _page = pageFor(widget.entry, isTab: widget.isTab);
  bool _started = false;
  late Nav _nav;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _nav = context.nav;
    if (_started) return;
    _started = true;
    if (widget.entry.slide) _run(1);
  }

  @override
  void didUpdateWidget(_PageHost old) {
    super.didUpdateWidget(old);
    if (widget.leaving && !old.leaving) _run(0);
  }

  Future<void> _run(double to) async {
    if (calm(context)) {
      _c.value = to;
      // Not while the pages are being built.
      await Future<void>.microtask(() {});
    } else {
      try {
        await (to == 1 ? _c.forward() : _c.reverse()).orCancel;
      } on TickerCanceled {
        return; // Closed, or turned back half way.
      }
    }
    if (mounted) _nav.settled(widget.entry);
  }

  @override
  void dispose() {
    _t.dispose();
    _c.dispose();
    super.dispose();
  }

  MediaQueryData _inside(MediaQueryData mq) => mq.removeViewInsets(removeBottom: true).copyWith(
        padding: mq.padding.copyWith(bottom: widget.covered),
      );

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    if (!context.store.offline) e.waits = false;
    return Offstage(
        offstage: !widget.shown,
        child: TickerMode(
          enabled: widget.shown,
          child: IgnorePointer(
            ignoring: !widget.onTop,
            child: ExcludeSemantics(
              excluding: !widget.onTop,
              child: ExcludeFocus(
                excluding: !widget.onTop,
                child: AnimatedBuilder(
                  animation: _t,
                  builder: (_, child) => Opacity(
                    opacity: _t.value.clamp(0, 1),
                    child: FractionalTranslation(
                      translation: Offset(.28 * (1 - _t.value), 0),
                      child: child,
                    ),
                  ),
                  child: RepaintBoundary(
                    child: MediaQuery(
                      data: _inside(MediaQuery.of(context)),
                      child: EntryScope(
                        entry: e,
                        child: e.waits ? OfflinePage(_nameOf(e)) : _page,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
  }
}

const _tabsHeight = 64.0;

/// How far Food's circle stands above the bar.
const _markUp = 14.0;

/// The tabs at the bottom. A short line marks the one you're at. In Food it's a circle.
class _Tabs extends StatelessWidget {
  const _Tabs(this.side);
  final Side side;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store, skin = context.skin;
    int count(String tab) => switch (tab) {
      'cart' => store.cartCount,
      'messages' => store.unreadMessages,
      'sales' => store.newSales.length,
      'rides' => store.ride?.free.length ?? 0,
      _ => 0,
    };
    final tabs = tabsOf(side), at = math.max(0, tabs.indexWhere((t) => t.$1 == nav.tabOf(side)));
    final quick = calm(context), food = side == Side.food;
    final wide = food ? 54.0 : 34.0;
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: skin.bar,
        border: Border(top: BorderSide(color: food ? skin.raised : skin.line, width: 2)),
      ),
      child: SizedBox(
        height: _tabsHeight - 2,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: LayoutBuilder(builder: (_, b) {
            final w = b.maxWidth / tabs.length;
            return Stack(clipBehavior: Clip.none, children: [
              AnimatedPositioned(
                duration: Duration(milliseconds: quick ? 0 : 380),
                curve: slideCurve,
                left: w * (at + .5) - wide / 2,
                top: food ? -_markUp - 2 : -2,
                width: wide,
                height: food ? wide : 3.5,
                child: food
                    ? const DecoratedBox(decoration: BoxDecoration(color: F.orange, shape: BoxShape.circle))
                    : const DecoratedBox(
                        decoration: BoxDecoration(
                          color: C.link,
                          borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
                        ),
                      ),
              ),
              Row(children: [
                for (final (i, (name, label, icon)) in tabs.indexed)
                  Expanded(
                    child: Spot(
                      'tab $name',
                      child: _tab(nav, name, label, icon, i == at, count(name), quick, skin),
                    ),
                  ),
              ]),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _tab(
    Nav nav,
    String name,
    String label,
    String icon,
    bool on,
    int count,
    bool quick,
    Skin skin,
  ) {
    final round = on && side == Side.food;
    return Tap(
        tab: true,
        selected: on,
        label: count > 0 ? '$label, $count ${name == 'cart' ? count == 1 ? 'item' : 'items' : 'new'}' : label,
        onTap: () => nav.tab(name),
        child: SizedBox(
          height: _tabsHeight - 2,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
            AnimatedPositioned(
              duration: Duration(milliseconds: quick ? 0 : 320),
              curve: slideCurve,
              top: round ? -3 : 9,
              child: Stack(clipBehavior: Clip.none, children: [
                Ic(icon, size: 26, color: round ? skin.on : on ? C.link : C.mute),
                if (count > 0)
                  Positioned(
                    right: -10,
                    top: -6,
                    child: CountDot(count, color: round ? F.page : null),
                  ),
              ]),
            ),
            Positioned(
              left: 3,
              right: 3,
              bottom: 6,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: tx(
                  label,
                  12.5,
                  on ? 700 : 550,
                  !on
                      ? C.mute
                      : round
                      ? C.ink
                      : C.link,
                  0,
                  1.2,
                ),
              ),
            ),
          ]),
        ),
      );
  }
}

/// A board that hangs in front of the page, in the colours of the side you're on.
class _Note extends StatelessWidget {
  const _Note({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: context.skin.raised,
          borderRadius: rounded(16),
          boxShadow: const [
            BoxShadow(color: Color(0x40301410), blurRadius: 24, offset: Offset(0, 6)),
          ],
        ),
        child: child,
      );
}

/// A thin line at the top while the server is doing something they asked for. A quick answer never shows it.
class Working extends StatefulWidget {
  const Working({super.key});
  @override
  State<Working> createState() => _WorkingState();
}

class _WorkingState extends PageState<Working> with SingleTickerProviderStateMixin {
  late final _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  ValueNotifier<int>? _count;
  Timer? _soon;
  bool _on = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_count != null) return;
    _count = nav.working..addListener(_changed);
  }

  @override
  void dispose() {
    _soon?.cancel();
    _count?.removeListener(_changed);
    _run.dispose();
    super.dispose();
  }

  void _changed() {
    final busy = _count!.value > 0;
    if (busy == (_on || (_soon?.isActive ?? false))) return;
    _soon?.cancel();
    if (busy) {
      _soon = Timer(const Duration(milliseconds: 700), () => _show(true));
    } else if (_on) {
      _show(false);
    }
  }

  void _show(bool on) {
    if (!mounted) return;
    on && !calm(context) ? _run.repeat() : _run.stop();
    setState(() => _on = on);
  }

  @override
  Widget build(BuildContext context) => !_on
      ? const SizedBox()
      : Positioned(
          left: 0,
          right: 0,
          top: MediaQuery.paddingOf(context).top,
          height: 3,
          child: Semantics(
            label: 'Please wait',
            liveRegion: true,
            child: AnimatedBuilder(
              animation: _run,
              builder: (_, _) => CustomPaint(painter: _Line(_run.isAnimating ? _run.value : .5, context.skin.main)),
            ),
          ),
        );
}

class _Line extends CustomPainter {
  _Line(this.at, this.color);
  final double at;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final from = (at * 1.4 - .4).clamp(0.0, 1.0) * s.width, to = (at * 1.4).clamp(0.0, 1.0) * s.width;
    canvas
      ..drawRect(Offset.zero & s, Paint()..color = color.withValues(alpha: .16))
      ..drawRRect(RRect.fromLTRBR(from, 0, to, s.height, const Radius.circular(2)), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Line old) => old.at != at || old.color != color;
}

/// A short message near the bottom that goes away by itself.
class _Toast extends StatelessWidget {
  const _Toast();

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    return ValueListenableBuilder(
      valueListenable: nav.toastNow,
      builder: (_, m, _) {
        if (m == null) return const SizedBox();
        final action = m.action;
        final text = tx(m.text, 15.5, 550);
        final shown = Play(
          key: ObjectKey(m),
          ms: 240,
          curve: Curves.ease,
          builder: (_, t) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 14 * (1 - t)),
              child: Semantics(
                liveRegion: true,
                container: true,
                child: _Note(
                  child: Padding(
                    padding: action == null
                        ? const EdgeInsets.symmetric(horizontal: 20, vertical: 17)
                        : const EdgeInsets.fromLTRB(20, 7, 7, 7),
                    child: action == null
                        ? SizedBox(width: double.infinity, child: text)
                        : Row(children: [
                            Expanded(child: text),
                            const SizedBox(width: 12),
                            Pill(action, toggles: false, onTap: () {
                              nav.hideToast();
                              m.onAction?.call();
                            }),
                          ]),
                  ),
                ),
              ),
            ),
          ),
        );
        // Without a button, what is underneath can still be tapped.
        return IgnorePointer(ignoring: action == null, child: shown);
      },
    );
  }
}
