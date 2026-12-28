import 'dart:async';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../data/models.dart';
import '../logic/api.dart';
import '../logic/camera.dart';
import '../logic/desk.dart';
import '../logic/phone.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/fetching.dart';
import '../widgets/icons.dart';
import '../widgets/match.dart';
import '../widgets/video.dart';

enum _At { opening, blocked, broken, ready, recording, watching, sending, checking, scored }

/// Recording an item before it's sent: ten seconds for each one, a look at it, how well it matches the listing, and
/// then the shop accepts the order.
class RecordPage extends StatefulWidget {
  const RecordPage(this.id, {super.key});
  final String id;
  @override
  State<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends PageState<RecordPage> with WidgetsBindingObserver {
  late final Recorder _camera = openCamera();
  final _clock = clock.stopwatch();
  _At _at = _At.opening;
  String? _path;
  double _sent = 0;
  Future<void>? _opening;
  Timer? _pause;
  bool _away = false, _starting = false, _saving = false, _busy = false, _begun = false;

  /// What it's called on the server, once it's there.
  String? _video;
  List<String> _frames = const [];

  Order? get _o => store.saleBy(widget.id);
  int get _items => (_o?.lines.length ?? 1).clamp(1, 3);
  int get _length => 10 * _items;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    every(100, _tick);
  }

