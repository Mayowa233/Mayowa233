import 'package:malete_marketplace/data/catalog.dart';
import 'package:malete_marketplace/data/help.dart';
import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/data/terms.dart' as words;
import 'package:malete_marketplace/logic/text.dart';

import 'robot.dart';

String total(Robot r) => RegExp(r'Total\n(₦[\d,]+)').allMatches(r.text).last[1]!;

void main() {
  buyer('an item too big for a bike has no delivery fee, and the chat asks the shop', (r) async {
    r.store.cart = [];
    await r.open('home', 'product', ['chair']);
    r.has(['Too big for our bikes', 'You don’t pay us for delivery', 'Or pick it up yourself']);
    r.hasNot([naira(deliveryFee)]);
    await r.tap('Add to cart');
    await r.open('cart');
    r.has(['Agreed in your chat', 'Large items don’t fit on our bikes']);
    r.hasNot([naira(deliveryFee)]);
    expect(total(r), '₦84,000');

    await r.tap('Checkout');
    r.has(['Too big for our bikes', 'You agree on the fee together, or you pick it up.', 'Who is it for?']);
    r.hasNot(['Pick up\n', 'driver', naira(deliveryFee)]);
    await r.tap('Go to payment');
    r.has(['Say where you live']);
    await r.fill('name', 'Aisha Bello');
    await r.fill('phone', '08030000000');
    await r.fill('address', 'Room 12, Unity Hostel');
    await r.tap('Go to payment');
    r.has(['You and the shop agree on delivery in your chat.', 'Agreed in your chat', 'Room 12, Unity Hostel']);
    expect(total(r), '₦84,000');
    await payByTransfer(r);

    expect(r.page, 'placed');
    r.has(['Agree on delivery', 'we asked the shop in your chat']);
    await r.tap('Open the chat');
    expect(r.page, 'chat');
    r.has(['Leather armchair', 'It’s too big for a Malete bike', 'Room 12, Unity Hostel']);
    await r.settle(9000);
    await r.settle(9000);
    r.has(['sent automatically', 'bring it this evening for ₦3,000', 'You pay us when it arrives']);
    r.has(['I’ll come and pick it up']);
    expect(r.store.chats.where((c) => c.messages.any((m) => m.auto)), hasLength(1));
  });

  buyer('following a large order to the end', (r) async {
    r.store.cart = [CartItem(id: 'chair')];
    r.store.form
      ..name = 'Aisha Bello'
      ..phone = '0803 000 0000'
      ..address = 'Room 12, Unity Hostel'
      ..ready = true;
    r.store.placeOrder();
    final o = r.store.mine.single;
    expect(o.way, Way.seller);
    expect(o.due, isNull);
    await r.open('placed');
    await r.go('order', [o.key]);
    r.has(['Agree on delivery', 'Arrange it', 'For\n', 'Room 12, Unity Hostel', 'We asked Home Corner if they can deliver it']);
    r.hasNot(['Free', naira(deliveryFee), 'Musa']);
    await r.tap('Show the next step');
    r.has(['Home Corner has filmed it']);
    await r.tap('Show the next step');
    r.has(['Ready for you', 'pay them the delivery fee when it arrives', 'Check your item first']);
    await r.tap('Open your chat');
    expect(r.page, 'chat');
    await r.back();
    await r.tap('Show the next step');
    r.has(['Received', 'keeping your money until']);
    r.hasNot(['Open your chat']);
    expect(r.shows('Report a problem'), isTrue);
  });

  buyer('large and small things from one shop are separate orders', (r) async {
    r.store.cart = [CartItem(id: 'chair'), CartItem(id: 'mug')];
    await r.open('cart');
    expect(total(r), naira(84000 + products['mug']!.price + deliveryFee));
    r.has(['for each shop', 'Large items don’t fit on our bikes']);
    r.store.form
      ..name = 'Aisha Bello'
      ..phone = '0803 000 0000'
      ..address = 'Room 12, Unity Hostel'
      ..ready = true;
    // Choosing pickup for the mug doesn't change the armchair.
    r.store.setWay('home', Way.pickup);
    expect([for (final g in r.store.groups()) r.store.wayFor(g)], [Way.seller, Way.pickup]);
    expect(r.store.fee, 0);
    expect(r.store.anyDelivery, isTrue);
    r.store.setWay('home', Way.delivery);
    r.store.placeOrder();
    expect({for (final o in r.store.mine) o.key}, hasLength(2));
    await r.open('placed');
    r.has(['The shop has', 'Arrives', 'Agree on delivery']);
    await r.tap('Track order');
    expect(r.page, 'orders');
    await r.tap('Stone mug');
    r.has(['On the way', naira(deliveryFee), 'Also in this order', 'Leather armchair']);
    r.hasNot(['Agreed in your chat', 'Open your chat']);
  });

  buyer('an automatic message is still marked after the app is closed', (r) async {
    final m = Message(at: morning, text: 'Hi', mine: true, auto: true);
    expect(Message.fromJson(m.toJson()).auto, isTrue);
    expect(Message.fromJson(m.toJson()..remove('au')).auto, isFalse);
  });

  buyer('the terms can be read from Settings and while joining', (r) async {
    await r.open('account', 'settings');
    await r.tap('Terms');
    r.has(['What we all agree to', '12% fee', '₦1,200', 'Items too big for a bike', 'maletemarketplace.tech/terms']);
    await r.back();
    await r.tap('Privacy policy');
    r.has(['What we keep about you', 'Nigeria Data Protection Commission']);
    await r.open('account', 'signup');
    await r.fill('name', 'Aisha Bello');
    await r.tap('Terms');
    expect(r.page, 'terms');
    await r.back();
    expect(r.page, 'signup');
    expect(r.value('name'), 'Aisha Bello');
  });

  test('prices written in the terms and in help are the real ones', () async {
    final all = [
      for (final s in [...words.terms, ...words.privacy]) ...s.points,
      for (final t in helpTopics)
        for (final i in t.items) ...i.answer,
    ];
    final prices = {
      for (final s in all) ...RegExp(r'₦[\d,]+').allMatches(s).map((m) => m[0]!),
    };
    expect(prices, {naira(deliveryFee)});
  });
}
