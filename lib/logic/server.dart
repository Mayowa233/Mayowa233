import '../data/models.dart';
import 'api.dart';
import 'kept.dart';
import 'store.dart';
import 'text.dart';

/// What somebody typed to join, until the code has made it an account.
(String, String, String)? _joining;

/// Asking the server, and keeping what it says.
extension ServerLogic on Store {
  /// Sends something, and keeps whatever comes back with the answer.
  Future<J> send(String at, [Map<String, Object?> body = const {}]) async {
    final pass = api.pass;
    try {
      final r = await api.post(at, body);
      _hear(at, r);
      return r;
    } on Problem catch (p) {
      _hear(at, p.data);
      _gone(p, pass);
      rethrow;
    }
  }

  void _hear(String at, J r) {
    if (closed) return;
    var news = false;
    if (r.maybe('who') != null) {
      who = Who.of(r.j('who'));
      news = true;
    }
    if (r.maybe('mine') != null) {
      mine = Mine.of(r.j('mine'));
      who = mine!.who;
      if (mine!.kept case final k?) hearKept(k);
      news = true;
    }
    if (r.maybe('state') != null) {
      if (at.startsWith('seller')) _hearShops(r);
      if (at.startsWith('driver')) ride = Ride.of(r.j('state'));
      news = true;
    }
    if (news) changed();
  }

  /// The shop it was about, and the one they have on the other side.
  void _hearShops(J r) {
    final d = Desk.of(r.j('state'));
    if (r.map.containsKey('also')) {
      desks.clear();
      if (r.maybe('also') case final also?) {
        final o = Desk.of(also);
        desks[o.side] = o;
      }
    }
    desks[d.side] = d;
    // Someone with one shop works on that one. So does someone whose other shop is paused.
    if (!desks.containsKey(counter)) stand(d.side);
  }

  /// Asks again for everything this person can see. What can't be reached stays as it was. False if nobody answered.
  Future<bool> refresh() async {
    final got = await Future.wait([pullFront(), pullMe()]);
    return got.every((x) => x);
  }

  Future<bool> pullFront() async {
    final got = await _quietly(() async => stock(await api.get('front')));
    if (closed) return got;
    if (lost == got) {
      lost = !got;
      changed();
    }
    return got;
  }

  /// Who is logged in, and what's waiting for them.
  Future<bool> pullMe() => _quietly(() async {
    final pass = api.pass, me = await api.get('me');
    // Someone logged in or out while we waited, so this is about somebody else.
    if (api.pass != pass) return;
    mailOn = me.map['mail'] != false;
    if (me.maybe('who') == null) {
      if (who != null && me.map.containsKey('who')) forget();
      return;
    }
    who = Who.of(me.j('who'));
    await _pull();
  });

  /// What they have as a buyer, such as their wallet, while they're at work.
  Future<bool> pullMine() => _quietly(() async => _hear('buyer', await api.get('buyer/state')));

  /// The part of it that's on screen.
  Future<bool> pull() => _quietly(_pull);

  Future<void> _pull() async {
    if (who == null) return;
    final at = switch (side) {
      Side.shop when who!.shop => 'seller/state',
      Side.ride when who!.biker != null => 'driver/state',
      _ => 'buyer/state',
    };
    final pass = api.pass, r = await api.get(at);
    if (api.pass == pass) _hear(at, r);
  }

  Future<bool> _quietly(Future<void> Function() job) async {
    final pass = api.pass;
    try {
      await job();
      return true;
    } on Problem catch (p) {
      _gone(p, pass);
      return !p.unsure;
    }
  }

  /// Logs out here if the server says so about the one who is logged in now, and not about whoever was before.
  void _gone(Problem p, String? pass) {
    if (p.loggedOut && api.pass == pass) forget();
  }

