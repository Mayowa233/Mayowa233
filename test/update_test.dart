import 'package:flutter/services.dart';
import 'package:malete_marketplace/data/times.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:shared_preferences/shared_preferences.dart';

import 'robot.dart';
import 'tour_test.dart' show card, wait;

const _url = 'https://example.com/build-28/malete-marketplace.apk';
const _title = 'New update available';
final _app = <String, Object?>{'build': 28, 'least': 0, 'url': _url};

/// Long enough for it to come up, and for the sheet to rise.
Future<void> _wait(Robot r) async {
  await r.settle();
  await r.settle(600);
  await r.settle(400);
}

Future<Robot> _open(WidgetTester t, {Side? side = Side.market, int has = 27, bool tour = false, SharedPreferences? prefs, Server? server}) async {
  final r = await Robot.start(t, side: side, tour: tour, prefs: prefs, server: (server ?? Server())..app = _app);
  r.store
    ..build = has
    ..changed();
  await _wait(r);
  return r;
}

void main() {
  for (final side in [null, ...Side.values]) {
    testWidgets('it comes up by itself, ${side?.name ?? 'choosing a side'}', (t) async {
      final r = await _open(t, side: side);
      expect(r.sheetOpen, true);
      r.has([_title, 'Later', 'Update']);
      final page = r.nav.choosing ? null : r.page;
      r.answers['web'] = true;
      await r.tap('Update');
      await _wait(r);
      expect(r.asked.where((a) => a.$1 == 'web').single.$2, _url);
      expect(r.sheetOpen, false);
      if (page != null) expect(r.page, page);
    });
  }

  testWidgets('nothing is said by the newest app, or one that isn’t published', (t) async {
    final r = await _open(t, has: 28);
    expect(r.sheetOpen, false);
    r.store
      ..build = 0
      ..changed();
    await _wait(r);
    expect(r.sheetOpen, false);
  });

  testWidgets('Later is a day, and no more than once each time it’s opened', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final was = clockShift;
    addTearDown(() => clockShift = was);
    void later(int hours) => clockShift += Duration(hours: hours);
    var r = await _open(t, prefs: prefs);
    await r.tap('Later');
    await _wait(r);
    expect(r.sheetOpen, false);
    later(30);
    await r.store.refresh();
    await _wait(r);
    expect(r.sheetOpen, false, reason: 'it was said already');

    Future<bool> again() async {
      await t.pumpWidget(const SizedBox());
      if (!r.store.closed) r.store.dispose();
      await t.pump(const Duration(seconds: 1));
      r = await _open(t, prefs: prefs);
      return r.sheetOpen;
    }

    later(-22);
    expect(await again(), false, reason: 'they said Later 8 hours ago');
    later(17);
    expect(await again(), true, reason: 'a day has passed');
    r.nav.back();
    await _wait(r);
    expect(r.sheetOpen, false);
    expect(await again(), true, reason: 'closing it isn’t Later');
  });

  for (final (side, member, page) in [(Side.market, false, 'account'), (Side.market, true, 'account'), (Side.food, true, 'faccount'), (Side.shop, true, 'desk'), (Side.ride, true, 'rider')]) {
    testWidgets('after Later it stays on their account, ${side.name}${member ? '' : ', not logged in'}', (t) async {
      final r = await Robot.start(t, side: side, member: member, server: Server()..app = _app);
      r.store
        ..build = 27
        ..changed();
      await _wait(r);
      await r.tap('Later');
      await _wait(r);
      r.nav.tab(page);
      await _wait(r);
      r.answers['web'] = true;
      await r.tap('Update the app');
      await _wait(r);
      expect(r.asked.where((a) => a.$1 == 'web').single.$2, _url);
      r.store
        ..build = 28
        ..changed();
      await _wait(r);
      expect(r.shows('Update the app'), false);
    });
  }

  testWidgets('it waits while they’re busy', (t) async {
    final r = await Robot.start(t, server: Server()..app = _app);
    await r.go('product', ['14']);
    r.store
      ..build = 27
      ..changed();
    await _wait(r);
    expect(r.sheetOpen, false);
    expect(r.page, 'product');
    await r.back();
    await _wait(r);
    expect(r.sheetOpen, true);
    r.has([_title]);
  });

  testWidgets('it isn’t offered with no internet', (t) async {
    final r = await Robot.start(t, server: Server()..app = _app);
    r.server.dead = true;
    r.store
      ..offline = true
      ..build = 27
      ..changed();
    await _wait(r);
    expect(r.sheetOpen, false);
    r.server.dead = false;
    r.store
      ..offline = false
      ..changed();
    await _wait(r);
    expect(r.sheetOpen, true);
  });

  testWidgets('the tour comes after it', (t) async {
    final r = await _open(t, tour: true);
    expect(r.sheetOpen, true);
    expect(card, findsNothing);
    await r.tap('Later');
    await wait(r);
    expect(r.sheetOpen, false);
    expect(card, findsOneWidget);
  });

  testWidgets('with no browser on the phone, they get the link', (t) async {
    Object? copied;
    final to = t.binding.defaultBinaryMessenger;
    to.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'Clipboard.setData') copied = (c.arguments as Map)['text'];
      return null;
    });
    addTearDown(() => to.setMockMethodCallHandler(SystemChannels.platform, null));
    final r = await _open(t);
    await r.tap('Update');
    await _wait(r);
    expect(copied, _url);
    expect(r.toast, 'Link copied');
  });
}
