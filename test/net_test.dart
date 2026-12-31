@Timeout(Duration(seconds: 12))
library;

// The app's real way of talking to a server, against a real one that misbehaves the way networks here do.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:malete_marketplace/data/times.dart' show clockShift;
import 'package:malete_marketplace/logic/api.dart';

/// What happens to a request.
enum Luck {
  fine,

  /// The line drops before the server has heard it.
  dropped,

  /// The server does it, and the answer gets lost on the way back.
  lost,

  /// Half of the answer arrives.
  cut,

  /// Someone else answers: a Wi-Fi with a page for logging in, one that sends you to it, or a host in trouble.
  wall, moved, sick,

  /// It takes longer than anyone waits.
  slow,

  /// Nothing at all in the answer.
  empty,

  /// A line that died in someone's pocket: it looks open, and nothing ever comes back.
  dead,
}

/// Does everything once for each id, like the real one.
class Rough {
  Rough._(this._s) {
    _s.listen((r) => _answer(r).catchError((_) {}));
  }
  static Future<Rough> start() async => Rough._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
  final HttpServer _s;
  String get at => 'http://127.0.0.1:${_s.port}';

  /// What happens next, first one first. Then everything is fine.
  final next = <Luck>[];

  /// Every request that arrived, and everything that was really done.
  final asked = <String>[], done = <String>[], ids = <String?>[];
  final _said = <String, String>{};

  /// The video so far.
  final video = BytesBuilder();
  Random? wild;
  DateTime? clock;

  Future<void> _answer(HttpRequest r) async {
    final path = r.uri.path.replaceFirst('/api/', ''), once = r.headers.value('X-Once');
    var luck = next.isEmpty ? Luck.fine : next.removeAt(0);
    if (wild case final w?) luck = w.nextInt(100) < 45 ? Luck.values[1 + w.nextInt(Luck.values.length - 1)] : Luck.fine;
    asked.add('${r.method} $path');
    ids.add(once);
    if (luck == Luck.dropped) return await _hangUp(r);
    if (luck == Luck.dead) return;
    if (luck == Luck.wall || luck == Luck.moved || luck == Luck.sick) {
      await r.drain<void>();
      r.response
        ..statusCode = luck == Luck.wall ? 200 : luck == Luck.moved ? 302 : 502
        ..headers.contentType = ContentType.html;
      if (luck == Luck.moved) r.response.headers.set('Location', 'http://wifi.example/login');
      r.response.write('<!doctype html><title>Welcome to Hostel Wi-Fi</title>');
      return await r.response.close();
    }
    final bytes = await r.fold(BytesBuilder(), (b, d) => b..add(d)), body = bytes.takeBytes();
    final said = once != null && _said.containsKey(once) ? _said[once]! : _do(path, r, body);
    if (once != null) _said[once] = said;
    if (luck == Luck.lost) return await _hangUp(r);
    if (luck == Luck.slow) await Future<void>.delayed(const Duration(milliseconds: 700));
    final out = utf8.encode(luck == Luck.empty ? '' : said);
    r.response
      ..statusCode = said.contains('"error"') ? 422 : 200
      ..headers.contentType = ContentType.json
      ..contentLength = out.length;
    if (clock != null) r.response.headers.date = clock;
    if (luck == Luck.cut) {
      final line = await r.response.detachSocket(writeHeaders: false);
      line.add(utf8.encode('HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: ${out.length}\r\n\r\n'));
      line.add(out.sublist(0, out.length ~/ 2));
      await line.flush();
      return line.destroy();
    }
    r.response.add(out);
    await r.response.close();
  }

  Future<void> _hangUp(HttpRequest r) async => (await r.response.detachSocket(writeHeaders: false)).destroy();

  String _do(String path, HttpRequest r, Uint8List body) {
    if (path == 'upload/piece') {
      final from = int.parse(r.uri.queryParameters['at']!);
      if (from == video.length) video.add(body);
      return jsonEncode({'has': video.length});
    }
    if (r.method == 'GET') return jsonEncode({'ok': true});
    if (utf8.decode(body).contains('too many')) return jsonEncode({'error': 'Only 2 are left', 'fields': {'n': 'Choose fewer'}});
    done.add('$path ${utf8.decode(body)}');
    return jsonEncode({'id': 'v1', 'n': done.length});
  }

