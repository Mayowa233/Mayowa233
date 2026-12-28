import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../data/times.dart' show clockShift;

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

/// How the app talks to the server. Tests use one that answers from memory.
abstract class Api {
  /// Proves who is logged in. Kept on the phone, and shared with the pages for opening a shop.
  String? pass;
  void Function(String? pass)? onPass;

  /// The ids of things we sent and never heard about. Kept on the phone, so that doing the same thing again
  /// after the app was closed is still the same thing to the server, and nobody pays twice.
  String? unheard;
  void Function(String unheard)? onUnheard;

  /// The phone has a connection of some kind.
  bool connected = true;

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

  /// Where our website is.
  String get at => siteUrl;
}

class HttpApi extends Api {
  HttpApi({this.at = siteUrl, this.version = '1', this.patience = const Duration(seconds: 30), this.rest = const Duration(milliseconds: 900)});
  @override
  final String at;
  final String version;

  /// How long an answer may take, and how long to wait before asking again.
  final Duration patience, rest;

  static const _away = 'We can’t reach Malete right now. Check your internet and try again.';
  static const _slow = 'Your network is very slow right now. Try again, or move somewhere with better signal.';
  static const _ours = 'Something went wrong on our side. Please try again in a minute.';
  static const _wall = 'This Wi-Fi wants you to log in to it first. Do that in your browser, or use mobile data.';
  static const _clock = 'Your phone’s date or time is wrong. Set it right in your phone’s settings, then try again.';

  /// The phone's clock is outside the days our certificate is good for.
  bool _wrongDay = false;

  HttpClient _open([int most = 6]) => HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..idleTimeout = const Duration(seconds: 20)
    ..maxConnectionsPerHost = most
    ..userAgent = 'MaleteApp/$version (Android)'
    ..badCertificateCallback = (c, _, _) {
      final now = DateTime.now();
      _wrongDay = now.isBefore(c.startValidity) || now.isAfter(c.endValidity);
      return false;
    };

  /// Pictures wait for each other, so they never hold up an order.
  late HttpClient _client = _open(), _pictures = _open(3);

  @override
  void renew() {
    _client.close();
    _pictures.close();
    _client = _open();
    _pictures = _open(3);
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
  Future<J> _ask(String method, String path, {List<int>? body, String type = 'application/json', String? once, int tries = 3}) async {
    final since = Stopwatch()..start(), me = pass;
    for (var n = 1;; n++) {
      try {
        return await _try(method, path, body, type, once, me);
      } on Problem catch (p) {
        // Our server answers in its own words, so there's no use asking again for those.
        final again = p.lost || p.status >= 500 && !p.data.has('error');
        if (!again || _wrongDay || n >= tries || !connected || since.elapsed > patience * 1.5) rethrow;
      }
      await Future<void>.delayed(rest * (n * n));
    }
  }

  /// [me] is who was logged in when it was asked. They may have logged out while it was on its way.
  Future<J> _try(String method, String path, List<int>? body, String type, String? once, String? me) async {
    final client = _client;
    try {
      _wrongDay = false;
      final r = await client.openUrl(method, Uri.parse('$at/api/$path')).timeout(const Duration(seconds: 20));
      r.followRedirects = false;
      if (me != null) r.headers.set(HttpHeaders.cookieHeader, 'malete=$me');
      if (method == 'POST') r.headers.set('X-Malete', '1');
      if (once != null) r.headers.set('X-Once', once);
      if (path == 'front' && tag != null) r.headers.set(HttpHeaders.ifNoneMatchHeader, tag!);
      if (body != null) {
        r.headers.set(HttpHeaders.contentTypeHeader, type);
        r.contentLength = body.length;
        r.add(body);
      }
      final a = await _hear(r, patience);
      if (a.statusCode == 304 && _front != null) {
        await a.drain<void>();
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
      // Nothing more will come on this one, so the next try gets a line of its own.
      if (identical(client, _client)) {
        client.close();
        _client = _open();
      }
      throw const Problem(_slow);
    } on HandshakeException catch (e) {
      debugPrint('No safe line for $path: $e');
      throw Problem(_wrongDay ? _clock : _away);
    } on Exception catch (e) {
      debugPrint('No answer from $path: $e');
      throw const Problem(_away);
    }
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

  /// Everything in an answer. One that takes too long is let go of, or it would hold its line for good and
  /// nothing after it would get through.
  static Future<Uint8List> _all(HttpClientResponse a, Duration most) {
    final out = BytesBuilder(copy: false), done = Completer<Uint8List>();
    late final StreamSubscription<List<int>> s;
    Timer? slow;
    void end(void Function() then) {
      slow?.cancel();
      if (!done.isCompleted) then();
    }

    s = a.listen(
      (d) => out.add(d),
      onError: (Object e, StackTrace t) => end(() => done.completeError(e, t)),
      onDone: () => end(() => done.complete(out.takeBytes())),
      cancelOnError: true,
    );
    slow = Timer(most, () {
      s.cancel().ignore();
      end(() => done.completeError(TimeoutException('Too slow', most)));
    });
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
            body: Uint8List.sublistView(bytes, sent, end), type: 'application/octet-stream', tries: 1);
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
        final r = await _pictures.getUrl(Uri.parse(url.startsWith('http') ? url : '$at$url')).timeout(const Duration(seconds: 20));
        if (pass != null && !url.startsWith('http')) r.headers.set(HttpHeaders.cookieHeader, 'malete=$pass');
        final a = await _hear(r, patience), bytes = await _all(a, patience * 3);
        if (a.statusCode != 200 || (a.headers.contentType?.mimeType ?? '') == 'text/html') {
          throw Problem('That picture didn’t load.', status: a.statusCode == 200 ? 0 : a.statusCode);
        }
        return bytes;
      } on Problem catch (p) {
        if (!p.unsure || n > 2) rethrow;
      } on Exception {
        if (n > 2 || !connected) throw const Problem('That picture didn’t load.');
      }
      await Future<void>.delayed(rest * (n * 2));
    }
  }
}
