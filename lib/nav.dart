import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'actions.dart';
import 'data/menu.dart';
import 'data/models.dart';
import 'logic/cart.dart';
import 'logic/orders.dart';
import 'logic/phone.dart';
import 'logic/server.dart';
import 'logic/store.dart';
import 'theme.dart';
import 'widgets/pic.dart' show photosAgain;

/// The tabs of each side: page name, label, icon.
const tabs = [
  ('home', 'Home', 'home'),
  ('categories', 'Categories', 'cat'),
  ('shops', 'Shops', 'shop'),
  ('cart', 'Cart', 'cart'),
  ('account', 'Account', 'me'),
];
const foodTabs = [
  ('fhome', 'Home', 'pot'),
  ('kitchens', 'Kitchens', 'shop'),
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
  Side.food: {'fhome', 'kitchens', 'fsearch', 'forders', 'faccount', 'kitchen', 'dish', 'basket', 'fwhere'},
  Side.shop: {'today', 'sales', 'sale', 'record', 'desk', 'hours', 'points', 'card'},
  Side.ride: {'rides', 'job', 'earned', 'rider'},
};

/// Pages that open wherever you are, in its colours.
const _sharedPages = {
  'edit', 'addresses', 'addr', 'settings', 'password', 'delacc', 'help', 'topic', 'answer', 'support', //
  'chat', 'messages', 'notes', 'wallet', 'cashout', 'order', 'transfer', 'alerts', 'reviews', //
  ...wordPages, ...authPages,
};

/// Where the food order so far is shown at the bottom.
const _withBasket = {'fhome', 'kitchens', 'fsearch', 'kitchen'};

/// Pages that have to be fetched. Without a connection, one that wasn't open before has to wait.
const _fetched = {
  'list', 'search', 'none', 'product', 'reviews', 'shop', 'shops', 'payment', 'cashout', //
  'kitchens', 'kitchen', 'dish', 'signup', 'login', 'code', 'forgot', 'record',
};

/// Pages used to log in. Leaving them goes back to whatever came before.
const authPages = {'signup', 'login', 'code', 'forgot', 'newpass', 'apply'};

const _withoutTabs = {
  'search', 'product', 'reviews', 'details', 'payment', 'transfer', 'order', 'chat', //
  'edit', 'addr', 'password', 'delacc', 'wallet', 'cashout', 'alerts', ...wordPages, ...authPages, //
  'kitchen', 'dish', 'basket', 'fwhere', 'sale', 'record', 'hours', 'points', 'job', 'support',
};

/// Pages for doing one thing. Once it's done, Back doesn't return to them.
const _once = {...authPages, 'details', 'payment', 'transfer', 'record', 'delacc'};

/// Can be read half way through joining.
const wordPages = {'terms', 'biker-terms', 'privacy'};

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

  /// The side it was opened from, if that was another one. Back goes there.
  Side? from;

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

/// Where they were before: a tab with the pages over it, or the two circles if there was no side yet.
typedef _Place = ({Side? side, List<Entry> pages});

/// Which pages are open, plus sheets and short messages.
class Nav extends ChangeNotifier {
  Nav(this.store) {
    if (store.side != null) _visited.add(store.side!);
    store.isReading = (id) => top.name == 'chat' && top.arg(0) == id;
  }

  final Store store;
  final root = GlobalKey<NavigatorState>();

  /// Each side keeps its own pages, so switching back returns to the same spot.
  final _stacks = {for (final s in Side.values) s: _first(s)};
  static List<Entry> _first(Side s) => [Entry(tabsOf(s).first.$1, const [])];

  /// Where Back goes when there's nothing under this page, newest last. Each tab is in it once.
  final _past = <_Place>[];

