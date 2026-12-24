import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/models.dart';
import 'logic/cart.dart';
import 'logic/chats.dart';
import 'logic/store.dart';
import 'theme.dart';

/// The five tabs: page name, label, icon.
const tabs = [
  ('home', 'Home', 'home'),
  ('categories', 'Categories', 'cat'),
  ('saved', 'Saved', 'heart'),
  ('cart', 'Cart', 'cart'),
  ('account', 'Account', 'me'),
];

/// Pages used to log in. Leaving them goes back to whatever came before.
const authPages = {'signup', 'login', 'code', 'reset', 'newpass', 'exists', 'inside', 'find'};

const _withoutTabs = {
  'search', 'product', 'reviews', 'details', 'payment', 'transfer', 'placed', 'order', 'chat', //
  'edit', 'newphone', 'addr', 'password', 'delacc', ...wordPages, ...authPages,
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

/// Which pages are open, plus sheets and short messages.
class Nav extends ChangeNotifier {
  Nav(this.store) {
    store.isReading = (id) => top.name == 'chat' && top.arg(0) == id;
  }

  final Store store;
  final root = GlobalKey<NavigatorState>();
  final List<Entry> stack = [Entry('home', const [])];
  final toastNow = ValueNotifier<ToastMessage?>(null);

  /// The sample text message with a code. Tapping it runs the callback.
  final sms = ValueNotifier<VoidCallback?>(null);
  Timer? _toastTimer;

  /// A chat to open after logging in.
  ({String shop, About? about})? nextTalk;

  Entry get top => stack.lastWhere((e) => !e.leaving);
  Entry? get under {
    final l = stack.where((e) => !e.leaving && !e.replaced).toList();
    return l.length > 1 ? l[l.length - 2] : null;
  }

  String get activeTab => stack.first.name;
  static bool hasTabs(Entry e) => !_withoutTabs.contains(e.name);
  bool get showsTabs => hasTabs(top);
  bool get atRoot => stack.length == 1 && top.name == 'home';

  void go(String name, [List<String> args = const []]) {
    close();
    _unfocus();
    stack.removeWhere((e) => e.leaving);
    stack.add(Entry(name, args, slide: true));
    notifyListeners();
  }

  void tab(String name) {
    close();
    _unfocus();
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
    if (!authPages.contains(top.name) && !wordPages.contains(top.name)) nextTalk = null;
    if (const {'payment', 'details'}.contains(top.name) && store.live.isEmpty) return tab('cart');
    notifyListeners();
  }

  /// Shows the "Save your changes?" sheet. Set by the app, which knows how to draw it.
  VoidCallback? askToSave;

  /// Drops the page on top at once, without an animation.
  void pop() {
    stack.remove(top);
    notifyListeners();
  }

  /// Done logging in: back to where the buyer was.
  void leave([String? message]) {
    _unfocus();
    stack.removeWhere((e) => e.leaving || e.replaced);
    while (stack.isNotEmpty && authPages.contains(stack.last.name)) {
      stack.removeLast();
    }
    if (stack.isEmpty || stack.last.name == 'account') {
      final to = stack.isEmpty ? 'home' : 'account';
      stack
        ..clear()
        ..add(Entry(to, const []));
    }
    notifyListeners();
    if (message != null) toast(message);
    final t = nextTalk;
    if (t != null) {
      nextTalk = null;
      final name = store.startShopChat(t.shop, t.about);
      go('chat', [name]);
    }
  }

  /// A page finished sliding in or out.
  void settled(Entry e) {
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
    final slow = !calm(c);
    return showModalBottomSheet<void>(
      context: c,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: C.panel,
      barrierColor: const Color(0x9E08070C),
      clipBehavior: Clip.antiAlias,
      constraints: BoxConstraints(maxWidth: 560, maxHeight: MediaQuery.sizeOf(c).height * .93),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: Duration(milliseconds: slow ? 280 : 0),
        reverseDuration: Duration(milliseconds: slow ? 180 : 0),
        curve: slideCurve,
      ),
      builder: builder,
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
    sms.dispose();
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
