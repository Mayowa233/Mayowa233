import 'package:malete_marketplace/logic/camera.dart';
import 'package:malete_marketplace/widgets/common.dart';
import 'package:malete_marketplace/widgets/video.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';
import 'scenes.dart';

/// A biker on duty, with one order ready for pickup.
Future<(Robot, Sale)> biker(WidgetTester t, {int shop = 1, List<(int, String, int)> what = const [(11, '41', 1)], bool duty = true}) async {
  openCamera = NoCamera.new;
  final s = Server()..makeBiker(duty: duty);
  final o = s.sell(shop: shop, what: what, note: 'Call me at the gate');
  s.accept(o);
  if (!o.food) s.ready(o);
  final r = await Robot.start(t, server: s, side: Side.ride);
  return (r, o);
}

void main() {
  testWidgets('accept, compare with the video, collect, deliver, get paid', (t) async {
    final (r, o) = await biker(t);
    r.has(['You’re working', 'Ready for pickup', 'Fola Footwear', 'Under G', 'Room 4, Al-Amin Hostel', '₦700']);
    // The video plays by itself, and its score is next to it.
    expect(find.byType(Clip2), findsOneWidget);
    r.has(['Running shoes', '86%', 'It matches the listing']);
    // Who it's for is said once it's theirs.
    r.hasNot(['Musa Ibrahim', o.phone]);
    await r.tap('Accept');
    expect(o.biker, isTrue);
    expect(r.page, 'job');
    r.has(['Go to Fola Footwear', 'To the shop', 'Check it', 'To the buyer', 'Done']);
    expect(r.shows('Map'), isTrue);
    expect(r.shows('Call'), isTrue);

    await r.tap('I’m at the shop');
    r.has(['Watch the video. Is this the same item?']);
    await r.tap('It’s the same, I have it');
    if (r.sheetOpen) await r.tap('I have it', last: true);
    expect(o.stage, 2);
    r.has(['Take it to Musa Ibrahim', 'Room 4, Al-Amin Hostel', 'Call me at the gate']);

    await r.tap('I’m at the door');
    r.has(['Hand it over', 'Musa Ibrahim’s 4-digit code']);
    await r.fill('code', '12');
    await r.tap('Delivered');
    r.has(['Enter the 4 digits']);
    await r.fill('code', '1234');
    await r.tap('Delivered');
    r.has(['That’s not the code for this order']);
    await r.fill('code', '4821');
    await r.tap('Delivered');
    expect(o.stage, 3);
    await r.open('earned');
    r.has(['Today', '₦700', 'Fola Footwear to Room 4, Al-Amin Hostel', 'Coming']);
  });

  testWidgets('choose how to be paid, ask for it, and see it sent', (t) async {
    final s = Server()..makeBiker(every: null);
    for (var i = 0; i < 3; i++) {
      final o = s.sell(shop: 4, what: const [(21, '', 1)]);
      s
        ..accept(o)
        ..take(o, other: false)
        ..collect(o)
        ..finish(o);
      // One today, and two before today.
      o.done = now - i * day;
    }
    final r = await Robot.start(t, server: s, side: Side.ride);
    await r.open('earned');
    r.has(['Coming', '₦2,100', 'How often do you want your pay?', 'Today', 'This week', 'This month']);
    await r.tap('Request payout');
    expect(s.asked, isNot(contains('driver/payout')), reason: 'the button is closed until they choose');
    await r.tap('Daily');
    r
      ..has(['Get paid', 'Ready', '₦1,400', 'Request payout'])
      ..hasNot(['How often']);
    await r.tap('Request payout');
    expect(s.payouts.single['sum'], 1400);
    expect(r.toast, 'You asked for ₦1,400');
    r.has(['Your payout', 'Requested', '2 deliveries']);
    final times = s.asked.where((a) => a == 'driver/payout').length;
    await r.tap('Requested');
    expect(s.asked.where((a) => a == 'driver/payout').length, times);

    s.answerPayout(back: 'The bank says the account number is wrong.');
    await r.open('earned');
    await r.store.refresh();
    await r.settle();
    r.has(['We couldn’t send ₦1,400', 'The bank says the account number is wrong.', 'Ready', 'Not sent']);
    await r.tap('Request payout');
    s.answerPayout();
    await r.store.refresh();
    await r.settle();
    r.has(['Coming', '₦700', 'Opens at midnight', 'Sent', 'Paid']);
    await r.tap('Weekly');
    r.has(['Opens on Monday']);
    await r.tap('Monthly');
    r.has(['Opens on ']);
    expect(s.biker!['every'], 'month');
  });

  testWidgets('a paused biker still sees their money', (t) async {
    final s = Server()..makeBiker(status: 'paused', note: 'Call us.');
    final o = s.sell(shop: 4, what: const [(21, '', 1)]);
    s
      ..accept(o)
      ..take(o, other: false)
      ..collect(o)
      ..finish(o);
    o.done = now - day;
    final r = await Robot.start(t, server: s, side: Side.ride);
    await r.open('rides');
    await r.tap('Your earnings');
    expect(r.page, 'earned');
    r.has(['Ready', '₦700']);
  });

  testWidgets('food has no video to compare', (t) async {
    final (r, o) = await biker(t, shop: 4, what: const [(21, '', 2)]);
    await r.tap('Accept');
    await r.tap('I’m at the shop');
    r
      ..has(['Check that the food is packed and closed'])
      ..hasNot(['video']);
    await r.tap('I have it');
    expect(o.stage, 2);
  });

  testWidgets('another biker was first', (t) async {
    final (r, o) = await biker(t);
    r.server.take(o);
    await r.tap('Accept');
    expect(r.toast, 'Another biker got this one first.');
    expect(r.page, 'rides');
    r
      ..hasNot(['Fola Footwear'])
      ..has(['Waiting for deliveries']);
  });

  testWidgets('it disappears once somebody has it', (t) async {
    final (r, o) = await biker(t);
    r.has(['Fola Footwear']);
    r.server.take(o);
    await r.news();
    r.hasNot(['Fola Footwear']);
  });

  testWidgets('the item is different, or too big', (t) async {
    for (final (what, asked) in const [('It’s different', 'driver/mismatch'), ('It’s too big', 'driver/too-big')]) {
      final (r, o) = await biker(t);
      await r.tap('Accept');
      await r.tap('I’m at the shop');
      await r.tap(what);
      await r.tap('Yes, leave it');
      expect(r.server.asked, contains(asked));
      expect(o.biker, isFalse);
      expect(r.page, 'rides');
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the buyer doesn’t want it, so it goes back', (t) async {
    final (r, o) = await biker(t);
    await r.tap('Accept');
    await r.tap('I’m at the shop');
    await r.tap('It’s the same, I have it');
    if (r.sheetOpen) await r.tap('I have it', last: true);
    await r.tap('I’m at the door');
    await r.tap('They don’t want it');
    await r.tap('It’s damaged');
    await r.tap('Take it back');
    expect(o.back, 'It’s damaged');
    r.has(['Take it back to Fola Footwear']);
    r.server.cancel(o, o.back);
    await r.news();
    r.hasNot(['Take it back to Fola Footwear']);
  });

  testWidgets('giving one up before collecting it', (t) async {
    final (r, o) = await biker(t);
    await r.tap('Accept');
    await r.tap('I can’t do this one');
    if (r.sheetOpen) await r.press(r.within(find.byType(Tap)).last);
    expect(o.biker, isFalse);
    expect(r.page, 'rides');
  });

  testWidgets('starting and stopping work', (t) async {
    final (r, _) = await biker(t, duty: false);
    r
      ..has(['You’re off work'])
      ..hasNot(['Ready for pickup']);
    await r.tap('Start working');
    expect(r.server.biker!['duty'], isTrue);
    r.has(['You’re working', 'Ready for pickup']);
    await r.tap('Stop working');
    expect(r.server.biker!['duty'], isFalse);
  });

  testWidgets('someone who isn’t a biker yet', (t) async {
    final s = Server()..makeBiker(status: 'fix', note: 'The photo of your ID isn’t clear.');
    final r = await Robot.start(t, server: s, side: Side.ride);
    r.has(['Please fix your application', 'The photo of your ID isn’t clear.']);
    s.makeBiker();
    await r.news();
    r.has(['You’re working']);
  });
}
