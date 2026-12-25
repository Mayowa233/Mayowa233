import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';

import '../actions.dart';
import '../data/models.dart';
import '../logic/camera.dart';
import '../logic/desk.dart';
import '../logic/phone.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/fetching.dart';
import '../widgets/icons.dart';
import '../widgets/video.dart';

enum _At { opening, blocked, broken, ready, recording, watching, sending, checking }

/// Recording an item before it's sent: ten seconds for each one, a look at it, and off it goes.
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
  bool _away = false, _starting = false, _saving = false;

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
    _open();
    every(100, _tick);
  }

  @override
  void dispose() {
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
    final how = await _camera.open();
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

  Future<void> _send({bool sure = false}) async {
    final o = _o!, path = _path!;
    setState(() {
      _sent = 0;
      _at = _video == null ? _At.sending : _At.checking;
    });
    List<String> ask = const [];
    final ok = await nav.attempt(() async {
      if (_video == null) {
        _frames = await Phone.frames(path, 3 * _items);
        _video = await store.uploadRecording(await _camera.read(path), (done) {
          if (mounted) setState(() => _sent = done);
        });
      }
      if (mounted) setState(() => _at = _At.checking);
      ask = await store.sendRecording(o, _video!, _frames, sure: sure);
    });
    if (!mounted) return;
    if (ok && ask.isEmpty) {
      nav.back(drop: true);
      if (nav.top.name != 'sale') nav.go('sale', [o.id]);
      nav.toast(o.delivery ? 'Sent. We’re finding a biker.' : 'Sent. We’ve told ${o.name}.');
      return;
    }
    setState(() => _at = _At.watching);
    if (ok) {
      nav.sheet((_) => SheetBody(
            title: 'Please check this',
            foot: [
              Btn('Record again', style: BtnStyle.soft, size: 16, onTap: () {
                nav.close();
                _open();
              }),
              Btn('It’s right, send it', size: 16, onTap: () {
                nav.close();
                _send(sure: true);
              }),
            ],
            children: [
              for (final s in ask)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 11, children: [
                    const Ic('ask', size: 23, color: C.amber),
                    Expanded(child: tx(s, 16.5, 400, null, 0, 1.4)),
                  ]),
                ),
              const SizedBox(height: 6),
            ],
          ));
    }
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
              SizedBox.square(
                dimension: 132,
                child: CustomPaint(
                  painter: _Ring(_at == _At.checking ? 1 : _sent, context.skin.main, context.skin.line),
                  child: Center(
                    child: _at == _At.checking ? const Spinner() : tx('${(_sent * 100).round()}%', 27, 750),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              heading(_at == _At.checking ? 'Checking it' : 'Sending it', 25, ls: -.7),
              const SizedBox(height: 4),
              tx('Keep this page open', 16, 400, C.mute),
            ]),
          ),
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

  Widget _controls() {
    switch (_at) {
      case _At.watching:
        return Two([
          Btn('Record again', style: BtnStyle.soft, size: 16, onTap: _open),
          Btn('Send it', onTap: _send),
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
                painter: _Ring(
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

/// A circle that fills up.
class _Ring extends CustomPainter {
  const _Ring(this.t, this.color, this.back);
  final double t;
  final Color color, back;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, 6.2832, false, p..color = back);
    if (t > 0) canvas.drawArc(r, -1.5708, 6.2832 * t.clamp(0, 1), false, p..color = color);
  }

  @override
  bool shouldRepaint(_Ring o) => o.t != t || o.color != color;
}
