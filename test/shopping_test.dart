import 'package:malete_marketplace/data/catalog.dart';
import 'package:malete_marketplace/logic/search.dart';
import 'package:malete_marketplace/widgets/pic.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'robot.dart';

void main() {
  buyer('filters, sorts and adds shoes', (r) async {
    await r.tab('Categories');
    await r.tap('Shoes');
    expect(r.page, 'list');
    r.has(['2 items']);
    await r.tap('Filter');
    await r.tap('40');
    await r.tap('Show 1 item');
    r.has(['1 item', 'Classic slip-on', 'Size 40']);
    r.hasNot(['Running shoes']);
    await r.tap('Classic slip-on');
    expect(r.page, 'product');
    await r.tap('Add to cart');
    r.has(['Choose your size first']);
    expect(r.store.cartCount, 0);
    await r.tap('40');
    await r.tap('Add to cart');
    r.has(['Added to cart', 'View cart (1)']);
    await r.tap('Keep shopping');
    await r.tap('Back');
    expect(r.page, 'list');
    r.has(['1 item']);
  });

  buyer('cheapest first', (r) async {
    await r.go('list', ['Shoes']);
    await r.tap('Most popular');
    await r.tap('Lowest price');
    final now = r.text;
    expect(now.indexOf('Classic slip-on'), lessThan(now.indexOf('Running shoes')));
  });

  buyer('finds things with a spelling mistake', (r) async {
    await r.tap('Search shoes, gadgets, drinks');
    await r.t.enterText(r.within(find.byType(TextField)), 'runing');
    await r.settle();
    r.has(['Did you mean running?']);
    await r.tap('Search');
    expect(r.page, 'list');
    r.has(['Running shoes']);
    expect(r.store.recent.first, 'runing');
  });

  buyer('says so when nothing is found', (r) async {
    await r.go('search');
    await r.t.enterText(r.within(find.byType(TextField)), 'drone');
    await r.enter();
    expect(r.page, 'none');
    r.has(['No results for “drone”']);
    await r.back();
    expect(r.page, 'home');
  });

  buyer('a shop: about, reviews and following', (r) async {
    await r.go('shops');
    await r.tap('Fola Footwear');
    expect(r.page, 'shop');
    await r.tap('About');
    r.has(['Good things at a fair price.', 'Open now', 'Every day, 9 am to 8 pm']);
    await r.tap('Reviews');
    r.has(['Very comfortable, and it came the same day.']);
    await r.tap('Follow');
    expect(r.store.following, contains('1'));
    await r.open('saved');
    await r.tap('Shops');
    r.has(['Fola Footwear']);
    await r.tap('Stop following Fola Footwear');
    r.has(['No shops yet']);
  });

  buyer('reviews by stars', (r) async {
    await r.go('product', ['11']);
    await r.tap('4.5 (2 reviews)');
    expect(r.page, 'reviews');
    r.has(['Musa', 'Grace']);
    await r.tap('1 review with 4 stars');
    r.has(['Grace']);
    r.hasNot(['Musa']);
  });

  buyer('saving things for later', (r) async {
    await r.tap('Save Running shoes');
    expect(r.store.saved, {'11'});
    await r.tab('Saved');
    r.has(['Running shoes', '₦15,000']);
    await r.tap('Remove Running shoes from saved');
    expect(r.toast, 'Running shoes removed');
    await r.tapToast();
    expect(r.store.saved, {'11'});
  });

  buyer('sold out', (r) async {
    await r.go('product', ['16']);
    r.has(['Sold out for now']);
    expect(r.shows('Add to cart'), isFalse);
    expect(r.enabled('Sold out'), isFalse);
  });

  testWidgets('samples can be looked at, not bought', (t) async {
    final r = await Robot.start(t, server: Server(stocked: false), member: true);
    r.has(['Sample']);
    final p = products.values.first;
    expect(p.sample, isTrue);
    await r.go('product', [p.id]);
    r.has(['A sample of what shops sell here', 'No reviews yet']);
    await r.tap('Add to cart');
    expect(r.store.cartCount, 0);
    expect(r.toast, contains('sample'));
    await r.tap('Chat with seller');
    expect(r.toast, 'This shop is only a sample');
    expect(r.page, 'product');
  });

  testWidgets('samples leave once there’s something real', (t) async {
    final s = Server(stocked: false);
    final r = await Robot.start(t, server: s);
    r.has(['Fola Wears', 'Sample']);
    s.stock();
    await r.store.pullFront();
    await r.settle();
    r.has(['Fola Footwear']);
    r.hasNot(['Fola Wears', 'Sample']);
  });

  testWidgets('small spelling mistakes still find things', (t) async {
    await Robot.start(t, server: Server(stocked: false));
    for (final typed in ['sneker', 'snekers', 'runing', 'bakpack', 'hedphones']) {
      expect(search(typed).items, isNotEmpty, reason: typed);
    }
    expect(search('drone').items, isEmpty);
  });

  test('every picture named in the catalogue is in the app', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final files = manifest.listAssets().toSet();
    for (final p in sampleProducts.values) {
      for (final n in {...p.photos(), for (var c = 0; c < p.colours.length; c++) ...p.photos(c)}) {
        expect(files, contains('assets/img/$n.webp'), reason: p.id);
      }
      expect(sampleShops, contains(p.shop));
      expect(categories.map((c) => c.name), contains(p.cat));
    }
  });

  test('every sample dish has a photo, a kitchen and a kind', () {
    for (final d in sampleDishes.values) {
      expect(imgSizes, contains(d.picture), reason: d.id);
      expect(sampleKitchens, contains(d.kitchen), reason: d.id);
      expect([for (final k in foodKinds) k.$1], containsAll(d.kinds), reason: d.id);
    }
  });
}
