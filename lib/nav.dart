import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/models.dart';
import 'logic/cart.dart';
import 'logic/orders.dart';
import 'logic/phone.dart';
import 'logic/store.dart';
import 'theme.dart';

/// The tabs of each side: page name, label, icon.
const tabs = [
  ('home', 'Home', 'home'),
  ('categories', 'Categories', 'cat'),
  ('saved', 'Saved', 'heart'),
  ('cart', 'Cart', 'cart'),
  ('account', 'Account', 'me'),
];
const foodTabs = [
  ('fhome', 'Home', 'pot'),
  ('fsearch', 'Search', 'se'),
  ('forders', 'Orders', 'bill'),
  ('faccount', 'Account', 'me'),
];
const shopTabs = [
  ('today', 'Today', 'home'),
  ('sales', 'Orders', 'bag'),
  ('messages', 'Messages', 'msg'),
  ('desk', 'Account', 'me'),
];
const rideTabs = [
  ('rides', 'Deliveries', 'bike'),
  ('earned', 'Earnings', 'cash'),
  ('rider', 'Account', 'me'),
];
List<(String, String, String)> tabsOf(Side s) => switch (s) {
  Side.market => tabs,
  Side.food => foodTabs,
  Side.shop => shopTabs,
  Side.ride => rideTabs,
};

/// Pages that are only in one place. The rest are the marketplace's.
const _only = {
  Side.food: {'fhome', 'fsearch', 'forders', 'faccount', 'kitchen', 'dish', 'plate', 'fwhere'},
  Side.shop: {'today', 'sales', 'sale', 'record', 'desk'},
  Side.ride: {'rides', 'job', 'earned', 'rider'},
};

/// Pages that open wherever you are, in its colours.
const _sharedPages = {
  'edit', 'addresses', 'addr', 'settings', 'password', 'delacc', 'help', 'topic', 'answer', //
  'chat', 'messages', 'notes', 'wallet', 'cashout', 'order', 'transfer', 'alerts', //
  ...wordPages, ...authPages,
};

/// Where the food order so far is shown at the bottom.
const _withPlate = {'fhome', 'fsearch', 'kitchen'};

/// Pages that have to be fetched. Without a connection, one that wasn't open before has to wait.
const _fetched = {
  'list', 'search', 'none', 'product', 'reviews', 'shop', 'shops', 'payment', 'cashout', //
  'kitchen', 'dish', 'signup', 'login', 'code', 'forgot', 'record',
};

/// Pages used to log in. Leaving them goes back to whatever came before.
const authPages = {'signup', 'login', 'code', 'forgot', 'newpass', 'apply'};

const _withoutTabs = {
  'search', 'product', 'reviews', 'details', 'payment', 'transfer', 'order', 'chat', //
  'edit', 'addr', 'password', 'delacc', 'wallet', 'cashout', 'alerts', ...wordPages, ...authPages, //
  'kitchen', 'dish', 'plate', 'fwhere', 'sale', 'record', 'job',
};

/// Can be read half way through joining.
const wordPages = {'terms', 'privacy'};

/// One open page. Pages under it stay alive, so Back returns to the same spot.
class Entry {
  Entry(this.name, this.args, {this.slide = false});
  static int _count = 0;

  final String name;
  final List<String> args;
  final bool slide;
  final Key key = ValueKey('page${_count++}');

  late bool settled = !slide;
  bool leaving = false;

  /// Replaced by the page above, and removed once that one has slid in.
  bool replaced = false;

  /// Opened without a connection. It shows when there is one.
  bool waits = false;

  /// Set by pages with a form, so Back can ask before losing changes.
  bool Function()? dirty;
  VoidCallback? save;

  String? arg(int i) => i < args.length ? args[i] : null;
}

