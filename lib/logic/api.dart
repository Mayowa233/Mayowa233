import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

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
  List<int> numbers(String k) => [for (final v in map[k] is List ? map[k] as List : const []) (v as num).toInt()];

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

  Future<J> get(String at);
  Future<J> post(String at, [Map<String, Object?> body = const {}]);

  /// Sends a video in small pieces, so a weak network only repeats the last one. Gives back its id.
  Future<String> video(Uint8List bytes, void Function(double done) tell);

  /// A picture or a video, once it has arrived. [private] ones need [pass].
  Future<Uint8List> file(String url);

  /// Where our website is.
  String get at => siteUrl;
}

class HttpApi extends Api {
  HttpApi({this.at = siteUrl, this.version = '1'});
  @override
  final String at;
  final String version;

  late final _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..idleTimeout = const Duration(seconds: 40)
    ..userAgent = 'MaleteApp/$version (Android)';

  /// What the shops looked like last time, so they're only sent again when something changed.
  String? _tag;
  J? _front;

  Future<J> _ask(String method, String path, {List<int>? body, String type = 'application/json'}) async {
    try {
      final r = await _client.openUrl(method, Uri.parse('$at/api/$path')).timeout(const Duration(seconds: 20));
      r.followRedirects = false;
      if (pass != null) r.headers.set(HttpHeaders.cookieHeader, 'malete=$pass');
      if (method == 'POST') r.headers.set('X-Malete', '1');
      if (path == 'front' && _tag != null) r.headers.set(HttpHeaders.ifNoneMatchHeader, _tag!);
      if (body != null) {
        r.headers.set(HttpHeaders.contentTypeHeader, type);
        r.contentLength = body.length;
        r.add(body);
      }
      final a = await r.close().timeout(const Duration(seconds: 60));
      for (final c in a.cookies) {
        if (c.name == 'malete') _took(c.value.isEmpty || c.value == 'deleted' ? null : c.value);
      }
      if (a.statusCode == 304 && _front != null) {
        await a.drain<void>();
        return _front!;
      }
      final text = await utf8.decoder.bind(a).join().timeout(const Duration(seconds: 60));
      final J j;
      try {
        j = J.of(jsonDecode(text));
      } on FormatException {
        throw Problem('Something went wrong on our side. Please try again in a minute.', status: a.statusCode);
      }
      if (a.statusCode >= 400) {
        throw Problem(
          j.s('error').isEmpty ? 'Something went wrong. Please try again.' : j.s('error'),
          status: a.statusCode,
          fields: {for (final e in j.j('fields').map.entries) e.key: '${e.value}'},
          data: j,
        );
      }
      if (path == 'front') {
        _tag = a.headers.value(HttpHeaders.etagHeader);
        _front = j;
      }
      return j;
    } on Problem {
      rethrow;
    } on Exception catch (e) {
      debugPrint('No answer from $path: $e');
      throw const Problem('We can’t reach Malete right now. Check your internet and try again.');
    }
  }

  void _took(String? v) {
    if (v == pass) return;
    pass = v;
    onPass?.call(v);
  }

  @override
  Future<J> get(String at) => _ask('GET', at);

  @override
  Future<J> post(String at, [Map<String, Object?> body = const {}]) =>
      _ask('POST', at, body: utf8.encode(jsonEncode(body)));

  static const _piece = 512 * 1024;

  @override
  Future<String> video(Uint8List bytes, void Function(double done) tell) async {
    final id = (await post('upload/video', {'size': bytes.length})).s('id');
    var sent = 0, tries = 0;
    while (sent < bytes.length) {
      final end = math.min(sent + _piece, bytes.length);
      try {
        final r = await _ask('POST', 'upload/piece?id=$id&at=$sent',
            body: Uint8List.sublistView(bytes, sent, end), type: 'application/octet-stream');
        tries = 0;
        sent = r.has('has') ? r.n('has') : bytes.length;
        tell(sent / bytes.length);
      } on Problem catch (p) {
        if (!p.lost || ++tries > 5) rethrow;
        await Future<void>.delayed(Duration(seconds: tries * 2));
      }
    }
    return id;
  }

  @override
  Future<Uint8List> file(String url) async {
    final r = await _client.getUrl(Uri.parse(url.startsWith('http') ? url : '$at$url')).timeout(const Duration(seconds: 20));
    if (pass != null && !url.startsWith('http')) r.headers.set(HttpHeaders.cookieHeader, 'malete=$pass');
    final a = await r.close().timeout(const Duration(seconds: 60));
    final bytes = await consolidateHttpClientResponseBytes(a);
    if (a.statusCode != 200) throw Problem('That picture didn’t load.', status: a.statusCode);
    return bytes;
  }
}
