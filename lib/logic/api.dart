import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../data/times.dart' show clockShift;
import 'roads.dart';

/// Where everything is kept. The same place serves the shops, the pictures and the pages for opening a shop.
const siteUrl = 'https://maletemarketplace.tech';

/// What the server sent back. Read with names, so a missing one is never a crash.
extension type const J(Map<String, dynamic> map) {
  static J of(Object? v) => J(v is Map ? v.cast<String, dynamic>() : const {});

  bool has(String k) => map[k] != null;
  String s(String k) => '${map[k] ?? ''}';
  int n(String k) => switch (map[k]) { final num v => v.toInt(), final String v => int.tryParse(v) ?? 0, _ => 0 };
  double d(String k) => switch (map[k]) { final num v => v.toDouble(), _ => 0 };
  bool b(String k) => map[k] == true;
  J j(String k) => of(map[k]);
  J? maybe(String k) => map[k] is Map ? of(map[k]) : null;
  List<J> l(String k) => [for (final v in map[k] is List ? map[k] as List : const []) of(v)];
  List<String> words(String k) => [for (final v in map[k] is List ? map[k] as List : const []) '$v'];
  List<int> numbers(String k) => [for (final v in map[k] is List ? map[k] as List : const []) if (v is num) v.toInt()];

  /// Times come as milliseconds, and 0 when it hasn't happened.
  DateTime? t(String k) => n(k) == 0 ? null : DateTime.fromMillisecondsSinceEpoch(n(k));
}

/// Something the server said no to, or that never reached it.
class Problem implements Exception {
  const Problem(this.message, {this.status = 0, this.fields = const {}, this.data = const J({})});
  final String message;

  /// 0 when there was no answer.
  final int status;

  /// What's wrong with each box, by its name.
  final Map<String, String> fields;
  final J data;

  bool get lost => status == 0;

  /// Nobody can say if it was done, so it's worth asking again.
  bool get unsure => lost || status >= 500;

  /// Our server said that nobody is logged in. A Wi-Fi's own page can answer 401 too, but not like this.
  bool get loggedOut => status == 401 && data.has('error');
  @override
  String toString() => message;
}

/// Why nobody answered. [far]: the phone is connected, and still nothing gets to us. [slow]: we were reached, and then
/// it took too long.
enum Trouble { far, slow }

/// How the app talks to the server. Tests use one that answers from memory.
abstract class Api {
  /// Proves who is logged in. Kept on the phone, and shared with the pages for opening a shop.
  String? pass;
  void Function(String? pass)? onPass;

  /// Which of their shops a seller is working on, market or food. Someone with one shop doesn't need it.
  String? counter;

  /// The ids of things we sent and never heard about. Kept on the phone, so that doing the same thing again
  /// after the app was closed is still the same thing to the server, and nobody pays twice.
  String? unheard;
  void Function(String unheard)? onUnheard;

  /// The phone has a connection of some kind.
  bool connected = true;

  /// The phone has seen for itself that this network gets to the internet. It doesn't once the data is finished.
  bool works = true;

  /// What went wrong the last time, until somebody answers.
  Trouble? trouble;

  /// Nothing gets to us, so the phone had better look at its network again.
  void Function()? onFar;

  /// What to tell them about [trouble]: a few words, and what they can do.
  static const farTitle = 'Network provider problem', emptyTitle = 'No internet on this network', slowTitle = 'This didn’t load';
  static const far = 'Your network provider isn’t connecting to Malete. Switch to another network or turn on a VPN, then try again.';
  static const empty = 'You’re connected, but there’s no internet. Check your data balance or use another network.';
  static const slow = 'Your network is very slow right now. Move somewhere with better signal, then try again.';
  (String title, String text)? get why => switch (connected ? trouble : null) {
        null => null,
        Trouble.far => works ? (farTitle, far) : (emptyTitle, empty),
        Trouble.slow => (slowTitle, slow),
      };

  /// The server answered though the phone said that it has no connection. Phones get that wrong.
  void Function()? onReached;

  /// Every way to the server that we know of, best first. Kept on the phone.
  List<String> roads = const [];
  void Function(List<String> roads, bool detour)? onRoads;

  /// The first of [roads] works here, and the usual way doesn't.
  bool get detour => false;

