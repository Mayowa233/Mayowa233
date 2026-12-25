import 'package:flutter/widgets.dart';

import '../data/models.dart' show Side;
import '../logic/phone.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';

/// What each sound is for, by who hears it.
const _sounds = {
  Side.shop: [
    ('market', 'New order from Marketplace'),
    ('food', 'New order from Food'),
    ('door', 'A biker is at your shop'),
    ('hurry', 'Time is running out'),
    ('message', 'Message'),
    ('money', 'Money sent to you'),
    ('problem', 'Cancelled, or a problem'),
  ],
  Side.ride: [
    ('pickup', 'New order for pickup'),
    ('hurry', 'Time is running out'),
    ('money', 'Money sent to you'),
    ('problem', 'Cancelled, or a problem'),
  ],
  Side.market: [
    ('door', 'Your order is at the door'),
    ('order', 'News about your order'),
    ('message', 'Message'),
    ('problem', 'Cancelled, or a problem'),
  ],
};

/// Makes sure alerts can be heard on this phone.
class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});
  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends PageState<AlertsPage> with WidgetsBindingObserver {
  AlertState? _a;
  String? _playing;

  /// Phones from these makers stop apps that aren't on screen, unless they're on a list.
  static final _strict =
      RegExp('tecno|infinix|itel|transsion|xiaomi|redmi|poco|oppo|realme|vivo|huawei|honor|oneplus', caseSensitive: false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _look();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Phone.hush();
    super.dispose();
  }

  /// Back from the phone's settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _look();
  }

  Future<void> _look() async {
    final a = await Phone.alerts();
    if (mounted) setState(() => _a = a);
  }

  Future<void> _then(Future<Object?> Function() ask) async {
    await ask();
    await _look();
  }

  void _play(String kind) {
    if (_playing == kind) {
      Phone.hush();
      return setState(() => _playing = null);
    }
    Phone.tryOut(kind);
    setState(() => _playing = kind);
    after(6000, () => _playing == kind ? setState(() => _playing = null) : null);
  }

  @override
  Widget build(BuildContext context) {
    final a = _a, side = store.side ?? Side.market, work = !side.buying;
    if (a == null) return const Pg(top: Bar('Notifications'), body: SizedBox());
    final food = store.desk?.food ?? false;
    final sounds = [
      for (final s in _sounds[work ? side : Side.market]!)
        if (side != Side.shop || s.$1 != (food ? 'market' : 'food')) s,
    ];
    return Pg(
      top: const Bar('Notifications'),
      body: Scroll([
        const SizedBox(height: 6),
        Group([
          _Check(
            'Show notifications',
            a.allowed,
            onTap: () => _then(Phone.askAlerts),
          ),
          if (work)
            _Check(
              'Keep working in the background',
              a.battery,
              onTap: () => _then(() async => Phone.askBattery()),
            ),
          if (work && _strict.hasMatch(a.maker))
            RowLink('Allow autostart', icon: 'phone', sub: 'Turn on Malete in the list', onTap: Phone.openAutostart),
        ]),
        const Hd('Sounds', top: 22),
        Group([
          for (final (kind, name) in sounds)
            RowLink(
              name,
              lead: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _playing == kind ? context.skin.main : context.skin.chosen,
                  shape: BoxShape.circle,
                ),
                child: _playing == kind
                    ? SizedBox.square(
                        dimension: 14,
                        child: DecoratedBox(decoration: BoxDecoration(color: context.skin.on, borderRadius: rounded(3))),
                      )
                    : const Ic('play', size: 19, color: C.link),
              ),
              arrow: false,
              onTap: () => _play(kind),
            ),
        ]),
        const SizedBox(height: 24),
      ]),
    );
  }
}

/// Something the phone has to allow, with a tick when it does.
class _Check extends StatelessWidget {
  const _Check(this.text, this.on, {required this.onTap});
  final String text;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(spacing: 12, children: [
            Expanded(child: tx(text, 16.5, 550, null, 0, 1.3)),
            if (on)
              const Ic('chk', size: 22, width: 3, color: C.green)
            else
              Pill('Allow', toggles: false, on: true, onTap: onTap),
          ]),
        ),
      );
}
