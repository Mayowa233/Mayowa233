import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide Thumb;

import 'data/terms.dart';
import 'logic/cart.dart';
import 'nav.dart';
import 'pages/account.dart';
import 'pages/buying.dart';
import 'pages/home.dart';
import 'pages/inbox.dart';
import 'pages/login.dart';
import 'pages/orders.dart';
import 'pages/shopping.dart';
import 'pages/welcome.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/glass.dart';
import 'widgets/icons.dart';
import 'widgets/motion.dart';

/// Every page in the app, by name.
Widget pageFor(Entry e, {required bool isTab}) {
  final a = e.arg(0) ?? '', b = e.arg(1) ?? '', c = e.arg(2) ?? '';
  return switch (e.name) {
    'home' => const HomePage(),
    'categories' => const CategoriesPage(),
    'list' => ListPage(a, query: b, scope: c),
    'search' => SearchPage(scope: a, text: b),
    'none' => NoResultsPage(a, scope: b),
    'product' => ProductPage(a),
    'reviews' => ReviewsPage(a, stars: int.tryParse(b) ?? 0),
    'loading' => LoadingPage(a),
    'offline' => OfflinePage(a),
    'shop' => ShopPage(a),
    'shops' => const ShopsPage(),
    'cart' => CartPage(isTab: isTab),
    'details' => const DetailsPage(),
    'payment' => const PaymentPage(),
    'transfer' => const TransferPage(),
    'placed' => const PlacedPage(),
    'signup' => SignUpPage(fromOrder: a == 'order'),
    'login' => const LogInPage(),
    'code' => CodePage(a),
    'exists' => const ExistsPage(),
    'reset' => const ResetPage(),
    'newpass' => const NewPasswordPage(),
    'inside' => InsidePage(afterReset: a == 'reset'),
    'find' => const FindOrderPage(),
    'orders' => const OrdersPage(),
    'order' => OrderPage(a),
    'saved' => const SavedPage(),
    'messages' => const MessagesPage(),
    'chat' => ChatPage(a),
    'notes' => const NotesPage(),
    'account' => const AccountPage(),
    'edit' => const EditProfilePage(),
    'newphone' => const NewPhonePage(),
    'addresses' => const AddressesPage(),
    'addr' => AddressPage(id: e.arg(0)),
    'settings' => const SettingsPage(),
    'password' => const PasswordPage(),
    'phones' => const PhonesPage(),
    'delacc' => const DeleteAccountPage(),
    'terms' => const WordsPage('What we all agree to', terms, 'terms'),
    'privacy' => const WordsPage('What we keep about you', privacy, 'privacy'),
    'help' => const HelpPage(),
    'topic' => TopicPage(int.parse(a)),
    'answer' => AnswerPage((topic: int.parse(a), item: int.parse(b))),
    _ => throw ArgumentError('No page called ${e.name}'),
  };
}

/// Draws the open pages, the tabs, and the messages that appear over them.
class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store, mq = MediaQuery.of(context);
    if (!store.welcomed) {
      void start([bool logIn = false]) {
        store.welcomed = true;
        store.changed();
        if (logIn) nav.go('login');
      }

      return _Frame(child: WelcomePage(onStart: start, onLogIn: () => start(true)));
    }
    final keyboard = mq.viewInsets.bottom, tabsShown = nav.showsTabs && keyboard == 0;
    final floor = underGlass(mq.padding.bottom);
    final stack = nav.stack, at = stack.indexOf(nav.top), under = nav.under;
    bool shown(int i) {
      final e = stack[i];
      return i >= at || !nav.top.settled && (e == under || e.replaced);
    }

    return PopScope(
      canPop: nav.atRoot,
      onPopInvokedWithResult: (popped, _) => popped ? null : nav.back(),
      child: _Frame(
        child: Stack(children: [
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
                        : Nav.hasTabs(e)
                            ? _tabsHeight + floor + 6
                            : mq.padding.bottom,
                  ),
              ]),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: floor,
            child: AnimatedSwitcher(
              duration: Duration(milliseconds: calm(context) ? 0 : 260),
              switchInCurve: slideCurve,
              switchOutCurve: slideCurve.flipped,
              transitionBuilder: (child, t) => SlideTransition(
                position: Tween(begin: const Offset(0, 1.5), end: Offset.zero).animate(t),
                child: child,
              ),
              child: tabsShown ? const _Tabs() : const SizedBox(width: double.infinity),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: math.max(
              keyboard + 16,
              floor + 84 + (nav.top.name == 'addresses' || nav.top.name == 'cart' ? 72 : 0),
            ),
            child: const _Toast(),
          ),
          Positioned(left: 18, right: 18, top: mq.padding.top + 10, child: const _SampleText()),
        ]),
      ),
    );
  }
}

/// Keeps the app phone-shaped on wide screens, and lets text boxes work.
class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Color(0x00000000),
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: Color(0x00000000),
          systemNavigationBarIconBrightness: Brightness.light,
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
  Widget build(BuildContext context) => Offstage(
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
                      child: EntryScope(entry: widget.entry, child: _page),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

const _tabsHeight = 66.0;

/// The five tabs, on a bar of glass that floats over the page.
class _Tabs extends StatelessWidget {
  const _Tabs();

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, count = context.store.cartCount;
    return Glass(
      live: true,
      shadow: true,
      child: SizedBox(
        height: _tabsHeight,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: Places(
            at: tabs.indexWhere((t) => t.$1 == nav.activeTab),
            children: [
              for (final (name, label, icon) in tabs)
                _tab(nav, name, label, icon, name == 'cart' ? count : 0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(Nav nav, String name, String label, String icon, int count) {
    final on = nav.activeTab == name;
    return Tap(
      tab: true,
      selected: on,
      label: count > 0 ? '$label, ${count == 1 ? '1 item' : '$count items'}' : label,
      onTap: () => nav.tab(name),
      child: SizedBox(
        height: _tabsHeight - 10,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Stack(clipBehavior: Clip.none, children: [
            Ic(icon, size: 24, width: 1.8, fill: on),
            if (count > 0) Positioned(right: -11, top: -5, child: CountDot(count)),
          ]),
          const SizedBox(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: tx(label, 12, on ? 700 : 500, null, 0, 1.25),
            ),
          ),
        ]),
      ),
    );
  }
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
                child: Glass(
                  live: true,
                  shadow: true,
                  radius: 28,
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

/// Stands in for the phone's own text message, so the app can be tried without one.
class _SampleText extends StatelessWidget {
  const _SampleText();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: context.nav.sms,
        builder: (_, use, _) => use == null
            ? const SizedBox()
            : Play(
                key: ObjectKey(use),
                ms: 350,
                curve: slideCurve,
                builder: (_, t) => FractionalTranslation(
                  translation: Offset(0, -1.6 * (1 - t)),
                  child: Semantics(
                    liveRegion: true,
                    child: Tap(
                      onTap: use,
                      child: Glass(
                        live: true,
                        shadow: true,
                        radius: 28,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                          child: Row(spacing: 13, children: [
                            const Ic('msg', size: 24),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  tx('Sample text message', 14, 700, null, 0, 1.35),
                                  tx(
                                    '482 915 is your Malete Marketplace code. Tap to use it.',
                                    15,
                                    450,
                                    null,
                                    0,
                                    1.35,
                                  ),
                                ],
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      );
}