  /// They came straight from the welcome, so the two circles were never on screen.
  bool _unseen = false;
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
  /// The bar with the food order so far belongs on this page.
  bool showsBasket(Entry e) => _withBasket.contains(e.name) && store.food.isNotEmpty;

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
    final was = store.side;
    store.side = to;
    _visited.add(to);
    store.keep();
    // What a shop or a biker sees is asked for separately from what a buyer sees.
    if (!to.buying || !(was?.buying ?? true)) store.pull().ignore();
  }

  /// Notes where they are, so Back can return to it.
  void _remember() {
    if (_unseen) {
      _unseen = false;
      if (store.side == null) return;
    }
    var pages = [for (final e in stack) if (!e.leaving && !e.replaced) e];
    final at = pages.indexWhere((e) => _once.contains(e.name));
    if (at >= 0) {
      pages = pages.sublist(0, at);
      // What was in it has been bought.
      while (pages.isNotEmpty && (pages.last.name == 'cart' && store.live.isEmpty || pages.last.name == 'basket' && store.food.isEmpty)) {
        pages.removeLast();
      }
    }
    if (pages.isEmpty) return;
    _forget(store.side, pages.first.name);
    _past.add((side: store.side, pages: pages));
  }

  /// Work is closed to someone who has been logged out.
  bool _open(Side? s) => (s?.buying ?? true) || store.who != null;

  void _forget(Side? side, String tab) => _past.removeWhere((p) => p.side == side && p.pages.first.name == tab);

  /// Starts again with nothing to go back to, such as after logging out.
  void fresh() {
    _past.clear();
    for (final s in Side.values) {
      _stacks[s] = _first(s);
    }
  }

  /// Leaves the welcome: for the two circles, or for someone's work.
  void begin([Side? work]) {
    fresh();
    _unseen = work != null;
    store
      ..side = null
      ..started = store.welcomed = true
      ..changed();
    if (work != null) this.work(work);
  }

  /// The first page there is. Back from here leaves the app.
  void _welcome() {
    fresh();
    store
      ..side = null
      ..started = false
      ..changed();
    notifyListeners();
  }

  /// Switches sides, with a circle growing from [from]. [radius] is how big it is already.
  void cross(Side to, {Offset? from, double radius = 23}) {
    if (store.side == to) return;
    close();
    _unfocus();
    hideToast();
    final before = store.side, c = root.currentContext;
    _remember();
    _settle(to);
    _forget(to, tabOf(to));
    crossing = from == null || c == null || calm(c) ? null : Crossing(before, from, radius);
    notifyListeners();
  }

  void crossed() {
    crossing = null;
    notifyListeners();
  }

  void go(String name, [List<String> args = const []]) => _go(name, args, store.side);

  void _go(String name, List<String> args, Side? from) {
    close();
    _unfocus();
    name = _here(name);
    _sideFor(name);
    stack.removeWhere((e) => e.leaving);
    final e = Entry(name, args, slide: true), what = '$name ${args.join(' ')}';
    if (from != store.side) e.from = from;
    if (!store.offline) _had.add(what);
    e.waits = store.offline && _fetched.contains(name) && !_had.contains(what);
    stack.add(e);
    notifyListeners();
  }

  /// Pages that were open while there was a connection.
  final _had = <String>{};

  /// Opens a tab, with nothing over it. When the page on top is [done] with, Back doesn't return to it.
  void tab(String name, {bool done = false}) {
    close();
    _unfocus();
    if (done && stack.length > 1) stack.remove(top);
    name = _here(name);
    if (stack.length > 1 || top.name != name) {
      _forget(Side.values.firstWhere((s) => tabsOf(s).any((t) => t.$1 == name), orElse: () => side), name);
      _remember();
    }
    _sideFor(name);
    if (stack.any((e) => e.name == 'cart')) store.tidyCart();
    _stacks[side] = [Entry(name, const [])];
    notifyListeners();
  }

  /// While a tour is on: what Back does, and the pages that were open before it.
  bool Function()? guide;
  ({Side side, List<Entry> stack, List<_Place> past})? _before;

  /// Opens a page for a tour. Back never returns to it.
  void visit(String name, List<String> args) {
    final before = _before ??= (side: side, stack: [...stack], past: [..._past]);
    if (top.name == name && top.args.join(' ') == args.join(' ')) return;
    final home = before.stack.first;
    _stacks[side] = name == home.name
        ? [home]
        : tabsOf(side).any((t) => t.$1 == name)
        ? [Entry(name, const [])]
        : [home, Entry(name, args)];
    notifyListeners();
  }

  /// The tour is over. With [back] everything is how it was before.
  void endVisits({required bool back}) {
    final before = _before;
    _before = null;
    if (!back || before == null || before.side != side) return;
    _stacks[side] = before.stack;
    _past
      ..clear()
      ..addAll(before.past);
    notifyListeners();
  }

  bool get sheetUp => root.currentState?.canPop() ?? false;

  /// Whether they're still on the page they're on now. On a slow network people move on before the answer comes, and
  /// then it doesn't take them anywhere.
  bool Function() staying() {
    final was = top;
    return () => !_closed && identical(top, was);
  }

  /// How many things we're waiting for the server to do. See [Working].
  final working = ValueNotifier(0);
  Future<T> wait<T>(Future<T> Function() job) async {
    working.value++;
    try {
      return await job();
    } finally {
      if (!_closed) working.value--;
    }
  }

  bool _closed = false;
  @override
  void notifyListeners() {
    if (!_closed) super.notifyListeners();
  }

  /// Opens a page in place of this one.
  void swap(String name, [List<String> args = const []]) {
    final old = top;
    go(name, args);
    old.replaced = true;
    top.from ??= old.from;
  }

  void back({bool drop = false}) {
    if (!drop && !sheetUp && (guide?.call() ?? false)) return;
    if (!drop && (top.dirty?.call() ?? false)) {
      askToSave?.call();
      return;
    }
    close();
    _unfocus();
    _leaveTop();
    // They gave up on logging in, so what it was for doesn't happen later.
    if (!authPages.contains(top.name) && !wordPages.contains(top.name)) next = null;
    notifyListeners();
  }

  void _leaveTop() {
    final e = top, paying = const {'payment', 'details'}.contains(e.name) && store.ready.isEmpty;
    if (e.name == 'cart') store.tidyCart();
    if (e.from != null && e.from != store.side && _open(e.from)) {
      if (stack.length > 1) stack.remove(e);
      return _settle(e.from!);
    }
    if (under == null) {
      _past.removeWhere((p) => !_open(p.side));
      if (_past.isEmpty) return _welcome();
      final p = _past.removeLast();
      p.side == null ? store.side = null : _settle(p.side!);
      // The pages of a side that was only left are still there, as they were.
      if (stack.first != p.pages.first || stack.length != p.pages.length) _stacks[side] = p.pages;
      return;
    }
    e.leaving = true;
    // There's nothing left to pay for, so the cart says so.
    if (paying) {
      final cart = stack.indexWhere((x) => x.name == 'cart');
      cart < 0 ? stack.removeWhere((x) => x.name == 'details') : stack.removeRange(cart + 1, stack.length);
    }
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
    if (stack.isEmpty) {
      stack.add(Entry(_here('home'), const []));
    } else if (stack.last.name == _here('account')) {
      // Drawn again, now that it's theirs.
      stack.last = Entry(stack.last.name, const []);
    }
    notifyListeners();
    if (message != null) toast(message);
    final go = next;
    next = null;
    go?.call();
  }

  /// Someone pulled the page down. Without a connection there's a line at the top that says so already.
  Future<void> again() async {
    photosAgain.value++;
    // What comes later than this is still shown when it comes.
    final ok = await store.refresh().timeout(const Duration(seconds: 12), onTimeout: () => false);
    if (!ok && !store.offline) toast(store.api.why?.$2 ?? 'That didn’t load. Check your internet, then try again.');
  }

  /// Opens someone's shop or their deliveries, or the page that gets them there.
  void work(Side s) {
    final w = store.who, page = w == null ? 'login' : (s == Side.shop ? !w.shop : w.biker == null) ? 'apply' : null;
    if (page != null) {
      if (!_unseen || store.side != null) return go(page, [s.name]);
      // Nothing under it, so Back goes to the welcome they came from.
      _stacks[side] = [Entry(page, [s.name])];
      return notifyListeners();
    }
    // The page for logging in shouldn't be waiting on the side they came from.
    stack.removeWhere((e) => authPages.contains(e.name));
    if (stack.isEmpty) stack.add(Entry(_here('home'), const []));
    if (store.side == s) return tab('home');
    _stacks[s] = _first(s);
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
    // What a shop has, for anyone.
    if (id != null && (what == 'item' || what == 'shops')) {
      return _begin(() {
        final food = what == 'item' ? dishes[id] != null : kitchens[id] != null, was = store.side;
        if (was != (food ? Side.food : Side.market)) _settle(food ? Side.food : Side.market);
        _go(what == 'item' ? (food ? 'dish' : 'product') : (food ? 'kitchen' : 'shop'), [id], was);
      });
    }
    if (w == null) {
      if (_shopPages.contains(what)) return _begin(() => work(Side.shop));
      if (what == 'drive') return _begin(() => work(Side.ride));
      return;
    }
    switch (what) {
      case _ when w.shop && _shopPages.contains(what):
        _begin(() {
          _counterFor(what, id, u.queryParameters['side']);
          if (side != Side.shop) work(Side.shop);
          tab(switch (what) {
            'orders' => 'sales',
            'chats' || 'messages' => 'messages',
            _ => 'today',
          });
          if (what == 'points') return go('points');
          // Those are pages of the website. They open here too.
          if (const {'items', 'shop', 'verify', 'settings'}.contains(what)) return openSite(['', ...parts].join('/'), title: 'Manage business').ignore();
          if (id != null && what == 'orders') go('sale', [id]);
          if (id != null && const {'chats', 'messages'}.contains(what)) go('chat', [id]);
        });
      case 'drive' when w.biker != null:
        _begin(() {
          if (side != Side.ride) work(Side.ride);
          tab(id == 'done' ? 'earned' : 'rides');
        });
      case 'help':
        _begin(() {
          if (store.side == null) _settle(Side.market);
          if (top.name != 'support') go('support');
        });
      case 'cart' || 'basket':
        _begin(() {
          final to = what == 'cart' ? Side.market : Side.food, was = store.side;
          if (was != to) _settle(to);
          _go(what, const [], was);
        });
      case 'my' || 'chat' || 'wallet':
        _begin(() {
          if (what == 'my' && id != null) return openOrder(id);
          final was = store.side;
          if (!(was?.buying ?? false)) _settle(Side.market);
          _go(what, [?id], was);
        });
    }
  }

  static const _shopPages = {'orders', 'chats', 'messages', 'sales', 'today', 'items', 'shop', 'verify', 'settings', 'points'};

  /// Someone with two shops lands in the one it's about.
  void _counterFor(String what, String? id, String? named) {
    Side? about() => switch (what) {
      'orders' => store.desks.values.where((d) => d.orders.any((o) => o.id == id)).firstOrNull?.side,
      'chats' || 'messages' => store.desks.values.where((d) => d.chats.any((c) => c.id == id)).firstOrNull?.side,
      _ => null,
    };
    final s = Side.values.where((s) => s.name == named).firstOrNull ?? about();
    if (s != null) {
      if (store.who?.sells(s) ?? false) stand(s);
    } else if (id != null && store.otherDesk != null) {
      // Too new to be on the phone. Which shop it's for shows once it is.
      store.pull().then((_) {
        final s = about();
        if (s != null && stack.any((e) => e.args.contains(id))) stand(s);
      }).ignore();
    }
  }

  /// Turns to a seller's other shop. Its pages start from the top.
  void stand(Side s) {
    if (store.counter == s) return;
    store
      ..stand(s)
      ..salesTab = null
      ..changed();
    store.pull().ignore();
  }

  void _begin(VoidCallback then) {
    if (!store.started) {
      begin();
      _unseen = true;
    }
    then();
  }

  void seeOrders(List<Order> l) =>
      l.length == 1 ? openOrder(l.first.id) : l.first.food ? tab('forders') : go('orders');

  /// Opens an order on the side it was made on.
  void openOrder(String id) {
    final o = store.orderBy(id), to = (o?.food ?? false) ? Side.food : Side.market, was = store.side;
    if (was != to) _settle(to);
    _go('order', [id], was);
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
    if (_closed) return;
    _toastTimer?.cancel();
    toastNow.value = ToastMessage(text, action: action, onAction: onAction);
    _toastTimer = Timer(Duration(milliseconds: action != null || text.length > 60 ? 5000 : 2400), hideToast);
  }

  void hideToast() {
    if (_closed) return;
    _toastTimer?.cancel();
    toastNow.value = null;
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _closed = true;
    toastNow.dispose();
    working.dispose();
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
  Store? _store;
  Nav? _nav;

  /// Still here once the page has closed: a slow answer, or an Undo pressed on another page, comes after that.
  Store get store => mounted ? _store = context.store : _store!;
  Nav get nav => mounted ? _nav = context.nav : _nav!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _store = context.store;
    _nav = context.nav;
  }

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
