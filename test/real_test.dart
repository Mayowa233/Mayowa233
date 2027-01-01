// Asks the real website, on this computer: REAL=settings.json flutter test test/real_test.dart
// With LINE=http://127.0.0.1:8099 everyone is on a bad network, made by test/rough_line.cjs.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:malete_marketplace/data/catalog.dart';
import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/logic/api.dart';
import 'package:malete_marketplace/logic/cart.dart';
import 'package:malete_marketplace/logic/chats.dart';
import 'package:malete_marketplace/logic/desk.dart';
import 'package:malete_marketplace/logic/food.dart';
import 'package:malete_marketplace/logic/orders.dart';
import 'package:malete_marketplace/logic/picks.dart';
import 'package:malete_marketplace/logic/server.dart';
import 'package:malete_marketplace/logic/store.dart';
import 'package:malete_marketplace/logic/text.dart' show nb;

/// Someone on a bad network, who taps again until it works.
class Stubborn extends HttpApi {
  Stubborn({super.at}) : super(patience: const Duration(seconds: 2), rest: const Duration(milliseconds: 20));
  Future<T> _until<T>(Future<T> Function() ask) async {
    for (var n = 0;; n++) {
      try {
        return await ask();
      } on Problem catch (p) {
        if (!p.unsure || n > 25) rethrow;
      }
    }
  }

  @override
  Future<J> get(String at) => _until(() => super.get(at));
  @override
  Future<J> post(String at, [Map<String, Object?> body = const {}]) => _until(() => super.post(at, body));
  @override
  Future<Uint8List> file(String url) => _until(() => super.file(url));
}

