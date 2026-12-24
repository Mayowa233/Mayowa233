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
            child: Column(children: [
              Expanded(
                child: MediaQuery(
                  data: (tabsShown || keyboard > 0
                          ? mq.removePadding(removeBottom: true)
                          : mq)
                      .removeViewInsets(removeBottom: true),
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
                        ),
                    ]),
                  ),
                ),
              ),
              if (tabsShown) const _Tabs(),
            ]),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: math.max(keyboard + 20, nav.top.name == 'addresses' ? 178 : 104),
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
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: Color(0x00000000),
          systemNavigationBarIconBrightness: Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        ),
        child: ColoredBox(
          color: C.field,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Material(color: C.white, child: child),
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
  });
  final Entry entry;
  final bool isTab, shown, onTop, leaving;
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
                    child: EntryScope(entry: widget.entry, child: _page),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Tabs extends StatelessWidget {
  const _Tabs();

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, count = context.store.cartCount;
    return Container(
      decoration: const BoxDecoration(
        color: C.white,
        border: Border(top: BorderSide(color: C.line)),
      ),
      padding: EdgeInsets.fromLTRB(4, 0, 4, math.max(4, MediaQuery.paddingOf(context).bottom)),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: Row(children: [
          for (final (name, label, icon) in tabs)
            Expanded(child: _tab(nav, name, label, icon, name == 'cart' ? count : 0)),
        ]),
      ),
    );
  }

  Widget _tab(Nav nav, String name, String label, String icon, int count) {
    final on = nav.activeTab == name, color = on ? C.violet : C.mute;
    return Tap(
      tab: true,
      selected: on,
      label: count > 0 ? '$label, ${count == 1 ? '1 item' : '$count items'}' : label,
      onTap: () => nav.tab(name),
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(clipBehavior: Clip.none, children: [
            Ic(icon, size: 25, width: on ? 2 : 1.7, color: color),
            if (count > 0) Positioned(right: -11, top: -5, child: CountDot(count)),
          ]),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: tx(label, 12.5, on ? 650 : 500, color),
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
        final text = tx(m.text, 15.5, 400, C.white);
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
                child: Container(
                  padding: action == null
                      ? const EdgeInsets.symmetric(horizontal: 16, vertical: 14)
                      : const EdgeInsets.fromLTRB(16, 6, 8, 6),
                  decoration: BoxDecoration(
                    color: C.ink,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: action == null
                      ? text
                      : Row(children: [
                          Expanded(child: text),
                          const SizedBox(width: 14),
                          Lk(action, color: const Color(0xFFC9C1EC), pad: 12, onTap: () {
                            nav.hideToast();
                            m.onAction?.call();
                          }),
                        ]),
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
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: C.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x421E143C),
                              blurRadius: 34,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Row(spacing: 12, children: [
                          const Ic('msg', size: 24, color: C.violet),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                tx('Sample text message', 14, 650, C.mute, 0, 1.35),
                                tx(
                                  '482 915 is your Malete Marketplace code. Tap to use it.',
                                  15,
                                  400,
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
      );
}