class ToastMessage {
  const ToastMessage(this.text, {this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;
}

/// Moving to the other side: a circle grows from where it was tapped until it fills the screen.
class Crossing {
  const Crossing(this.from, this.at, this.radius);

  /// The side being left, or null for the page that asks which one to open.
  final Side? from;
  final Offset at;
  final double radius;
}

/// Which pages are open, plus sheets and short messages.
class Nav extends ChangeNotifier {
  Nav(this.store) {
    if (store.side != null) _visited.add(store.side!);
    store.isReading = (id) => top.name == 'chat' && top.arg(0) == id;
  }

  final Store store;
  final root = GlobalKey<NavigatorState>();

  /// Each side keeps its own pages, so switching back returns to the same spot.
  final _stacks = {for (final s in Side.values) s: [Entry(tabsOf(s).first.$1, const [])]};
  final _visited = <Side>{};
  Side get side => store.side ?? Side.market;
  List<Entry> get stack => stackOf(side);
  List<Entry> stackOf(Side s) => _stacks[s]!;

  /// Sides that have been opened. The other one isn't built until it's needed.
  /// Work is only there while someone is at it.
  bool visited(Side s) => s == side || s.buying && _visited.contains(s);

  /// Set when the food search is opened to type in it straight away.
  bool typing = false;

  /// Nobody has picked a side yet, and no page for logging in is open.
  bool get choosing => store.side == null && top.name == 'home';
  Crossing? crossing;

  final toastNow = ValueNotifier<ToastMessage?>(null);
  Timer? _toastTimer;

  /// What to do after logging in, such as opening a chat or paying.
  VoidCallback? next;

  Entry get top => topOf(side);
  Entry topOf(Side s) => stackOf(s).lastWhere((e) => !e.leaving);
  Entry? get under => underOf(side);
  Entry? underOf(Side s) {
    final l = stackOf(s).where((e) => !e.leaving && !e.replaced).toList();
    return l.length > 1 ? l[l.length - 2] : null;
  }

  String tabOf(Side s) => stackOf(s).first.name;
  static bool hasTabs(Entry e) => !_withoutTabs.contains(e.name);
  bool get showsTabs => hasTabs(top);
  bool get atRoot => stack.length == 1 && top.name == _here('home');

  /// The bar with the food order so far belongs on this page.
  bool showsPlate(Entry e) => _withPlate.contains(e.name) && store.food.isNotEmpty;

  /// Home and Account are different pages on each side.
  String _here(String name) => switch (name) {
    'home' => tabsOf(side).first.$1,
    'account' => tabsOf(side).last.$1,
    _ => name,
  };

  /// Moves to the side a page belongs to, if it's the other one.
  void _sideFor(String name) {
    final own = Side.values.where((s) => _only[s]?.contains(name) ?? false).firstOrNull;
    final to = own ?? (_sharedPages.contains(name) || store.side == null ? side : Side.market);
    if (to != side) _settle(to);
  }

  void _settle(Side to) {
    store.side = to;
    _visited.add(to);
    store.keep();
  }

  /// Switches sides, with a circle growing from [from]. [radius] is how big it is already.
  void cross(Side to, {Offset? from, double radius = 23}) {
    if (store.side == to) return;
    close();
    _unfocus();
    hideToast();
    final before = store.side, c = root.currentContext;
    _settle(to);
    crossing = from == null || c == null || calm(c) ? null : Crossing(before, from, radius);
    notifyListeners();
  }

  void crossed() {
    crossing = null;
    notifyListeners();
  }

  void go(String name, [List<String> args = const []]) {
    close();
    _unfocus();
    name = _here(name);
    _sideFor(name);
    stack.removeWhere((e) => e.leaving);
    final e = Entry(name, args, slide: true), what = '$name ${args.join(' ')}';
    if (!store.offline) _had.add(what);
    e.waits = store.offline && _fetched.contains(name) && !_had.contains(what);
    stack.add(e);
    notifyListeners();
  }

  /// Pages that were open while there was a connection.
  final _had = <String>{};

  /// Opens a tab, with nothing over it.
  void tab(String name) {
    close();
    _unfocus();
    name = _here(name);
    _sideFor(name);
    if (stack.any((e) => e.name == 'cart')) store.tidyCart();
    stack
      ..clear()
      ..add(Entry(name, const []));
    notifyListeners();
  }

  /// Opens a page in place of this one.
  void swap(String name, [List<String> args = const []]) {
    final old = top;
    go(name, args);
    old.replaced = true;
  }

  void back({bool drop = false}) {
    if (!drop && (top.dirty?.call() ?? false)) {
      askToSave?.call();
      return;
    }
    close();
    _unfocus();
    if (stack.where((e) => !e.leaving).length < 2) return tab('home');
    if (top.name == 'cart') store.tidyCart();
    top.leaving = true;
    if (!authPages.contains(top.name) && !wordPages.contains(top.name)) next = null;
    if (const {'payment', 'details'}.contains(top.name) && store.live.isEmpty) return tab('cart');
    if (top.name == 'plate' && store.food.isEmpty) return tab('fhome');
    notifyListeners();
  }

  /// Shows the "Save your changes?" sheet. Set by the app, which knows how to draw it.
  VoidCallback? askToSave;

  /// Drops the page on top at once, without an animation.
  void pop() {
    stack.remove(top);
    notifyListeners();
  }

  /// Done logging in: back to where they were, and on with what they wanted to do.
  void leave([String? message]) {
    _unfocus();
    stack.removeWhere((e) => e.leaving || e.replaced);
    while (stack.isNotEmpty && authPages.contains(stack.last.name)) {
      stack.removeLast();
    }
    if (stack.isEmpty || stack.last.name == _here('account')) {
      final to = _here(stack.isEmpty ? 'home' : 'account');
      stack
        ..clear()
        ..add(Entry(to, const []));
    }
    notifyListeners();
    if (message != null) toast(message);
    final go = next;
    next = null;
    go?.call();
  }

  /// Opens someone's shop or their deliveries, or the page that gets them there.
  void work(Side s) {
    final w = store.who;
    if (w == null) return go('login', [s.name]);
    if (s == Side.shop ? !w.shop : w.biker == null) return go('apply', [s.name]);
    // The page for logging in shouldn't be waiting on the side they came from.
    stack.removeWhere((e) => authPages.contains(e.name));
    if (stack.isEmpty) stack.add(Entry(_here('home'), const []));
    _stacks[s] = [Entry(tabsOf(s).first.$1, const [])];
    store.started = store.welcomed = true;
    cross(s);
    Phone.askAlerts().ignore();
  }

  /// Opens the page an alert or a link is about. Addresses are the website's, so both can use them.
  void openUrl(String url) {
    Phone.hush();
    final u = Uri.tryParse(url);
    if (u == null) return;
    // malete://orders/MM-1 has "orders" where a website's name would be.
    final parts = [if (u.scheme == 'malete' && u.host.isNotEmpty) u.host, ...u.pathSegments]
      ..removeWhere((p) => p.isEmpty);
    final what = parts.firstOrNull ?? '', id = parts.length > 1 ? parts[1] : null;
    final w = store.who;
    if (w == null) {
      if (const {'orders', 'chats', 'sales', 'today', 'items', 'verify'}.contains(what)) return _begin(() => work(Side.shop));
      if (what == 'drive') return _begin(() => work(Side.ride));
      return;
    }
    switch (what) {
      case 'orders' || 'chats' || 'sales' || 'today' || 'items' || 'verify' when w.shop:
        _begin(() {
          if (side != Side.shop) work(Side.shop);
          tab(what == 'orders' ? 'sales' : what == 'chats' ? 'messages' : 'today');
          if (id != null) go(what == 'orders' ? 'sale' : 'chat', [id]);
        });
      case 'drive' when w.biker != null:
        _begin(() {
          if (side != Side.ride) work(Side.ride);
          tab(id == 'done' ? 'earned' : 'rides');
        });
      case 'my' || 'chat' || 'wallet':
        _begin(() {
          if (what == 'my' && id != null) return openOrder(id);
          if (!(store.side?.buying ?? false)) _settle(Side.market);
          go(what, [?id]);
        });
    }
  }

  void _begin(VoidCallback then) {
    if (!store.started) {
      store.started = store.welcomed = true;
      store.changed();
    }
    then();
  }

  void seeOrders(List<Order> l) =>
      l.length == 1 ? openOrder(l.first.id) : l.first.food ? tab('forders') : go('orders');

  /// Opens an order on the side it was made on.
  void openOrder(String id) {
    final o = store.orderBy(id), to = (o?.food ?? false) ? Side.food : Side.market;
    if (store.side != to) _settle(to);
    go('order', [id]);
  }

  /// A page finished sliding in or out.
  void settled(Entry e) {
    final side = Side.values.firstWhere((s) => stackOf(s).contains(e), orElse: () => this.side);
    final stack = stackOf(side), top = topOf(side);
    if (e.leaving) {
      stack.remove(e);
    } else {
      e.settled = true;
      if (e == top) stack.removeWhere((x) => x.replaced && x != e);
    }
    notifyListeners();
  }

  void close() => root.currentState?.popUntil((r) => r.isFirst);

  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> sheet(WidgetBuilder builder) {
    close();
    _unfocus();
    final c = root.currentContext!;
    final slow = !calm(c), skin = side == Side.food ? Skin.food : Skin.market;
    return showModalBottomSheet<void>(
      context: c,
      isScrollControlled: true,
      useSafeArea: true,
      // The shop's boxes are darker than its page, and Food's are lighter.
      backgroundColor: side == Side.food ? skin.panel : skin.page,
      barrierColor: side == Side.food ? const Color(0xB01A0507) : const Color(0x8A2A1210),
      clipBehavior: Clip.antiAlias,
      constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(c).height * .93),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: Duration(milliseconds: slow ? 280 : 0),
        reverseDuration: Duration(milliseconds: slow ? 180 : 0),
        curve: slideCurve,
      ),
      builder: (_) => SkinScope(skin: skin, child: Builder(builder: builder)),
    );
  }

