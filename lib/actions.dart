import 'package:flutter/services.dart';

import 'data/catalog.dart';
import 'data/models.dart';
import 'data/times.dart';
import 'logic/api.dart';
import 'logic/cart.dart';
import 'logic/chats.dart';
import 'logic/food.dart';
import 'logic/orders.dart';
import 'logic/phone.dart';
import 'logic/server.dart';
import 'nav.dart';
import 'sheets.dart';

/// Things that can be done from more than one page.
extension Actions on Nav {
  void toggleSaved(String id) {
    final on = !store.saved.contains(id);
    on ? store.saved.add(id) : store.saved.remove(id);
    store.changed();
    toast(on ? 'Saved' : 'Removed from saved');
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

  /// Adds at once, or asks for a size first.
  void quickAdd(String id) {
    products[id]!.needsChoice ? sheet((_) => QuickAddSheet(id)) : addNow(id);
  }

  /// False if a size still has to be chosen.
  bool addNow(String id) {
    if (store.addPicked(id) == AddResult.chooseSize) return false;
    close();
    if (top.name != 'chat') {
      final s = shops[products[id]!.shop]!;
      toast(s.open ? 'Added to your cart' : 'Added. ${closedText(s.name, s.opensAt)}', action: 'View cart', onAction: () => go('cart'));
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

  void call(String number) {
    if (number.isEmpty) return toast('There’s no number for them');
    HapticFeedback.lightImpact();
    Phone.call(number);
  }

  /// Asks the Malete team something: in the app for people with an account, and by email for the rest.
  Future<void> askUs([String about = '']) async {
    if (store.who != null) return go('support', [about]);
    const at = 'info@maletemarketplace.tech';
    if (!await Phone.mail(at, about.isEmpty ? 'Help' : about)) await copy(at, 'Our email address');
  }

  /// Does something on the server and says what went wrong, if it did. True if it worked.
  Future<bool> attempt(Future<void> Function() job, {String? done}) async {
    try {
      await wait(job);
      if (done != null) toast(done);
      return true;
    } on Problem catch (p) {
      toast(p.message);
      // Something changed while the page was open, such as a price or an order. Show how it is now.
      if (p.status == 409 || p.status == 404) store.refresh().ignore();
      return false;
    }
  }

  /// Logs in first, if they haven't.
  void loggedIn(VoidCallback then, {String role = ''}) {
    if (store.who != null) return then();
    next = then;
    go('login', [role]);
  }

  /// Opens a chat with a shop about an item, an order, or nothing in particular.
  void talkToShop(String shop, {String? item, String? order}) {
    loggedIn(() {
      final here = staying();
      attempt(() async {
        final id = await store.startChat(shop, item: item, order: order);
        if (here()) go('chat', [id]);
      });
    });
  }

  /// Back to the start of the side they're on. Someone at work goes back to the welcome.
  Future<void> logOut() async {
    final buying = store.side?.buying ?? true;
    Phone.duty(Duty.none);
    await store.logOut();
    fresh();
    if (!buying) return;
    tab('account');
    toast('You’re logged out');
  }

  void buyAgain(Order o) {
    if (o.food) return eatAgain(o);
    final missing = store.buyAgain(o);
    if (missing.length == o.lines.length) return toast('${missing.first.name} is sold out');
    go('cart');
    toast(missing.isEmpty ? 'Added to your cart' : '${missing.first.name} is sold out');
  }

  /// Opens our website inside the app, to open a shop, manage one, or ask to deliver.
  Future<void> openSite(String path, {String? title}) async {
    // The website opens on the same one of their shops.
    if (store.side == Side.shop && store.counter != null && !path.contains('side=')) path += '${path.contains('?') ? '&' : '?'}side=${store.counter!.name}';
    final had = store.who?.json.words('shops') ?? const [];
    final r = await Phone.site(path, pass: store.api.pass, title: title);
    if (r.pass != null && r.pass != store.api.pass) {
      await store.bring(r.pass!);
    } else {
      await store.pullMe();
    }
    // They opened one more shop while they were there.
    final more = Side.values.where((s) => (store.who?.sells(s) ?? false) && !had.contains(s.name)).firstOrNull;
    if (more != null && store.side == Side.shop) stand(more);
    if (r.go != null) return openUrl(r.go!);
    // They made their shop, or asked to deliver, while they were there.
    final role = top.name == 'login' || top.name == 'signup' || top.name == 'apply' ? top.arg(0) : null;
    final side = Side.values.where((s) => s.name == role).firstOrNull;
    final w = store.who;
    if (side != null && w != null) work(side);
  }

  /// Goes to a seller's shop on that side, or offers to open one there.
  Future<void> turnTo(Side s) async {
    if (store.counter == s && store.desks.containsKey(s)) return;
    if (store.desks.containsKey(s)) {
      HapticFeedback.selectionClick();
      return stand(s);
    }
    if (store.who?.paused(s) ?? false) {
      return toast('Your ${s == Side.food ? 'kitchen' : 'shop'} is paused. Reply to our last email so we can sort it out.');
    }
    // It's there, and hasn't come to this phone yet.
    if (store.who?.sells(s) ?? false) return stand(s);
    await sheet((_) => OpenOther(s));
  }

  /// Adds a dish as it comes, or opens it first if something has to be chosen.
  void addDish(Dish d) => d.mustChoose ? go('dish', [d.id]) : addLine(store.plain(d));

  void addLine(FoodLine l, {VoidCallback? then}) {
    final d = dishes[l.dish]!, k = kitchens[d.kitchen]!;
    store.addFood(l);
    HapticFeedback.lightImpact();
    close();
    then?.call();
    if (!k.open) toast('Added. ${closedText(k.name, k.opensAt)}');
  }

  /// Says when a closed shop opens, or stops that.
  void remind(String shop, {required bool on}) =>
      loggedIn(() => attempt(() => store.remind(shop, on: on), done: on ? 'We’ll tell you when they open' : null));

  void eatAgain(Order o) {
    final gone = store.foodAgain(o);
    if (gone.length == o.lines.length) return toast('${gone.first.name} can’t be made right now');
    go('basket');
    if (gone.isNotEmpty) toast('${gone.first.name} can’t be made right now, so it’s not in here');
  }
}
