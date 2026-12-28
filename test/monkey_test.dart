// People don't follow the steps we had in mind. Here someone taps, types, scrolls and goes back at random, on a weak
// phone with a bad network, while the app is closed on them now and then. Nothing may break, whatever they do.
//
//   MONKEYS=40 STEPS=200 flutter test test/monkey_test.dart      more of them, for longer
//   FROM=107 MONKEYS=1 TELL=1 flutter test test/monkey_test.dart   one again, saying what it does
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:malete_marketplace/logic/camera.dart';
import 'package:malete_marketplace/logic/phone.dart';
import 'package:malete_marketplace/pages/choose.dart';
import 'package:malete_marketplace/pages/welcome.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'robot.dart';
import 'scenes.dart';

int _env(String k, int or) => int.tryParse(Platform.environment[k] ?? '') ?? or;
final _tell = _env('TELL', 0) == 1;

/// Small and old, ordinary, large, and one with large letters.
const _phones = [(Size(320, 568), 1.0), (Size(360, 740), 1.3), (Size(412, 915), 1.0), (Size(390, 844), 1.15)];

/// Words that are never meant for people.
final _wrong = RegExp(r'\bnull\b|NaN|Infinity|Instance of|Exception|Closure|\$\{|<[a-z]+>|undefined');

class Monkey {
  Monkey(this.r, int seed) : dice = Random(seed);
  Robot r;
  final Random dice;
  final did = <String>[];

  void note(String s) {
    did.add(s);
    if (_tell) debugPrint('  $s');
  }

  T one<T>(List<T> of) => of[dice.nextInt(of.length)];

  Future<void> settle([int ms = 120]) => r.settle(ms);

  /// The buttons that can be reached with a thumb right now.
  List<Element> get _buttons {
    final size = r.t.view.physicalSize;
    return [
      for (final e in find.byType(Tap).hitTestable().evaluate())
        if ((e.widget as Tap).onTap != null)
          if (r.t.getCenter(find.byElementPredicate((x) => identical(x, e))) case final c)
            if (c.dy > 0 && c.dy < size.height && c.dx > 0 && c.dx < size.width) e,
    ];
  }

  Future<void> tap({bool twice = false}) async {
    final all = _buttons;
    if (all.isEmpty) return back();
    final e = one(all), f = find.byElementPredicate((x) => identical(x, e)), at = r.t.getCenter(f);
    note('${twice ? 'taps twice' : 'taps'} “${Robot.wordsOn(e).split('\n').first}” on ${r.page}');
    await r.t.tapAt(at);
    if (twice) {
      await r.t.pump(const Duration(milliseconds: 40));
      await r.t.tapAt(at);
    }
    await settle(one([20, 120, 400, 900]));
  }

  Future<void> type() async {
    final all = find.byType(TextField).hitTestable().evaluate().toList();
    if (all.isEmpty) return tap();
    final e = one(all), key = '${e.widget.key}';
    final what = dice.nextInt(10) < 6
        ? switch (key) {
            final k when k.contains('email') => Server.email,
            final k when k.contains('pw') || k.contains('password') => Server.secret,
            final k when k.contains('code') => '4821',
            final k when k.contains('phone') => '08030000000',
            final k when k.contains('number') || k.contains('sum') || k.contains('account') => '0123456789',
            _ => one(['Aisha Bello', 'rice', 'Room 12, Unity Hostel', '500', 'Is it still available?']),
          }
        : one(['', '   ', 'x', '😀😀😀', '0', '-5', '999999999999', "O'Neil <b>& Sons</b> \"%\"", 'ẹ kú àárọ̀ ' * 12, 'a\nb\nc']);
    note('types “${what.split('\n').first}” in $key');
    await r.t.enterText(find.byElementPredicate((x) => identical(x, e)), what);
    if (dice.nextBool()) await r.t.testTextInput.receiveAction(TextInputAction.done);
    await settle();
  }

