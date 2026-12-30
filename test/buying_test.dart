import 'package:malete_marketplace/data/models.dart';
import 'package:malete_marketplace/logic/api.dart';

import 'robot.dart';
import 'scenes.dart';

String total(Robot r) => RegExp(r'Total\n(₦[\d,]+)').allMatches(r.text).last[1]!;

void main() {
  buyer('cart sums, limits, removing and undoing', (r) async {
    fillCart(r);
    await r.tab('Cart');
    r.has(['Fola Footwear', 'Kike Home', 'Running shoes', 'Armchair', 'Coffee mug']);
    expect(r.shows('Checkout, ₦104,900'), isTrue);
    await r.tap('One more Running shoes');
    await r.tap('One more Running shoes');
    r.has(['Only 3 left']);
    expect(r.enabled('One more Running shoes'), isFalse);
    expect(r.shows('Checkout, ₦134,900'), isTrue);
    await r.tap('Remove Armchair');
    r.has(['Armchair removed']);
    expect(r.shows('Checkout, ₦49,900'), isTrue);
    await r.tap('Undo');
    expect(r.shows('Checkout, ₦134,900'), isTrue);
    await r.tap('Save Armchair for later');
    r.has(['Armchair moved to saved']);
    expect(r.store.saved, contains('13'));
  });

  buyer('a guest logs in on the way, and keeps the cart', (r) async {
    fillCart(r);
    await r.tab('Cart');
    await r.tap('Checkout');
    expect(r.page, 'login');
    await r.fill('email', Server.email);
    await r.fill('pw', Server.secret);
    await r.tap('Log in', last: true);
    expect(r.page, 'details');
    expect(r.store.cartCount, 3);
    expect(r.value('name'), 'Aisha Bello');
  });

  buyer('from the cart to the shop having the order', member: true, (r) async {
    r.store.cart = [CartItem(id: '11', size: '41'), CartItem(id: '14')];
    await r.open('cart');
    await r.tap('Checkout');
    expect(r.page, 'details');
    await r.fill('name', '');
    await r.tap('Continue');
    r.has(['Enter your full name', 'Say where the biker should bring it']);
    await r.fill('name', 'Aisha Bello');
    await r.fill('phone', '08030000000');
    await r.fill('address', 'Room 12, Unity Hostel');
    // Collected from one shop, brought from the other.
    await r.tap('Pick up', at: 1);
    expect(total(r), '₦18,700');
    await r.tap('Continue');
    expect(r.page, 'payment');
    await r.tap('Pay ₦18,700');
    expect(r.page, 'transfer');
    r.has(['₦18,700', '5012345678', 'MM-20418', 'We’re keeping your order for']);
    expect(r.store.cartCount, 0);

    await r.tap('I’ve sent the money');
    await r.fill('sender', 'A Bello');
    await r.tap('Done', last: true);
    r.has(['We’re looking for it']);
    r.server.confirm();
    await r.news();
    r.has(['Order placed', 'Fola Footwear', 'Kike Home']);
    await r.tap('Follow it');
    expect(r.page, 'orders');
    expect([for (final o in r.server.orders) o.way], ['pickup', 'delivery']);
    expect(r.server.orders.every((o) => o.paid && o.answerBy > 0), isTrue);
  });

  buyer('the wallet pays for part of it', member: true, (r) async {
    r.server.give(5000, 'Money back for MM-20001');
    await r.store.pull();
    r.store.cart = [CartItem(id: '14')];
    fillForm(r);
    await r.open('cart', 'payment');
    r.has(['Use your wallet', 'You have ₦5,000']);
    expect(r.shows('Pay from wallet'), isTrue);
    await r.tap('Pay from wallet');
    r.has(['Order placed']);
    expect(r.server.wallet, 1300);

    r.store.cart = [CartItem(id: '12', size: '40')];
    await r.open('cart', 'payment');
    r.has(['−₦1,300']);
    await r.tap('Pay ₦11,900');
    expect(r.page, 'transfer');
    r.has(['and ₦1,300 came from your wallet']);
    expect(r.server.wallet, 0);
  });

  buyer('not paying after all', member: true, (r) async {
    r.store.cart = [CartItem(id: '14')];
    fillForm(r);
    await r.open('cart', 'payment');
    await r.tap('Pay ₦3,700');
    await r.tap('Cancel order');
    if (r.sheetOpen) await r.tap('Cancel order', last: true);
    expect(r.server.payments.single['status'], 'never');
    expect(r.page, isNot('transfer'));
  });

  buyer('before launch day the cart can be filled, not paid', member: true, (r) async {
    r.server
      ..bank = false
      ..launched = false;
    await r.store.refresh();
    r.store
      ..cart = [CartItem(id: '14')]
      ..changed();
    await r.open('cart');
    r.has(['Opens on launch day']);
    r.hasNot(['Checkout']);
    await r.tap('Opens on launch day');
    expect(r.page, 'cart');
    // It opens while the app is still open.
    r.server
      ..bank = true
      ..launched = true;
    await r.store.refresh();
    await r.settle();
    await r.tap('Checkout');
    expect(r.page, 'details');
  });

  buyer('a price that changed is said before paying', member: true, (r) async {
    r.store.cart = [CartItem(id: '14')];
    fillForm(r);
    await r.open('cart', 'payment');
    r.server.items.firstWhere((i) => i['id'] == 14)['price'] = 2600;
    await r.tap('Pay ₦3,700');
    expect(r.toast, contains('A price has changed'));
    expect(r.server.orders, isEmpty);
    // The page now shows what it costs.
    expect(r.shows('Pay ₦3,800'), isTrue);
    expect(r.enabled('Pay ₦3,800'), isTrue);
  });

  buyer('tapping twice makes one order', member: true, (r) async {
    r.store.cart = [CartItem(id: '14')];
    fillForm(r);
    await r.open('cart', 'payment');
    final b = r.button('Pay ₦3,700');
    await r.t.tap(b);
    await r.t.tap(b, warnIfMissed: false);
    await r.settle();
    expect(r.server.orders, hasLength(1));
  });

  buyer('no answer from the server keeps the cart', member: true, (r) async {
    r.store.cart = [CartItem(id: '14')];
    fillForm(r);
    await r.open('cart', 'payment');
    r.server.broken = const Problem('No connection');
    await r.tap('Pay ₦3,700');
    expect(r.page, 'payment');
    expect(r.store.cartCount, 1);
    expect(r.toast, isNotNull);
    expect(r.enabled('Pay ₦3,700'), isTrue);
  });

  buyer('a large item has no delivery fee, and it’s agreed with the shop', member: true, (r) async {
    await r.go('product', ['13']);
    await r.tap('Add to cart');
    await r.open('cart', 'details');
    r.has(['Too big for our bikes']);
    await r.fill('address', 'Room 12, Unity Hostel');
    expect(total(r), '₦85,000');
    await r.tap('Continue');
    await r.tap('Pay ₦85,000');
    expect(r.server.orders.single.way, 'seller');
  });

  buyer('a closed shop’s things stay in the cart', member: true, (r) async {
    r.server.shut(3);
    await r.store.pullFront();
    await r.go('product', ['15']);
    r.has(['Closed now', 'Opens tomorrow at 9 am']);
    await r.tap('Add to cart');
    r.has(['Added to cart', 'Remind me']);
    r.store.cart.insertAll(0, [CartItem(id: '11', size: '41'), CartItem(id: '14')]);
    fillForm(r);
    await r.tap('View cart');
    r.has(['Closed now', 'Headphones', 'Delivery from 2 shops', '₦2,400', 'Items (2)']);
    // Each open shop says what bringing its things costs.
    expect('₦1,200'.allMatches(r.text), hasLength(2));
    expect(r.shows('Checkout, ₦19,900'), isTrue);
    await r.tap('Remind me');
    expect(r.server.reminds, ['3']);
    expect(r.shows('Reminder on'), isTrue);
    await r.tap('Checkout');
    r.has(['Tobi Gadgets is closed. Its items stay in your cart.']);
    await r.tap('Continue');
    await r.tap('Pay ₦19,900');
    expect(r.page, 'transfer');
    expect({for (final o in r.server.orders) (o.shop['id'], o.fee)}, {(1, 1200), (2, 1200)});
    expect([for (final i in r.store.cart) i.id], ['15']);

    await r.go('cart');
    expect(r.enabled('Opens tomorrow at 9 am'), isFalse);
    r.server.shut(3, false);
    await r.store.pullFront();
    await r.settle();
    expect(r.shows('Checkout, ₦23,200'), isTrue);
  });

  buyer('a shop that closes during checkout', member: true, (r) async {
    r.store.cart = [CartItem(id: '15'), CartItem(id: '14')];
    fillForm(r);
    await r.open('cart', 'payment');
    r.server.shut(3);
    await r.tap('Pay ₦26,900');
    expect(r.toast, contains('Tobi Gadgets is closed'));
    expect(r.server.orders, isEmpty);
    // What's left can still be paid for.
    expect(r.shows('Pay ₦3,700'), isTrue);
    r.server.shut(2);
    await r.tap('Pay ₦3,700');
    r.has(['are closed', 'Your items are still in your cart']);
    await r.tap('Back to your cart');
    expect(r.page, 'cart');
    expect(r.store.cartCount, 2);
  });

  buyer('things from one shop share a delivery', member: true, (r) async {
    r.store.cart = [CartItem(id: '11', size: '41'), CartItem(id: '12', size: '40'), CartItem(id: '14')];
    fillForm(r);
    await r.open('cart', 'payment');
    r.has(['Delivery from 2 shops', '₦2,400']);
    await r.tap('Pay ₦31,900');
    expect({for (final o in r.server.orders) (o.lines.length, o.fee)}, {(2, 1200), (1, 1200)});
  });

  buyer('something that sold out can be changed', (r) async {
    r.store.cart = [CartItem(id: '11', size: '42')];
    ((r.server.items.first['stock']! as List)[1] as Map)['left'] = 0;
    await r.store.pullFront();
    await r.tab('Cart');
    r.has(['Size 42 is sold out']);
    await r.tap('Choose another size');
    await r.tap('41');
    await r.tap('Add to cart');
    expect(r.store.cart.where((i) => !i.gone).single.size, '41');
  });
}
