import 'dart:async';

import 'package:flutter/widgets.dart';

import '../nav.dart';
import 'orders.dart';
import 'phone.dart';
import 'server.dart';
import 'store.dart';

/// Keeps what's on screen fresh, and tells the phone who to listen for when the app is away.
class Live with WidgetsBindingObserver {
  Live(this.store, this.nav);
  final Store store;
  final Nav nav;
  Timer? _timer;
  int _beat = 0;
  Duty? _duty;
  bool _pulling = false;

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    store
      ..onBack = store.refresh
      ..addListener(_listen);
    Phone.listen(onBell: _pull, onOpen: nav.openUrl);
    _awake(true);
    _listen();
    final first = await Phone.first();
    if (first != null && !store.closed) nav.openUrl(first);
    await store.refresh();
  }

  void stop() {
    _timer?.cancel();
    store.removeListener(_listen);
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // The server may have changed it while the app was away.
      _duty = null;
      _listen();
      _awake(true);
      store.refresh();
    } else if (state == AppLifecycleState.paused) {
      _awake(false);
    }
  }

  void _awake(bool on) {
    Phone.awake(on);
    _timer?.cancel();
    if (on) _timer = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }

  void _tick() {
    if (store.offline) return;
    _beat++;
    // Someone reading a chat, or waiting for a transfer or a biker, wants to know at once.
    final close = const {'chat', 'transfer', 'order', 'sale', 'job', 'rides'}.contains(nav.top.name);
    if (_beat % (close ? 1 : 4) == 0) _pull();
    if (_beat % 15 == 0 && nav.side.buying) store.pullFront();
  }

  Future<void> _pull() async {
    if (_pulling || store.who == null) return;
    _pulling = true;
    try {
      await store.pull();
    } finally {
      _pulling = false;
    }
  }

  void _listen() {
    final w = store.who;
    final duty = w == null
        ? Duty.none
        : store.ride?.duty ?? w.biker == 'approved'
        ? Duty.biker
        : w.shop && (store.desk == null || store.desk!.taking || store.desk!.orders.any((o) => o.open))
        ? Duty.seller
        : store.waiting
        ? Duty.buyer
        : Duty.none;
    if (duty == _duty) return;
    _duty = duty;
    Phone.duty(duty);
  }
}