  Future<void> scroll() async {
    final all = find.byType(Scrollable).hitTestable().evaluate().toList();
    if (all.isEmpty) return tap();
    final e = one(all), f = find.byElementPredicate((x) => identical(x, e));
    final up = (e.widget as Scrollable).axisDirection == AxisDirection.down || (e.widget as Scrollable).axisDirection == AxisDirection.up;
    final far = (dice.nextInt(900) - 600).toDouble();
    note('scrolls ${far.round()} on ${r.page}');
    await r.t.fling(f, up ? Offset(0, far) : Offset(far, 0), 900 + dice.nextInt(2500).toDouble(), warnIfMissed: false);
    await settle(one([50, 600]));
  }

  Future<void> back() async {
    note('goes back from ${r.page}');
    await r.back();
  }

  Future<void> network() async {
    final s = r.server;
    switch (dice.nextInt(7)) {
      case 0:
        s.dead = !s.dead;
        note(s.dead ? 'nobody answers' : 'someone answers again');
      case 1:
        s.dead = r.store.offline = !r.store.offline;
        note(r.store.offline ? 'loses the connection' : 'is connected again');
      case 2:
        s.lose = true;
        note('the next answer gets lost');
      case 3:
        s.waitFor = one([0, 0, 200, 1500, 9000]);
        note('answers take ${s.waitFor} ms');
      case 4:
        s.noPhotos = !s.noPhotos;
        note('photos ${s.noPhotos ? 'don’t' : 'do'} arrive');
      default:
        s
          ..dead = false
          ..waitFor = 0;
        r.store.offline = false;
        note('the network is good');
    }
    await settle();
  }

  Future<void> phone() async {
    switch (dice.nextInt(6)) {
      case 0:
        note('looks at something else for a while');
        for (final a in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
          r.t.binding.handleAppLifecycleStateChanged(a);
        }
        await r.t.pump(Duration(seconds: one([1, 60, 4000])));
        for (final a in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
          r.t.binding.handleAppLifecycleStateChanged(a);
        }
      case 1:
        note('the phone is short of memory');
        r.t.binding.handleMemoryPressure();
      case 2:
        note('the keyboard comes up');
        r.t.view.viewInsets = const FakeViewPadding(bottom: 260);
        await settle();
        r.t.view.viewInsets = FakeViewPadding.zero;
      case 3:
        final to = one(['/orders/MM-20418', '/shops/1', '/item/11', '/item/9999', '/help', '/orders/MM-1', '/', '/wallet', '/nothing/here']);
        note('taps an alert for $to');
        final m = const StandardMethodCodec().encodeMethodCall(MethodCall('open', to));
        await r.t.binding.defaultBinaryMessenger.handlePlatformMessage(Phone.channel.name, m, (_) {});
      default:
        note('the phone closes the app');
        NoCamera.reset();
        r = await r.killed();
    }
    await settle(400);
  }

  /// Other people do things too.
  Future<void> others() async {
    final s = r.server, o = s.orders.isEmpty ? null : one(s.orders);
    switch (dice.nextInt(9)) {
      case 0 when o != null && o.paid && o.cancelled == '' && o.accepted == 0:
        note('the shop accepts ${o.ref}');
        s.accept(o);
      case 1 when o != null && o.accepted > 0 && o.stage == 1 && !o.biker:
        note('another biker takes ${o.ref}');
        s.take(o);
      case 2 when o != null && o.accepted > 0 && o.stage == 1:
        note('${o.ref} is collected');
        s.collect(o);
      case 3 when o != null && o.stage == 2:
        note('${o.ref} is delivered');
        s.finish(o);
      case 4 when o != null && o.paid && o.cancelled == '' && o.stage == 0:
        note('${o.ref} is cancelled');
        s.cancel(o, 'The shop didn’t answer in time.');
      case 5 when s.payments.isNotEmpty:
        note('the transfer arrives');
        s.confirm();
      case 6:
        final i = one(s.items);
        note('${i['name']} is sold out');
        for (final l in i['stock']! as List) {
          (l as Map)['left'] = 0;
        }
      case 7:
        final i = one(s.items);
        if (s.items.length > 4 && !s.orders.any((o) => o.lines.any((l) => '${l['item']}' == '${i['id']}'))) {
          note('${i['name']} is taken off');
          s.items.remove(i);
        }
      default:
        final id = one([1, 2, 3, 4]), out = dice.nextBool();
        note('shop $id ${out ? 'closes' : 'opens'}');
        s.shut(id, out);
    }
    if (dice.nextBool()) r.store.refresh().ignore();
    await settle();
  }

