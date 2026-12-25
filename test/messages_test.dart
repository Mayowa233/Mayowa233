import 'package:malete_marketplace/logic/api.dart';

import 'robot.dart';
import 'scenes.dart';

void main() {
  buyer('asking about an item', member: true, (r) async {
    await r.go('product', ['11']);
    await r.tap('Chat with seller');
    expect(r.page, 'chat');
    r.has(['Fola Footwear', 'Running shoes', '₦15,000']);
    expect(r.enabled('Send'), isFalse);
    await r.fill('message', '   ');
    expect(r.enabled('Send'), isFalse);
    await r.fill('message', 'Do you have <b>size</b> 42?');
    await r.tap('Send');
    r.has(['Do you have <b>size</b> 42?']);
    expect(r.value('message'), '');
    final c = r.server.chats.single;
    expect((c['messages']! as List).single['text'], 'Do you have <b>size</b> 42?');

    r.server.write(c, 'Yes, we have it.');
    await r.news();
    r.has(['Yes, we have it.']);
    expect(c['unread'], 0, reason: 'They were looking at it');
    await r.tap('Add to cart');
    expect(r.page == 'product' || r.sheetOpen || r.store.cartCount == 1, isTrue);
  });

  buyer('a new message counts until it’s read', member: true, (r) async {
    final c = r.server.chat(shop: 1);
    r.server.write(c, 'We have new shoes.');
    await r.news();
    expect(r.shows('Messages, 1 new'), isTrue);
    await r.tap('Messages, 1 new');
    r.has(['Fola Footwear', 'We have new shoes.']);
    await r.tap('Fola Footwear');
    r.has(['We have new shoes.']);
    await r.back();
    await r.back();
    expect(r.shows('Messages, 0 new'), isTrue);
  });

  buyer('a message that didn’t go can be sent again', member: true, (r) async {
    final c = r.server.chat(shop: 1);
    await r.news();
    await r.go('chat', ['${c['id']}']);
    r.server.broken = const Problem('No connection');
    await r.fill('message', 'Are you open?');
    await r.tap('Send');
    r.has(['Are you open?', 'Not sent.']);
    await r.tap('Try again');
    r.hasNot(['Not sent.']);
    expect((c['messages']! as List), hasLength(1));
  });

  buyer('from an order', member: true, (r) async {
    final o = mine(r.server);
    await r.news();
    await r.go('order', [o.ref]);
    await r.tap('Message');
    expect(r.page, 'chat');
    r.has(['Fola Footwear', o.ref]);
    await r.tap(o.ref);
    expect(r.page, 'order');
  });

  buyer('a guest logs in and lands in the chat', (r) async {
    await r.go('product', ['11']);
    await r.tap('Chat with seller');
    expect(r.page, 'login');
    await r.fill('email', Server.email);
    await r.fill('pw', Server.secret);
    await r.enter();
    await r.settle(300);
    expect(r.page, 'chat');
    r.has(['Running shoes']);
    await r.back();
    expect(r.page, 'product');
  });

  buyer('giving up on logging in does not open the chat later', (r) async {
    await r.go('product', ['11']);
    await r.tap('Chat with seller');
    expect(r.nav.next, isNotNull);
    await r.back();
    expect(r.page, 'product');
    expect(r.nav.next, isNull);
  });

  buyer('news leads to what it’s about', member: true, (r) async {
    final o = mine(r.server);
    r.server
      ..tell('Fola Footwear accepted your order', 'We’ll tell you when it’s on the way.', '/my/${o.ref}')
      ..tell('Money back in your wallet', '₦16,200 for MM-20001.', '/wallet', 'money');
    await r.news();
    expect(r.shows('Notifications, 2 new'), isTrue);
    await r.tap('Notifications, 2 new');
    expect(r.store.unreadBells, 0);
    for (final (what, page) in const [('Money back in your wallet', 'wallet'), ('Fola Footwear accepted your order', 'order')]) {
      await r.tap(what);
      expect(r.page, page, reason: what);
      await r.back();
    }
  });
}
