import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'phone.dart';
import 'store.dart';

/// Which build this is, and whether there's a newer one.
extension VersionLogic on Store {
  int get _new => newest?.n('build') ?? 0;

  /// There's a newer one. It stays in their account until they have it.
  bool get behind => build > 0 && _new > build;

  /// There's a newer one, and it's time to say so: once each time the app is opened, and a day after "Later".
  bool get canUpdate => behind && !toldOfNew && now().millisecondsSinceEpoch >= later;

  /// So old that the server can't work with it any more.
  bool get tooOld => build > 0 && build < (newest?.n('least') ?? 0);

  void notNow() {
    later = now().add(const Duration(days: 1)).millisecondsSinceEpoch;
    keep();
  }

  Future<bool> update() => Phone.web(newest!.s('url'));
}

/// Tells us when something in the app breaks, so it can be mended. It says what broke and where, and never who it
/// happened to.
class Slips {
  Slips(this.api, this.build, this.phone);
  final Api api;
  final int build;
  final String phone;
  final _told = <String>{};

  void listen() {
    final show = FlutterError.onError;
    FlutterError.onError = (d) {
      show?.call(d);
      tell(d.exception, d.stack);
    };
    PlatformDispatcher.instance.onError = (e, s) {
      tell(e, s);
      return true;
    };
  }

  static final _names = RegExp(r'\S+@\S+|/data/\S+|\d{6,}');

  Future<void> tell(Object e, StackTrace? stack) async {
    // Nothing broke when a photo didn't load or nobody answered.
    if (e is Problem || e is TimeoutException || _told.length > 4) return;
    final line = '$e'.split('\n').first.replaceAll(_names, '…');
    final what = '${e.runtimeType}: ${line.length > 200 ? line.substring(0, 200) : line}';
    if (!_told.add(what)) return;
    final at = '${stack ?? ''}'.split('\n').where((l) => l.trim().isNotEmpty).take(7).join('\n');
    try {
      await api.post('slip', {
        'what': what,
        'spot': at.length > 600 ? at.substring(0, 600) : at,
        'build': build,
        'phone': phone.length > 80 ? phone.substring(0, 80) : phone,
      });
    } on Problem {
      // It'll happen again if it matters.
    }
  }
}