  void look() {
    final e = r.t.takeException();
    if (e != null) fail('It broke on ${r.page}: $e');
    if (find.byType(ErrorWidget).evaluate().isNotEmpty) fail('Part of ${r.page} is broken');
    final b = StringBuffer();
    for (final w in find.byType(RichText).evaluate()) {
      b.writeln((w.widget as RichText).text.toPlainText(includePlaceholders: false));
    }
    final bad = _wrong.firstMatch('$b'.replaceAll('<b>', ''));
    if (bad != null) fail('It says “${bad[0]}” on ${r.page}:\n$b');
    // A turning ring says it's still coming.
    if ('$b'.trim().isEmpty && find.byType(Spinner).evaluate().isEmpty) fail('Nothing on ${r.page}');
  }

  Future<void> step() async {
    final n = dice.nextInt(100);
    await switch (n) {
      < 56 => tap(),
      < 61 => tap(twice: true),
      < 70 => type(),
      < 79 => scroll(),
      < 86 => back(),
      < 92 => network(),
      < 95 => phone(),
      _ => others(),
    };
    look();
  }
}

void main() {
  final from = _env('FROM', 1), count = _env('MONKEYS', 16), steps = _env('STEPS', 110);
  // Several can share the work: PART=0 PARTS=4.
  final part = _env('PART', 0), parts = _env('PARTS', 1);
  for (var seed = from; seed < from + count; seed++) {
    if (seed % parts != part) continue;
    final side = Side.values[seed % 4];
    final (size, letters) = _phones[seed ~/ 4 % 4];
    testWidgets('person $seed, ${side.name}, ${size.width.round()} wide', (t) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      openCamera = NoCamera.new;
      NoCamera.reset();
      final s = Server()..enter();
      if (side == Side.shop) s.makeSeller(id: seed % 3 == 0 ? 4 : 1);
      if (side == Side.ride) s.makeBiker();
      final food = side == Side.food || side == Side.shop && seed % 3 == 0;
      final lines = food ? const [(21, '', 2)] : const [(11, '41', 1)];
      for (var i = 0; i < 5; i++) {
        s.sell(shop: food ? 4 : 1, what: lines, way: i == 3 ? 'pickup' : 'delivery', name: side.buying ? 'Aisha Bello' : 'Musa Ibrahim').payment = side.buying ? 99 : 0;
      }
      s
        ..accept(s.orders[1])
        ..accept(s.orders[2]);
      if (!food) s.ready(s.orders[2]);
      s
        ..give(5400, 'Order cancelled')
        ..chat(shop: food ? 4 : 1);
      var r = await Robot.start(t, server: s, side: side, member: seed % 5 != 0 || !side.buying, size: size, textScale: letters, prefs: prefs, live: true);
      final m = Monkey(r, seed);
      try {
        m.look();
        for (var i = 0; i < steps; i++) {
          await m.step();
        }
        // The network is good again, and they want to go home.
        s
          ..dead = false
          ..lose = false
          ..waitFor = 0;
        r = m.r;
        r.store.offline = false;
        await r.settle(10000);
        for (var i = 0; i < 40 && find.byType(WelcomePage).evaluate().isEmpty; i++) {
          await r.back();
          m.look();
        }
        expect(find.byType(WelcomePage), findsOneWidget, reason: 'Back leads home');
        r.store.refresh().ignore();
        await r.settle(3000);
        m.look();
        expect(r.store.lost, isFalse);
      } catch (e) {
        debugPrint('Person $seed did:\n  ${m.did.skip(max(0, m.did.length - 14)).join('\n  ')}');
        rethrow;
      }
      expect(find.byType(ChoosePage), findsNothing);
    });
  }
}