  /// Waiting for it would take forever, because of the lines that were cut.
  void close() => _s.close(force: true).ignore();
}

void main() {
  HttpOverrides.global = null;
  late Rough s;
  late HttpApi api;
  HttpApi phone([String? unheard]) => HttpApi(at: s.at, patience: const Duration(milliseconds: 400), rest: const Duration(milliseconds: 8))..unheard = unheard;
  setUp(() async {
    HttpOverrides.global = null;
    s = await Rough.start();
    api = phone();
  });
  tearDown(() {
    clockShift = Duration.zero;
    s.close();
  });
  final order = {'items': [{'id': 11, 'size': '41', 'n': 1}], 'name': 'Aisha Bello'};
  Matcher says(String words) => throwsA(isA<Problem>().having((p) => p.message, 'message', contains(words)));

  for (final bad in Luck.values.skip(1)) {
    test('${bad.name}: it’s asked again, and only done once', () async {
      s.next.addAll([bad, bad]);
      try {
        expect((await api.post('buy', order)).n('n'), 1);
      } on Problem catch (p) {
        // Whatever it was, the person can try once more.
        expect(p.unsure, isTrue);
        s.next.clear();
        expect((await api.post('buy', order)).n('n'), 1);
      }
      expect(s.done, hasLength(1));
      expect(s.ids.toSet(), hasLength(1), reason: 'the server can tell it’s the same order');
    });
  }

  test('nothing gets through, so they tap again later: one order', () async {
    s.next.addAll(List.filled(3, Luck.lost));
    await expectLater(api.post('buy', order), says('can’t reach Malete'));
    expect(s.done, hasLength(1), reason: 'the server had it all along');
    expect((await api.post('buy', order)).n('n'), 1);
    expect(s.done, hasLength(1));
    // Buying the same thing again after that is a new order.
    expect((await api.post('buy', order)).n('n'), 2);
  });

  test('the app is closed before the answer comes: still one order', () async {
    String? kept;
    api.onUnheard = (v) => kept = v;
    s.next.addAll(List.filled(3, Luck.lost));
    await expectLater(api.post('buy', order), throwsA(isA<Problem>()));
    expect(kept, contains('buy '));
    expect(kept, isNot(contains('Aisha')), reason: 'what was in it isn’t written down');
    final later = phone(kept)..onUnheard = (v) => kept = v;
    expect((await later.post('buy', order)).n('n'), 1);
    expect(s.done, hasLength(1));
    expect(kept, '{}');
  });

  test('a file of unheard things that’s broken is ignored', () async {
    for (final bad in ['', '[]', '{"buy x": 5}', '{"buy x": []}', 'null', '{"a']) {
      expect((await phone(bad).post('buy', order)).b('nothing'), isFalse, reason: bad);
    }
    expect(s.done, hasLength(6));
  });

  test('passwords are never written down', () async {
    String? kept;
    api.onUnheard = (v) => kept = v;
    for (final at in ['login', 'signup', 'me/delete', 'me/password', 'google']) {
      s.next.addAll(List.filled(3, Luck.dropped));
      await expectLater(api.post(at, {'password': 'blue kettle'}), throwsA(isA<Problem>()));
      expect(kept, '{}', reason: at);
    }
  });

  test('tapping twice sends it once', () async {
    final l = await Future.wait([for (var i = 0; i < 5; i++) api.post('buy', order)]);
    expect(l.map((r) => r.n('n')).toSet(), {1});
    expect(s.asked, hasLength(1));
  });

  test('a no from the shop isn’t asked again', () async {
    await expectLater(api.post('buy', {'n': 'too many'}), throwsA(isA<Problem>()
        .having((p) => p.message, 'message', 'Only 2 are left')
        .having((p) => p.fields['n'], 'field', 'Choose fewer')
        .having((p) => p.unsure, 'unsure', isFalse)));
    expect(s.asked, hasLength(1));
  });

  test('a Wi-Fi with its own page is named, and once they’re past it everything works', () async {
    for (final page in [Luck.wall, Luck.moved]) {
      s.next.addAll(List.filled(4, page));
      await expectLater(api.get('front'), says('This Wi-Fi wants you to log in'));
      s.next.clear();
      expect((await api.get('front')).b('ok'), isTrue);
    }
    expect(api.pass, isNull);
  });

  test('it doesn’t throw anyone out when a Wi-Fi answers for us', () async {
    final out = <String?>[];
    api
      ..pass = 'let-me-in'
      ..onPass = out.add;
    s.next.addAll(List.filled(4, Luck.wall));
    await expectLater(api.get('me'), throwsA(isA<Problem>().having((p) => p.loggedOut, 'logged out', isFalse)));
    expect((api.pass, out.length), ('let-me-in', 0));
  });

  test('very slow: it gives up, says so, and the next try has a line of its own', () async {
    s.next.addAll(List.filled(2, Luck.slow));
    final since = Stopwatch()..start();
    await expectLater(api.post('buy', order), says('very slow'));
    expect(since.elapsedMilliseconds, lessThan(2500));
    expect((await api.post('buy', order)).n('n'), 1);
    expect(s.done, hasLength(1));
  });

  test('without any connection it says so at once', () async {
    s.close();
    api.connected = false;
    final since = Stopwatch()..start();
    await expectLater(api.get('front'), says('can’t reach Malete'));
    await expectLater(api.post('buy', order), says('can’t reach Malete'));
    expect(since.elapsedMilliseconds, lessThan(300));
  });

  test('going from Wi-Fi to mobile data in the middle', () async {
    s.next.add(Luck.slow);
    final going = api.post('buy', order);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    api.renew();
    expect((await going).n('n'), 1);
    expect((await api.get('front')).b('ok'), isTrue);
    expect(s.done, hasLength(1));
  });

  test('a phone with the wrong time uses the server’s', () async {
    s.clock = DateTime.now().toUtc().add(const Duration(hours: 5));
    await api.get('front');
    expect(clockShift.inMinutes, inInclusiveRange(299, 300));
    s.clock = DateTime.now().toUtc();
    await api.get('front');
    expect(clockShift, Duration.zero);
  });

  final clip = Uint8List.fromList([for (var i = 0; i < 1100 * 1024; i++) (i * 31 + i ~/ 257) & 255]);
  for (final (name, luck) in [
    ('on a good network', <Luck>[]),
    ('with the line dropping now and then', [Luck.fine, Luck.dropped, Luck.fine, Luck.dropped, Luck.dropped, Luck.fine, Luck.dropped]),
    ('with answers that get lost', [Luck.fine, Luck.lost, Luck.lost, Luck.fine, Luck.lost, Luck.cut]),
    ('through a host in trouble and a Wi-Fi page', [Luck.fine, Luck.sick, Luck.wall, Luck.fine, Luck.moved, Luck.empty]),
  ]) {
    test('a video $name arrives whole', () async {
      s.next.addAll(luck);
      var told = 0.0;
      await api.video(clip, (d) {
        expect(d, greaterThanOrEqualTo(told));
        told = d;
      });
      expect(told, 1);
      expect(s.video.toBytes(), clip);
    });
  }

  test('a video gives up in the end, and says why', () async {
    s.next.addAll([Luck.fine, ...List.filled(40, Luck.dropped)]);
    await expectLater(api.video(clip, (_) {}), says('can’t reach Malete'));
  });

  test('half a picture isn’t kept, and neither is a page', () async {
    s.next.addAll([Luck.cut, Luck.fine]);
    expect(await api.file('/img/x.webp'), isNotEmpty);
    s.next.addAll(List.filled(3, Luck.wall));
    await expectLater(api.file('/img/x.webp'), says('didn’t load'));
    s.next.addAll(List.filled(3, Luck.cut));
    await expectLater(api.file('/img/x.webp'), says('didn’t load'));
  });

  test('a page full of pictures never holds up an order', () async {
    s.next.addAll([Luck.slow, Luck.slow, Luck.slow]);
    final pictures = [for (var i = 0; i < 12; i++) api.file('/img/$i.webp').then<Object?>((v) => v, onError: (_) => null)];
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final since = Stopwatch()..start();
    await api.post('buy', order);
    expect(since.elapsedMilliseconds, lessThan(250));
    await Future.wait(pictures);
  });

  Future<bool> comes(String url) => api.file(url).then((_) => true, onError: (_) => false);

  test('pictures that got stuck don’t keep the next ones away', () async {
    // More than there are lines for, so some give up while they're still waiting for one.
    s.next.addAll(List.filled(40, Luck.dead));
    await Future.wait([for (var i = 0; i < 14; i++) comes('/media/$i.jpg')]);
    s.next.clear();
    final since = Stopwatch()..start();
    expect(await Future.wait([for (var i = 0; i < 14; i++) comes('/media/b$i.jpg')]), everyElement(isTrue));
    expect(since.elapsedMilliseconds, lessThan(400));
  });

  test('all of a long menu arrives, however bad the start was', () async {
    s.next.addAll(List.filled(6, Luck.dead));
    expect(await Future.wait([for (var i = 0; i < 30; i++) comes('/media/$i.jpg')]), everyElement(isTrue));
  });

  test('back in the app after a while: pictures come on new lines at once', () async {
    s.next.addAll(List.filled(4, Luck.dead));
    final stuck = [for (var i = 0; i < 4; i++) comes('/media/$i.jpg')];
    await Future<void>.delayed(const Duration(milliseconds: 40));
    final since = Stopwatch()..start();
    api.fresh();
    expect(await comes('/media/new.jpg'), isTrue);
    expect(await Future.wait(stuck), everyElement(isTrue));
    expect(since.elapsedMilliseconds, lessThan(180));
  });

  test('coming back to the app doesn’t stop an order that’s on its way', () async {
    s.next.add(Luck.fine);
    final sent = api.post('buy', order);
    api.fresh();
    await sent;
    await api.post('chat', {'text': 'Good morning'});
    expect(s.done, hasLength(2));
  });

  test('what they’re looking at now comes before the page they left', () async {
    final turns = Turns(2), came = <String>[];
    Future<void> ask(String n) => turns.take(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          came.add(n);
        });
    final all = [for (final n in ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h']) ask(n)];
    await Future<void>.delayed(const Duration(milliseconds: 270));
    all.addAll([ask('X'), ask('Y')]);
    await Future.wait(all);
    expect(came, ['a', 'b', 'c', 'd', 'e', 'f', 'X', 'Y', 'g', 'h']);
  });

  // People on a very bad network, who keep tapping until it works.
  for (var seed = 1; seed <= 12; seed++) {
    test('a terrible network, day $seed: everything is done once', () async {
      s.wild = Random(seed);
      final dice = Random(seed * 7), wanted = <String>[];
      String? kept;
      var app = phone()..onUnheard = (v) => kept = v;
      for (var i = 0; i < 14; i++) {
        final (at, body) = switch (dice.nextInt(4)) {
          0 => ('buy', {'item': i}),
          1 => ('chat', {'text': 'Good morning $i'}),
          2 => ('me/saved', {'items': [i]}),
          _ => ('wallet/out', {'sum': 100 + i}),
        };
        wanted.add('$at ${jsonEncode(body)}');
        for (var tap = 0;; tap++) {
          try {
            await app.post(at, body);
            break;
          } on Problem catch (p) {
            expect(p.message, isNotEmpty);
            expect(tap, lessThan(60));
            // Sometimes they close the app and open it again before they try.
            if (dice.nextInt(4) == 0 && !at.startsWith('me/')) app = phone(kept)..onUnheard = (v) => kept = v;
          }
        }
      }
      expect(s.done, wanted);
    });
  }
}