  /// Logged out here, by us or by the server. The cart stays.
  void forget() {
    api.pass = null;
    api.onPass?.call(null);
    who = null;
    mine = null;
    desks.clear();
    stand(null);
    ride = null;
    unsent.clear();
    auth.clear();
    // Nobody is at work any more, so the app starts from the beginning.
    if (!(side?.buying ?? true)) {
      side = null;
      started = false;
    }
    changed();
  }

  // ---- getting in ----

  /// Someone new on this phone: their name and number are ready for checkout.
  void _welcome() {
    final w = who;
    if (w == null) return;
    if (form.name.trim().isEmpty) form.name = w.name;
    if (form.phone.trim().isEmpty) form.phone = phoneText(w.phone);
    auth.clear();
    _joining = null;
    changed();
  }

  /// True once they're in. False if they have to type the code we've emailed first.
  Future<bool> logIn(String email, String password) async {
    final r = await send('login', {'login': email, 'password': password});
    if (r.b('sent')) {
      auth['email'] = r.s('email').isEmpty ? email : r.s('email');
      return false;
    }
    await _in();
    return true;
  }

  Future<bool> signUp(String name, String email, String password) async {
    final r = await send('signup', {
      'name': name,
      'email': email,
      'password': password,
      'agree': true,
      'buyer': true,
    });
    if (r.b('sent')) {
      auth['email'] = email;
      _joining = (name, email, password);
      return false;
    }
    await _in();
    return true;
  }

  /// Sends the code once more.
  Future<void> newCode({required bool again}) async {
    final j = _joining;
    again && j != null ? await signUp(j.$1, j.$2, j.$3) : await sendCode(auth['email'] ?? '');
  }

  /// The code from the email. It finishes an account, or lets someone in who forgot their password.
  Future<void> useCode(String code, {required bool newAccount}) async {
    await send(newAccount ? 'signup/code' : 'login/code', {'email': auth['email'], 'code': code});
    await _in();
  }

  Future<void> sendCode(String email) async {
    await send('login/send', {'email': email});
    auth['email'] = email;
  }

  Future<void> googleIn(String token) async {
    await send('google', {'token': token});
    await _in();
  }

  /// Came back from opening a shop, or from asking to deliver, with a pass of their own.
  Future<void> bring(String pass) async {
    api.pass = pass;
    api.onPass?.call(pass);
    await pullMe();
    _welcome();
  }

  Future<void> _in() async {
    await pullMe();
    _welcome();
  }

  Future<void> logOut() async {
    // The phone forgets at once. The server hears about it when it can.
    api.post('logout').ignore();
    forget();
    _clear();
  }

  /// Nothing of theirs stays behind for whoever uses the phone next. It comes back when they log in.
  void _clear() {
    form = CheckoutForm();
    addresses = [];
    saved = {};
    following = {};
    keptFor = keptAs = null;
    changed();
  }

  // ---- leaving ----

  /// What stands in the way of deleting the account, and what we still owe them.
  Future<J> askToLeave() => api.get('me/delete');

  /// True once it's gone. False if it goes later, when they've been sent their money. [leave] gives up what's in the wallet.
  Future<J> deleteAccount(String password, {bool leave = false}) async {
    final r = await send('me/delete', {'password': password, if (leave) 'leave': true});
    if (r.b('gone')) {
      forget();
      _clear();
    }
    return r;
  }

  Future<void> keepAccount() => send('me/keep');

  // ---- asking us ----

  /// Answers from the Malete team that they haven't read.
  int get unreadHelp => switch (side) {
    Side.shop => desk?.json.n('help') ?? 0,
    Side.ride => ride?.json.n('help') ?? 0,
    _ => who?.json.n('help') ?? 0,
  };
  Future<J> helpSaid() => api.get('help');
  Future<J> askHelp(String text, String about) => send('help/send', {'text': text, 'about': about});
  Future<void> readHelp() async {
    if (unreadHelp == 0) return;
    await send('help/read');
    await pull();
  }

  Future<void> setNews(bool on) => send('me/news', {'on': on});
}
