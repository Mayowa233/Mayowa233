import 'package:flutter/services.dart';

import 'data/catalog.dart';
import 'data/models.dart';
import 'logic/cart.dart';
import 'logic/chats.dart';
import 'logic/food.dart';
import 'logic/orders.dart';
import 'nav.dart';
import 'sheets.dart';

/// Things that can be done from more than one page.
extension Actions on Nav {
  void later(String what) {
    close();
    toast('$what will be designed later');
  }

  void toggleSaved(String id) {
    final on = !store.saved.contains(id);
    on ? store.saved.add(id) : store.saved.remove(id);
    store.changed();
    toast(on
        ? (store.user != null ? 'Saved' : 'Saved. No account needed.')
        : 'Removed from saved');
  }

  void unsave(String id) {
    final before = {...store.saved};
    store.saved.remove(id);
    store.changed();
    toast('${products[id]!.name} removed', action: 'Undo', onAction: () {
      store.saved = before;
      store.changed();
    });
  }

  void toggleFollow(String shop) {
    store.following.remove(shop) || store.following.add(shop);
    store.changed();
  }

  void unfollow(String shop) {
    store.following.remove(shop);
    store.changed();
    toast('You stopped following ${shops[shop]!.name}', action: 'Undo', onAction: () {
      store.following.add(shop);
      store.changed();
    });
  }

  void tellMeWhenBack(String id) {
    final on = store.tellMe.add(id);
    if (!on) store.tellMe.remove(id);
    store.changed();
    toast(on ? 'We’ll tell you when it’s back' : 'We won’t tell you about this one');
  }

  /// Adds at once, or asks for a size and colour first.
  void quickAdd(String id) =>
      products[id]!.needsChoice ? sheet((_) => QuickAddSheet(id)) : addNow(id);

  /// False if a size still has to be chosen.
  bool addNow(String id) {
    if (store.addPicked(id) == AddResult.chooseSize) return false;
    close();
    if (top.name != 'chat') {
      toast('Added to your cart', action: 'View cart', onAction: () => go('cart'));
    }
    return true;
  }

  Future<void> copy(String value, String what) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      toast('$what copied');
    } catch (_) {
      toast('Press and hold the number to copy it');
    }
  }

  // Calls are only shown for now: the numbers in the samples belong to nobody.
  void call(String name) => toast('Calling $name');

  /// Opens a chat with a shop. Asking about an order works without an account.
  void talkToShop(String shop, [About? about]) {
    if (store.user == null && about?.order == null) {
      sheet((_) => LogInToChatSheet(shop, about));
      return;
    }
    go('chat', [store.startShopChat(shop, about)]);
  }

  void talkToRider(String name, String order) =>
      go('chat', [store.startChat(ChatKind.rider, 'musa', name, About.order(order)).id]);

  void talkToUs() =>
      go('chat', [store.startChat(ChatKind.help, 'help', 'Malete Marketplace').id]);

  void buyAgain(Order o) {
    final missing = store.buyAgain(o);
    if (missing.isEmpty) {
      go('cart');
      return toast(o.items.length > 1
          ? 'Added to your cart'
          : '${products[o.items.first.id]!.name} is in your cart');
    }
    final m = missing.first, p = products[m.id]!;
    final why = m.size == null ? 'sold out' : 'sold out in size ${m.size}';
    if (missing.length == o.items.length) {
      go('product', [m.id]);
      return toast(m.size == null || p.sold
          ? '${p.name} is sold out'
          : 'Size ${m.size} is sold out. Choose another.');
    }
    go('cart');
    toast('${p.name} is $why');
  }

  /// Adds a dish as it comes, or opens it first if something has to be chosen.
  void addDish(Dish d) => d.mustChoose ? go('dish', [d.id]) : addLine(store.plain(d));

  /// False if the order is from another kitchen. Asks what to do about that.
  bool addLine(FoodLine l, {VoidCallback? then}) {
    if (store.addFood(l)) {
      HapticFeedback.lightImpact();
      close();
      then?.call();
      return true;
    }
    sheet((_) => OtherKitchenSheet(l, then));
    return false;
  }

  void eatAgain(FoodOrder o) {
    final gone = store.foodAgain(o);
    if (gone.length == o.lines.length) return toast('${gone.first.name} can’t be made right now');
    go('plate');
    if (gone.isNotEmpty) toast('${gone.first.name} can’t be made right now, so it’s not in here');
  }

  void openNote(Note n) {
    store.openNote(n);
    go(n.page, [n.arg]);
  }
}
