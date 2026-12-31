import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../data/models.dart';
import '../data/times.dart';
import '../logic/api.dart';
import '../logic/chats.dart';
import '../logic/desk.dart';
import '../logic/phone.dart';
import '../logic/store.dart';
import '../logic/server.dart';
import '../logic/text.dart';
import '../logic/version.dart';
import '../nav.dart';
import '../sheets.dart' show SellerTerms;
import '../theme.dart';
import '../tour.dart' show Spot;
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/fetching.dart';
import '../widgets/fields.dart';
import '../widgets/icons.dart';
import '../widgets/match.dart';
import 'version.dart' show getUpdate;
import 'buying.dart' show ItemLine, Steps;
import 'orders.dart' show Face;

/// 42 min, or 3 hours.
String timeLeft(Duration d) {
  final m = d.inMinutes;
  if (m < 1) return 'less than a minute';
  return m < 60 ? '$m min' : m < 48 * 60 ? plural(d.inHours, 'hour') : plural(d.inDays, 'day');
}

/// Smoky jollof rice and 1 more
String _what(Order o) => o.lines.length == 1 && o.lines.first.quantity > 1
    ? '${o.lines.first.quantity} × ${o.lines.first.name}'
    : Line.all(o.lines);

/// The seller's first page: what needs an answer, what was sold, and what's left to do.
class TodayPage extends StatefulWidget {
  const TodayPage({super.key});
  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends PageState<TodayPage> {
  @override
  void initState() {
    super.initState();
    // The time left to answer goes down.
    every(20000, () => mounted ? setState(() {}) : null);
  }

  void _see(String tab) {
    store.salesTab = tab;
    nav.tab('sales');
  }

  @override
  Widget build(BuildContext context) {
    final d = store.desk;
    if (d == null) return const Fetching('Today', tab: true);
    final fresh = store.newSales, pack = store.toPack, waiting = store.waitingSales, leaving = store.leavingSales;
    final gone = d.items.where((i) => i.s('status') == 'live' && _left(i) == 0).toList();
    final fix = d.items.where((i) => i.s('status') == 'fix').toList();
    return Pg(
      top: Column(children: [Spot('sign', child: _Top(d)), const Counters()]),
      body: Scroll(fresh: true, key: ValueKey(d.side), [
        const SizedBox(height: 4),
        if (!store.who!.agreed)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Box(
              pad: const EdgeInsets.symmetric(horizontal: 2),
              child: RowLink('Our terms have changed', icon: 'pen', sub: 'Read and agree to go on selling', minHeight: 76, onTap: () => nav.sheet((_) => SellerTerms(food: d.food))),
            ),
          ),
        if (!d.hours.b('set') || d.taking && !d.open)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: Box(
              pad: const EdgeInsets.symmetric(horizontal: 2),
              child: RowLink(
                d.hours.b('set') ? cap(store.openText.split(', ').last) : 'Choose your working days and hours',
                icon: 'clock',
                sub: d.hours.b('set') ? _hours(d) : 'Now ${_uncapDay(_hours(d))}',
                minHeight: 76,
                onTap: () => nav.go('hours'),
              ),
            ),
          ),
        if (!d.taking)
          Tip(
            icon: 'clock',
            margin: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Text(
              'Your ${d.food ? 'kitchen' : 'shop'} is closed. Open it so people can order.',
              style: tipStyle,
            ),
          ),
        if (fresh.isNotEmpty) ...[
          Hd(fresh.length == 1 ? 'New order' : '${fresh.length} new orders', top: 6),
          for (final o in fresh) _NewSale(o, key: ValueKey(o.id)),
          const SizedBox(height: 6),
        ],
        if (d.items.isEmpty) ...[
          _SiteCard(
            '/items/new',
            icon: 'plus',
            title: d.food ? 'Add your first dish' : 'Add your first item',
            sub: d.food ? 'Get your kitchen ready' : 'Get your shop ready',
          ),
          const SizedBox(height: 14),
        ],
        _Sold(d),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Spot('tiles', child: Column(spacing: 10, children: [
            Two([
              _Tile('bell', fresh.length, 'New', hot: fresh.isNotEmpty, onTap: () => _see('New')),
              _Tile(d.food ? 'pot' : 'cam', pack.length, d.food ? 'To cook' : 'To record', onTap: () => _see('To do')),
            ]),
            Two([
              if (!d.food) _Tile('clock', waiting.length, 'Waiting', onTap: () => _see('Waiting')),
              _Tile('truck', leaving.length, 'On the way', onTap: () => _see('On the way')),
              if (d.food) _Tile('chk', store.salesToday, 'Done today', onTap: () => _see('Done')),
            ]),
          ])),
        ),
        if (pack.isNotEmpty) ...[
          Hd(d.food ? 'Cook these' : 'Record these', link: pack.length > 3 ? 'See all' : null, onTap: () => _see('To do')),
          for (final o in pack.take(3)) SaleRow(o),
        ],
        if (d.json.maybe('bank') == null || store.moneyReady + store.moneyComing > 0) ...[
          const Hd('Your money'),
          _MoneyBox(d),
        ],
        if (fix.isNotEmpty || gone.isNotEmpty) ...[
          Hd(d.food ? 'Your dishes' : 'Your items'),
          Group([
            if (fix.isNotEmpty)
              RowLink(
                '${plural(fix.length, d.food ? 'dish' : 'item', d.food ? 'dishes' : 'items')} to fix',
                icon: 'pen',
                sub: fix.first.s('name'),
                onTap: () => nav.openSite('/items', title: 'Manage business'),
              ),
            if (gone.isNotEmpty)
              RowLink(
                '${plural(gone.length, d.food ? 'dish' : 'item', d.food ? 'dishes' : 'items')} sold out',
                icon: 'tag',
                sub: gone.first.s('name'),
                onTap: () => nav.openSite('/items', title: 'Manage business'),
              ),
          ]),
        ],
        const SizedBox(height: 18),
        const ManageBusiness(),
        const SizedBox(height: 24),
      ]),
    );
  }

  int _left(J i) => i.l('stock').fold(0, (n, s) => n + s.n('left'));
}

