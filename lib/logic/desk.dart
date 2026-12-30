import 'dart:typed_data';

import '../data/models.dart';
import '../data/times.dart';
import 'api.dart' show J;
import 'server.dart';
import 'picks.dart';
import 'store.dart';
import 'text.dart';

/// Running a shop.
extension DeskLogic on Store {
  /// On either side, because an alert can be about the other shop.
  Order? saleBy(String id) => [for (final d in desks.values) ...d.orders].where((o) => o.id == id).firstOrNull;

  /// Orders the shop hasn't answered yet, with the one that runs out first on top.
  List<Order> get newSales => [
    for (final o in desk?.orders ?? const <Order>[])
      if (o.open && o.stage == 0 && o.accepted == null && o.waitDay == null) o,
  ]..sort((a, b) => (a.answerBy ?? a.at).compareTo(b.answerBy ?? b.at));

  /// Accepted, and still to be cooked, or sent back to be recorded again.
  List<Order> get toPack => [
    for (final o in desk?.orders ?? const <Order>[])
      if (o.open && o.stage == 0 && o.accepted != null) o,
  ]..sort((a, b) => (a.recordBy ?? a.at).compareTo(b.recordBy ?? b.at));

  /// The buyer has been asked to wait for these.
  List<Order> get waitingSales => [
    for (final o in desk?.orders ?? const <Order>[])
      if (o.open && o.stage == 0 && o.accepted == null && o.waitDay != null) o,
  ]..sort((a, b) => a.waitDay!.compareTo(b.waitDay!));

  /// With a biker, or ready to collect.
  List<Order> get leavingSales => [
    for (final o in desk?.orders ?? const <Order>[])
      if (o.open && o.stage > 0) o,
  ];
  List<Order> get endedSales => [
    for (final o in desk?.orders ?? const <Order>[])
      if (!o.open) o,
  ];

  List<Order> get _sold => [
    for (final o in desk?.orders ?? const <Order>[])
      if (o.done && !o.test) o,
  ];
  int get soldToday => desk?.days.lastOrNull ?? 0;
  int get soldThisWeek => (desk?.days ?? const []).fold(0, (a, b) => a + b);
  int get salesToday {
    final t = midnight(now());
    return _sold.where((o) => !(o.finished ?? o.at).isBefore(t)).length;
  }

  int _gets(Iterable<Order> l) => l.fold(0, (n, o) => n + o.earns);

  /// Sold, and still to be sent to the shop's bank: what's kept for a day, and what's ready.
  int get moneyComing => _gets(_sold.where((o) => !o.settled && o.report.isEmpty && (o.dueAt?.isAfter(now()) ?? false)));
  int get moneyReady => _gets(_sold.where((o) => !o.settled && o.report.isEmpty && !(o.dueAt?.isAfter(now()) ?? false)));

  /// The steps, and how far it is.
  (List<String>, int) saleSteps(Order o) => (
    [
      'New',
      o.food ? 'Cooking' : 'Accepted',
      ...switch (o.way) {
        Way.delivery => const ['On its way', 'Delivered'],
        Way.pickup => const ['Ready', 'Collected'],
        Way.seller => const ['Arrange it', 'Received'],
      },
    ],
    o.stage > 1
        ? o.stage
        : o.accepted != null
        ? 1
        : 0,
  );

  /// What it's waiting for.
  String saleSays(Order o) {
    if (o.cancelled) return 'Cancelled';
    if (o.done) return o.delivery ? 'Delivered' : 'Collected';
    if (o.returning) return 'Coming back to you';
    if (o.stage == 0) {
      if (o.food) return o.accepted != null ? 'Cook it' : 'Accept it';
      if (o.video.isNotEmpty) return 'Accept it';
      return o.waitDay == null || o.accepted != null ? 'Record it' : 'You’ll have it ${dayOf(o.waitDay!)}';
    }
    if (o.self) return o.stage > 1 ? 'On your way to ${o.name}' : o.food ? 'Cook it' : 'Take it to ${o.name}';
    if (o.stage == 1) return o.biker == null ? 'Finding a biker' : '${o.biker!.first} is coming';
    return o.delivery ? 'With the biker' : o.large ? 'Agree on delivery' : 'Ready to collect';
  }

  // ---- things a seller can do ----

