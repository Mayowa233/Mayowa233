import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../actions.dart';
import '../data/models.dart';
import '../logic/chats.dart';
import '../logic/desk.dart';
import '../logic/phone.dart';
import '../logic/server.dart';
import '../logic/store.dart';
import '../logic/text.dart';
import '../logic/version.dart';
import '../nav.dart';
import '../theme.dart';
import '../tour.dart' show Spot;
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/fetching.dart';
import '../widgets/doors.dart';
import '../widgets/fields.dart';
import '../widgets/icons.dart';
import '../widgets/match.dart';
import '../widgets/video.dart';
import 'version.dart' show getUpdate;
import 'buying.dart' show Steps;
import 'desk.dart' show WhySheet;
import 'orders.dart' show Face;

/// The biker's first page: what they're carrying, and what they can take.
class RidesPage extends StatelessWidget {
  const RidesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, r = store.ride;
    if (r == null) return const Fetching('Deliveries', tab: true);
    if (r.status != 'approved') return _Hold(r);
    final done = store.doneToday.length;
    return Pg(
      top: TabBarTitle(
        'Deliveries',
        right: Ib('bell', 'Notifications', badge: store.unreadBells, onTap: () => nav.go('notes')),
      ),
      body: Scroll(fresh: true, [
        Spot('duty', child: _OnDuty(r)),
        if (r.mine.isNotEmpty) Hd(r.mine.length == 1 ? 'You have this one' : 'You have these', top: 24),
        for (final j in r.mine) _Mine(j, key: ValueKey(j.id)),
        if (r.duty) ...[
          Hd(r.free.isEmpty ? 'Waiting for deliveries' : 'Ready for pickup', top: 24),
          if (r.free.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: tx('Nothing nearby yet.', 16, 400, C.mute),
            ),
          for (final j in r.free) FreeJob(j, alone: r.free.length == 1, key: ValueKey(j.id)),
        ],
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Tap(
            onTap: () => nav.tab('earned'),
            child: Box(
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    tx('Today', 15.5, 400, C.soft),
                    tx(naira(store.earnedToday), 26, 750, null, -.8, 1.2),
                  ]),
                ),
                tx(plural(done, 'delivery', 'deliveries'), 16, 600, C.soft),
                const SizedBox(width: 8),
                const Ic('right', size: 20, color: C.mute),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}

/// The big switch.
class _OnDuty extends StatefulWidget {
  const _OnDuty(this.r);
  final Ride r;
  @override
  State<_OnDuty> createState() => _OnDutyState();
}

class _OnDutyState extends PageState<_OnDuty> {
  bool _busy = false;

  Future<void> _turn(bool on) async {
    setState(() => _busy = true);
    final here = nav.staying();
    if (await nav.attempt(() => store.goOnDuty(on)) && on) {
      final ok = await Phone.askAlerts();
      if (!ok && here()) nav.go('alerts');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.r.duty;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 6, 20, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: on ? C.door : C.panel, borderRadius: rounded(24)),
      child: Column(children: [
        SizedBox(
          height: 126,
          child: Stack(children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SizedBox(height: 26, child: ColoredBox(color: on ? const Color(0xFF5E181E) : C.road)),
            ),
            Positioned(left: 0, right: 0, bottom: 8, child: Center(child: Rider(moving: on && !calm(context)))),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
              on ? 'You’re working' : 'You’re off work',
              textAlign: TextAlign.center,
              style: ts(24, w: 750, ls: -.7, c: on ? C.on : C.ink, lh: 1.2),
            ),
            const SizedBox(height: 14),
            Btn(
              on ? 'Stop working' : 'Start working',
              style: on ? BtnStyle.white : BtnStyle.main,
              busy: _busy,
              onTap: () => _turn(!on),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// From where to where, as two dots on a line.
class Way2 extends StatelessWidget {
  const Way2(this.from, this.to, {super.key, this.fromNote = '', this.toNote = ''});
  final String from, to, fromNote, toNote;

  @override
  Widget build(BuildContext context) {
    Widget dot(Color c) => SizedBox.square(
          dimension: 12,
          child: DecoratedBox(decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        );
    Widget place(String a, String b) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          tx(a, 16.5, 650, null, 0, 1.3),
          if (b.isNotEmpty) small(b),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
        Padding(padding: const EdgeInsets.only(top: 5), child: dot(F.orange)),
        Expanded(child: place(from, fromNote)),
      ]),
      Padding(
        padding: const EdgeInsets.only(left: 5),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(width: 2, height: 13, child: ColoredBox(color: context.skin.outline)),
        ),
      ),
      Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
        Padding(padding: const EdgeInsets.only(top: 5), child: dot(C.main)),
        Expanded(child: place(to, toNote)),
      ]),
    ]);
  }
}

/// Plays a private recording for whoever is logged in.
VideoPlayerController playPrivate(Store store, String url) => VideoPlayerController.networkUrl(
      Uri.parse('${store.api.at}$url'),
      httpHeaders: {'Cookie': 'malete=${store.api.pass}'},
    );

/// A delivery nobody has taken yet, with the shop's video of it and how well that matches the listing.
class FreeJob extends StatefulWidget {
  const FreeJob(this.j, {super.key, this.alone = false});
  final Job j;