/// The Marketplace and Food, side by side. A seller can have a shop in each, and turns to the other one here.
class Counters extends StatelessWidget {
  const Counters({super.key, this.always = true});

  /// Also there for someone with one shop, as the way to open the other.
  final bool always;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, at = store.desk?.side;
    if (at == null || !always && store.otherDesk == null) return const SizedBox();
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 2, 20, 10),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: C.panel, borderRadius: rounded(17)),
      child: Row(children: [
        for (final s in const [Side.market, Side.food])
          Expanded(child: _Counter(s, on: s == at, desk: store.desks[s], onTap: () => nav.turnTo(s))),
      ]),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter(this.side, {required this.on, required this.desk, required this.onTap});
  final Side side;
  final bool on;
  final Desk? desk;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final food = side == Side.food, name = food ? 'Food' : 'Marketplace', n = on ? 0 : desk?.waiting ?? 0, color = on ? C.on : C.soft;
    return Tap(
      onTap: onTap,
      selected: on,
      label: desk == null ? 'Open ${food ? 'a kitchen in Food' : 'a shop in the Marketplace'}' : n > 0 ? '$name, $n new' : name,
      child: AnimatedContainer(
        duration: Duration(milliseconds: calm(context) ? 0 : 180),
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: on ? C.door : C.door.withValues(alpha: 0), borderRadius: rounded(13)),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, spacing: 7, children: [
            Ic(food ? 'food' : 'shop', size: 20, color: color),
            tx(name, 15.5, on ? 680 : 600, color, 0, 1.2, null, 1),
            if (n > 0) CountDot(n) else if (desk == null) Ic('plus', size: 17, color: color),
          ]),
        ),
      ),
    );
  }
}

/// The shop's name, whether it's open, and what's new.
class _Top extends StatelessWidget {
  const _Top(this.d);
  final Desk d;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: Row(children: [
        const BackBtn(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(
              header: true,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(d.name, maxLines: 1, style: ts(24, w: 750, ls: -.7, lh: 1.15))),
            ),
            Row(spacing: 6, children: [
              SizedBox.square(
                dimension: 9,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: d.open ? C.green : C.mute, shape: BoxShape.circle),
                ),
              ),
              Flexible(child: tx(d.open ? store.openText : 'Closed', 15, 550, d.open ? C.green : C.mute, 0, 1.3, null, 1)),
            ]),
          ]),
        ),
        const SizedBox(width: 10),
        if (!d.taking)
          Pill('Open now', toggles: false, on: true, label: 'Open the shop', onTap: () => _setOpen(nav, true))
        else if (d.open)
          Pill('Close', toggles: false, label: 'Close the shop', onTap: () => _setOpen(nav, false)),
        const SizedBox(width: 8),
        Ib('bell', 'Notifications', badge: store.unreadBells, onTap: () => nav.go('notes')),
      ]),
    );
  }
}

