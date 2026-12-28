import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malete_marketplace/data/models.dart' show Side;
import 'package:malete_marketplace/logic/phone.dart';
import 'package:malete_marketplace/logic/server.dart';
import 'package:malete_marketplace/logic/store.dart';
import 'package:malete_marketplace/logic/text.dart';
import 'package:malete_marketplace/main.dart';
import 'package:malete_marketplace/nav.dart';
import 'package:malete_marketplace/tour.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:malete_marketplace/widgets/pic.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'server.dart';

export 'package:flutter_test/flutter_test.dart';
export 'package:malete_marketplace/data/models.dart' show Side;
export 'package:malete_marketplace/logic/account.dart';
export 'package:malete_marketplace/logic/cart.dart';
export 'package:malete_marketplace/logic/chats.dart';
export 'package:malete_marketplace/logic/desk.dart';
export 'package:malete_marketplace/logic/food.dart';
export 'package:malete_marketplace/logic/orders.dart';
export 'package:malete_marketplace/logic/server.dart';
export 'package:malete_marketplace/tour.dart' show Spot, tourNames, stopsOf;

export 'server.dart';

/// Uses the app the way a buyer does: reads what is on screen, taps and types.
class Robot {
  Robot._(this.t, this.store, this.server, this._again);

  /// Opens the app again on the same phone.
  final Future<Robot> Function() _again;
  final WidgetTester t;
  final Store store;
  final Server server;
  late Nav nav;

  /// What the app asked the phone to do, in order.
  final asked = <(String, Object?)>[];

  /// What the phone answers.
  final answers = <String, Object?>{
    'askAlerts': true,
    'alerts': {'allowed': true, 'battery': true, 'maker': 'google'},
    'frames': ['one', 'two', 'three'],
  };

  /// Something happens on the phone, such as an alert that's tapped.
  Future<void> phone(String what, [Object? with_]) async {
    final m = const StandardMethodCodec().encodeMethodCall(MethodCall(what, with_));
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(Phone.channel.name, m, (_) {});
    await settle(400);
  }

