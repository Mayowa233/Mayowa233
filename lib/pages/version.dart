import 'dart:async';

import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../logic/version.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';

/// Opens the download, or gives them the link when the phone has nothing to open it with.
Future<void> getUpdate(BuildContext context) async {
  final nav = context.nav, store = context.store;
  if (!await store.update()) nav.copy(store.newest!.s('url'), 'Link');
}

/// Says there's a newer app, over the first page of wherever they are. It draws nothing itself.
class NewVersion extends StatefulWidget {
  const NewVersion({super.key});
  @override
  State<NewVersion> createState() => _NewVersionState();
}

class _NewVersionState extends PageState<NewVersion> {
  Timer? _wait;

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  /// Nothing else is open or moving, and it could be downloaded.
  bool get _free =>
      store.started &&
      !store.tooOld &&
      !store.offline &&
      store.canUpdate &&
      nav.crossing == null &&
      nav.guide == null &&
      !nav.sheetUp &&
      (nav.choosing || nav.stack.length == 1);

  void _tell() {
    _wait = null;
    if (!mounted || !_free) return;
    store.toldOfNew = true;
    // Then the tour can start, if there's one.
    nav.sheet((_) => const NewVersionSheet()).then((_) => store.changed());
  }

  @override
  Widget build(BuildContext context) {
    // Before a tour does.
    if (_free) {
      _wait ??= Timer(const Duration(milliseconds: 500), _tell);
    } else {
      _wait?.cancel();
      _wait = null;
    }
    return const SizedBox();
  }
}

class NewVersionSheet extends StatelessWidget {
  const NewVersionSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store;
    return SheetBody(
      title: 'New update available',
      foot: [
        Btn('Later', style: BtnStyle.soft, onTap: () {
          store.notNow();
          nav.close();
        }),
        Btn('Update', onTap: () {
          getUpdate(context);
          nav.close();
        }),
      ],
      children: [
        const SizedBox(height: 4),
        Row(spacing: 16, children: [
          Container(
            width: 60,
            height: 60,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Skin.market.chosen, borderRadius: rounded(16)),
            child: const Logo(size: 40),
          ),
          Expanded(child: tx('Get the latest version of Malete Marketplace.', 17, 400, C.mute, 0, 1.4)),
        ]),
        const SizedBox(height: 16),
      ],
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
              Btn('Update', onTap: () => getUpdate(context)),
            ]),
          ),
        ),
      );
}