/// Inside a sentence, days keep their capital letters and “every day” doesn't.
String _uncapDay(String s) => s.startsWith('Every') ? uncap(s) : s;

/// Monday to Saturday, 9 am to 6 pm
String _hours(Desk d) => '${d.hours.s('days')}, ${d.hours.s('opens')} to ${d.hours.s('closes')}';

/// Opening the shop outside its hours doesn't let people order yet, so it says when they can.
Future<void> _setOpen(Nav nav, bool on) async {
  if (await nav.attempt(() => nav.store.openShop(on))) nav.toast(nav.store.openText);
}

/// What was sold today and on each of the last 7 days.
class _Sold extends StatefulWidget {
  const _Sold(this.d);
  final Desk d;
  @override
  State<_Sold> createState() => _SoldState();
}

class _SoldState extends PageState<_Sold> {
  /// The bar that was tapped.
  int? _at;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final days = widget.d.days.length == 7 ? widget.d.days : List.filled(7, 0);
    final at = _at ?? 6, top = days.fold(1, (a, b) => a > b ? a : b), today = store.now();
    String name(int i) => i == 6 ? 'Today' : _days[today.subtract(Duration(days: 6 - i)).weekday - 1];
    final n = store.salesToday;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      decoration: BoxDecoration(color: C.door, borderRadius: rounded(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(at == 6 ? 'Sold today' : 'Sold on ${name(at)}', style: ts(16, w: 500, c: C.on)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(naira(days[at]), style: ts(44, w: 750, c: C.on, ls: -1.6, lh: 1.15)),
        ),
        Text(
          store.soldThisWeek == 0
              ? 'No sales in the last 7 days'
              : '${plural(n, 'order')} finished today, ${naira(store.soldThisWeek)} in 7 days',
          style: ts(14.5, c: const Color(0xFFF6D9CC), lh: 1.4),
        ),
        if (store.soldThisWeek == 0) const SizedBox(height: 4) else ...[
        const SizedBox(height: 16),
        SizedBox(
          height: 116,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Tap(
                  onTap: () => setState(() => _at = i == _at ? null : i),
                  label: '${name(i)}, ${naira(days[i])}',
                  selected: i == at,
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Container(
                      width: 22,
                      height: 4 + 82 * days[i] / top,
                      decoration: BoxDecoration(
                        color: i == at ? F.orange : const Color(0x59FFFBF6),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(5), bottom: Radius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name(i),
                        style: ts(13, w: i == at ? 700 : 500, c: i == at ? C.on : const Color(0xFFF6D9CC), lh: 1.3),
                      ),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
        ],
      ]),
    );
  }
}

/// How many orders are at one stage.
class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.n, this.name, {required this.onTap, this.hot = false});
  final String icon, name;
  final int n;
  final bool hot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        label: '$name, $n',
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(color: hot ? C.main : C.panel, borderRadius: rounded(20)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$n', style: ts(30, w: 750, c: hot ? C.on : C.ink, ls: -1, lh: 1.1)),
                FittedBox(fit: BoxFit.scaleDown, child: Text(name, style: ts(15, w: 550, c: hot ? C.on : C.soft, lh: 1.3))),
              ]),
            ),
            Ic(icon, size: 26, color: hot ? C.on : C.link),
          ]),
        ),
      );
}

/// Money from sales on its way to the seller's bank.
class _MoneyBox extends StatelessWidget {
  const _MoneyBox(this.d);
  final Desk d;

  @override
  Widget build(BuildContext context) {
    final store = context.store, bank = d.json.maybe('bank') == null ? null : d.json.j('bank');
    return Box(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      pad: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: tx('Being sent to you', 16, 400, C.soft)),
          tx(naira(store.moneyReady), 18, 700),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: tx('Ready within 1 day', 16, 400, C.soft)),
          tx(naira(store.moneyComing), 18, 700),
        ]),
        if (bank == null) ...[
          const SizedBox(height: 14),
          Btn(
            'Add your bank account',
            style: BtnStyle.soft,
            height: 50,
            size: 16,
            onTap: () => context.nav.openSite('/settings', title: 'Manage business'),
          ),
        ] else ...[
          const SizedBox(height: 10),
          small('To ${bank.s('bank')}, ${bank.s('number')}'),
        ],
      ]),
    );
  }
}

/// The way to everything about the shop itself: items, prices, hours, bank.
class ManageBusiness extends StatelessWidget {
  const ManageBusiness({super.key});