  /// The only one, so its video plays straight away.
  final bool alone;
  @override
  State<FreeJob> createState() => _FreeJobState();
}

class _FreeJobState extends PageState<FreeJob> {
  bool _busy = false;
  late bool _watch = widget.alone;

  Future<void> _take() async {
    Phone.hush();
    setState(() => _busy = true);
    final here = nav.staying(), ok = await nav.attempt(() => store.takeJob(widget.j));
    if (ok && here()) nav.go('job', [widget.j.id]);
    if (!ok) store.pull().ignore();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.j;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: rounded(20),
        border: Border.all(color: C.main, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
          Expanded(child: Way2(j.shop, j.place, fromNote: j.area)),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (j.pay > 0) tx(naira(j.pay), 22, 750, null, -.6, 1.2),
            small(j.food ? 'Food' : plural(j.count, 'item')),
            if (j.test) small('Test'),
          ]),
        ]),
        for (final l in j.lines)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(spacing: 12, children: [
              Thumb(l.photo, w: 48, h: 52, round: j.food),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(l.name, 16, 600, null, 0, 1.3),
                  if (l.label.isNotEmpty) small(l.label),
                ]),
              ),
              if (l.quantity > 1) small('${l.quantity} of them'),
            ]),
          ),
        if (j.video.isNotEmpty) ...[
          const SizedBox(height: 14),
          if (_watch)
            Center(child: Clip2(key: ValueKey(j.video), height: 280, () => playPrivate(store, j.video)))
          else
            Btn('Watch the video', icon: 'play', style: BtnStyle.soft, height: 50, size: 16, onTap: () => setState(() => _watch = true)),
        ],
        if (j.score != null) Padding(padding: const EdgeInsets.only(top: 14), child: MatchLine(j.score, j.noticed)),
        const SizedBox(height: 14),
        Btn('Accept', busy: _busy, onTap: _take),
      ]),
    );
  }
}

/// A delivery they're on.
class _Mine extends StatelessWidget {
  const _Mine(this.j, {super.key});
  final Job j;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Tap(
          onTap: () => context.nav.go('job', [j.id]),
          child: Box(
            color: context.skin.chosen,
            child: Row(spacing: 13, children: [
              Thumb(j.photo, w: 60, h: 64, round: j.food),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(
                    j.back.isNotEmpty
                        ? 'Take it back to ${j.shop}'
                        : j.stage == 1
                            ? 'Collect from ${j.shop}'
                            : 'Take it to ${j.buyer}',
                    17,
                    650,
                    null,
                    -.2,
                    1.25,
                  ),
                  small(j.stage == 1 || j.back.isNotEmpty ? j.area : j.place),
                ]),
              ),
              const Ic('right', size: 20, color: C.mute),
            ]),
          ),
        ),
      );
}

