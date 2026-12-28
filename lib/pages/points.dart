import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../logic/api.dart';
import '../logic/desk.dart';
import '../logic/store.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/board.dart';
import '../widgets/cards.dart' show Thumb;
import '../widgets/common.dart';
import '../widgets/icons.dart';

/// How many points the shop has, for the first page.
class PointsRow extends StatelessWidget {
  const PointsRow(this.d, {super.key});
  final Desk d;

  @override
  Widget build(BuildContext context) => RowLink(
        plural(d.points, 'point'),
        lead: const StarIcon(size: 25),
        sub: d.food ? 'Boost a dish' : 'Boost an item',
        bold: true,
        minHeight: 68,
        onTap: () => context.nav.go('points'),
      );
}

/// What the shop's points can do, where more come from, and where these came from.
class PointsPage extends StatefulWidget {
  const PointsPage({super.key});
  @override
  State<PointsPage> createState() => _PointsPageState();
}

class _PointsPageState extends PageState<PointsPage> {
  bool _all = false;

  void _open(String task) => task == 'hours'
      ? nav.go('hours')
      : nav.openSite(
          switch (task) { 'photo' || 'about' => '/shop', 'bank' => '/settings', 'badge' => '/verify', _ => '/items/new' },
          title: 'Manage business',
        );

  @override
  Widget build(BuildContext context) {
    final d = store.desk;
    if (d == null) return const Pg(top: Bar('Points'), body: Center(child: Spinner()));
    final p = d.json.j('points');
    // Boosted ones are on top.
    final live = [for (final i in d.items) if (i.s('status') == 'live') i]
      ..sort((a, b) => (store.boostOf(b)?.power ?? 0) - (store.boostOf(a)?.power ?? 0));
    final todo = [for (final t in p.l('once')) if (!t.b('done')) t], done = [for (final t in p.l('once')) if (t.b('done')) t];
    final lines = p.l('lines');
    return Pg(
      top: const Bar('Points'),
      body: Scroll([
        Container(
          margin: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: BoxDecoration(color: C.door, borderRadius: rounded(24)),
          child: Row(spacing: 15, children: [
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Color(0x24FFFBF6), shape: BoxShape.circle),
              child: const StarIcon(size: 31),
            ),
            Expanded(
              child: Semantics(
                label: plural(d.points, 'point'),
                excludeSemantics: true,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${d.points}', style: ts(46, w: 750, c: C.on, ls: -1.6, lh: 1.08)),
                  ),
                  Text(d.points == 1 ? 'point' : 'points', style: ts(16, w: 500, c: const Color(0xFFF6D9CC), lh: 1.3)),
                ]),
              ),
            ),
          ]),
        ),
        if (live.isNotEmpty) ...[
          Hd(
            d.food ? 'Boost a dish' : 'Boost an item',
            link: live.length > 4 ? (_all ? 'Show less' : 'See all') : null,
            onTap: live.length > 4 ? () => setState(() => _all = !_all) : null,
          ),
          for (final i in _all ? live : live.take(4)) _Boostable(i, food: d.food),
        ],
        if (todo.isNotEmpty) ...[
          const Hd('Get more points'),
          Group([
            for (final t in todo)
              RowLink(t.s('name'), trail: _Plus(t.n('sum')), onTap: () => _open(t.s('id'))),
          ]),
        ],
        Hd('On every order', top: todo.isEmpty ? 34 : 20),
        Group([
          for (final t in p.l('each')) _Line(t.s('name'), trail: _Plus(t.n('sum'))),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(38, 9, 38, 0),
          child: small(p.n('from') > 0 ? 'Orders from ${naira(p.n('from'))}, once a day for each buyer' : 'Once a day for each buyer'),
        ),
        if (done.isNotEmpty) ...[
          const Hd('Done', top: 20),
          Group([
            for (final t in done)
              _Line(t.s('name'), trail: const Ic('chk', size: 21, width: 2.8, color: C.green)),
          ]),
        ],
        if (lines.isNotEmpty) ...[
          const Hd('History', top: 20),
          for (final l in lines) _Past(l),
        ],
        const SizedBox(height: 28),
      ]),
    );
  }
}

/// +10, on a pale spot.
class _Plus extends StatelessWidget {
  const _Plus(this.n);
  final int n;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: C.sand, borderRadius: rounded(10)),
        child: tx('+$n', 15, 700, C.amber, 0, 1.25),
      );
}

/// A row in a group that only says something.
class _Line extends StatelessWidget {
  const _Line(this.text, {required this.trail});
  final String text;
  final Widget trail;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(children: [Expanded(child: tx(text, 16.5, 400, null, 0, 1.3)), const SizedBox(width: 10), trail]),
        ),
      );
}

/// Something on sale, and whether more people are seeing it now.
class _Boostable extends StatelessWidget {
  const _Boostable(this.item, {required this.food});
  final J item;
  final bool food;

  @override
  Widget build(BuildContext context) {
    final store = context.store, on = store.boostOf(item);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.skin.line))),
      child: Row(spacing: 13, children: [
        Thumb(item.words('photos').firstOrNull ?? '', w: 56, h: 58, round: food),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tx(item.s('name'), 16, 650, null, 0, 1.3, null, 2),
            if (on == null)
              small(naira(item.n('price')))
            else ...[
              tx('${on.power} a day until ${store.whenShort(on.until)}', 14.5, 600, C.green, 0, 1.35),
              small('First in ${item.s('kind')} ${_often(store.firstWith(item, on.power).kind)}'),
            ],
          ]),
        ),
        Pill(
          on == null ? 'Boost' : 'Add',
          toggles: false,
          label: on == null ? 'Boost ${item.s('name')}' : 'Add points to ${item.s('name')}',
          onTap: () => context.nav.sheet((_) => BoostSheet(item)),
        ),
      ]),
    );
  }
}