  Future<J> get(String at);
  Future<J> post(String at, [Map<String, Object?> body = const {}]);

  /// Sends a video in small pieces, so a weak network only repeats the last one. Gives back its id.
  Future<String> video(Uint8List bytes, void Function(double done) tell);

  /// A picture or a video, once it has arrived. [private] ones need [pass].
  Future<Uint8List> file(String url);

  /// The shops as they were last time, and the server's name for that. They only come again when something changed.
  void remember(String tag, J front) {}
  String? get tag => null;

  /// Another network took over, so whatever was open on the old one is dead.
  void renew() {}

  /// The app was away for a while. What was left open may have died meanwhile, without a word.
  void fresh() {}

  /// Where our website is.
  String get at => siteUrl;
}

class HttpApi extends Api {
  HttpApi({this.at = siteUrl, this.version = '1', this.patience = const Duration(seconds: 15), this.rest = const Duration(milliseconds: 900), Roads? ways})
    : _ways = ways ?? Roads(known: at == siteUrl ? knownRoads : const []) {
    _ways
      ..onBad = (c) {
        final now = DateTime.now();
        _wrongDay = now.isBefore(c.startValidity) || now.isAfter(c.endValidity);
      }
      ..onBest = () => onRoads?.call(roads, detour);
  }
  @override
  final String at;
  final String version;

  /// How long an answer may take to start or to go on, and how long to wait before asking again.
  /// Nobody waits longer than [_whole] for a button, whatever the network does.
  final Duration patience, rest;
  Duration get _whole => patience * 5 ~/ 3;
  final Roads _ways;

  @override
  bool get detour => _ways.best != null;
  @override
  List<String> get roads => {?_ways.best, ..._ways.known}.toList();
  @override
  set roads(List<String> v) {
    final all = [for (final a in v) if (InternetAddress.tryParse(a) != null) a];
    if (all.isEmpty) return;
    // What the server says now comes before what we knew.
    _ways.known = {...all, ..._ways.known}.take(12).toList();
  }

  static const _away = 'We can’t reach Malete right now. Check your internet and try again.';
  static const _ours = 'Something went wrong on our side. Please try again in a minute.';
  static const _wall = 'This Wi-Fi wants you to log in to it first. Do that in your browser, or use mobile data.';
  static const _clock = 'Your phone’s date or time is wrong. Set it right in your phone’s settings, then try again.';

  /// The phone's clock is outside the days our certificate is good for.
  bool _wrongDay = false;

  /// Nobody could be reached on this network, whichever way we went.
  Problem _nobody() {
    if (!connected) return const Problem(_away);
    trouble = Trouble.far;
    onFar?.call();
    return Problem(why!.$2);
  }

  HttpClient _open([int? most = 6]) => HttpClient()
    ..findProxy = ((_) => 'DIRECT')
    ..connectionFactory = _ways.open
    ..idleTimeout = const Duration(seconds: 20)
    ..maxConnectionsPerHost = most
    ..userAgent = 'MaleteApp/$version (Android)';

  /// Pictures wait for each other, so they never hold up an order. They do that in [Turns], and not at the client:
  /// it can't tell that we've stopped waiting, and would keep a line for each one that we gave up on.
  late HttpClient _client = _open(), _pictures = _open(null);
  final _turns = Turns(4);

  @override
  void renew() {
    // What was on its way there is asked again on the new one, and only done once.
    _client.close(force: true);
    _pictures.close(force: true);
    _client = _open();
    _pictures = _open(null);
  }

  @override
  void fresh() {
    // An order or a video that's on its way may still arrive, so only what nobody uses is closed. Pictures can come again.
    _client.close();
    _client = _open();
    _pictures.close(force: true);
    _pictures = _open(null);
  }

  /// A line to ask on. One that comes when we've stopped waiting for it is hung up, or it would be taken for good.
  static Future<HttpClientRequest> _line(HttpClient client, String method, Uri to, Duration most) {
    final line = client.openUrl(method, to);
    return line.timeout(most, onTimeout: () {
      line.then((r) {
        r.done.ignore();
        r.abort();
      }).ignore();
      throw TimeoutException('No line', most);
    });
  }

