import 'package:flutter/services.dart';

import 'store.dart';

/// Whether the phone is connected to anything. MainActivity watches for us.
/// Where nobody answers, as on the web and in tests, we take it that it is.
abstract final class Net {
  static const _ask = MethodChannel('malete/net');
  static const _news = EventChannel('malete/net/news');

  static bool _answers = false;

  static Future<bool> connected() async {
    try {
      final on = await _ask.invokeMethod<bool>('connected') ?? true;
      _answers = true;
      return on;
    } on Exception {
      return true;
    }
  }

  /// Tells [store] now, and each time the connection comes or goes.
  static Future<void> watch(Store store) async {
    store.offline = !await connected();
    if (!_answers) return;
    _news.receiveBroadcastStream().listen(
      (on) {
        // It may be another network now, and what was open on the old one is dead.
        store.api.renew();
        store.offline = on != true;
      },
      onError: (_) {},
    );
  }

  /// Opens the phone's own switches for mobile data and Wi-Fi.
  static Future<void> openSwitches() async {
    try {
      await _ask.invokeMethod<void>('switches');
    } on Exception {
      // Nothing to open here.
    }
  }
}
