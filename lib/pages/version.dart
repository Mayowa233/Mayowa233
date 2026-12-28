import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../logic/version.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/icons.dart';

Future<void> _get(BuildContext context) async {
  final nav = context.nav, store = context.store;
  if (!await store.update()) nav.copy(store.newest!.s('url'), 'The link');
}

/// Says there's a newer app, on the first page of each side.
class NewVersion extends StatelessWidget {
  const NewVersion({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    if (!store.canUpdate) return const SizedBox();
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 18),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(color: context.skin.chosen, borderRadius: rounded(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 14, children: [
        Row(spacing: 12, children: [
          const Ic('phone', size: 26, color: C.link),
          Expanded(child: heading('There’s a new version of Malete', 18, ls: -.3, lh: 1.25)),
        ]),
        Two([
          Btn('Later', style: BtnStyle.soft, height: 48, size: 16, onTap: store.notNow),
          Btn('Update', height: 48, size: 16, onTap: () => _get(context)),
        ]),
      ]),
    );
  }
}

/// In place of everything, when this app is too old to work with the server.
class TooOldPage extends StatelessWidget {
  const TooOldPage({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Center(child: Logo(size: 96)),
              const SizedBox(height: 26),
              heading('Time for an update', 29, ls: -1, align: TextAlign.center),
              const SizedBox(height: 8),
              tx('This version of Malete doesn’t work any more. Get the newest one to carry on.', 16.5, 400, C.mute, 0, 1.42, TextAlign.center),
              const SizedBox(height: 26),
              Btn('Update', onTap: () => _get(context)),
            ]),
          ),
        ),
      );
}