  @override
  String? tag;
  J? _front;
  @override
  void remember(String tag, J front) {
    this.tag = tag;
    _front = front;
  }

  /// Asks again a few times when the network drops it. [once] makes sure that it's only done once.
  Future<J> _ask(String method, String path, {List<int>? body, String type = 'application/json', String? once, int tries = 3, Duration? wait}) async {
    final since = Stopwatch()..start(), me = pass, most = wait ?? _whole;
    for (var n = 1;; n++) {
      try {
        final left = most - since.elapsed;
        return await _try(method, path, body, type, once, me, wait ?? (left < patience ? left : patience));
      } on Problem catch (p) {
        // Our server answers in its own words, so there's no use asking again for those.
        final again = p.lost || p.status >= 500 && !p.data.has('error');
        // Every way there has had its chance, and they have waited long enough to hear it.
        if (trouble == Trouble.far && since.elapsed >= _ways.limit) rethrow;
        if (!again || _wrongDay || n >= tries || !connected || since.elapsed + rest * (n * n) > most * .8) rethrow;
      }
      await Future<void>.delayed(rest * (n * n));
    }
  }

  /// [me] is who was logged in when it was asked. They may have logged out while it was on its way.
  Future<J> _try(String method, String path, List<int>? body, String type, String? once, String? me, Duration wait) async {
    final client = _client;
    String? road;
    try {
      _wrongDay = false;
      final r = await _line(client, method, Uri.parse('$at/api/$path'), wait);
      road = r.connectionInfo?.remoteAddress.address;
      r.followRedirects = false;
      if (me != null) r.headers.set(HttpHeaders.cookieHeader, 'malete=$me');
      if (method == 'POST') r.headers.set('X-Malete', '1');
      if (counter case final c? when path.startsWith('seller')) r.headers.set('X-Side', c);
      if (once != null) r.headers.set('X-Once', once);
      if (path == 'front' && tag != null) r.headers.set(HttpHeaders.ifNoneMatchHeader, tag!);
      if (body != null) {
        r.headers.set(HttpHeaders.contentTypeHeader, type);
        r.contentLength = body.length;
        r.add(body);
      }
      final a = await _hear(r, wait);
      if (a.statusCode == 304 && _front != null) {
        await a.drain<void>();
        _reached();
        return _front!;
      }
      final text = utf8.decode(await _all(a, patience), allowMalformed: true);
      final J j;
      try {
        j = J.of(jsonDecode(text));
      } on FormatException {
        // A page where we expected an answer. It's either our host in trouble, or a Wi-Fi with a page of its own.
        throw a.statusCode >= 500 ? Problem(_ours, status: a.statusCode) : const Problem(_wall);
      }
      for (final c in a.cookies) {
        if (c.name == 'malete' && pass == me) _took(c.value.isEmpty || c.value == 'deleted' ? null : c.value);
      }
      _time(a.headers.value(HttpHeaders.dateHeader));
      _reached();
      if (a.statusCode >= 400) {
        throw Problem(
          j.s('error').isEmpty ? 'Something went wrong. Please try again.' : j.s('error'),
          status: a.statusCode,
          fields: {for (final e in j.j('fields').map.entries) e.key: '${e.value}'},
          data: j,
        );
      }
      if (path == 'front') {
        tag = a.headers.value(HttpHeaders.etagHeader);
        _front = j;
      }
      return j;
    } on Problem {
      rethrow;
    } on TimeoutException {
      // Nothing more will come on this one, so the next try gets a line of its own, another way if there is one.
      if (road != null) _ways.tired(road);
      if (identical(client, _client)) {
        client.close();
        _client = _open();
      }
      if (road == null) throw _nobody();
      trouble = Trouble.slow;
      throw const Problem(Api.slow);
    } on HandshakeException catch (e) {
      debugPrint('No safe line for $path: $e');
      throw _wrongDay ? const Problem(_clock) : _nobody();
    } on Exception catch (e) {
      debugPrint('No answer from $path: $e');
      throw road == null ? _nobody() : const Problem(_away);
    }
  }

  void _reached() {
    trouble = null;
    if (!connected) onReached?.call();
  }

