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
    store.api.onReached = () => store.offline = false;
    store.offline = !await connected();
    if (!_answers) return;
    Object? now;
    _news.receiveBroadcastStream().listen(
      (e) {
        if (e case [final bool on, final Object at]) {
          // What was open on the old network is dead.
          if (now != null && now != at) store.api.renew();
          now = at;
          store.offline = !on;
        }
      },
      onError: (_) {},
    );
  }

  /// Asks again while we think there's no connection. A phone that saves its battery hides the network from an app
  /// that isn't on screen, and doesn't always say so when it's back. So with [hard] we also try our server,
  /// whatever the phone says.
  static Future<bool> check(Store store, {bool hard = false}) async {
    if (!store.offline) return true;
    var on = await connected();
    if (!on && hard) {
      try {
        await store.api.get('me').timeout(const Duration(seconds: 6));
        on = true;
      } on Exception {
        // Not there.
      }
    }
    if (on && !store.closed) store.offline = false;
    return on;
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