  @override
  Widget build(BuildContext context) => const _SiteCard(
        '/items',
        icon: 'shop',
        title: 'Manage business',
        sub: 'Items, prices, opening hours and bank account',
      );
}

/// Opens a page of the website.
class _SiteCard extends StatelessWidget {
  const _SiteCard(this.path, {required this.icon, required this.title, required this.sub});
  final String path, icon, title, sub;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Tap(
          onTap: () => context.nav.openSite(path, title: title),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
            decoration: BoxDecoration(color: context.skin.chosen, borderRadius: rounded(20)),
            child: Row(spacing: 14, children: [
              Ic(icon, size: 28, color: C.link),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(title, 17.5, 700, null, -.3, 1.25),
                  small(sub),
                ]),
              ),
              const Ic('right', size: 20, color: C.mute),
            ]),
          ),
        ),
      );
}

/// A new order on the first page, with the time left to answer it.
class _NewSale extends StatelessWidget {
  const _NewSale(this.o, {super.key});
  final Order o;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, left = o.answerBy?.difference(store.now());
    void open() => nav.go('sale', [o.id]);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.card,
          borderRadius: rounded(20),
          border: Border.all(color: C.main, width: 2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tap(
            onTap: open,
            child: Row(spacing: 13, children: [
              Thumb(o.lines.first.photo, w: 66, h: 70, round: o.food, more: o.lines.length - 1),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(_what(o), 17, 650, null, -.2, 1.25),
                  small('For ${o.name}'),
                  if (left != null)
                    tx(left.inMinutes > 60 ? 'Answer before ${byText(o.answerBy!)}' : 'Answer in ${timeLeft(left)}', 14.5, 650, left.inMinutes < 15 ? C.red : C.amber),
                ]),
              ),
              tx(naira(o.earns), 18, 750),
            ]),
          ),
          const SizedBox(height: 12),
          Btn(o.food ? 'See the order' : o.video.isEmpty ? 'Record it or pick a day' : 'See the score', height: 50, size: 16, onTap: open),
        ]),
      ),
    );
  }
}

/// One order in a list.
class SaleRow extends StatelessWidget {
  const SaleRow(this.o, {super.key});
  final Order o;

  @override
  Widget build(BuildContext context) {
    final store = context.store, hot = o.open && o.stage == 0 && (o.accepted != null || o.waitDay == null);
    return Tap(
      onTap: () => context.nav.go('sale', [o.id]),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.skin.line))),
        child: Row(spacing: 13, children: [
          Thumb(o.lines.first.photo, w: 60, h: 64, round: o.food, more: o.lines.length - 1),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx(_what(o), 16, 650, null, 0, 1.3),
              small('${o.name}, ${uncap(store.listTime(o.at))}'),
              tx(store.saleSays(o), 14.5, 600, o.cancelled ? C.mute : hot ? C.link : C.green),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            tx(naira(o.earns), 16.5, 700),
            if (o.test) small('Test'),
          ]),
        ]),
      ),
    );
  }
}

/// All the shop's orders, by what has to be done.
class SalesPage extends StatefulWidget {
  const SalesPage({super.key});
  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends PageState<SalesPage> {
  @override
  Widget build(BuildContext context) {
    final d = store.desk;
    if (d == null) return const Fetching('Orders', tab: true);
    final all = <String, List<Order>>{
      'New': store.newSales,
      'To do': store.toPack,
      if (!d.food) 'Waiting': store.waitingSales,
      'On the way': store.leavingSales,
      'Done': store.endedSales,
    };
    // Starts where there's something to do.
    final at = all.containsKey(store.salesTab)
        ? store.salesTab!
        : all.entries.where((e) => e.value.isNotEmpty).firstOrNull?.key ?? 'New';
    final list = all[at]!;
    return Pg(
      top: Column(children: [
        const TabBarTitle('Orders'),
        const Counters(always: false),
        HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 2, 20, 10), [
          for (final MapEntry(key: name, value: l) in all.entries)
            Pill(
              name == 'Done' || l.isEmpty ? name : '$name (${l.length})',
              on: name == at,
              onTap: () => setState(() => store.salesTab = name),
            ),
        ]),
      ]),
      body: Scroll(fresh: true, [
        if (list.isEmpty)
          Empty(
            title: switch (at) {
              'New' => 'No new orders',
              'To do' => d.food ? 'Nothing to cook' : 'Nothing to record',
              'Waiting' => 'Nobody is waiting',
              'On the way' => 'Nothing on the way',
              _ => 'Nothing finished yet',
            },
          ),
        for (final o in list) SaleRow(o),
        const SizedBox(height: 24),
      ]),
    );
  }
}

