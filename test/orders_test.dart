import 'package:malete_marketplace/data/models.dart';

import 'robot.dart';

void guestForm(Robot r) => r.store.form
  ..name = 'Tobi Ola'
  ..phone = '0805 123 4567'
  ..address = 'Block C, room 4'
  ..ready = true;

void main() {
  buyer('following every kind of order', member: true, (r) async {
    await r.tab('Account');
    r.has(['3 still to come']);
    await r.tap('My orders');
    r.has([
      'Arriving today, by 10:30 am', 'Pullover hoodie', 'Check it, then give this code', 'Ready to collect', //
      'Running late', 'Now arriving today, by 2 pm', 'Delivered 11 December', 'and 1 more',
      '₦11,500', 'Cancelled 20 November', 'Refunded ₦13,200',
    ]);

    // On its way: it can be called, not cancelled.
    await r.tap('Pullover hoodie');
    r.has(['Check your item first', '7\n3\n6\n5', 'can’t be cancelled now']);
    expect(r.shows('Cancel order'), isFalse);
    await r.tap('Call Musa');
    expect(r.toast, 'Calling Musa');
    await r.tap('Show the next step');
    r.has(['Delivered today, 9:41 am', 'keeping your money until', 'Paid by transfer']);
    r.hasNot(['Check your item first']);
    expect(r.shows('Buy again'), isTrue);

    // Something is wrong, so the shop isn't paid.
    await r.tap('Report a problem');
    expect(r.enabled('Report it'), isFalse);
    await r.tap('It’s damaged');
    await r.tap('Report it');
    r.has(['We’re looking into it', 'We haven’t paid Fola Wears', 'You reported a problem: It’s damaged']);
    expect(r.shows('Report a problem'), isFalse);
    await r.back();
    r.has(['Delivered today']);

    // To collect: the code shows, and collecting needs no confirming.
    await r.tap('Leather clutch purse');
    r.has(['Check it at the shop first', 'Free', '4\n8\n2\n1']);
    await r.tap('Show the next step');
    r.has(['Collected today']);
    r.hasNot(['Check it at the shop first']);
    await r.back();

    // Late: it can still be cancelled, and the refund stays on the page.
    await r.tap('Knit running shoes');
    r.has(['It was due yesterday, by 6 pm']);
    await r.tap('Cancel order');
    r.has(['₦16,200 goes back']);
    r.hasNot(['other shop']);
    await r.tap('I changed my mind');
    await r.tap('Keep order');
    r.hasNot(['Order cancelled']);
    await r.tap('Cancel order');
    await r.tap('Cancel order');
    r.has(['Order cancelled', 'by tomorrow, 9:41 am', 'Being refunded']);
    r.hasNot(['Delivering to']);
    await r.back();
    r.hasNot(['Still to come']);
    r.has(['Refund of ₦16,200']);
    await r.back();
    r.hasNot(['still to come']);
  });

  buyer('an old order can be bought again but not reported', member: true, (r) async {
    await r.open('account', 'order', ['d']);
    r.has(['ended on 13 December', 'We paid Fola Wears']);
    expect(r.shows('Report a problem'), isFalse);
    final n = r.store.cartCount;
    await r.tap('Buy again');
    expect(r.page, 'cart');
    expect(r.store.cartCount, n + 2);
  });

  buyer('an order from two shops, as a guest', (r) async {
    guestForm(r);
    r.store.setWay('tobi', Way.pickup);
    r.store.placeOrder();
    await r.open('placed');
    await r.tap('Track order');
    expect(r.page, 'orders');
    r.has(['Splash slip-ons', 'Wireless earbuds']);
    await r.tap('Splash slip-ons');
    r.has([
      'Arrives today, by 6 pm', 'Block C, room 4', '₦10,700', 'MM-20418', 'Also in this order', //
    ]);
    await r.tap('Wireless earbuds');
    await r.settle();
    r.has(['Collect today, from 12 pm', 'Your code', '₦11,500']);
    expect(r.pages, ['placed', 'orders', 'order']);
    for (final step in ['has filmed it', 'Ready to collect', 'Collected today']) {
      await r.tap('Show the next step');
      r.has([step]);
    }
    await r.back();
    await r.tap('Splash slip-ons');
    await r.tap('Cancel order');
    r.has(['other shop']);
    await r.tap('Cancel order');
    r.has(['Order cancelled']);

    // Signing up with that number moves the orders into the account.
    r.store.auth.addAll({
      'name': 'Tobi Ola', 'phone': '0805 123 4567', 'hash': hashPassword(password), //
    });
    await r.open('account', 'code', ['signup']);
    await r.code('482915');
    expect(r.page, 'inside');
    await r.open('account', 'orders');
    r.has(['Splash slip-ons']);
    r.hasNot(['Pullover']);
    r.store.logOut();
    await r.open('account', 'orders');
    r.has(['No orders on this phone']);

    // The next order has the next number, and its own code.
    r.store.cart = [CartItem(id: 'mug')];
    guestForm(r);
    r.store.placeOrder();
    await r.open('placed');
    r.has(['MM-20419']);
    await r.tap('Track order');
    expect(r.page, 'order');
    r.has(['Only give it to the driver after']);
    await r.tap('Cancel order');
    r.has(['₦4,400 goes back']);
    await r.tap('Cancel order');
    r.has(['Being refunded']);
    await r.back();
    expect(r.page, 'placed');
  });

  buyer('finding an order with its number', (r) async {
    await r.tab('Account');
    await r.tap('Find an order');
    await r.tap('Find order');
    r.has(['Enter the order number', '11-digit']);
    await r.fill('no', '12');
    await r.fill('phone', '080');
    await r.tap('Find order');
    r.has(['look like MM-20397']);
    await r.fill('no', 'mm 20397');
    await r.fill('phone', phone);
    await r.enter();
    await r.sent();
    expect(r.page, 'code');
    r.has(['was used for that order']);
    await r.code('482915');
    expect(r.page, 'order');
    r.has(['MM-20397']);
    await r.back();
    expect(r.page, 'account');
    r.has(['See your orders']);
  });

  buyer('a new account has no orders', (r) async {
    r.store.enter(User(name: 'New Person', phone: '08030000001'));
    await r.open('account', 'orders');
    r.has(['No orders yet']);
    await r.tap('Start shopping');
    expect(r.page, 'home');
  });
}
