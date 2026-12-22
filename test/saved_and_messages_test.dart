import 'package:malete_marketplace/actions.dart';
import 'package:malete_marketplace/data/models.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';

/// Long enough for a message to be sent, read and answered.
Future<void> reply(Robot r) async {
  await r.settle(500);
  await r.settle(950);
  await r.settle(1550);
}

Future<void> say(Robot r, String text) async {
  await r.fill('message', text);
  await r.enter(TextInputAction.send);
}

void main() {
  buyer('saved items as a guest', (r) async {
    await r.tab('Saved');
    r.has(['Items (2)', 'Saved on this phone', '₦2,000 less now', '₦18,000', 'Only 1 left']);
    final before = [...r.store.saved];
    await r.tap('Remove Over-ear headphones from saved');
    r.has(['Items (1)']);
    expect(r.toast, 'Over-ear headphones removed');
    await r.tapToast();
    expect([...r.store.saved], before);
    r.has(['Items (2)']);

    final n = r.store.cartCount;
    await r.tap('Add to cart');
    expect(r.store.cartCount, n + 1);
    r.has(['In your cart']);
    await r.tapToast();
    expect(r.page, 'cart');
    await r.back();
    expect(r.page, 'saved');

    await r.go('product', ['mug']);
    await r.tap('Save');
    await r.back();
    r.has(['Stone mug']);
    await r.tap('Stone mug');
    await r.tap('Save');
    await r.back();
    r.hasNot(['Stone mug']);
  });

  buyer('saved items on an account', member: true, (r) async {
    await r.tab('Saved');
    r.has(['Items (5)']);
    await r.tap('Price dropped');
    r.has(['headphones']);
    r.hasNot(['Knit']);
    await r.tap('All');
    // Shoes need a size first.
    final n = r.store.cartCount;
    final knit = find.ancestor(
      of: r.within(find.text('Knit running shoes')),
      matching: find.byWidgetPredicate((w) => w.runtimeType.toString() == 'SavedCard'),
    );
    await r.press(find.descendant(of: knit, matching: find.text('Add to cart')));
    await r.tap('Add to cart');
    r.has(['Choose your size first']);
    expect(r.store.cartCount, n);
    await r.tap('42');
    await r.tap('Add to cart');
    expect(r.store.cartCount, n + 1);
    expect(r.sheetOpen, isFalse);
    // Sold out.
    await r.tap('Tell me when');
    r.has(['We’ll tell you']);
    await r.tap('Game controller, sold out');
    r.has(['Sold out for now', 'We’ll tell you']);
    r.hasNot(['Add to cart']);
    await r.tap('We’ll tell you');
    await r.back();
    r.has(['Tell me when it’s back']);
    // Shops.
    await r.tap('Shops (2)');
    r.has(['Fola Wears', 'new item']);
    await r.go('shop', ['tobi']);
    await r.tap('Follow');
    await r.back();
    r.has(['Shops (3)']);
    await r.tap('Stop following Tobi Gadgets');
    r.has(['Shops (2)']);
    await r.tapToast();
    r.has(['Shops (3)']);
    for (var i = 0; i < 3; i++) {
      await r.tap('Stop following');
    }
    r.has(['No shops yet']);
  });

  buyer('reading messages clears the count', member: true, (r) async {
    expect(r.shows('Messages, 3 new'), isTrue);
    expect(r.shows('Notifications, 3 new'), isTrue);
    await r.tap('Messages, 3 new');
    final t = r.text;
    final order = ['Musa', 'Campus Bags', 'Home Corner', 'Fola Wears', 'Kike'].map(t.indexOf);
    expect(order, isNot(contains(-1)));
    expect([...order], [...order]..sort());
    r.has(['Account number hidden']);
    await r.tap('Fola Wears');
    expect(r.page, 'chat');
    r.has(['Splash slip-ons']);
    await r.back();
    await r.back();
    expect(r.shows('Messages, 1 new'), isTrue);
  });

  buyer('a conversation with a shop', member: true, (r) async {
    r.nav.talkToShop('fola', const About.product('slip'));
    await r.settle();
    r.hasNot(['now asking']);
    await r.tap('What’s your last price?');
    r.has(['Sending']);
    await reply(r);
    r.has(['₦9,500 is our last price']);
    expect(r.shows('What’s your last price?'), isFalse);
    expect(r.enabled('Send'), isFalse);
    await r.fill('message', '   ');
    expect(r.enabled('Send'), isFalse);
    await say(r, 'Which sizes <b>now</b>?');
    await reply(r);
    r.has(['<b>now</b>', 'We have 39, 40, 41, 42, 43, 45.']);
    expect(r.value('message'), '');
    await say(r, 'Do you have size 42?');
    await reply(r);
    await say(r, 'and size 44?');
    await reply(r);
    r.has(['Yes, we have size 42.', 'size 44 is sold out']);
    // The newest message is in view.
    final list = r.t.widget<SingleChildScrollView>(
      r.within(find.byWidgetPredicate((w) => w is SingleChildScrollView && w.reverse)),
    );
    expect(list.controller!.offset, 0);
    await r.tap('Send a photo');
    await r.tap('Take a photo');
    expect(r.toast, 'Sample photo sent');
    await reply(r);
    expect(r.shows('Open photo'), isTrue);

    // Another item in the same chat says so, once.
    r.nav.tab('home');
    r.nav.talkToShop('fola', const About.product('teal'));
    await r.settle();
    expect('You’re now asking about Teal'.allMatches(r.text), hasLength(1));
    r.has(['₦5,500']);
  });

  buyer('typing dots show while a shop answers', member: true, (r) async {
    await r.go('chat', ['fola']);
    await r.tap('Can I collect it today?');
    await r.settle(500);
    await r.settle(950);
    expect(find.bySemanticsLabel('Fola Wears is typing'), findsOneWidget);
    await r.settle(1550);
    expect(find.bySemanticsLabel('Fola Wears is typing'), findsNothing);
  });

  buyer('without a network, a message can be sent again', member: true, (r) async {
    await r.go('messages');
    await r.tap('Fola Wears');
    r.store.offline = true;
    await r.tap('Can I collect it today?');
    await reply(r);
    r.has(['Not sent']);
    await r.back();
    r.has(['!']);
    await r.tap('Fola Wears');
    r.store.offline = false;
    await r.tap('Try again');
    await reply(r);
    r.hasNot(['Not sent']);
    r.has(['near the school gate']);
    // Leaving before the reply leaves it unread.
    await say(r, 'Thank you');
    await r.back();
    await reply(r);
    expect(r.store.chatBy('fola')!.unread, 1);
  });

  buyer('a closed shop, and one that asks for money outside the app', member: true, (r) async {
    await r.go('chat', ['home']);
    r.has(['when they open at 9 am tomorrow']);
    await r.tap('Can I collect it today?');
    await reply(r);
    expect('is closed now'.allMatches(r.text), hasLength(1));
    await r.back();
    await r.go('chat', ['kike']);
    r.has(['Don’t pay outside the app', 'account number hidden']);
    await r.tap('Report this shop');
    expect(r.toast, contains('later'));
    await r.tap('More');
    await r.tap('Mute this chat');
    expect(r.toast, contains('Muted'));
  });

  buyer('texting the rider', member: true, (r) async {
    await r.open('account', 'order', ['a']);
    await r.tap('Text Musa');
    r.has(['Bringing your order', 'Arriving today']);
    await r.tap('Please wait 5 minutes');
    await reply(r);
    r.has(['No problem, I’ll wait.']);
    await r.tap('View order');
    expect(r.page, 'order');
    await r.back();
    await r.back();
    await r.tap('Message');
    r.has(['Fola Wears', 'View order']);
  });

  buyer('a guest logs in and lands in the chat', (r) async {
    await r.go('product', ['pack']);
    await r.tap('Message Campus Bags');
    r.has(['Log in to message Campus Bags']);
    await r.tap('Log in');
    await r.fill('phone', '08030000005');
    await r.fill('pw', 'longenough');
    await r.enter();
    await r.sent();
    await r.settle(300);
    expect(r.page, 'chat');
    r.has(['Canvas backpack']);
    await r.back();
    expect(r.page, 'product');
  });

  buyer('a guest signs up and lands in the chat', (r) async {
    await r.go('product', ['pack']);
    await r.tap('Message Campus Bags');
    await r.tap('Create account');
    await r.fill('name', 'Tobi Ola');
    await r.fill('phone', '08030000006');
    await r.fill('pw', password);
    await r.enter();
    await r.sent();
    await r.code('482915');
    await r.tap('Message Campus Bags');
    await r.settle();
    expect(r.page, 'chat');
    r.has(['We checked the owner', 'Is it still available?']);
  });

  buyer('giving up on logging in does not open the chat later', (r) async {
    await r.go('product', ['pack']);
    await r.tap('Message Campus Bags');
    await r.tap('Log in');
    expect(r.nav.nextTalk, isNotNull);
    await r.back();
    expect(r.page, 'product');
    expect(r.nav.nextTalk, isNull);
  });

  buyer('help works without an account', (r) async {
    await r.go('messages');
    r.has(['Log in to see your messages']);
    await r.tap('Get help');
    r.has(['What do you need help with?']);
    await r.tap('Where is my order?');
    await reply(r);
    r.has(['My orders']);
  });

  buyer('notifications', member: true, (r) async {
    await r.go('notes');
    r.has(['Know when your order is close']);
    await r.tap('Not now');
    r.hasNot(['Know when']);
    await r.tap('Price dropped by');
    expect(r.page, 'product');
    r.has(['headphones']);
    await r.back();
    expect(r.store.unreadNotes, 2);
    for (final (what, page) in [
      ('Musa is on', 'order'),
      ('sent you a photo', 'chat'),
      ('New at Campus', 'product'),
    ]) {
      await r.tap(what);
      expect(r.page, page, reason: what);
      await r.back();
    }
    await r.tap('Mark all as read');
    expect(r.store.unreadNotes, 0);
    r.hasNot(['Mark all']);
    await r.tap('Choose what we tell you about');
    r.has(['off on this phone']);
    await r.tap('Shops you follow');
    expect(r.store.tellAbout['shops'], isTrue);
    await r.tap('Turn on');
    r.hasNot(['off on this phone']);
    await r.back();
    expect(r.page, 'notes');
  });

  buyer('nothing to notify a new account about', (r) async {
    r.store.saved.clear();
    r.store.enter(User(name: 'New', phone: '08030000001'));
    await r.open('home', 'notes');
    r.has(['Nothing new']);
  });
}
