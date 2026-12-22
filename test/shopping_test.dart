import 'package:material_ui/material_ui.dart';

import 'robot.dart';

void main() {
  buyer('filters, sorts and adds shoes', (r) async {
    await r.tab('Categories');
    await r.tap('Shoes');
    expect(r.page, 'list');
    await r.tap('Filter');
    await r.tap('42');
    await r.tap('₦5,000 to ₦10,000');
    r.has(['Show 4 items']);
    await r.tap('Show 4 items');
    r.has(['4 items', 'Size 42']);
    await r.tap('Most popular');
    await r.tap('Lowest price');
    final names = r.text;
    expect(names.indexOf('Wine lace-up shoes'), lessThan(names.indexOf('Olive')));
    await r.tap('Olive');
    expect(r.page, 'product');
    await r.tap('Add to cart');
    r.has(['Choose your size first']);
    expect(r.store.cartCount, 2);
    await r.tap('42');
    await r.tap('Add to cart');
    r.has(['Added to cart', 'View cart (3)']);
    await r.tap('Keep shopping');
    await r.tap('Back');
    expect(r.page, 'list');
    r.has(['4 items']);
  });

  buyer('finds things with a spelling mistake', (r) async {
    await r.tap('Search shoes, gadgets, drinks');
    await r.t.enterText(r.within(find.byType(TextField)), 'runing');
    await r.settle();
    await r.tap('Search');
    r.has(['Showing results for running']);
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

  buyer('browses a shop', (r) async {
    await r.go('shops');
    await r.tap('Fola Wears');
    expect(r.page, 'shop');
    await r.tap('About');
    r.has(['Verified shop']);
    await r.tap('Reviews');
    r.has(['from people who bought from this shop']);
    await r.tap('Follow');
    expect(r.store.following, contains('fola'));
  });

  buyer('reads reviews by stars', (r) async {
    await r.go('product', ['slip']);
    await r.tap('reviews');
    expect(r.page, 'reviews');
    r.has(['Newest reviews']);
  });
}