  /// A biker is called, unless they take it there themselves.
  Future<void> acceptSale(Order o, {bool self = false}) => send('seller/order/accept', {'id': o.id, 'self': self});
  Future<void> takeItThere(Order o) => send('seller/order/bring', {'id': o.id});
  Future<void> callBiker(Order o) => send('seller/order/biker', {'id': o.id});
  Future<void> setOff(Order o) => send('seller/order/leave', {'id': o.id});
  Future<void> haveItIn(Order o, int days) => send('seller/order/days', {'id': o.id, 'days': days});
  Future<void> foodReady(Order o) => send('seller/order/ready', {'id': o.id});
  Future<void> handOver(Order o, String code) => send('seller/order/hand', {'id': o.id, 'code': code});
  Future<void> cancelSale(Order o, String why) => send('seller/order/cancel', {'id': o.id, 'why': why});
  Future<void> notTaken(Order o, String why) => send('seller/order/untaken', {'id': o.id, 'why': why});
  Future<void> gotBack(Order o) => send('seller/order/returned', {'id': o.id});
  Future<void> openShop(bool open) => send('seller/open', {'open': open});
  Future<void> setHours(Set<int> days, String opens, String closes) =>
      send('seller/hours', {'on': [...days], 'opens': opens, 'closes': closes});

  /// Uses [power] points a day to have something seen more. It's added to what's there already.
  Future<void> boost(String item, int power, int days) => send('seller/boost', {'id': item, 'power': power, 'days': days});

  /// How many points a day are on something and until when, or null if there are none.
  ({int power, DateTime until})? boostOf(J item) {
    final b = item.j('boost'), t = b.t('until');
    return t != null && t.isAfter(now()) ? (power: b.n('power'), until: t) : null;
  }

  /// How much of the time something comes first with [power] points a day, from 0 to 1: among its [kind], and
  /// among everything. See [Draw].
  ({double kind, double all}) firstWith(J item, int power) {
    final p = desk!.json.j('points'), board = p.j('board'), mine = boostOf(item)?.power ?? 0, shops = p.n('shops');
    int sum(Iterable<String> kinds) => [for (final k in kinds) ...board.numbers(k)].fold(power - mine, (n, x) => n + x);
    if (power <= 0) return (kind: 0, all: 0);
    return (
      kind: power / sum([item.s('kind')]),
      all: Draw.pull(power, shops) / (Draw.pull(sum(board.map.keys), shops) + shops),
    );
  }

  /// Open until 6 pm, or when it opens.
  String get openText {
    final d = desk!;
    return d.open
        ? d.closesAt == null ? 'Open' : 'Open until ${clock12(d.closesAt!)}'
        : d.opensAt == null ? 'Closed for now' : 'Closed, opens ${atText(d.opensAt!)}';
  }

  /// Sends the recording, and starts checking how well it matches the listing. Bikers are called once the shop accepts.
  Future<void> sendRecording(Order o, String video, List<String> frames) =>
      send('seller/order/film', {'id': o.id, 'video': '/private/$video', 'frames': frames});

  /// Asks for the score again while other recordings are being checked first.
  Future<void> askScore(Order o) => send('seller/order/score', {'id': o.id});

  Future<String> uploadRecording(Uint8List bytes, void Function(double) tell) => api.video(bytes, tell);
}

/// Delivering.
extension RideLogic on Store {
  Job? jobBy(String id) => [...?ride?.mine, ...?ride?.free].where((j) => j.id == id).firstOrNull;
  bool hasJob(String id) => ride?.mine.any((j) => j.id == id) ?? false;

  List<PastJob> get _done => [
    for (final p in ride?.past ?? const <PastJob>[])
      if (!p.test) p,
  ];
  List<PastJob> get doneToday => [
    for (final p in _done)
      if (!p.at.isBefore(midnight(now()))) p,
  ];
  int get earnedToday => doneToday.fold(0, (n, p) => n + p.pay);

  /// Not sent to the biker's bank yet.
  int get owedToBiker => _done.where((p) => !p.paid).fold(0, (n, p) => n + p.pay);

  Future<void> goOnDuty(bool on) => send('driver/duty', {'on': on});
  Future<void> takeJob(Job j) => send('driver/take', {'id': j.id});
  Future<void> dropJob(Job j) => send('driver/drop', {'id': j.id});
  Future<void> atShop(Job j) => send('driver/here', {'id': j.id});
  Future<void> atDoor(Job j) => send('driver/here', {'id': j.id, 'door': true});
  Future<void> collect(Job j) => send('driver/collect', {'id': j.id});
  Future<void> notTheSame(Job j) => send('driver/mismatch', {'id': j.id});
  Future<void> tooBig(Job j) => send('driver/too-big', {'id': j.id});
  Future<void> bringBack(Job j, String why) => send('driver/back', {'id': j.id, 'why': why});
  Future<void> handToBuyer(Job j, String code) => send('driver/done', {'id': j.id, 'code': code});
  Future<void> jobProblem(Job j, String what) => send('driver/problem', {'id': j.id, 'what': what});
}

