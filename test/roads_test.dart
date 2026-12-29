@Timeout(Duration(seconds: 20))
library;

// Networks that can only reach us some of the time, or only one of our addresses.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:malete_marketplace/logic/api.dart';
import 'package:malete_marketplace/logic/roads.dart';

void main() {
  late HttpServer s;
  final tried = <String>[];

  /// What happens to a line to each address. Anything that isn't here gets through.
  final fate = <String, String>{};
  var names = <String>['127.0.0.1', '127.0.0.2'];
  String? book;

  setUp(() async {
    HttpOverrides.global = null;
    tried.clear();
    fate.clear();
    names = ['127.0.0.1', '127.0.0.2'];
    book = null;
    s = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    s.listen((r) async {
      await r.drain<void>();
      r.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'ok': true}));
      await r.response.close();
    });
  });
  tearDown(() => s.close(force: true));

  Roads roads({List<String> known = const ['127.0.0.8', '127.0.0.9'], int limit = 1500, int gap = 60}) => Roads(
        limit: Duration(milliseconds: limit),
        gap: Duration(milliseconds: gap),
        known: known,
        find: (name) async {
          if (book == 'silent') return Completer<List<InternetAddress>>().future;
          if (book == 'lost') throw const SocketException('Failed host lookup');
          return [for (final a in names) InternetAddress(a)];
        },
        dial: (to, port) async {
          tried.add(to.address);
          switch (fate[to.address]) {
            case 'silent':
              final never = Completer<Socket>();
              return ConnectionTask.fromSocket(never.future, () => never.isCompleted ? null : never.completeError(const SocketException('Stopped')));
            case 'refused':
              throw const SocketException('Connection refused');
            case 'deaf':
              // It opens, and nothing ever comes through.
              final hole = await ServerSocket.bind(to, 0);
              hole.listen((l) => l.listen((_) {}, onError: (_) {}));
              addTearDown(hole.close);
              return Socket.startConnect(to, hole.port);
          }
          return Socket.startConnect(to, port);
        },
      );
  HttpApi phone(Roads w) => HttpApi(at: 'http://malete.test:${s.port}', patience: const Duration(milliseconds: 900), rest: const Duration(milliseconds: 8), ways: w);

  test('on a good network it’s the usual way, and only that', () async {
    final w = roads();
    expect((await phone(w).get('me')).b('ok'), isTrue);
    expect(tried, ['127.0.0.1']);
    expect(w.best, isNull);
  });

  test('the usual address is silent: another one answers, and goes first from then on', () async {
    fate['127.0.0.1'] = fate['127.0.0.2'] = 'silent';
    final w = roads(), kept = <List<String>>[], api = phone(w)..onRoads = ((v, detour) => detour ? kept.add(v) : null);
    final since = Stopwatch()..start();
    expect((await api.get('me')).b('ok'), isTrue);
    expect(since.elapsedMilliseconds, lessThan(700));
    expect((w.best, kept.last.first), ('127.0.0.8', '127.0.0.8'));
    tried.clear();
    api.renew();
    await api.get('me');
    expect(tried, ['127.0.0.8']);
  });

  for (final how in ['silent', 'lost']) {
    test('the network can’t find our name ($how)', () async {
      book = how;
      final api = phone(roads());
      expect((await api.get('me')).b('ok'), isTrue);
      expect((await api.post('login', {'login': 'a'})).b('ok'), isTrue);
    });
  }

  test('refused everywhere but one', () async {
    for (final a in ['127.0.0.1', '127.0.0.2', '127.0.0.8']) {
      fate[a] = 'refused';
    }
    expect((await phone(roads(gap: 5000)).get('me')).b('ok'), isTrue);
    expect(tried, ['127.0.0.1', '127.0.0.2', '127.0.0.8', '127.0.0.9']);
  });

  test('nothing gets through: it stops, and says what to do', () async {
    for (final a in ['127.0.0.1', '127.0.0.2', '127.0.0.8', '127.0.0.9']) {
      fate[a] = 'silent';
    }
    var doubts = 0;
    final since = Stopwatch()..start(), api = phone(roads(limit: 600))..onFar = () => doubts++;
    Matcher says(String s) => throwsA(isA<Problem>().having((p) => p.message, 'message', contains(s)));
    await expectLater(api.post('login', {'login': 'a'}), says('turn on a VPN'));
    // Every way was tried once, so nobody waits for it all again.
    expect(since.elapsedMilliseconds, lessThan(1000));
    expect((doubts, api.trouble, api.why?.$1), (1, Trouble.far, Api.farTitle));

    // The data is finished: a VPN won't help.
    api.works = false;
    await expectLater(api.post('login', {'login': 'a'}), says('Check your data balance'));
    expect(api.why?.$1, Api.emptyTitle);

    // Another network: it works, and there's nothing to say.
    fate.clear();
    expect((await api.post('login', {'login': 'a'})).b('ok'), isTrue);
    expect(api.why, isNull);
  });

  test('the network cuts every line before we can prove it’s us', () async {
    final cut = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    cut.listen((l) => l.destroy());
    addTearDown(cut.close);
    final api = HttpApi(at: 'https://malete.test:${cut.port}', patience: const Duration(milliseconds: 900), rest: const Duration(milliseconds: 8), ways: roads());
    await expectLater(api.post('login', {'login': 'a'}), throwsA(isA<Problem>().having((p) => p.message, 'message', Api.far)));
  });

  test('a line that opens and then says nothing: the next try goes another way', () async {
    fate['127.0.0.1'] = 'deaf';
    final api = phone(roads());
    expect((await api.post('login', {'login': 'a'})).b('ok'), isTrue);
    expect(tried, ['127.0.0.1', '127.0.0.2']);
  });

  test('what worked before is gone: the usual way again', () async {
    fate['127.0.0.9'] = 'refused';
    final w = roads(), api = phone(w)..roads = const ['127.0.0.9', 'not an address', ''];
    w.best = '127.0.0.9';
    expect((await api.get('me')).b('ok'), isTrue);
    expect(tried, ['127.0.0.9', '127.0.0.1']);
    expect(w.best, isNull);
    expect(api.roads, ['127.0.0.9', '127.0.0.8']);
  });

  test('the phone says it isn’t connected, and it is', () async {
    var told = 0;
    final api = phone(roads())..connected = false..onReached = () => told++;
    await api.get('me');
    expect(told, 1);
  });

  group('only our own server is believed', () {
    late Directory d;
    late SecurityContext trust;
    var ready = false;
    setUpAll(() async {
      d = await Directory.systemTemp.createTemp('roads');
      Future<bool> made(String name) async =>
          (await Process.run('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '2', '-keyout', '${d.path}/$name.key', '-out', '${d.path}/$name.pem', '-subj', '/CN=$name', '-addext', 'subjectAltName=DNS:$name'])).exitCode == 0;
      try {
        ready = await made('malete.test') && await made('thief.test');
      } on ProcessException {
        // Nothing here makes certificates.
      }
      if (ready) {
        trust = SecurityContext(withTrustedRoots: false)
          ..setTrustedCertificates('${d.path}/malete.test.pem')
          ..setTrustedCertificates('${d.path}/thief.test.pem');
      }
    });
    tearDownAll(() => d.delete(recursive: true));

    Future<HttpServer> safe(String name) async {
      final v = await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, SecurityContext()
        ..useCertificateChain('${d.path}/$name.pem')
        ..usePrivateKey('${d.path}/$name.key'));
      v.listen((r) async {
        r.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'ok': true, 'from': name}));
        await r.response.close();
      });
      addTearDown(() => v.close(force: true));
      return v;
    }

    test('someone else at the first address is passed by', () async {
      if (!ready) return markTestSkipped('No openssl');
      final ours = await safe('malete.test'), thief = await safe('thief.test');
      final w = Roads(
        limit: const Duration(seconds: 3),
        gap: const Duration(milliseconds: 300),
        known: const ['127.0.0.8'],
        trust: trust,
        find: (_) async => [InternetAddress('127.0.0.1')],
        dial: (to, _) => Socket.startConnect(InternetAddress.loopbackIPv4, to.address == '127.0.0.8' ? ours.port : thief.port),
      );
      final api = HttpApi(at: 'https://malete.test', ways: w, patience: const Duration(seconds: 2), rest: const Duration(milliseconds: 8));
      expect((await api.get('me')).s('from'), 'malete.test');
      expect(w.best, '127.0.0.8');
    });

    test('and when there’s nobody else, nothing is sent', () async {
      if (!ready) return markTestSkipped('No openssl');
      final thief = await safe('thief.test');
      final w = Roads(limit: const Duration(seconds: 2), trust: trust, find: (_) async => [InternetAddress('127.0.0.1')], dial: (_, _) => Socket.startConnect(InternetAddress.loopbackIPv4, thief.port));
      await expectLater(HttpApi(at: 'https://malete.test', ways: w, patience: const Duration(seconds: 1), rest: const Duration(milliseconds: 8)).post('login', {'password': 'x'}), throwsA(isA<Problem>()));
    });
  });
}
