import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../logic/api.dart';
import '../logic/desk.dart';
import '../logic/store.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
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
      ..sort((a, b) => (store.boostOf(b) == null ? 0 : 1) - (store.boostOf(a) == null ? 0 : 1));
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
    final store = context.store, until = store.boostOf(item);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.skin.line))),
      child: Row(spacing: 13, children: [
        Thumb(item.words('photos').firstOrNull ?? '', w: 56, h: 58, round: food),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tx(item.s('name'), 16, 650, null, 0, 1.3, null, 2),
            until == null
                ? small(naira(item.n('price')))
                : tx('Until ${store.when(until)}', 14.5, 600, C.green, 0, 1.35),
          ]),
        ),
        Pill(
          until == null ? 'Boost' : 'Add days',
          toggles: false,
          label: until == null ? 'Boost ${item.s('name')}' : 'Add days to ${item.s('name')}',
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

/// For how many days one item is boosted.
class BoostSheet extends StatefulWidget {
  const BoostSheet(this.item, {super.key});
  final J item;
  @override
  State<BoostSheet> createState() => _BoostSheetState();
}

class _BoostSheetState extends PageState<BoostSheet> {
  int _days = 0;
  bool _busy = false;

  Future<void> _boost() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await nav.attempt(() => store.boost(widget.item.s('id'), _days));
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    nav.close();
    nav.toast('${widget.item.s('name')} is boosted');
  }

  @override
  Widget build(BuildContext context) {
    final have = store.desk?.points ?? 0, deals = store.desk?.json.j('points').l('boosts') ?? const <J>[];
    final cheapest = deals.firstOrNull?.n('cost') ?? 0;
    return SheetBody(
      title: 'Boost for how long?',
      foot: [
        Btn(
          have < cheapest ? '${plural(cheapest - have, 'more point')} needed' : 'Boost',
          busy: _busy,
          onTap: _days == 0 ? null : _boost,
        ),
      ],
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: tx('${widget.item.s('name')}. You have ${plural(have, 'point')}.', 16, 400, C.soft),
        ),
        for (final b in deals)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Opacity(
              opacity: have < b.n('cost') ? .5 : 1,
              child: Tap(
                onTap: have < b.n('cost') ? null : () => setState(() => _days = b.n('days')),
                label: '${plural(b.n('days'), 'day')} for ${plural(b.n('cost'), 'point')}',
                checked: _days == b.n('days'),
                radio: true,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 60),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  decoration: BoxDecoration(
                    color: _days == b.n('days') ? context.skin.chosen : context.skin.panel,
                    borderRadius: rounded(16),
                    border: Border.all(color: _days == b.n('days') ? context.skin.link : const Color(0x00000000), width: 2),
                  ),
                  child: Row(children: [
                    Expanded(child: tx(plural(b.n('days'), 'day'), 17.5, 650)),
                    const StarIcon(size: 18),
                    const SizedBox(width: 6),
                    tx('${b.n('cost')}', 18, 700),
                  ]),
                ),
              ),
            ),
          ),
        const SizedBox(height: 4),
      ],
    );
  }
}
