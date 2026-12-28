import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../data/models.dart';
import '../logic/api.dart';
import '../logic/server.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/fetching.dart';
import '../widgets/icons.dart';
import 'inbox.dart' show Bubble, Composer;

/// Writing to the Malete team, from any side of the app.
class SupportPage extends StatefulWidget {
  const SupportPage(this.about, {super.key});

  /// What it's about, such as an order. It goes along with what they write.
  final String about;
  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends PageState<SupportPage> {
  final _text = TextEditingController(), _focus = FocusNode(), _scroll = ScrollController();
  late String _about = widget.about;
  List<Message>? _said;
  bool _busy = false, _lost = false;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    every(8000, () => store.offline ? null : _load());
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _hear(J r) {
    if (!mounted) return;
    setState(() {
      _said = [for (final m in r.l('help')) Message.of(m)];
      _lost = false;
    });
    if (_said!.any((m) => !m.mine)) store.readHelp().ignore();
  }

  Future<bool> _load() async {
    if (!mounted || _busy) return true;
    try {
      _hear(await store.helpSaid());
      return true;
    } on Problem {
      if (mounted) setState(() => _lost = _said == null);
      return false;
    }
  }

  Future<void> _send() async {
    final t = _text.text.trim();
    if (t.isEmpty || _busy) return;
    setState(() => _busy = true);
    // It stays in the box until it has arrived, so nothing has to be typed twice.
    final ok = await nav.attempt(() async => _hear(await store.askHelp(t, _about)));
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    _text.clear();
    _about = '';
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final said = _said;
    return Pg(
      top: const Bar('Malete support'),
      body: said == null
          ? _lost
              ? Scroll([Unreachable(onTry: _load)])
              : const Center(child: Spinner())
          : said.isEmpty
              ? const Scroll([
                  Empty(
                    art: Center(child: Ic('ask', size: 64)),
                    top: 60,
                    title: 'How can we help?',
                    text: 'Ask about an order, your money or your account. We’ll reply here.',
                  ),
                ])
              : _talk(said),
      bottom: Container(
        decoration: BoxDecoration(
          color: context.skin.bar,
          border: Border(top: BorderSide(color: context.skin.line, width: 2)),
        ),
        padding: EdgeInsets.only(bottom: floorGap(MediaQuery.paddingOf(context).bottom)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          if (_about.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 8, 0),
              child: Row(children: [
                Expanded(child: tx(_about, 15, 600, C.soft, 0, 1.3, null, 1)),
                Ib('x', 'Not about this', bare: true, size: 18, onTap: () => setState(() => _about = '')),
              ]),
            ),
          Composer(to: 'Malete', text: _text, focus: _focus, onSend: _send, busy: _busy),
        ]),
      ),
    );
  }

  Widget _talk(List<Message> said) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          controller: _scroll,
          reverse: true,
          padding: EdgeInsets.fromLTRB(16, 14, 16, 10 + MediaQuery.paddingOf(context).bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: (box.maxHeight - 24 - MediaQuery.paddingOf(context).bottom).clamp(0, double.infinity)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisAlignment: MainAxisAlignment.end, children: [
              for (final (i, m) in said.indexed) ...[
                if (i == 0 || midnight(said[i - 1].at) != midnight(m.at))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: small(cap(store.dayOf(m.at)), size: 13.5, align: TextAlign.center),
                  ),
                Bubble(m, end: true),
                Align(
                  alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Padding(padding: const EdgeInsets.fromLTRB(5, 3, 5, 9), child: small(clock12(m.at), size: 13)),
                ),
              ],
            ]),
          ),
        ),
      );
}