/// One order, from the shop's side.
class SalePage extends StatefulWidget {
  const SalePage(this.id, {super.key});
  final String id;
  @override
  State<SalePage> createState() => _SalePageState();
}

class _SalePageState extends PageState<SalePage> with Fields {
  bool _busy = false;
  int _days = 0;

  @override
  List<String> get fieldOrder => const ['code'];

  @override
  void initState() {
    super.initState();
    every(20000, () => mounted ? setState(() {}) : null);
    every(3000, () {
      final o = _o;
      if (o != null && o.checking && nav.top.name == 'sale') store.askScore(o).ignore();
    });
  }

  Order? get _o => store.saleBy(widget.id);

  Future<bool> _do(Future<void> Function() job, String done) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final before = store.desk?.points ?? 0;
    final ok = await nav.attempt(job);
    final more = (store.desk?.points ?? 0) - before;
    if (ok) nav.toast(more > 0 ? '$done${done.endsWith('.') ? '' : '.'} +${plural(more, 'point')}' : done);
    if (mounted) setState(() => _busy = false);
    return ok;
  }

  Future<void> _accept(Order o, {bool self = false}) async {
    Phone.hush();
    await _do(() => store.acceptSale(o, self: self), o.delivery && !self ? 'Accepted. We’re finding a biker.' : 'Accepted');
  }

  /// The seller takes it to the buyer, and gets the delivery fee.
  Widget _takeIt(Order o, VoidCallback? onTap) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: Btn('I’ll take it there${o.trip > 0 ? ', +${naira(o.trip)}' : ''}', style: BtnStyle.line, size: 16, onTap: _busy ? null : onTap),
      );

  void _record(Order o) {
    Phone.hush();
    nav.go('record', [o.id]);
  }

  Future<void> _wait(Order o) async {
    Phone.hush();
    final n = _days;
    if (await _do(() => store.haveItIn(o, n), 'We’ve asked ${o.name}') && mounted) setState(() => _days = 0);
  }

  @override
  Future<void> submit() async {
    final o = _o!, code = value('code').replaceAll(RegExp(r'\D'), '');
    if (!check({'code': code.length == 4 ? null : 'Enter the 4 digits'})) return;
    final before = store.desk?.points ?? 0;
    if (!await attempt(() => store.handOver(o, code))) return;
    final more = (store.desk?.points ?? 0) - before;
    nav.toast(more > 0 ? 'This order is done. +${plural(more, 'point')}' : 'This order is done');
  }

  Future<void> _message(Order o) {
    final here = nav.staying();
    return nav.attempt(() async {
      final id = await store.writeToBuyer(o);
      if (here()) nav.go('chat', [id]);
    });
  }

  void _stop(Order o, {bool untaken = false}) => nav.sheet(
        (_) => WhySheet(
          title: untaken ? 'Why didn’t ${o.name} take it?' : 'Why can’t you send it?',
          text: '${o.name} gets their money back and sees your reason.',
          reasons: [
            if (untaken) ...[
              'It’s the wrong item',
              'It’s damaged',
              'They changed their mind',
              if (o.self) 'Nobody answered' else if (!o.large) 'They never came for it' else 'We couldn’t agree on delivery',
            ] else ...[
              'It’s sold out',
              o.food ? 'We can’t make it now' : 'It’s damaged',
              'The shop is closed',
            ],
          ],
          button: 'Cancel the order',
          onPick: (why) => _do(() => untaken ? store.notTaken(o, why) : store.cancelSale(o, why), 'Order cancelled'),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final o = _o;
    if (o == null) return const Fetching('Order');
    final (names, at) = store.saleSteps(o);
    return Pg(
      top: Bar(o.id, right: [Ib('msg', 'Message ${o.name}', onTap: () => _message(o))]),
      body: Scroll(fresh: true, [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: heading(_title(o), 29, ls: -.9, lh: 1.15),
        ),
        if (o.cancelled)
          Padding(padding: formPad, child: tx(o.why, 16, 400, C.soft))
        else if (!o.returning)
          Steps(names, at, bold: true, pad: const EdgeInsets.fromLTRB(20, 10, 20, 8)),
        if (o.test) _tip('ask', 'This is a test order from the Malete team.'),
        if (o.problem.isNotEmpty && o.stage == 0 && o.open) _tip('ask', '${o.problem} Record it again.', warn: true),
        if (o.note.isNotEmpty && o.open) _tip('msg', '“${o.note}”'),
        const SizedBox(height: 10),
        ..._act(o),
        const Hd('What they bought'),
        for (final l in o.lines)
          Padding(
            padding: formPad,
            child: ItemLine(
              l.photo,
              l.name,
              [l.label, if (l.quantity > 1) '${l.quantity} of them'].where((s) => s.isNotEmpty).join(', '),
              l.gets * l.quantity,
              w: 62,
              h: 66,
              round: o.food,
            ),
          ),
        Container(
          margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          padding: const EdgeInsets.only(top: 14),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: context.skin.line))),
          child: Row(children: [
            Expanded(child: tx(o.self && o.trip > 0 ? 'You get, with delivery' : 'You get', 17, 650)),
            tx(naira(o.earns), 20, 750),
          ]),
        ),
        Hd(switch (o.way) { Way.delivery => 'Going to', Way.pickup => 'They’ll collect it', Way.seller => 'Buyer' }),
        Padding(
          padding: formPad,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tx(o.name, 17, 650),
            if (o.place.isNotEmpty && o.way != Way.pickup) tx(o.place, 16, 400, C.soft),
            small('Ordered ${store.when(o.at)}'),
          ]),
        ),
        if (o.open && o.stage < 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Lk(o.food ? 'I can’t make it' : 'I can’t send it', color: C.red, onTap: () => _stop(o)),
            ),
          ),
        const SizedBox(height: 28),
      ]),
    );
  }

  Widget _tip(String icon, String s, {bool warn = false}) => Tip(
        icon: icon,
        margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Text(s, style: warn ? tipStyle.copyWith(color: C.red, fontWeight: const FontWeight(600)) : tipStyle),
      );

  String _title(Order o) {
    if (o.cancelled) return 'This order was cancelled';
    if (o.done) return o.way == Way.pickup ? '${o.name} collected it' : '${o.name} has it';
    if (o.returning) return 'It’s coming back to you';
    if (o.stage == 0) {
      if (!o.food && o.video.isNotEmpty) return 'Ready to accept';
      if (o.accepted != null) return o.food ? 'Cook it' : 'Record it';
      return o.waitDay == null ? 'New order from ${o.name}' : 'You’ll have it ${store.dayOf(o.waitDay!)}';
    }
    if (o.self) return o.stage > 1 ? 'On your way to ${o.name}' : o.food ? 'Cook it, then take it to ${o.name}' : 'Take it to ${o.name}';
    final b = o.biker?.first;
    if (o.stage == 1) return b == null ? 'Finding a biker' : '$b is coming for it';
    return switch (o.way) {
      Way.delivery => '${b ?? 'The biker'} is taking it to ${o.name}',
      Way.pickup => 'Waiting for ${o.name}',
      Way.seller => 'Agree on delivery with ${o.name}',
    };
  }

  /// Recording it, and then how well that matches the listing and accepting it.
  List<Widget> _recorded(Order o) {
    Widget pad(Widget w, double top) => Padding(padding: EdgeInsets.fromLTRB(20, top, 20, 0), child: w);
    if (o.video.isEmpty) return [pad(Btn('Record it', icon: 'cam', onTap: () => _record(o)), 14)];
    return [
      if (o.checking)
        pad(Row(spacing: 13, children: [const Spinner(), Expanded(child: tx('Checking the video', 16, 600))]), 16)
      else if (o.score != null)
        pad(MatchLine(o.score, o.noticed), 16),
      pad(
        Two([
          Btn('Record again', style: BtnStyle.soft, size: 16, onTap: () => _record(o)),
          Btn('Accept', busy: _busy, onTap: o.checking ? null : () => _accept(o)),
        ]),
        16,
      ),
      if (o.delivery) _takeIt(o, o.checking ? null : () => _accept(o, self: true)),
    ];
  }

  /// What the seller can do about it now.
  List<Widget> _act(Order o) {
    Widget pad(Widget w, [double top = 0]) => Padding(padding: EdgeInsets.fromLTRB(20, top, 20, 0), child: w);
    Widget note(String s, {Color c = C.mute}) => pad(tx(s, 15.5, c == C.mute ? 400 : 600, c, 0, 1.45), 10);
    if (o.done) return [_paid(o)];
    if (!o.open) return const [];
    if (o.stage == 0 && o.accepted == null) {
      final by = o.answerBy, left = by?.difference(store.now()), most = store.desk?.most ?? 7;
      return [
        if (o.waitDay != null)
          note(o.waitOk ? '${o.name} is happy to wait.' : '${o.name} hasn’t answered yet.')
        else if (left != null)
          note(
            '${o.food ? 'Accept it' : o.video.isEmpty ? 'Record it' : 'Accept it'} ${left.inMinutes > 60 ? 'before ${byText(by!)}' : 'within ${timeLeft(left)}'}, or the order is cancelled.',
            c: left.inMinutes < 15 ? C.red : C.amber,
          ),
        if (o.food) ...[
          pad(Btn('Accept and cook', busy: _busy, onTap: () => _accept(o)), 14),
          if (o.delivery) _takeIt(o, () => _accept(o, self: true)),
        ] else
          ..._recorded(o),
        if (!o.food && o.video.isEmpty) ...[
          pad(tx(o.waitDay == null ? 'Or how many days do you need?' : 'How many more days do you need?', 17, 650), 24),
          // Always one row. A tap between two of them counts too, so they're easy to hit on a small phone.
          Padding(
            padding: EdgeInsets.fromLTRB(_edge(context), 10, _edge(context), 0),
            child: Row(children: [
              for (var n = 1; n <= most; n++)
                Expanded(
                  child: Tap(
                    onTap: () => setState(() => _days = _days == n ? 0 : n),
                    label: plural(n, 'day'),
                    selected: _days == n,
                    child: Container(
                      height: 52,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _days == n ? context.skin.pick : context.skin.panel,
                        borderRadius: rounded(13),
                      ),
                      child: Text('$n', style: ts(20, w: 700, c: _days == n ? context.skin.onPick : C.ink)),
                    ),
                  ),
                ),
            ]),
          ),
          if (_days > 0) ...[
            note(_dayName(_days)),
            pad(
              Btn(
                'Tell ${o.name}: ${plural(_days, 'day')}',
                style: BtnStyle.soft,
                busy: _busy,
                onTap: () => _wait(o),
              ),
              12,
            ),
          ],
        ],
      ];
    }
    if (o.stage == 0 && !o.food) {
      return [
        if (o.recordBy != null)
          note('${o.video.isEmpty ? 'Record it' : 'Accept it'} before ${store.when(o.recordBy!)}, or the order is cancelled.'),
        ..._recorded(o),
      ];
    }
    if (o.stage == 0) {
      return [
        pad(Btn('It’s ready', busy: _busy, onTap: () => _do(() => store.foodReady(o), 'We’ve told ${o.name}')), 6),
      ];
    }
    final b = o.biker;
    return [
      if (b != null && o.delivery && !o.self) ...[
        Box(
          margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Row(spacing: 13, children: [
            Face(b.face, b.name, size: 62),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tx(b.name, 17, 650, null, 0, 1.3),
                small([b.vehicle, b.plate].where((x) => x.isNotEmpty).join(', ')),
              ]),
            ),
            Pill('Call', lead: const Ic('call', size: 19), toggles: false, onTap: () => nav.call(b.phone)),
          ]),
        ),
        if (o.stage == 1) note('Check their photo before you give it to them.'),
      ],
      if (o.stage == 1 && b == null && !o.self) ...[
        note('${o.food ? 'Start cooking. ' : ''}We’ll tell you who’s coming for it.'),
        const SizedBox(height: 4),
        _takeIt(o, () => _do(() => store.takeItThere(o), 'It’s yours to deliver')),
      ],
      if (o.returning)
        pad(Btn('I have it back', busy: _busy, onTap: () => _do(() => store.gotBack(o), 'This order is closed')), 14),
      if (o.large && o.stage == 2 || o.self) ...[
        if (o.phone.isNotEmpty)
          pad(
            Two([
              Btn('Message', icon: 'msg', style: BtnStyle.soft, onTap: () => _message(o)),
              Btn('Call', icon: 'call', style: BtnStyle.soft, onTap: () => nav.call(o.phone)),
            ]),
          ),
      ],
      if (o.self && o.stage == 1) ...[
        pad(Btn('I’m on my way', busy: _busy, onTap: () => _do(() => store.setOff(o), 'We’ve told ${o.name}')), 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Lk('Send a biker instead', pad: 20, onTap: () => _do(() => store.callBiker(o), 'We’re finding a biker')),
        ),
      ],
      if (o.stage == 2 && (!o.delivery || o.self)) ...[
        pad(field('code', '${o.name}’s 4-digit code', kind: FieldKind.digits, max: 4), 18),
        pad(Btn('Hand it over', busy: busy, onTap: submit)),
        Align(
          alignment: Alignment.centerLeft,
          child: Lk('They didn’t take it', color: C.red, pad: 20, onTap: () => _stop(o, untaken: true)),
        ),
      ],
    ];
  }

  double _edge(BuildContext context) => MediaQuery.sizeOf(context).width < 344 ? 6 : 17.5;

  String _dayName(int n) {
    final d = midnight(store.now()).add(Duration(days: n, hours: 2));
    const names = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return n == 1 ? 'Tomorrow, ${names[d.weekday - 1]}' : '${names[d.weekday - 1]}, ${dayMonth(d)}';
  }

  Widget _paid(Order o) => _tip(
        o.report.isNotEmpty ? 'ask' : 'cash',
        o.test
            ? 'This was a test.'
            : o.report.isNotEmpty
                ? '${o.name} reported a problem: ${o.report} We’ll call you.'
                : o.settled
                    ? 'We sent you ${naira(o.earns)}.'
                    : o.dueAt?.isAfter(store.now()) ?? false
                        ? 'We send you ${naira(o.earns)} after ${store.when(o.dueAt!)}.'
                        : 'We’re sending you ${naira(o.earns)}.',
      );
}

