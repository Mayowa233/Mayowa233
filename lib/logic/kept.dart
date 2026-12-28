import 'dart:convert';

import '../data/models.dart';
import 'account.dart';
import 'api.dart';
import 'server.dart';
import 'store.dart';

/// What someone saved, the shops they follow and their addresses. They're on the phone, so they work without a
/// connection, and on the server, so they're on their next phone too.
extension KeptLogic on Store {
  Map<String, Object?> get _here => {
    'items': [...saved],
    'shops': [...following],
    'places': [
      for (final a in addresses)
        {'label': a.label, 'address': a.address, 'landmark': a.landmark, 'who': a.who, 'phone': a.phone, 'main': a.main},
    ],
  };

  /// The same words whenever the same things are kept, in whatever order they were saved.
  static String _name(J k) => jsonEncode([
    k.words('items')..sort(),
    k.words('shops')..sort(),
    [for (final p in k.l('places')) [p.s('label'), p.s('address'), p.s('landmark'), p.s('who'), p.s('phone'), p.b('main')]],
  ]);
  String get _nameHere => _name(J(_here));

  /// Hears what the server has. Whatever was changed here since then stays, and goes there.
  void hearKept(J there) {
    final me = who?.email;
    if (me == null || keeping) return;
    final name = _name(there);
    if (keptFor == me) {
      // Nothing new there, or something here that hasn't been sent.
      if (name == keptAs || _nameHere != keptAs) return;
      _take(there);
    } else {
      // Someone who saved things before they logged in keeps them. Someone else's stay behind.
      _take(there, also: keptFor == null);
      keptFor = me;
    }
    keptAs = name;
  }

  void _take(J there, {bool also = false}) {
    saved = {...there.words('items'), if (also) ...saved};
    following = {...there.words('shops'), if (also) ...following};
    final had = addresses;
    var id = had.fold(0, (n, a) => a.id > n ? a.id : n);
    final came = [
      for (final p in there.l('places'))
        Address(
          id: had.where((a) => a.address == p.s('address')).firstOrNull?.id ?? ++id,
          label: p.s('label'),
          address: p.s('address'),
          landmark: p.s('landmark'),
          who: p.s('who'),
          phone: p.s('phone'),
          main: p.b('main'),
        ),
    ];
    if (also) {
      for (final a in had) {
        if (came.any((c) => c.address.toLowerCase() == a.address.toLowerCase())) continue;
        came.add(a..main = a.main && !came.any((c) => c.main));
      }
    }
    addresses = came;
    if (came.isNotEmpty) syncAddresses();
  }

  /// Sends it once they've stopped changing things for a moment.
  void sendKept() {
    if (who == null || keptFor != who!.email || keptAs == _nameHere || keptSoon || keeping) return;
    keptSoon = true;
    after(const Duration(milliseconds: 1500), () async {
      keptSoon = false;
      final name = _nameHere, me = who?.email;
      if (me == null || offline || name == keptAs) return;
      keeping = true;
      try {
        await send('me/saved', _here);
        if (who?.email == me) keptAs = name;
      } on Problem catch (p) {
        // It goes with the next change, or the next time we hear from the server. One it won't take isn't sent for ever.
        if (!p.unsure && !p.loggedOut) keptAs = name;
        return;
      } finally {
        keeping = false;
      }
      if (closed) return;
      keep();
      sendKept();
    });
  }
}
