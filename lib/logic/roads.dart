import 'dart:async';
import 'dart:io';

/// The addresses our server answered at when this app was built. It sends newer ones with the shops.
const knownRoads = ['88.223.87.62', '147.79.72.105', '88.223.87.29', '147.79.79.255', '179.198.223.34'];

/// Opens the lines to our server.
///
/// Some networks can't find our name now and then, or can't get to one of our addresses while another works.
/// So the other ways get their chance too, each a moment after the one before. The first line that's open, and
/// that proves it's ours, is the one we use, and that way goes first the next time.
class Roads {
  Roads({this.limit = const Duration(seconds: 10), this.gap = const Duration(milliseconds: 1200), this.known = const [], this.find = InternetAddress.lookup, this.trust, this.dial = _dial});

  /// How long all of them get together, and how long one gets before the next one starts too.
  final Duration limit, gap;

  /// Where else our server is, best first.
  List<String> known;

  /// Tests answer for these.
  final Future<List<InternetAddress>> Function(String name) find;
  final Future<ConnectionTask<Socket>> Function(InternetAddress to, int port) dial;
  final SecurityContext? trust;
  static Future<ConnectionTask<Socket>> _dial(InternetAddress to, int port) => Socket.startConnect(to, port);

  /// What worked when the usual way didn't. Kept on the phone.
  String? best;
  void Function()? onBest;

  /// A certificate that isn't right. The line is never used.
  void Function(X509Certificate c)? onBad;

  /// These opened, and then nothing came through. They go last for a while.
  final _tired = <String, DateTime>{};
  void tired(String address) {
    _tired[address] = DateTime.now();
    if (best == address) best = null;
  }

  bool _rests(String a) => _tired[a]?.isAfter(DateTime.now().subtract(const Duration(minutes: 10))) ?? false;

  /// For [HttpClient.connectionFactory].
  Future<ConnectionTask<Socket>> open(Uri uri, String? proxy, int? port) async {
    if (proxy != null) return Socket.startConnect(proxy, port!);
    final race = _Race(this, uri);
    return ConnectionTask.fromSocket(race.run(), race.stop);
  }
}

class _Race {
  _Race(this.roads, this.uri);
  final Roads roads;
  final Uri uri;

  final _won = Completer<Socket>();
  final _tried = <String>{}, _tasks = <ConnectionTask<Socket>>{}, _lines = <Socket>{};
  List<String> _found = const [];
  bool _looking = true;
  int _going = 0;
  Timer? _next, _end;
  Object? _why;

  Future<Socket> run() {
    _end = Timer(roads.limit, () => _lose(const SocketException('Nobody answered in time')));
    _look();
    if (roads.best != null) {
      _start();
    } else {
      _next = Timer(roads.gap, _start);
    }
    return _won.future;
  }

  Future<void> _look() async {
    try {
      _found = [for (final a in await roads.find(uri.host)) a.address];
    } on Exception catch (e) {
      _why = e;
    }
    _looking = false;
    if (!_won.isCompleted && _going == 0) _start();
  }

  /// The next one that hasn't had its chance.
  String? _pick() {
    final all = [?roads.best, ..._found, ...roads.known].where((a) => !_tried.contains(a));
    return all.where((a) => !roads._rests(a)).firstOrNull ?? all.firstOrNull;
  }

  void _start() {
    _next?.cancel();
    if (_won.isCompleted) return;
    final to = _pick();
    if (to == null) {
      if (_going == 0 && !_looking) _lose(_why ?? const SocketException('No way there'));
      return;
    }
    _tried.add(to);
    _next = Timer(roads.gap, _start);
    _try(to);
  }

  Future<void> _try(String to) async {
    _going++;
    try {
      final task = await roads.dial(InternetAddress(to), uri.port);
      _tasks.add(task);
      if (_won.isCompleted) task.cancel();
      final open = await task.socket;
      _lines.add(open);
      var line = open;
      if (!_won.isCompleted && uri.isScheme('https')) {
        line = await SecureSocket.secure(open, host: uri.host, context: roads.trust, onBadCertificate: (c) {
          roads.onBad?.call(c);
          return false;
        });
      }
      if (_won.isCompleted) return line.destroy();
      _tasks.remove(task);
      _lines.remove(open);
      _win(to, line);
    } on Exception catch (e) {
      _why = e;
      if (roads.best == to) roads.best = null;
    }
    _going--;
    // No need to wait for the next one's turn.
    _start();
  }

  void _win(String to, Socket line) {
    // The usual way needs no remembering.
    final best = _found.firstOrNull == to ? null : to;
    if (best != roads.best) {
      roads.best = best;
      roads.onBest?.call();
    }
    _won.complete(line);
    stop();
  }

  void _lose(Object why) {
    if (!_won.isCompleted) _won.completeError(why);
    stop();
  }

  void stop() {
    _next?.cancel();
    _end?.cancel();
    if (!_won.isCompleted) _won.completeError(const SocketException('Stopped'));
    for (final t in _tasks) {
      t.cancel();
    }
    for (final l in _lines) {
      l.destroy();
    }
  }
}