/// Not checked yet, or not allowed to work now.
class _Hold extends StatelessWidget {
  const _Hold(this.r);
  final Ride r;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, note = r.biker.s('note');
    final (title, text) = switch (r.status) {
      'waiting' => ('We’re checking your application', 'We’ll email you when we’re done.'),
      'fix' => ('Please fix your application', note),
      'paused' => ('Your biker account is paused', note),
      'declined' => ('We can’t take you on', note),
      _ => ('Start delivering', 'Tell us about you and your bike.'),
    };
    return Pg(
      top: const TabBarTitle('Deliveries'),
      body: Scroll(fresh: true, [
        const SizedBox(height: 20),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          height: 140,
          decoration: BoxDecoration(color: C.dusk, borderRadius: rounded(24)),
          alignment: Alignment.bottomCenter,
          padding: const EdgeInsets.only(bottom: 14),
          child: const Rider(moving: false),
        ),
        Intro(title, text: text.isEmpty ? null : rich([text])),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
            if (r.status == 'fix' || r.status.isEmpty)
              Btn(r.status == 'fix' ? 'Fix it' : 'Apply', onTap: () => nav.openSite('/drive/apply', title: 'Apply to deliver')),
            if ((r.money?.earned ?? 0) > 0) Btn('Your earnings', onTap: () => nav.tab('earned')),
            if (r.status != 'waiting')
              Btn('Get help', style: BtnStyle.soft, onTap: () => nav.askUs('Biker account')),
          ]),
        ),
      ]),
    );
  }
}

/// One delivery, from accepting it to handing it over. It shows the next thing to do.
class JobPage extends StatefulWidget {
  const JobPage(this.id, {super.key});
  final String id;
  @override
  State<JobPage> createState() => _JobPageState();
}

class _JobPageState extends PageState<JobPage> with Fields {
  bool _busy = false;

  @override
  List<String> get fieldOrder => const ['code'];

