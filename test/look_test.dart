import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'robot.dart';
import 'scenes.dart';

/// Saves a picture of every page, to look at: SHOTS=folder flutter test test/look_test.dart
/// ONLY=words picks the pages with those words in their name. SMALL=1 is a narrow phone with large letters.
void main() {
  final to = Platform.environment['SHOTS'], only = Platform.environment['ONLY'];
  final tall = Platform.environment['TALL'] != null;
  final small = Platform.environment['SMALL'] != null;
  final part = int.tryParse(Platform.environment['PART'] ?? '');
  for (final (i, s) in scenes.indexed) {
    if (part != null && i % 4 != part) continue;
    if (only != null && !only.split(',').any(s.name.contains)) continue;
    testWidgets('a picture of ${s.name}', skip: to == null, (t) async {
      final r = await s.show(t, size: Size(small ? 360 : 390, tall ? 1900 : small ? 740 : 844), textScale: small ? 1.3 : 1);
      for (var n = 0; n < 4; n++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await r.settle(200);
      }
      final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
      await t.runAsync(() async {
        final image = await layer.toImage(Offset.zero & r.t.view.physicalSize, pixelRatio: double.parse(Platform.environment['SCALE'] ?? '1'));
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        final name = '${'$i'.padLeft(3, '0')} ${s.name}'.replaceAll(RegExp(r'[^\w]+'), '-');
        File('$to/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
