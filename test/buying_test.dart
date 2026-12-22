import 'package:malete_marketplace/data/models.dart';

import 'robot.dart';

String total(Robot r) => RegExp(r'Total\n(₦[\d,]+)').allMatches(r.text).last[1]!;

Future<void> typeDetails(Robot r) async {
  await r.fill('name', 'Aisha Bello');
  await r.fill('phone', '08030000000');
  await r.fill('address', 'Room 12, Unity Hostel');
}

void main() {
  buyer('cart sums, limits, removing and undoing', (r) async {
    await r.tab('Cart');
    expect(total(r), '₦22,000');
    await r.tap('One more Splash slip-ons');
    expect(total(r), '₦31,500');
    await r.tap('One more Splash slip-ons');
    r.has(['Only 3 left']);
    expect(r.enabled('One more Splash slip-ons'), isFalse);
    await r.tap('Remove Wireless earbuds');
    expect(total(r), '₦29,000');
    r.has(['Wireless earbuds removed']);
    await r.tap('Undo');
    expect(total(r), '₦41,000');
    await r.tap('One less Splash slip-ons');
    await r.tap('One less Splash slip-ons');
    expect(r.enabled('One less Splash slip-ons'), isFalse);
    await r.tap('Save Wireless earbuds for later');
    r.has(['Wireless earbuds moved to saved']);
    expect(total(r), '₦10,000');
    expect(r.store.saved, contains('buds'));
    await r.tap('Undo');
    expect(total(r), '₦22,000');
    expect(r.store.saved, isNot(contains('buds')));
  });

  buyer('a removed item is gone after leaving the cart', (r) async {
    await r.tab('Cart');
    await r.tap('Remove Wireless earbuds');
    await r.tab('Home');
    expect(r.store.cart, hasLength(1));
  });

  buyer('checkout finds mistakes, and pickup needs no address', (r) async {
    await r.tab('Cart');
    await r.tap('Checkout');
    expect(r.page, 'details');
    r.has(['2 hr 19 min', 'Today, 20 December, by 6 pm']);
    await r.tap('Go to payment');
    expect(r.page, 'details');
    r.has(['Enter your full name', 'Enter an 11-digit number', 'Tell the rider where to bring it']);
    await r.fill('name', 'Aisha Bello');
    await r.fill('phone', '080300');
    await r.tap('Go to payment');
    r.hasNot(['Enter your full name']);
    r.has(['Enter an 11-digit number']);
    await r.tap('Pick up', at: 0);
    expect(total(r), '₦21,500');
    expect(r.value('name'), 'Aisha Bello');
    await r.tap('Pick up', at: 1);
    expect(total(r), '₦21,000');
    expect(r.field('address'), findsNothing);
    r.has(['Who is collecting?']);
    await r.tap('Delivery', at: 1);
    await r.fill('phone', '+234 803 000 0000');
    await r.fill('address', 'Room 12, Unity Hostel');
    await r.tap('Add a note for the rider');
    await r.fill('note', 'Call first <b>');
    await r.enter();
    expect(r.page, 'payment');
    r.has(['Call first <b>']);
    // Paying later, one part at the door and one at the shop.
    await r.tap('Pay when you get it');
    r.has(['₦9,500', '₦12,000', 'At the door or at the shop']);
    expect(total(r), '₦21,500');
    await r.back();
    expect(r.page, 'details');
    expect(r.field('name'), findsNothing);
    await r.tap('Go to payment');
    await r.tap('Place order');
    expect(r.page, 'placed');
    r.has(['in 2 parts', 'Pay ₦9,500', 'Pay ₦12,000', '4821', 'Both shops have']);
    await r.tap('Keep shopping');
    expect(r.page, 'home');
    expect(r.store.cartCount, 0);
    await r.tab('Cart');
    r.has(['Your cart is empty']);
  });

  buyer('bank transfer', (r) async {
    await r.tab('Cart');
    await r.tap('Remove Splash slip-ons');
    await r.tap('Checkout');
    await typeDetails(r);
    await r.tap('Go to payment');
    await r.tap('Bank transfer');
    await r.tap('Get account number');
    expect(r.page, 'transfer');
    r.has(['Send exactly', '₦12,000', '0123 456 789', 'Waiting for your transfer']);
    final before = r.text;
    await r.settle(2000);
    expect(r.text, isNot(before), reason: 'The time left counts down');
    await r.tap('I’ve sent the money');
    r.has(['Checking with the bank']);
    await r.settle(2000);
    expect(r.page, 'placed');
    r.has(['by transfer', 'The shop has']);
  });

  buyer('a slow bank', (r) async {
    await r.open('cart', 'details');
    await typeDetails(r);
    await r.tap('Go to payment');
    await r.tap('Get account number');
    r.store.offline = true;
    await r.tap('I’ve sent the money');
    await r.settle(2000);
    r.has(['We haven’t seen it yet', 'Get help']);
    await r.tap('Check again');
    await r.settle(2000);
    expect(r.page, 'placed');
  });

  buyer('leaving while the bank is checked does not place the order', (r) async {
    await r.open('cart', 'details');
    await typeDetails(r);
    await r.tap('Go to payment');
    await r.tap('Get account number');
    await r.tap('I’ve sent the money');
    await r.back();
    await r.settle(2500);
    expect(r.page, 'payment');
    expect(r.store.mine, isEmpty);
  });

  buyer('tapping Place order twice makes one order', (r) async {
    await r.open('cart', 'details');
    await typeDetails(r);
    await r.tap('Go to payment');
    await r.tap('Pay on delivery');
    final b = r.button('Place order');
    await r.t.tap(b);
    await r.t.tap(b, warnIfMissed: false);
    await r.settle();
    expect(r.store.madeCount, 1);
  });

  buyer('an item that sold out is not charged, and can be replaced', (r) async {
    r.store.cart.first.gone = true;
    await r.tab('Cart');
    expect(total(r), '₦12,000');
    r.has(['Size 41 sold out']);
    await r.tap('Choose another size');
    await r.tap('42');
    await r.tap('Add to cart');
    await r.tap('View cart');
    r.hasNot(['sold out']);
    expect(total(r), '₦22,000');
  });

  buyer('emptying the cart during checkout goes back to the cart', (r) async {
    await r.open('cart', 'details');
    r.store.cart.clear();
    r.store.changed();
    await r.settle();
    await r.back();
    expect(r.page, 'cart');
  });

  buyer('after noon, delivery is tomorrow', at: DateTime(2026, 12, 20, 14, 10), (r) async {
    await r.open('cart', 'details');
    r.has(['Tomorrow, 21 December, by 1 pm']);
    r.hasNot(['Order in the next']);
  });

  buyer('over the new year', at: DateTime(2026, 12, 31, 19, 30), (r) async {
    await r.open('cart', 'details');
    r.has(['Tomorrow, 1 January, from 11 am']);
  });

  test('delivery is charged for each shop', () async {
    expect(deliveryFee, 500);
    expect(Way.values, hasLength(2));
  });

  buyer('typing works in every box', (r) async {
    await r.open('cart', 'details');
    await typeDetails(r);
    await r.enter(TextInputAction.next);
    expect(r.value('phone'), '0803 000 0000');
  });
}