/// Asks for one reason.
class WhySheet extends StatefulWidget {
  const WhySheet({
    super.key,
    required this.title,
    required this.reasons,
    required this.button,
    required this.onPick,
    this.text = '',
  });
  final String title, text, button;
  final List<String> reasons;
  final ValueChanged<String> onPick;
  @override
  State<WhySheet> createState() => _WhySheetState();
}

class _WhySheetState extends PageState<WhySheet> {
  String? _why;

  @override
  Widget build(BuildContext context) => SheetBody(
        title: widget.title,
        foot: [
          Btn('Go back', style: BtnStyle.soft, onTap: nav.close),
          Btn(widget.button, style: BtnStyle.danger, size: 16, onTap: _why == null ? null : () {
            nav.close();
            widget.onPick(_why!);
          }),
        ],
        children: [
          if (widget.text.isNotEmpty)
            Padding(padding: const EdgeInsets.only(bottom: 6), child: tx(widget.text, 16, 400, C.soft)),
          for (final w in widget.reasons)
            CheckRow(w, on: _why == w, round: true, onTap: () => setState(() => _why = w)),
          const SizedBox(height: 8),
        ],
      );
}

/// The shop itself, and the seller's own settings.
class DeskPage extends StatelessWidget {
  const DeskPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, d = store.desk;
    if (d == null) return const Fetching('My shop', tab: true);
    final live = d.items.where((i) => i.s('status') == 'live').length;
    return Pg(
      top: Column(children: [TabBarTitle(d.food ? 'My kitchen' : 'My shop'), const Counters()]),
      body: Scroll([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Row(spacing: 15, children: [
            Face(d.shop.s('photo'), d.name, size: 74),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                heading(d.name, 23, ls: -.7, lh: 1.15),
                small('${d.shop.s('area')}, ${plural(live, d.food ? 'dish' : 'item', d.food ? 'dishes' : 'items')} on sale'),
              ]),
            ),
          ]),
        ),
        const Spot('manage', child: ManageBusiness()),
        const SizedBox(height: 14),
        Group([
          Toggle(
            'Take orders',
            store.openText,
            icon: 'door',
            on: d.taking,
            onTap: () => _setOpen(nav, !d.taking),
          ),
          RowLink(d.food ? 'Share my kitchen' : 'Share my shop', icon: 'share', onTap: () => nav.go('card')),
          RowLink('Working days and hours', icon: 'clock', sub: _hours(d), onTap: () => nav.go('hours')),
          if (d.json.has('points'))
            RowLink('Points', icon: 'star', sub: '${plural(d.points, 'point')}${d.pointsLocked ? ', saved for launch day' : ''}', onTap: () => nav.go('points')),
          RowLink('Notifications', icon: 'bell', onTap: () => nav.go('alerts')),
        ]),
        Group([
          RowLink('Go shopping', icon: 'bag', onTap: () => nav.cross(Side.market)),
          if (store.behind) RowLink('New update available', icon: 'phone', count: 1, onTap: () => getUpdate(context)),
          RowLink('Settings', icon: 'gear', onTap: () => nav.go('settings')),
          RowLink('Get help', icon: 'ask', count: store.unreadHelp, onTap: nav.askUs),
          RowLink('Log out', icon: 'out', arrow: false, onTap: nav.logOut),
        ]),
        const SizedBox(height: 10),
      ]),
    );
  }
}