  Future<bool> _do(Future<void> Function() job, [String? done]) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final ok = await nav.attempt(job, done: done);
    if (mounted) setState(() => _busy = false);
    return ok;
  }

  @override
  Future<void> submit() async {
    final j = store.jobBy(widget.id)!, code = value('code').replaceAll(RegExp(r'\D'), '');
    if (!check({'code': code.length == 4 ? null : 'Enter the 4 digits'})) return;
    final here = nav.staying();
    if (!await attempt(() => store.handToBuyer(j, code))) return;
    if (here()) nav.tab('rides', done: true);
    nav.toast(j.pay > 0 ? 'Delivered. You earned ${naira(j.pay)}.' : 'Delivered. Well done.');
  }

  @override
  Widget build(BuildContext context) {
    final j = store.ride?.mine.where((x) => x.id == widget.id).firstOrNull;
    if (j == null) {
      return Pg(
        top: Bar(widget.id),
        body: Scroll([
          Empty(
            title: 'This delivery has moved on',
            buttons: [Btn('See your deliveries', onTap: () => nav.tab('rides', done: true))],
          ),
        ]),
      );
    }
    final back = j.back.isNotEmpty, collecting = j.stage == 1;
    return Pg(
      top: Bar(j.id),
      body: Scroll([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
          child: heading(
            back
                ? 'Take it back to ${j.shop}'
                : collecting
                    ? (j.here ? 'Check it' : 'Go to ${j.shop}')
                    : (j.here ? 'Hand it over' : 'Take it to ${j.buyer}'),
            29,
            ls: -.9,
            lh: 1.15,
          ),
        ),
        if (!back)
          Steps(
            const ['To the shop', 'Check it', 'To the buyer', 'Done'],
            collecting ? (j.here ? 1 : 0) : 2,
            bold: true,
            pad: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          ),
        if (j.test) _tip('ask', 'This is a test order from the Malete team.'),
        ...back ? _return(j) : collecting ? (j.here ? _compare(j) : _toShop(j)) : _toBuyer(j),
        const Hd('Package'),
        for (final l in j.lines)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(spacing: 13, children: [
              Thumb(l.photo, w: 70, h: 76, round: j.food),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(l.name, 16.5, 600, null, 0, 1.3),
                  if (l.label.isNotEmpty) small(l.label),
                ]),
              ),
              if (l.quantity > 1) tx('${l.quantity} of them', 15.5, 650),
            ]),
          ),
        if (j.pay > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Row(children: [
              Expanded(child: tx('You earn', 17, 650)),
              tx(naira(j.pay), 20, 750),
            ]),
          ),
        if (collecting)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Lk('I can’t do this one', color: C.red, onTap: () async {
                final here = nav.staying();
                if (await _do(() => store.dropJob(j), 'Given to another biker') && here()) nav.tab('rides', done: true);
              }),
            ),
          ),
        const SizedBox(height: 28),
      ]),
    );
  }

  Widget _tip(String icon, String s) => Tip(
        icon: icon,
        margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: Text(s, style: tipStyle),
      );

  /// A place to go to, with a map and a phone number.
  Widget _place(String name, String where, String phone, {String note = ''}) => Box(
        margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          tx(name, 18, 700, null, -.3, 1.3),
          tx(where, 16.5, 400, C.soft),
          if (note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: tx('“$note”', 16, 500, C.link)),
          const SizedBox(height: 14),
          Two([
            Btn('Map', icon: 'pin', style: BtnStyle.white, height: 50, size: 16, onTap: () => Phone.map('$where, Malete, Kwara')),
            Btn('Call', icon: 'call', style: BtnStyle.white, height: 50, size: 16, onTap: () => nav.call(phone)),
          ]),
        ]),
      );

  Widget _big(String s, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Btn(s, busy: _busy, onTap: onTap),
      );

  List<Widget> _toShop(Job j) => [
        _place(j.shop, j.area, j.shopPhone),
        _big('I’m at the shop', () => _do(() => store.atShop(j))),
      ];

  List<Widget> _compare(Job j) => [
        if (j.food)
          _tip('pot', 'Check that the food is packed and closed.')
        else ...[
          if (j.video.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: tx('Watch the video. Is this the same item?', 17, 400, C.soft),
            ),
            const SizedBox(height: 12),
            Center(child: Clip2(key: ValueKey(j.video), () => playPrivate(store, j.video))),
          ],
          if (j.score != null)
            Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 0), child: MatchLine(j.score, j.noticed)),
        ],
        _big(j.food ? 'I have it' : 'It’s the same, I have it', () => _do(() => store.collect(j), 'Now take it to ${j.buyer}')),
        if (!j.food)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Two([
              Btn('It’s different', style: BtnStyle.soft, height: 50, size: 16, onTap: () => _leaveIt(j, big: false)),
              Btn('It’s too big', style: BtnStyle.soft, height: 50, size: 16, onTap: () => _leaveIt(j, big: true)),
            ]),
          ),
      ];

  void _leaveIt(Job j, {required bool big}) => nav.sheet((_) => SheetBody(
        title: big ? 'Too big for your bike?' : 'Is it the wrong item?',
        foot: [
          Btn('Go back', style: BtnStyle.soft, onTap: nav.close),
          Btn('Yes, leave it', size: 16, onTap: () async {
            nav.close();
            final here = nav.staying();
            if (await _do(() => big ? store.tooBig(j) : store.notTheSame(j), 'Thank you. Leave it at the shop.') && here()) {
              nav.tab('rides', done: true);
            }
          }),
        ],
        children: [
          tx('Leave it at the shop. We’ll tell ${j.shop}.', 16.5, 400, C.soft, 0, 1.45),
          const SizedBox(height: 14),
        ],
      ));

  List<Widget> _toBuyer(Job j) => [
        _place(j.buyer, j.place, j.buyerPhone, note: j.note),
        if (!j.here)
          _big('I’m at the door', () => _do(() => store.atDoor(j)))
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              tx(
                j.food ? 'Give ${j.buyer} the food, then ask for the code.' : 'Let ${j.buyer} check it, then ask for the code.',
                16.5,
                400,
                C.soft,
                0,
                1.45,
              ),
              const SizedBox(height: 14),
              field('code', '${j.buyer}’s 4-digit code', kind: FieldKind.digits, max: 4),
              Btn('Delivered', busy: busy, onTap: submit),
              const SizedBox(height: 10),
              Btn('They don’t want it', style: BtnStyle.soft, onTap: () => _refused(j)),
            ]),
          ),
        ],
        if (j.problem.isNotEmpty) _tip('clock', 'We’re looking into it, and we’ll call you.'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Lk('I can’t deliver this', color: C.red, onTap: () => nav.sheet((_) => ProblemSheet(j))),
          ),
        ),
      ];

  void _refused(Job j) => nav.sheet((_) => WhySheet(
        title: 'Why don’t they want it?',
        reasons: const ['It’s the wrong item', 'It’s damaged', 'They changed their mind'],
        button: 'Take it back',
        onPick: (why) => _do(() => store.bringBack(j, why)),
      ));

  List<Widget> _return(Job j) => [
        _place(j.shop, j.area, j.shopPhone),
        _tip('clock', 'This closes when ${j.shop} says they have it.'),
      ];
}