void main() {
  final at = Platform.environment['REAL'];
  if (at == null) return test('only with the website running', () {}, skip: true);
  final real = J.of(jsonDecode(File(at).readAsStringSync())), pw = real.s('pw'), site = real.s('site'), matching = real.b('matching');
  // The team has a cookie of its own.
  final boss = HttpApi(at: site)..pass = '-; malete_team=${real.s('boss')}';
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  final stores = <Store>[];
  final line = Platform.environment['LINE'];
  Store open(Side side) => (stores..add(Store(api: line == null ? HttpApi(at: site) : Stubborn(at: line))..side = side)).last;
  tearDownAll(() => [for (final s in stores) s.dispose()]);

  /// The code in the last email to somebody.
  Future<String> code(String to) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final all = [for (final l in File('${real.s('dir')}/mail.txt').readAsLinesSync()) J.of(jsonDecode(l))];
    return all.lastWhere((m) => m.s('to') == to).s('subject').replaceAll(RegExp(r'\D'), '');
  }

  // All at once, since each one starts by filling the shelves they share.
  final zee = open(Side.market), wrong = open(Side.market);
  final fola = open(Side.shop), bisi = open(Side.shop), ada = open(Side.ride);
  Order mine(String id) => zee.orderBy(id)!;
  void form(Store s) => s.form
    ..name = 'Zainab Musa'
    ..phone = '0803 000 0077'
    ..address = 'Room 12, Unity Hostel'
    ..ready = true;

  Future<Order> buy(String name, {String size = '', bool food = false}) async {
    await zee.pullFront();
    late final Bought b;
    if (food) {
      zee.food = [FoodLine(dish: dishes.values.firstWhere((d) => d.name == name).id)];
      b = await zee.orderFood(wallet: true);
    } else {
      zee.cart = [CartItem(id: products.values.firstWhere((p) => p.name == name).id, size: size.isEmpty ? null : size)];
      b = await zee.buyCart(wallet: true);
    }
    if (b.sum > 0) await boss.post('team/payment', {'id': b.id, 'do': 'here'});
    await zee.pull();
    return zee.paidWith(b.id).single;
  }

  test('everyone gets in', () async {
    await zee.refresh();
    expect(products.values.map((p) => p.name), containsAll(['Running shoes', 'Armchair']));
    expect(dishes.values.single.name, 'Smoky jollof rice');
    expect(await zee.signUp('Zainab Musa', 'zee@example.com', pw), isFalse);
    await expectLater(zee.useCode('000000', newAccount: true), throwsA(isA<Problem>()));
    await zee.useCode(await code('zee@example.com'), newAccount: true);
    expect(zee.who!.name, 'Zainab Musa');
    expect(zee.who!.shop, isFalse);
    form(zee);
    for (final (s, mail) in [(fola, 'fola'), (bisi, 'bisi'), (ada, 'ada')]) {
      expect(await s.logIn('$mail@example.com', pw), isTrue);
      await s.refresh();
    }
    expect((fola.desk!.name, bisi.desk!.food, ada.ride!.status), ('Fola Footwear', true, 'approved'));
    await expectLater(
      wrong.logIn('zee@example.com', 'not this one'),
      throwsA(isA<Problem>().having((p) => p.message.isNotEmpty, 'says why', isTrue)),
    );
  });

  test('marketplace: accept, record, pickup, deliver, rate', () async {
    final o = await buy('Running shoes', size: '41');
    expect((o.paid, o.accepted, o.canCancel), (true, null, true));
    await fola.pull();
    final sale = fola.saleBy(o.id)!;
    expect((sale.lines.single.label, sale.stage), ('41', 0));
    await expectLater(fola.acceptSale(sale), throwsA(isA<Problem>()), reason: 'It’s recorded first');

    // A recording, in pieces, as the camera makes it.
    final clip = File('${File(at).parent.path}/clip.mp4').readAsBytesSync();
    var told = 0.0;
    final id = await fola.uploadRecording(clip, (d) => told = d);
    expect(told, 1);
    // With the matching program running too, a wrong item gets a low score and the right one a high score.
    String still(String name) => base64Encode(File('match/tests/pictures/$name-video.jpg').readAsBytesSync());
    Future<int?> scoreOf(String video, List<String> frames) async {
      await fola.sendRecording(fola.saleBy(o.id)!, video, frames);
      while (fola.saleBy(o.id)!.checking) {
        await fola.askScore(fola.saleBy(o.id)!);
      }
      return fola.saleBy(o.id)!.score;
    }

    if (matching) {
      final wrong = await fola.uploadRecording(clip, (_) {});
      expect(await scoreOf(wrong, [for (final n in ['sunglasses', 'headphones', 'sunglasses']) still(n)]), lessThan(50));
      expect(fola.saleBy(o.id)!.noticed, ['This doesn’t look like Running shoes.']);
    }
    final score = await scoreOf(id, matching ? [still('runner')] : const []);
    expect(score, matching ? greaterThanOrEqualTo(75) : isNull);
    expect((fola.saleBy(o.id)!.stage, fola.saleBy(o.id)!.checking, fola.saleBy(o.id)!.video), (0, false, '/private/$id'));
    await fola.acceptSale(fola.saleBy(o.id)!);
    expect(fola.saleBy(o.id)!.stage, 1);
    await zee.pull();
    expect(mine(o.id).canCancel, isFalse);
    await expectLater(zee.cancelOrder(mine(o.id)), throwsA(isA<Problem>().having((p) => p.status, 'status', 409)));

    await ada.goOnDuty(true);
    final job = ada.ride!.free.single;
    expect((job.id, job.buyer, job.buyerPhone, job.score), (o.id, '', '', score));
    expect((await ada.api.file(job.video)).length, clip.length, reason: 'A biker sees the video before accepting');
    await ada.takeJob(job);
    final got = ada.jobBy(o.id)!;
    expect(got.buyer, 'Zainab Musa');
    expect((await ada.api.file(got.video)).length, clip.length);
    await zee.pull();
    expect(mine(o.id).biker!.name, 'Ada Rider');
    await ada.atShop(got);
    await ada.collect(ada.jobBy(o.id)!);
    await ada.atDoor(ada.jobBy(o.id)!);
    await zee.pull();
    expect(mine(o.id).stage, 2);
    await expectLater(ada.handToBuyer(ada.jobBy(o.id)!, '0000'), throwsA(isA<Problem>()));
    await ada.handToBuyer(ada.jobBy(o.id)!, mine(o.id).code);
    expect(ada.ride!.past.single.id, o.id);
    await zee.pull();
    expect(mine(o.id).done, isTrue);
    await zee.rate(mine(o.id), 5, 'Lovely shoes');
    await zee.pullFront();
    expect(products.values.firstWhere((p) => p.name == 'Running shoes').rating, 5);
  });

  test('that order gave the shop points, and they boost an item', () async {
    await fola.pull();
    final p = fola.desk!.json.j('points'), names = [for (final l in p.l('lines')) l.s('name')];
    expect(names, containsAll(['Your first item on sale', 'Accept an order in 10 minutes', 'Order delivered', 'A 5-star rating']));
    expect(names, isNot(contains('Get verified')));
    expect(fola.desk!.points, p.l('lines').fold<int>(0, (n, l) => n + l.n('sum')));
    final had = fola.desk!.points, chair = fola.desk!.items.firstWhere((i) => i.s('name') == 'Armchair');
    expect(had, greaterThanOrEqualTo(20));
    expect(products[chair.s('id')]!.boost, 0);
    expect(fola.firstWith(chair, 20).kind, 1);
    expect(fola.firstWith(chair, 100).all, greaterThan(fola.firstWith(chair, 20).all));
    await fola.boost(chair.s('id'), 20, 1);
    expect(fola.desk!.points, had - 20);
    final on = fola.boostOf(fola.desk!.items.firstWhere((i) => i.s('name') == 'Armchair'))!;
    expect(on.power, 20);
    expect(on.until.difference(DateTime.now()).inHours, inInclusiveRange(23, 24));
    await expectLater(fola.boost(chair.s('id'), 200, 7), throwsA(isA<Problem>().having((p) => p.status, 'status', 409)));
    await zee.pullFront();
    expect(products[chair.s('id')]!.boost, 20);
    // Zee's phone puts it on top, unless the shop is closed.
    expect(zee.pickItems().first.name, 'Armchair');
  });

  test('days, waiting, and a cancelled order in the wallet', () async {
    final o = await buy('Running shoes', size: '42');
    await fola.pull();
    await fola.haveItIn(fola.saleBy(o.id)!, 3);
    await zee.pull();
    expect((mine(o.id).waitOk, mine(o.id).canCancel), (false, true));
    expect(mine(o.id).waitDay!.difference(DateTime.now()).inHours, inInclusiveRange(48, 72));
    await zee.waitFor(mine(o.id));
    expect(mine(o.id).waitOk, isTrue);
    expect(zee.waiting, isFalse);
    await zee.cancelOrder(mine(o.id));
    expect(mine(o.id).cancelled, isTrue);
    expect(zee.mine!.wallet, o.total);
    await zee.cashOut(1000, 'GTBank', '0123456789', 'Zainab Musa');
    expect(zee.mine!.wallet, o.total - 1000);
    // The rest pays for part of the next one.
    final next = await buy('Running shoes', size: '42');
    expect(next.paid, isTrue);
    expect(zee.mine!.wallet, 0);
  });

  test('food: nothing to record, and a biker is called at once', () async {
    final o = await buy('Smoky jollof rice', food: true);
    await bisi.pull();
    await bisi.acceptSale(bisi.saleBy(o.id)!);
    expect(bisi.saleBy(o.id)!.stage, 1);
    await ada.pull();
    expect(ada.ride!.free.map((j) => j.id), contains(o.id));
    await ada.takeJob(ada.ride!.free.firstWhere((j) => j.id == o.id));
    await ada.collect(ada.jobBy(o.id)!);
    await zee.pull();
    await ada.handToBuyer(ada.jobBy(o.id)!, mine(o.id).code);
    await zee.pull();
    expect(mine(o.id).done, isTrue);
  });

  test('a biker chooses daily, asks for their pay after midnight, and the team sends it', () async {
    await boss.post('team/pay', {'pay': 700});
    final o = await buy('Smoky jollof rice', food: true);
    await bisi.pull();
    await bisi.acceptSale(bisi.saleBy(o.id)!);
    await ada.pull();
    await ada.takeJob(ada.ride!.free.firstWhere((j) => j.id == o.id));
    await ada.collect(ada.jobBy(o.id)!);
    await zee.pull();
    await ada.handToBuyer(ada.jobBy(o.id)!, mine(o.id).code);
    await ada.payEvery(PayEvery.month);
    expect(ada.ride!.money!.opens, 'Opens on 1${nb}January');
    await ada.payEvery(PayEvery.day);
    var m = ada.ride!.money!;
    expect((m.every, m.opens, m.ready, m.coming, m.today, ada.earnedToday), (PayEvery.day, 'Opens at midnight', 0, 700, 700, 700));
    await expectLater(ada.askPayout(), throwsA(isA<Problem>().having((p) => p.status, 'status', 409)));
    // The website's clock moves to the next day, and back afterwards.
    void clock(String at) => File('${real.s('dir')}/clock.txt').writeAsStringSync(at);
    clock('2026-12-24T00:00');
    await Future<void>.delayed(const Duration(seconds: 2));
    await ada.pull();
    m = ada.ride!.money!;
    expect((m.ready, m.coming, m.today, m.asked), (700, 0, 0, 0));
    expect(ada.ride!.past.firstWhere((p) => p.id == o.id).state, 'Ready');
    await expectLater(ada.askPayout(), throwsA(isA<Problem>().having((p) => p.message, 'message', 'Add your bank account first.')));
    await ada.send('account', {'name': 'Ada Rider', 'phone': '08030000040', 'bank': 'GTBank', 'number': '0123456789', 'holder': 'Ada Rider', 'for': 'driver'});
    await ada.pull();
    await ada.askPayout();
    m = ada.ride!.money!;
    expect((m.ready, m.asked, m.payouts.single.state), (0, 700, 'Requested'));
    final asked = (await boss.get('team/state')).j('state').j('money').l('payouts').single;
    expect((asked.n('sum'), asked.j('bank').s('number')), (700, '0123456789'));
    await boss.post('team/payout', {'id': asked.n('id'), 'do': 'sent'});
    await ada.pull();
    m = ada.ride!.money!;
    expect((m.asked, m.payouts.single.state, ada.ride!.past.firstWhere((p) => p.id == o.id).state), (0, 'Sent', 'Paid'));
    clock('2026-12-23T12:00');
    await boss.post('team/pay', {'pay': 0});
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  test('the kitchen takes it there itself, and keeps the delivery fee', () async {
    final o = await buy('Smoky jollof rice', food: true);
    expect(o.fee, 1000);
    await bisi.pull();
    await bisi.acceptSale(bisi.saleBy(o.id)!, self: true);
    var sale = bisi.saleBy(o.id)!;
    expect((sale.self, sale.trip, sale.earns - sale.gets, sale.phone.isEmpty), (true, 1000, 1000, false));
    await ada.pull();
    expect(ada.ride!.free.map((j) => j.id), isNot(contains(o.id)));
    // A biker after all, and then not.
    await bisi.callBiker(sale);
    await ada.pull();
    expect(ada.ride!.free.map((j) => j.id), contains(o.id));
    await bisi.takeItThere(bisi.saleBy(o.id)!);
    await expectLater(ada.takeJob(ada.ride!.free.firstWhere((j) => j.id == o.id)), throwsA(isA<Problem>()));
    await zee.pull();
    expect((mine(o.id).self, mine(o.id).biker!.first), (true, mine(o.id).shopName.replaceAll(' ', nb)));
    await bisi.setOff(bisi.saleBy(o.id)!);
    await zee.pull();
    expect((mine(o.id).stage, zee.aboutOrder(mine(o.id)).$1), (2, '${mine(o.id).shopName} is bringing it'.replaceAll(mine(o.id).shopName, mine(o.id).biker!.first)));
    await expectLater(bisi.handOver(bisi.saleBy(o.id)!, '0000'), throwsA(isA<Problem>()));
    await bisi.handOver(bisi.saleBy(o.id)!, mine(o.id).code);
    sale = bisi.saleBy(o.id)!;
    expect((sale.done, sale.self, sale.trip), (true, true, 1000));
    await zee.pull();
    expect(mine(o.id).done, isTrue);
  });

  test('a closed shop’s things wait in the cart, and can be ordered when it opens', () async {
    // The website's clock says it's a Wednesday.
    await fola.setHours({5}, '9 am', '6 pm');
    expect((fola.desk!.open, fola.desk!.taking, fola.desk!.hours.s('days')), (false, true, 'Friday'));
    await zee.pullFront();
    final shoes = products.values.firstWhere((p) => p.name == 'Running shoes'), shop = shops[shoes.shop]!;
    expect((shop.open, shop.opensAt?.weekday), (false, DateTime.friday));
    zee
      ..cart = [CartItem(id: shoes.id, size: '42')]
      ..food = [FoodLine(dish: dishes.keys.single)];
    expect((zee.ready.length, zee.closedShops.single.id, zee.total), (0, shop.id, 0));
    await zee.remind(shop.id, on: true);
    expect(zee.mine!.reminds, {shop.id});
    await expectLater(
      zee.send('buy', {
        'name': 'Zainab Musa', 'phone': '0803 000 0077', 'place': 'Room 12, Unity Hostel', 'total': 0, 'wallet': false, //
        'parts': [
          {'shop': int.parse(shop.id), 'way': 'delivery', 'note': '', 'lines': [{'item': int.parse(shoes.id), 'label': '42', 'qty': 1}]},
        ],
      }),
      throwsA(isA<Problem>().having((p) => (p.status, p.message), 'says when', (409, 'Fola Footwear is closed. It opens on Friday at 9 am.'))),
    );
    // Food is on its own, so it can be ordered now.
    await zee.orderFood(wallet: false);
    expect((zee.food.length, zee.cart.length), (0, 1));
    await fola.setHours({1, 2, 3, 4, 5, 6}, '9 am', '6 pm');
    await zee.pullFront();
    expect((zee.ready.length, zee.fee), (1, 1200));
    await zee.buyCart(wallet: false);
    expect((zee.cart.length, zee.mine!.reminds.length), (0, 0));
  });

  test('a shop and a buyer talk', () async {
    final chat = await zee.startChat(shops.values.firstWhere((s) => s.name == 'Fola Footwear').id);
    await zee.pull();
    Chat talk(List<Chat> all) => all.firstWhere((c) => c.id == chat);
    await zee.sendMessage(talk(zee.mine!.chats), 'Do you have size 43?');
    await fola.pull();
    final c = talk(fola.desk!.chats);
    expect(c.messages.last.text, 'Do you have size 43?');
    await fola.sendMessage(c, 'Tomorrow');
    await zee.pull();
    expect(talk(zee.mine!.chats).messages.last.text, 'Tomorrow');
    expect(zee.unreadBells, greaterThan(0));
  });

  test('logged out', () async {
    await zee.logOut();
    expect(zee.who, isNull);
    await expectLater(zee.api.get('buyer/state'), throwsA(isA<Problem>().having((p) => p.status, 'status', 401)));
  });
}
