import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the app's own fonts, so text is as wide in tests as on a phone.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (family, files) in const [
    ('Figtree', ['figtree']),
    ('Gabarito', ['gabarito']),
    ('Naira', ['naira', 'naira-b']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/font/$f.ttf'));
    }
    await loader.load();
  }
  await testMain();
}