/// Something went wrong on the way.
class ProblemSheet extends StatefulWidget {
  const ProblemSheet(this.j, {super.key});
  final Job j;
  @override
  State<ProblemSheet> createState() => _ProblemSheetState();
}

class _ProblemSheetState extends PageState<ProblemSheet> with Fields {
  @override
  List<String> get fieldOrder => const ['what'];

  @override
  Future<void> submit() async {
    final t = value('what');
    if (!check({'what': t.length > 4 ? null : 'Tell us what happened'})) return;
    if (await attempt(() => store.jobProblem(widget.j, t))) {
      nav.close();
      nav.toast('We’ll call you');
    }
  }

  @override
  Widget build(BuildContext context) => SheetBody(
        title: 'What happened?',
        foot: [Btn('Send', busy: busy, onTap: submit)],
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in const ['Nobody answers', 'I can’t find the place', 'My bike broke down', 'It was damaged'])
              Pill(s, toggles: false, onTap: () => setState(() => text('what').text = s)),
          ]),
          const SizedBox(height: 14),
          field('what', 'Tell us more', max: 300),
        ],
      );
}

/// What they earned, and asking for it.
class EarnedPage extends StatefulWidget {
  const EarnedPage({super.key});
  @override
  State<EarnedPage> createState() => _EarnedPageState();
}

class _EarnedPageState extends PageState<EarnedPage> {
  bool _busy = false, _all = false;

  Future<void> _do(Future<void> Function() job, [String? done]) async {
    if (_busy) return;
    setState(() => _busy = true);
    await nav.attempt(job, done: done);
    if (mounted) setState(() => _busy = false);
  }