/// Points that came in or went out.
class _Past extends StatelessWidget {
  const _Past(this.l);
  final J l;

  @override
  Widget build(BuildContext context) {
    final sum = l.n('sum'), at = l.t('at'), store = context.store;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.skin.line))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tx(l.s('name'), 16, 550, null, 0, 1.3),
            small([l.s('about'), if (at != null) cap(store.whenShort(at))].where((s) => s.isNotEmpty).join(', ')),
          ]),
        ),
        const SizedBox(width: 12),
        tx(sum > 0 ? '+$sum' : '−${-sum}', 17, 700, sum > 0 ? C.green : C.mute),
      ]),
    );
  }
}

/// How many points a day go into one item, and for how long.
class BoostSheet extends StatefulWidget {
  const BoostSheet(this.item, {super.key});
  final J item;
  @override
  State<BoostSheet> createState() => _BoostSheetState();
}

class _BoostSheetState extends PageState<BoostSheet> {
  late final int _have = store.desk?.points ?? 0, _least = store.desk?.json.j('points').n('least') ?? 0;
  late int _power = _least;
  int _days = 1;
  bool _busy = false;

  int _most(int days) => _have ~/ days;

  /// Bigger steps for bigger numbers.
  static int _step(int n) => n < 100 ? 10 : n < 300 ? 20 : 50;
  void _set(int power) => setState(() => _power = power.clamp(_least, math.max(_least, _most(_days))));

  Future<void> _boost() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await nav.attempt(() => store.boost(widget.item.s('id'), _power, _days));
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    nav.close();
    nav.toast('${widget.item.s('name')} is boosted');
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item, on = store.boostOf(item), short = _least - _have;
    final first = store.firstWith(item, _power + (on?.power ?? 0)), food = store.desk?.food ?? false;
    Widget step(String icon, String label, VoidCallback? go) => Tap(
          onTap: go,
          label: label,
          child: SizedBox.square(
            dimension: 50,
            child: Center(child: Ic(icon, size: 21, width: 2.4, color: go == null ? C.outline : C.ink)),
          ),
        );
    return SheetBody(
      title: 'Boost',
      foot: [
        Btn(
          short > 0 ? '${plural(short, 'more point')} needed' : 'Boost for ${_power * _days} points',
          busy: _busy,
          onTap: short > 0 ? null : _boost,
        ),
      ],
      children: [
        Row(spacing: 13, children: [
          Thumb(item.words('photos').firstOrNull ?? '', w: 56, h: 58, round: food),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx(item.s('name'), 16.5, 650, null, 0, 1.3, null, 2),
              small('You have ${plural(_have, 'point')}', size: 15),
            ]),
          ),
        ]),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx('Points a day', 17, 650),
              if (on != null) small('On top of ${on.power} now', size: 14.5),
            ]),
          ),
          Board(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              step('minus', 'Fewer points', _power <= _least ? null : () => _set((_power - 1) ~/ _step(_power - 1) * _step(_power - 1))),
              Semantics(
                liveRegion: true,
                label: '$_power points a day',
                excludeSemantics: true,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 52),
                  child: tx('$_power', 22, 700, null, -.3, 1.3, TextAlign.center),
                ),
              ),
              step('plus', 'More points', _power >= _most(_days) ? null : () => _set((_power ~/ _step(_power) + 1) * _step(_power))),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Row(spacing: 9, children: [
          for (final d in const [1, 3, 7])
            Expanded(
              child: Opacity(
                opacity: _most(d) < _least ? .45 : 1,
                child: Pill(
                  plural(d, 'day'),
                  on: _days == d && _most(d) >= _least,
                  fill: true,
                  height: 50,
                  onTap: _most(d) < _least
                      ? null
                      : () {
                          _days = d;
                          _set(_power);
                        },
                ),
              ),
            ),
        ]),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 15, 18, 19),
          decoration: BoxDecoration(color: C.sand, borderRadius: rounded(18)),
          child: Column(spacing: 15, children: [
            _First(item.s('kind'), first.kind),
            _First(food ? 'Food' : 'Marketplace', first.all),
          ]),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// How much of the time it's the first one there. Never all of it while somebody else is boosting too.
String _often(double share) => '${share >= 1 ? 100 : (share * 100).round().clamp(1, 99)}% of the time';

/// The same, as a bar that fills up.
class _First extends StatelessWidget {
  const _First(this.kind, this.share);
  final String kind;
  final double share;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'First in $kind ${_often(share)}',
        liveRegion: true,
        excludeSemantics: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
          Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, children: [
            tx('First in $kind', 16, 600, C.ink, 0, 1.35),
            tx(_often(share), 16, 700, C.amber, 0, 1.35),
          ]),
          ClipRRect(
            borderRadius: rounded(5),
            child: SizedBox(
              height: 9,
              child: ColoredBox(
                color: const Color(0x1F7A4A12),
                child: AnimatedFractionallySizedBox(
                  duration: Duration(milliseconds: calm(context) ? 0 : 320),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.centerLeft,
                  widthFactor: share.clamp(.02, 1),
                  child: DecoratedBox(decoration: BoxDecoration(color: C.amber, borderRadius: rounded(5))),
                ),
              ),
            ),
          ),
        ]),
      );
}
