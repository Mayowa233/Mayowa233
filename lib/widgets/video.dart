import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

import '../theme.dart';
import 'common.dart';
import 'icons.dart';

/// A short recording that plays over and over without sound. A tap stops it, and starts it again.
class Clip2 extends StatefulWidget {
  const Clip2(this.open, {super.key, this.height = 380});

  /// Asked once.
  final VideoPlayerController Function() open;
  final double height;
  @override
  State<Clip2> createState() => _Clip2State();
}

class _Clip2State extends State<Clip2> {
  late final _v = widget.open();
  bool _bad = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() => _bad = false);
    try {
      await _v.initialize();
      await _v.setLooping(true);
      await _v.setVolume(0);
      if (mounted) await _v.play();
    } catch (_) {
      if (mounted) setState(() => _bad = true);
    }
  }

  @override
  void dispose() {
    _v.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: _v,
        builder: (context, v, _) {
          final ratio = v.isInitialized && v.aspectRatio > 0 ? v.aspectRatio : 9 / 16;
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: widget.height),
            child: AspectRatio(
              aspectRatio: ratio,
              child: ClipRRect(
                borderRadius: rounded(20),
                child: ColoredBox(
                  color: C.door,
                  child: _bad
                      ? Center(
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            tx('The video didn’t load', 15.5, 600, C.on),
                            Lk('Try again', color: C.on, onTap: _start),
                          ]),
                        )
                      : !v.isInitialized
                          ? const Center(child: Spinner(light: true))
                          : Tap(
                              onTap: () => v.isPlaying ? _v.pause() : _v.play(),
                              label: v.isPlaying ? 'Stop the video' : 'Play the video',
                              child: Stack(fit: StackFit.expand, children: [
                                VideoPlayer(_v),
                                if (!v.isPlaying)
                                  Center(
                                    child: Container(
                                      width: 66,
                                      height: 66,
                                      alignment: Alignment.center,
                                      decoration: const BoxDecoration(color: Color(0xB335211E), shape: BoxShape.circle),
                                      child: const Ic('play', size: 28, color: C.on, fill: true),
                                    ),
                                  ),
                              ]),
                            ),
                ),
              ),
            ),
          );
        },
      );
}