  void toast(String text, {String? action, VoidCallback? onAction}) {
    _toastTimer?.cancel();
    toastNow.value = ToastMessage(text, action: action, onAction: onAction);
    _toastTimer = Timer(Duration(milliseconds: action == null ? 2400 : 5000), hideToast);
  }

  void hideToast() {
    _toastTimer?.cancel();
    toastNow.value = null;
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    toastNow.dispose();
    super.dispose();
  }
}

/// Gives every page the store and navigation, and redraws it when they change.
class AppScope extends InheritedNotifier<Listenable> {
  AppScope({super.key, required this.store, required this.nav, required super.child})
    : super(notifier: Listenable.merge([store, nav]));
  final Store store;
  final Nav nav;

  static AppScope of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!;
}

/// Tells a page which [Entry] it is.
class EntryScope extends InheritedWidget {
  const EntryScope({super.key, required this.entry, required super.child});
  final Entry entry;

  @override
  bool updateShouldNotify(EntryScope old) => old.entry != entry;
}

extension AppContext on BuildContext {
  Store get store => AppScope.of(this).store;
  Nav get nav => AppScope.of(this).nav;
  Entry get entry => getInheritedWidgetOfExactType<EntryScope>()!.entry;
}

/// Shortcuts shared by pages that keep state.
abstract class PageState<T extends StatefulWidget> extends State<T> {
  Store get store => context.store;
  Nav get nav => context.nav;
  final _timers = <Timer>[];

  /// Runs [then] later, unless the page has closed.
  void after(int ms, VoidCallback then) =>
      _timers.add(Timer(Duration(milliseconds: ms), () => mounted ? then() : null));

  void every(int ms, VoidCallback then) =>
      _timers.add(Timer.periodic(Duration(milliseconds: ms), (_) => then()));

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }
}