  /// Many phones have the wrong time. The server's is right.
  void _time(String? date) {
    if (date == null) return;
    try {
      final off = HttpDate.parse(date).difference(DateTime.now());
      clockShift = off.abs() > const Duration(minutes: 2) ? off : Duration.zero;
    } on Exception {
      // Not a date.
    }
  }

  void _took(String? v) {
    if (v == pass) return;
    pass = v;
    onPass?.call(v);
  }

  /// Everything in an answer. One that stops coming for [pause], or takes far too long, is let go of. It would hold its
  /// line for good, and nothing after it would get through.
  static Future<Uint8List> _all(HttpClientResponse a, Duration pause) {
    final out = BytesBuilder(copy: false), done = Completer<Uint8List>(), since = Stopwatch()..start();
    late final StreamSubscription<List<int>> s;
    Timer? slow;
    void end(void Function() then) {
      slow?.cancel();
      if (!done.isCompleted) then();
    }

    void hang() {
      s.cancel().ignore();
      end(() => done.completeError(TimeoutException('Too slow', pause)));
    }

    s = a.listen(
      (d) {
        out.add(d);
        slow?.cancel();
        if (!done.isCompleted) since.elapsed > pause * 8 ? hang() : slow = Timer(pause, hang);
      },
      onError: (Object e, StackTrace t) => end(() => done.completeError(e, t)),
      onDone: () => end(() => done.complete(out.takeBytes())),
      cancelOnError: true,
    );
    slow = Timer(pause, hang);
    return done.future;
  }

  /// Sends it and waits for the start of an answer, and hangs up when there's none in time.
  static Future<HttpClientResponse> _hear(HttpClientRequest r, Duration most) => r.close().timeout(most, onTimeout: () {
        r.abort();
        throw TimeoutException('Too slow', most);
      });

  @override
  Future<J> get(String at) => _ask('GET', at, tries: 2);

  // ---- things that are done, and must only be done once ----

  /// Each has the name of what was sent, its id, and when it was first tried.
  late final Map<String, (String, int)> _unheard = () {
    try {
      return {for (final e in J.of(jsonDecode(unheard ?? '{}')).map.entries) if (e.value case [final String id, final num at]) e.key: (id, at.toInt())};
    } on FormatException {
      return <String, (String, int)>{};
    }
  }();
  final _flying = <String, Future<J>>{};
  static final _dice = math.Random.secure();
  static String _id() => [for (var i = 0; i < 24; i++) 'abcdefghijklmnopqrstuvwxyz0123456789'[_dice.nextInt(36)]].join();

  /// Passwords aren't written down, not even mixed up.
  static bool _secret(String path) => RegExp(r'^(login|signup|google|me/)').hasMatch(path);

  static String _name(String path, String body) {
    // FNV-1a, in two halves so it's the same on every phone.
    var a = 0x811c9dc5, b = 0x01000193;
    for (final c in utf8.encode(body)) {
      a = ((a ^ c) * 0x01000193) & 0xffffffff;
      b = ((b ^ c) * 0x85ebca6b + 1) & 0xffffffff;
    }
    return '$path ${a.toRadixString(36)}${b.toRadixString(36)}';
  }

  void _note() => onUnheard?.call(jsonEncode({for (final e in _unheard.entries) if (!_secret(e.key)) e.key: [e.value.$1, e.value.$2]}));

  @override
  Future<J> post(String at, [Map<String, Object?> body = const {}]) {
    final text = jsonEncode(body), name = _name(at, text);
    // A second tap while the first is on its way is the same tap.
    // The braces matter: handing back what's removed would make it wait for itself.
    return _flying[name] ??= _once(at, name, utf8.encode(text)).whenComplete(() {
      _flying.remove(name);
    });
  }

  /// [now] was done since [then] got lost, so doing [then] again is something new: going on duty, off, and on again.
  /// Paying isn't, whatever else they did meanwhile.
  static bool _after(String now, String then) => then == 'buy'
      ? now == 'buy' || now == 'buy/off'
      : then == now || const {'seller', 'driver', 'me'}.contains(then.split('/').first) && then.split('/').first == now.split('/').first;

