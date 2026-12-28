import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../logic/desk.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/fetching.dart';

const _times = [
  '12 am', '1 am', '2 am', '3 am', '4 am', '5 am', '6 am', '7 am', '8 am', '9 am', '10 am', '11 am', //
  '12 pm', '1 pm', '2 pm', '3 pm', '4 pm', '5 pm', '6 pm', '7 pm', '8 pm', '9 pm', '10 pm', '11 pm',
];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// The days and times a seller works. Buyers can only order then.
class HoursPage extends StatefulWidget {
  const HoursPage({super.key});
  @override
  State<HoursPage> createState() => _HoursPageState();
}

class _HoursPageState extends PageState<HoursPage> {
  Set<int>? _on;
  late String _opens, _closes;
  bool _busy = false, _tried = false;

  bool get _food => store.desk?.food ?? false;

  /// Kitchens can cook past midnight.
  bool get _next => _times.indexOf(_closes) < _times.indexOf(_opens);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final d = store.desk;
    if (_on != null || d == null) return;
    _on = {...d.hours.numbers('on')};
    _opens = d.hours.s('opens');
    _closes = d.hours.s('closes');
  }

  String? get _wrongTime => _opens == _closes
      ? 'Closing time can’t be the same as opening time'
      : _next && !_food
          ? 'Closing time has to be after opening time'
          : null;

  Future<void> _save() async {
    if (_on!.isEmpty || _wrongTime != null) return setState(() => _tried = true);
    setState(() => _busy = true);
    final here = nav.staying(), ok = await nav.attempt(() => store.setHours({..._on!}, _opens, _closes), done: 'Saved');
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok && here()) nav.back();
  }

  void _time(String title, String now, ValueChanged<String> onPick) => nav.sheet((_) => SheetBody(
        title: title,
        children: [
          for (final t in _food ? _times : _times.skip(5))
            CheckRow(t, on: t == now, round: true, onTap: () {
              nav.close();
              setState(() => onPick(t));
            }),
          const SizedBox(height: 10),
        ],
      ));

  Widget _wrong(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: Semantics(liveRegion: true, child: tx(s, 15, 550, C.red, 0, 1.4)),
      );

  @override
  Widget build(BuildContext context) {
    final on = _on;
    if (on == null) return const Fetching('Working days and hours');
    final edge = MediaQuery.sizeOf(context).width <= 350 ? 6.0 : 17.0;
    return Pg(
      top: const Bar('Working days and hours'),
      body: Scroll([
        const Hd('Which days do you open?', top: 14),
        // Always one row. A tap between two of them counts too, so they're easy to hit on a small phone.
        Padding(
          padding: EdgeInsets.symmetric(horizontal: edge),
          child: Row(children: [
            for (final (i, d) in _days.indexed)
              Expanded(
                child: Tap(
                  onTap: () => setState(() => on.remove(i + 1) || on.add(i + 1)),
                  label: d,
                  checked: on.contains(i + 1),
                  child: Container(
                    height: 54,
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on.contains(i + 1) ? context.skin.pick : context.skin.panel,
                      borderRadius: rounded(13),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        d.substring(0, 3),
                        style: ts(15.5, w: 700, c: on.contains(i + 1) ? context.skin.onPick : C.ink),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        if (_tried && on.isEmpty) _wrong('Choose at least one day'),
        const Hd('What time?', top: 28),
        Group([
          RowLink('Opens', icon: 'clock', trail: tx(_opens, 17, 700), onTap: () => _time('When do you open?', _opens, (t) => _opens = t)),
          RowLink(
            'Closes',
            icon: 'clock',
            sub: _next && _food ? 'The next day' : null,
            trail: tx(_closes, 17, 700),
            onTap: () => _time('When do you close?', _closes, (t) => _closes = t),
          ),
        ]),
        if (_tried && _wrongTime != null) _wrong(_wrongTime!),
        const SizedBox(height: 20),
      ]),
      bottom: Foot([Expanded(child: Btn('Save', busy: _busy, onTap: _save))]),
    );
  }
}