  /// How long it records depends on the order, which isn't known any earlier.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    _open();
  }

  @override
  void dispose() {
    _pause?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _camera.close();
    super.dispose();
  }

  /// The camera has to be given back while the app is away.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _away = true;
      if (_at != _At.ready && _at != _At.recording) return;
      _clock.stop();
      _camera.close();
      setState(() => _at = _At.opening);
    } else if (state == AppLifecycleState.resumed && _away) {
      // Only if it was really away. The phone's own question about the camera also ends here, and opening it
      // again then would ask the same question for ever.
      _away = false;
      if (_saving || _at.index > _At.broken.index) return;
      _open();
    }
  }

  /// Opens the camera, and only once however often it's asked for.
  Future<void> _open() => _opening ??= _openNow().whenComplete(() => _opening = null);

  Future<void> _openNow() async {
    setState(() => _at = _At.opening);
    final how = await _camera.open(_length);
    if (!mounted || _away) {
      await _camera.close();
      // Back already, while it was closing.
      if (!mounted || _away) return;
      return _openNow();
    }
    setState(() => _at = switch (how) {
          Opened.yes => _At.ready,
          Opened.refused => _At.blocked,
          Opened.failed => _At.broken,
        });
  }

  void _tick() {
    if (!mounted || _at != _At.recording) return;
    setState(() {});
    if (_clock.elapsed.inSeconds >= _length) _stop();
  }

  /// The camera stopped working. Another app may have taken it.
  Future<void> _broke() async {
    _clock.stop();
    await _camera.close();
    if (mounted && !_away) setState(() => _at = _At.broken);
  }

  Future<void> _start() async {
    if (_starting) return;
    _starting = true;
    try {
      await _camera.start();
    } catch (_) {
      return _broke();
    } finally {
      _starting = false;
    }
    if (_at != _At.ready) return;
    _clock
      ..reset()
      ..start();
    if (mounted) setState(() => _at = _At.recording);
  }

  Future<void> _stop() async {
    _clock.stop();
    _saving = true;
    setState(() => _at = _At.opening);
    final String path;
    try {
      path = await _camera.stop();
    } catch (_) {
      return _broke();
    } finally {
      _saving = false;
    }
    await _camera.close();
    if (!mounted) return;
    setState(() {
      _path = path;
      _video = null;
      _at = _At.watching;
    });
  }

  /// Leaving the page ends the wait.
  Future<void> _wait(int ms) {
    final done = Completer<void>();
    _pause = Timer(Duration(milliseconds: ms), done.complete);
    return done.future;
  }

  Future<void> _send() async {
    final o = _o!, path = _path!, least = calm(context) ? 900 : 1600;
    setState(() {
      _sent = 0;
      _at = _video == null ? _At.sending : _At.checking;
    });
    final ok = await nav.attempt(() async {
      if (_video == null) {
        _frames = await Phone.frames(path, 5 * _items);
        final Uint8List clip;
        try {
          clip = await _camera.read(path);
        } catch (_) {
          // The phone was full, or it cleared it away.
          throw const Problem('Your phone couldn’t keep the video. Free up some space, then record it again.');
        }
        _video = await store.uploadRecording(clip, (done) {
          if (mounted) setState(() => _sent = done);
        });
      }
      if (mounted) setState(() => _at = _At.checking);
      // The animation is always seen, however quick the answer is.
      await Future.wait([store.sendRecording(o, _video!, _frames), _wait(least)]);
      // Many recordings at once wait for their turn. The server gives up by itself after a while.
      while (mounted && (_o?.checking ?? false)) {
        await _wait(2500);
        if (mounted) await store.askScore(o);
      }
    });
    if (!mounted) return;
    setState(() => _at = ok ? _At.scored : _At.watching);
  }

  Future<void> _accept() async {
    final o = _o!;
    setState(() => _busy = true);
    final here = nav.staying(), ok = await nav.attempt(() => store.acceptSale(o));
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok || !here()) return;
    nav.back(drop: true);
    if (nav.top.name != 'sale') nav.go('sale', [o.id]);
    nav.toast(o.delivery ? 'Accepted. We’re finding a biker.' : 'Accepted. We’ve told ${o.name}.');
  }

  /// What to show the camera now.
  String get _show {
    final s = _clock.elapsedMilliseconds / 1000, o = _o!, i = (s ~/ 10).clamp(0, _items - 1), part = s - i * 10;
    final what = part < 4
        ? 'Show the front'
        : part < 7
            ? 'Turn it round'
            : o.lines[i].label.isEmpty
                ? 'Go close'
                : 'Show the label: ${o.lines[i].label}';
    return _items > 1 ? '${o.lines[i].name}: ${uncap(what)}' : what;
  }

  @override
  Widget build(BuildContext context) {
    final o = _o;
    if (o == null) return const Fetching('Record it');
    final what = o.lines.map((l) => [l.name, l.label].where((s) => s.isNotEmpty).join(', ')).join(' and ');
    return Pg(
      top: const Bar('Record it'),
      body: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.paddingOf(context).bottom + 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: _stage(o, what)),
          const SizedBox(height: 16),
          _controls(),
        ]),
      ),
    );
  }

  Widget _stage(Order o, String what) => switch (_at) {
        _At.blocked => Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Ic('cam', size: 54, color: C.link),
              const SizedBox(height: 16),
              heading('Let Malete use your camera', 24, ls: -.7, align: TextAlign.center),
              const SizedBox(height: 18),
              const Btn('Open settings', onTap: Phone.openSettings),
            ]),
          ),
        _At.broken => Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Ic('cam', size: 54, color: C.link),
              const SizedBox(height: 16),
              heading('The camera didn’t open', 24, ls: -.7, align: TextAlign.center),
              const SizedBox(height: 18),
              Btn('Try again', onTap: _open),
            ]),
          ),
        _At.watching => Center(child: Clip2(key: ValueKey(_path), height: 900, () => _camera.player(_path!))),
        _At.sending || _At.checking => Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (_at == _At.checking)
                Comparing(o.lines.first.photo, _frames)
              else
                SizedBox.square(
                  dimension: 132,
                  child: CustomPaint(
                    painter: Ring(_sent, context.skin.main, context.skin.line),
                    child: Center(child: _sent > 0 ? tx('${(_sent * 100).round()}%', 27, 750) : const Spinner()),
                  ),
                ),
              const SizedBox(height: 22),
              heading(_at == _At.checking ? 'Checking the video' : 'Sending the video', 25, ls: -.7),
              const SizedBox(height: 4),
              tx('Keep this page open', 16, 400, C.mute),
            ]),
          ),
        _At.scored => _score(o),
        _ => ClipRRect(
            borderRadius: rounded(24),
            child: ColoredBox(
              color: C.door,
              child: Stack(fit: StackFit.expand, children: [
                if (_at != _At.opening) _camera.preview() else const Center(child: Spinner(light: true)),
                Positioned(
                  left: 14,
                  right: 14,
                  top: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(color: const Color(0xCC35211E), borderRadius: rounded(16)),
                    child: Text(
                      _at == _At.recording ? _show : what,
                      textAlign: TextAlign.center,
                      style: ts(_at == _At.recording ? 21 : 17, w: 650, c: C.on, lh: 1.3),
                    ),
                  ),
                ),
              ]),
            ),
          ),
      };

  Widget _score(Order o) => Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (o.score case final s?) ...[
              ScoreRing(s, size: 168, grow: true),
              const SizedBox(height: 22),
              heading(matchWords(s), 25, ls: -.7, align: TextAlign.center),
            ] else ...[
              const Ic('cam', size: 54, color: C.link),
              const SizedBox(height: 16),
              heading('We couldn’t check this one', 25, ls: -.7, align: TextAlign.center),
              const SizedBox(height: 6),
              tx('You can still accept it.', 16.5, 400, C.soft),
            ],
            for (final n in o.noticed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(n, textAlign: TextAlign.center, style: ts(16.5, c: C.soft, lh: 1.4)),
              ),
          ]),
        ),
      );

  Widget _controls() {
    switch (_at) {
      case _At.watching:
        return Two([
          Btn('Record again', style: BtnStyle.soft, size: 16, onTap: _open),
          Btn('Continue', onTap: _send),
        ]);
      case _At.scored:
        return Two([
          Btn('Record again', style: BtnStyle.soft, size: 16, onTap: _busy ? null : _open),
          Btn('Accept', busy: _busy, onTap: _accept),
        ]);
      case _At.blocked || _At.broken || _At.sending || _At.checking:
        return const SizedBox();
      default:
        final on = _at == _At.recording, left = _length - _clock.elapsed.inSeconds;
        return Column(children: [
          Tap(
            onTap: _at == _At.ready ? _start : null,
            label: on ? '$left seconds left' : 'Start recording',
            child: SizedBox.square(
              dimension: 86,
              child: CustomPaint(
                painter: Ring(
                  on ? _clock.elapsedMilliseconds / 1000 / _length : 0,
                  context.skin.main,
                  context.skin.line,
                ),
                child: Center(
                  child: on
                      ? tx('$left', 30, 750)
                      : Container(
                          width: 62,
                          height: 62,
                          decoration: const BoxDecoration(color: C.danger, shape: BoxShape.circle),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          tx(on ? 'Recording' : '$_length seconds', 15.5, 600, C.soft),
        ]);
    }
  }
}