  /// The money that matters most right now, and the button.
  Widget _purse(Earnings m, bool bank) {
    final (name, sum) = m.asked > 0 ? ('Your payout', m.asked) : m.ready > 0 ? ('Ready', m.ready) : ('Coming', m.coming);
    final button = m.asked > 0
        ? const Btn('Requested', onTap: null)
        : m.ready > 0 && !bank
        ? Btn('Add your bank account', style: BtnStyle.white, onTap: () => nav.openSite('/drive/me', title: 'My details'))
        : m.ready > 0
        ? Btn('Request payout', style: BtnStyle.white, busy: _busy, onTap: () => _do(store.askPayout, 'You asked for ${naira(m.ready)}'))
        : Btn(m.opens, onTap: null);
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 6, 20, 0),
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      decoration: BoxDecoration(color: C.door, borderRadius: rounded(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(name, style: ts(16, w: 500, c: C.on)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(naira(sum), style: ts(44, w: 750, c: C.on, ls: -1.6, lh: 1.15)),
        ),
        const SizedBox(height: 16),
        button,
        if (m.asked > 0 && m.ready > 0)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('${naira(m.ready)} more is ready', style: ts(15, c: C.on)),
          ),
      ]),
    );
  }

  Widget _part(String name, int n) => Expanded(
    child: Box(
      pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      radius: 16,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FittedBox(fit: BoxFit.scaleDown, child: small(name)),
        FittedBox(fit: BoxFit.scaleDown, child: tx(naira(n), 18, 700, null, -.5, 1.3)),
      ]),
    ),
  );

  Widget _row(String title, String under, Widget right) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 20),
    padding: const EdgeInsets.symmetric(vertical: 13),
    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.skin.line))),
    child: Row(spacing: 12, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [tx(title, 16, 600, null, 0, 1.3), small(under)]),
      ),
      right,
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final r = store.ride, m = r?.money;
    if (r == null) return const Fetching('Earnings', tab: true);
    final list = m?.payouts ?? const <Payout>[], last = list.firstOrNull;
    return Pg(
      top: const TabBarTitle('Earnings'),
      body: Scroll(fresh: true, [
        if (m != null) ...[
          _purse(m, r.biker.maybe('bank') != null),
          if (last?.status == 'back')
            Tip(
              icon: 'bank',
              margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tx('We couldn’t send ${naira(last!.sum)}', 16, 650),
                if (last.note.isNotEmpty) Text(last.note, style: tipStyle),
              ]),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(spacing: 8, children: [_part('Today', m.today), _part('This week', m.week), _part('This month', m.month)]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
            child: tx(m.every == null ? 'How often do you want your pay?' : 'Get paid', 16, 600),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(spacing: 8, children: [
              for (final e in PayEvery.values)
                Flexible(
                  child: Pill(e.label, on: m.every == e, onTap: () {
                    if (m.every != e) _do(() => store.payEvery(e));
                  }),
                ),
            ]),
          ),
          if (list.isNotEmpty) const Hd('Payouts', top: 26),
          for (final p in _all ? list : list.take(3))
            _row(
              naira(p.sum),
              '${plural(p.count, 'delivery', 'deliveries')}, ${store.when(p.at)}',
              small(p.state, c: switch (p.status) { 'sent' => C.green, 'back' => C.danger, _ => C.mute }),
            ),
          if (list.length > 3 && !_all)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Align(alignment: Alignment.centerLeft, child: Lk('See all ${list.length}', onTap: () => setState(() => _all = true))),
            ),
        ],
        const Hd('Your deliveries', top: 26),
        if (r.past.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: tx('Nothing yet. Deliveries you finish show here.', 16, 400, C.mute),
          ),
        for (final p in r.past)
          _row(
            '${p.shop} to ${p.place}',
            '${cap(store.when(p.at))}${p.test ? ', test' : p.back ? ', taken back' : ''}',
            p.pay == 0 || p.test
                ? const SizedBox()
                : Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    tx(naira(p.pay), 16.5, 700),
                    small(p.state, c: p.paid ? C.green : C.mute),
                  ]),
          ),
        const SizedBox(height: 24),
      ]),
    );
  }
}

class RiderPage extends StatelessWidget {
  const RiderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, r = store.ride;
    if (r == null) return const Fetching('Account', tab: true);
    final b = r.biker, bank = b.maybe('bank'), name = store.who?.name ?? '';
    void details() => nav.openSite('/drive/me', title: 'My details');
    return Pg(
      top: const TabBarTitle('Account'),
      body: Scroll([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Row(spacing: 15, children: [
            Face(b.s('face'), name, size: 74),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                heading(name, 23, ls: -.7, lh: 1.15),
                small([b.s('vehicle'), b.s('plate')].where((x) => x.isNotEmpty).join(', ')),
              ]),
            ),
          ]),
        ),
        Group([
          if (store.behind) RowLink('Update the app', icon: 'phone', count: 1, onTap: () => getUpdate(context)),
          RowLink('My details', icon: 'me', onTap: details),
          Spot('bank', child: RowLink(
            'Bank account',
            icon: 'bank',
            sub: bank == null ? 'Add it so we can pay you' : '${bank.s('bank')}, ${bank.s('number')}',
            onTap: details,
          )),
          RowLink('Notifications', icon: 'bell', onTap: () => nav.go('alerts')),
        ]),
        Group([
          RowLink('Go shopping', icon: 'bag', onTap: () => nav.cross(Side.market)),
          RowLink('Settings', icon: 'gear', onTap: () => nav.go('settings')),
          RowLink('Get help', icon: 'ask', count: store.unreadHelp, onTap: nav.askUs),
          RowLink('Log out', icon: 'out', arrow: false, onTap: nav.logOut),
        ]),
        const SizedBox(height: 10),
      ]),
    );
  }
}