  Future<J> _once(String at, String name, List<int> body) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    _unheard.removeWhere((_, v) => (now - v.$2).abs() > 15 * 60000);
    final id = (_unheard[name] ??= (_id(), now)).$1;
    _note();
    try {
      final r = await _ask('POST', at, body: body, once: id);
      _unheard.removeWhere((k, _) => k == name || _after(at, k.split(' ').first));
      _note();
      return r;
    } on Problem catch (p) {
      if (!p.unsure) {
        _unheard.remove(name);
        _note();
      }
      rethrow;
    }
  }

  // ---- videos and pictures ----

  static const _least = 32 * 1024, _most = 512 * 1024;

  @override
  Future<String> video(Uint8List bytes, void Function(double done) tell) async {
    final id = (await post('upload/video', {'size': bytes.length})).s('id');
    var sent = 0, tries = 0, piece = 128 * 1024;
    while (sent < bytes.length) {
      final end = math.min(sent + piece, bytes.length), took = Stopwatch()..start();
      try {
        final r = await _ask('POST', 'upload/piece?id=$id&at=$sent',
            body: Uint8List.sublistView(bytes, sent, end), type: 'application/octet-stream', tries: 1, wait: patience * 2);
        tries = 0;
        sent = r.has('has') ? r.n('has') : bytes.length;
        tell(sent / bytes.length);
        // Larger pieces on a good network, and smaller ones on a weak one.
        if (took.elapsed < const Duration(seconds: 3)) piece = math.min(piece * 2, _most);
        if (took.elapsed > const Duration(seconds: 10)) piece = math.max(piece ~/ 2, _least);
      } on Problem catch (p) {
        // Someone walking through a bad patch gets about two minutes to come out of it.
        if (!p.unsure || ++tries > 8) rethrow;
        piece = math.max(piece ~/ 2, _least);
        await Future<void>.delayed(rest * math.min(tries * 2, 20));
      }
    }
    return id;
  }

  @override
  Future<Uint8List> file(String url) async {
    for (var n = 1;; n++) {
      try {
        // The first try doesn't wait as long. It may be on a line that died.
        return await _turns.take(() => _picture(url, n == 1 ? patience ~/ 2 : patience));
      } on Problem catch (p) {
        if (!p.unsure || n > 2) rethrow;
      } on Exception {
        if (n > 2 || !connected) throw const Problem('That picture didn’t load.');
      }
      await Future<void>.delayed(rest * (n * 2));
    }
  }

  Future<Uint8List> _picture(String url, Duration most) async {
    final client = _pictures;
    try {
      final r = await _line(client, 'GET', Uri.parse(url.startsWith('http') ? url : '$at$url'), patience);
      if (pass != null && !url.startsWith('http')) r.headers.set(HttpHeaders.cookieHeader, 'malete=$pass');
      final a = await _hear(r, most), bytes = await _all(a, patience);
      if (a.statusCode != 200 || (a.headers.contentType?.mimeType ?? '') == 'text/html') {
        throw Problem('That picture didn’t load.', status: a.statusCode == 200 ? 0 : a.statusCode);
      }
      return bytes;
    } on TimeoutException {
      // The others that were left open are probably just as dead, so the next ones get new lines.
      if (identical(client, _pictures)) {
        client.close();
        _pictures = _open(null);
      }
      rethrow;
    }
  }
}

/// Lets [most] go at once, and the rest wait their turn. What the newest page asks for goes first: whoever just opened
/// a dish is looking at that, and not at the page before it.
class Turns {
  Turns(this.most);
  final int most;
  int _busy = 0, _page = 0;
  final _since = Stopwatch()..start();
  final _waiting = <(int, Completer<void>)>[];

  Future<T> take<T>(Future<T> Function() go) async {
    // A page asks for all of its pictures at about the same time.
    if (_since.elapsedMilliseconds > 250) _page++;
    _since.reset();
    if (_busy < most) {
      _busy++;
    } else {
      final turn = Completer<void>();
      _waiting.add((_page, turn));
      await turn.future;
    }
    try {
      return await go();
    } finally {
      if (_waiting.isEmpty) {
        _busy--;
      } else {
        final newest = _waiting.fold(0, (n, w) => math.max(n, w.$1));
        _waiting.removeAt(_waiting.indexWhere((w) => w.$1 == newest)).$2.complete();
      }
    }
  }
}