  static Future<Robot> start(
    WidgetTester t, {
    Size size = const Size(390, 844),
    Server? server,
    bool motion = false,
    double textScale = 1,
    bool welcomed = true,
    Side? side = Side.market,
    bool member = false,
    bool offline = false,
    bool live = false,
    bool tour = false,
    SharedPreferences? prefs,
  }) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = const FakeViewPadding(top: 24, bottom: 16)
      ..viewPadding = const FakeViewPadding(top: 24, bottom: 16);
    t.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: !motion);
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    NetPhoto.keep = false;
    server ??= Server();
    if (side == Side.shop && server.shop == null) server.makeSeller();
    if (side == Side.ride && server.biker == null) server.makeBiker();
    // The front pages keep one order, whatever the time is.
    final store = Store(api: server, prefs: prefs)
      ..luck = 94
      ..mixedAt = DateTime(2026, 12, 28, 12);
    if (member || side != null && !side.buying) {
      server.enter();
      prefs?.setString(Store.passKey, server.pass!).ignore();
    }
    if (welcomed) store.started = store.welcomed = true;
    store.side ??= side;
    if (!tour) store.tours.addAll({for (final n in tourNames) n: -1});
    store.offline = offline;
    final phone = server;
    final r = Robot._(t, store, server, () => Robot.start(t, size: size, server: phone, motion: motion, textScale: textScale, welcomed: false, side: null, live: live, tour: tour, prefs: prefs));
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(Phone.channel, (c) async {
      r.asked.add((c.method, c.arguments));
      return r.answers[c.method];
    });
    // A slow answer comes while the app is already open.
    if (!offline && (server.waitFor > 0 || server.dead)) {
      store.refresh().ignore();
    } else if (!offline) {
      await store.refresh();
    }
    await t.pumpWidget(MaleteApp(store: store, live: live));
    r.nav = t.state<MaleteAppState>(find.byType(MaleteApp)).nav;
    addTearDown(() async {
      await t.pumpWidget(const SizedBox());
      if (!store.closed) store.dispose();
    });
    await r.settle();
    return r;
  }

  /// The phone closes the app without asking, and later they open it again. What was on its way never arrives.
  Future<Robot> killed() async {
    await t.pumpWidget(const SizedBox());
    store.dispose();
    await t.pump(const Duration(seconds: 1));
    return _again();
  }

  /// Hears what changed on the server.
  Future<void> news() async {
    await store.pull();
    await settle();
  }

  Future<void> settle([int ms = 60]) async {
    await t.pump(Duration(milliseconds: ms));
    await t.pump();
    await t.pump();
  }

  String get page => nav.top.name;
  List<String> get pages => [for (final e in nav.stack) e.name];
  bool get sheetOpen => nav.root.currentState!.canPop();

  /// The sheet if one is open, otherwise the page on top.
  Finder get _top => sheetOpen
      ? find.byWidgetPredicate((w) => w is BottomSheet || w.runtimeType.toString() == '_Viewer')
      : find.byKey(nav.top.key);

  Finder within(Finder f) => find.descendant(of: _top, matching: f);

  /// Everything written on screen, with ordinary spaces.
  String get text {
    final b = StringBuffer();
    for (final w in within(find.byType(RichText)).evaluate()) {
      b.writeln((w.widget as RichText).text.toPlainText(includePlaceholders: false));
    }
    return b.toString().replaceAll(nb, ' ');
  }

  String? get toast => nav.toastNow.value?.text;

  static String _textIn(Element e) {
    final b = StringBuffer();
    void visit(Element x) {
      final w = x.widget;
      if (w is RichText) b.write('${w.text.toPlainText(includePlaceholders: false)} ');
      x.visitChildren(visit);
    }

    visit(e);
    return b.toString().replaceAll(nb, ' ').trim();
  }

  /// What a button says, or is read out as.
  static String wordsOn(Element e) => (e.widget as Tap).label ?? _textIn(e);

  /// Buttons whose label or text is [label], or contains it.
  Finder button(String label, {bool any = false}) {
    bool named(Element e, bool Function(String) ok) {
      final w = e.widget;
      return w is Tap && (w.label != null && ok(w.label!) || ok(_textIn(e)));
    }

    Finder where(bool Function(String) ok) => find.descendant(
          of: any ? find.byType(MaterialApp) : _top,
          matching: find.byElementPredicate((e) => named(e, ok)),
        );
    final exact = where((s) => s == label);
    return exact.evaluate().isNotEmpty ? exact : where((s) => s.contains(label));
  }

  bool shows(String label) => button(label).evaluate().isNotEmpty;
  bool enabled(String label) => (button(label).evaluate().first.widget as Tap).onTap != null;

  Future<void> tap(String label, {int at = 0, bool last = false}) async {
    final f = button(label);
    expect(f, findsWidgets, reason: 'No “$label” on $page:\n$text');
    await press(last ? f.last : f.at(at));
  }

  Future<void> press(Finder f) async {
    // In the middle, clear of the bars at the top and bottom.
    await Scrollable.ensureVisible(t.element(f), alignment: .5);
    await t.pump();
    await t.tap(f);
    await settle();
  }

  /// One of the five tabs at the bottom.
  Future<void> tab(String label) => press(find.byWidgetPredicate(
        (w) => w is Tap && w.tab && (w.label ?? '').startsWith(label),
      ));

  Future<void> tapToast() async {
    await t.tap(button(nav.toastNow.value!.action!, any: true).last);
    await settle();
  }

  Finder field(String k) => within(find.byKey(ValueKey('field-$k')));
  String value(String k) => t.widget<TextField>(field(k)).controller!.text;

  Future<void> fill(String k, String v) async {
    await t.ensureVisible(field(k));
    await t.enterText(field(k), v);
    await t.pump();
  }

  Future<void> enter([TextInputAction action = TextInputAction.done]) async {
    await t.testTextInput.receiveAction(action);
    await settle();
  }

  /// The phone's own Back button.
  Future<void> back() async {
    await t.binding.handlePopRoute();
    await settle();
  }

  Future<void> go(String name, [List<String> args = const []]) async {
    nav.go(name, args);
    await settle();
  }

  /// The two circles, or the button that changes sides.
  Future<void> pick(String label) async {
    await t.tap(button(label, any: true).first);
    await settle();
  }

  Future<void> open(String tab, [String? name, List<String> args = const []]) async {
    nav.tab(tab);
    await settle();
    if (name != null) await go(name, args);
  }

  void has(Iterable<String> all) {
    final now = text;
    for (final s in all) {
      expect(now, contains(s));
    }
  }

  void hasNot(Iterable<String> all) {
    final now = text;
    for (final s in all) {
      expect(now, isNot(contains(s)));
    }
  }
}

/// A test that starts with the app open.
void buyer(
  String what,
  Future<void> Function(Robot r) body, {
  Size size = const Size(390, 844),
  Side side = Side.market,
  bool member = false,
  bool motion = false,
}) =>
    testWidgets(what, (t) async {
      await body(await Robot.start(t, size: size, side: side, member: member, motion: motion));
    });
