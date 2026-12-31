// Photos that don't come the first time, on the page that shows them.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malete_marketplace/logic/api.dart';
import 'package:malete_marketplace/theme.dart';
import 'package:malete_marketplace/widgets/icons.dart';
import 'package:malete_marketplace/widgets/pic.dart';

void main() {
  final photo = File('assets/img/f-jollof.webp').existsSync()
      ? File('assets/img/f-jollof.webp').readAsBytesSync()
      : Directory('assets/img').listSync().whereType<File>().firstWhere((f) => f.path.endsWith('.webp')).readAsBytesSync();
  var asked = 0, n = 0;
  late Future<Uint8List> Function(int) answer;
  setUp(() {
    NetPhoto.keep = false;
    asked = 0;
    n++;
    loadPhoto = (_) => answer(++asked);
  });
  Future<void> show(WidgetTester t, {bool whole = false}) => t.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(400, 400)),
          child: SkinScope(
            skin: Skin.food,
            child: Center(child: whole ? Whole('/media/$n.jpg', width: 120, height: 120) : Cover('/media/$n.jpg', width: 120, height: 120)),
          ),
        ),
      ));
  Future<void> decoded(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  bool drawn(WidgetTester t) => t.widgetList<RawImage>(find.byType(RawImage)).every((r) => r.image != null);
  final broken = find.byWidgetPredicate((w) => w is Ic);

  for (final whole in [false, true]) {
    testWidgets('one that didn’t come is there a little later, and nobody had to touch anything${whole ? ' (whole)' : ''}', (t) async {
      answer = (i) => i < 3 ? Future.error(const Problem('That picture didn’t load.')) : Future.value(photo);
      await show(t, whole: whole);
      await t.pump();
      expect(broken, findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pump();
      await t.pump(const Duration(seconds: 6));
      await decoded(t);
      expect(broken, findsNothing);
      expect(drawn(t), isTrue);
      final was = asked;
      await t.pump(const Duration(minutes: 5));
      expect(asked, was);
    });
  }

  // On a phone they're kept, so they only have to come once.
  for (final whole in [false, true]) {
    testWidgets('on a phone it’s drawn the first time it comes, and then from the phone${whole ? ' (whole)' : ''}', (t) async {
      NetPhoto.keep = true;
      final kept = File('${Directory.systemTemp.path}/photos/$n-s.jpg');
      if (kept.existsSync()) kept.deleteSync();
      addTearDown(() => kept.existsSync() ? kept.deleteSync() : null);
      answer = (_) => Future.value(photo);
      await show(t, whole: whole);
      for (var i = 0; i < 40 && !(drawn(t) && kept.existsSync()); i++) {
        await decoded(t);
      }
      expect(drawn(t), isTrue);
      expect(kept.lengthSync(), photo.length);
      expect(asked, 1);
      imageCache
        ..clear()
        ..clearLiveImages();
      await t.pumpWidget(const SizedBox());
      await show(t, whole: whole);
      await decoded(t);
      expect(drawn(t), isTrue);
      expect(asked, 1);
    });
  }

  testWidgets('it’s asked for less and less often', (t) async {
    answer = (_) => Future.error(const Problem('That picture didn’t load.'));
    await show(t);
    for (var i = 0; i < 600; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(asked, inInclusiveRange(8, 20));
  });

  testWidgets('the connection is back: it’s asked for at once', (t) async {
    answer = (i) => i < 4 ? Future.error(const Problem('That picture didn’t load.')) : Future.value(photo);
    await show(t);
    for (var i = 0; i < 40 && asked < 3; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    await t.pump();
    photosAgain.value++;
    await decoded(t);
    expect(asked, 4);
    expect(drawn(t), isTrue);
  });

  testWidgets('one that was taken down isn’t asked for over and over', (t) async {
    answer = (_) => Future.error(const Problem('That picture didn’t load.', status: 404));
    await show(t);
    await t.pump(const Duration(minutes: 10));
    await t.pump();
    expect(asked, 1);
  });

  testWidgets('a page that closes while it waits leaves nothing behind', (t) async {
    answer = (_) => Completer<Uint8List>().future;
    await show(t);
    await t.pump(const Duration(seconds: 2));
    await t.pumpWidget(const SizedBox());
    answer = (_) => Future.error(const Problem('That picture didn’t load.'));
    n++;
    await show(t);
    await t.pump();
    await t.pumpWidget(const SizedBox());
  });
}
