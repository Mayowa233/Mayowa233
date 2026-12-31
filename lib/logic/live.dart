import 'dart:async';

import 'package:flutter/widgets.dart';

import '../nav.dart';
import '../widgets/pic.dart' show photosAgain;
import 'chats.dart';
import 'net.dart';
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
  bool _pulling = false, _looking = false;

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    store
      ..onBack = _back
      ..addListener(_listen);
    Phone.listen(onBell: _pull, onOpen: nav.openUrl);
    _awake(true);
    _listen();
    final first = await Phone.first();
    if (first != null && !store.closed) nav.openUrl(first);
    await _back();
  }

  void stop() {
    _timer?.cancel();
    store.removeListener(_listen);
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      store.api.fresh();
      // The server may have changed it while the app was away.
      _duty = null;
      _listen();
      _awake(true);
      // The network may have come back while nobody told us, or it does in a moment.
      if (store.offline) {
        Net.check(store, hard: true);
        for (final ms in const [600, 1800, 3600]) {
          store.after(Duration(milliseconds: ms), () => Net.check(store));
        }
      } else {
        _back();
      }
    } else if (state == AppLifecycleState.paused) {
      _awake(false);
    }
  }

  Future<void> _back() async {
    photosAgain.value++;
    await store.refresh();
    // How things are now says which messages did arrive.
    await store.sendUnsent();
  }

  void _awake(bool on) {
    Phone.awake(on);
    _timer?.cancel();
    if (on) _timer = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }

  void _tick() {
    _beat++;
    if (store.offline) {
      Net.check(store, hard: _beat % 3 == 0);
      return;
    }
    // Someone reading a chat, or waiting for a transfer or a biker, wants to know at once.
    final close = const {'chat', 'transfer', 'order', 'sale', 'job', 'rides'}.contains(nav.top.name);
    if (_beat % (close ? 1 : 4) == 0) _pull();
    if (_beat % 15 == 0 && nav.side.buying || !store.stocked && _beat.isEven) _look();
  }

  /// The shops, once at a time however slow it is.
  Future<void> _look() async {
    if (_looking) return;
    _looking = true;
    try {
      await store.pullFront();
    } finally {
      _looking = false;
    }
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
        : w.shop && (store.desk == null || store.desks.values.any((d) => d.taking || d.orders.any((o) => o.open)))
        ? Duty.seller
        : store.waiting
        ? Duty.buyer
        : Duty.none;
    if (duty == _duty) return;
    _duty = duty;
    Phone.duty(duty);
  }
}
