import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:video_player/video_player.dart';

enum Opened {
  yes,

  /// The person said no, or the phone doesn't let apps use the camera.
  refused,

  /// Another app has it, or it didn't start.
  failed,
}

/// Records an item before it's sent. Tests replace [openCamera], because they don't have one.
abstract class Recorder {

  /// Gets ready to record for so many [seconds].
  Future<Opened> open(int seconds);
  Widget preview();
  Future<void> start();

  /// Where the recording is.
  Future<String> stop();
  Future<void> close();
  Future<Uint8List> read(String path) => File(path).readAsBytes();
  VideoPlayerController player(String path) => VideoPlayerController.file(File(path));
}

Recorder Function() openCamera = _Camera.new;

class _Camera extends Recorder {
  CameraController? _c;
  Future<void> _closed = Future.value();

  @override
  Future<Opened> open(int seconds) async {
    try {
      await close();
      final all = await availableCameras();
      if (all.isEmpty) return Opened.failed;
      final back = all.where((c) => c.lensDirection == CameraLensDirection.back).firstOrNull ?? all.first;
      // About 1 MB, so it's quick to send on a slow connection. At this size it's still clear enough to read a label.
      final c = _c = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
        fps: 24,
        videoBitrate: max(400000, 8000000 ~/ seconds),
      );
      await c.initialize();
      return Opened.yes;
    } catch (e) {
      await close();
      return e is CameraException && e.code.startsWith('CameraAccess') ? Opened.refused : Opened.failed;
    }
  }

  @override
  Widget preview() {
    final c = _c;
    if (c == null || !c.value.isInitialized) return const SizedBox.expand();
    final s = c.value.previewSize!;
    // Fills its space, and what doesn't fit is cut off at the edges.
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: s.shortestSide, height: s.longestSide, child: CameraPreview(c)),
    );
  }

  @override
  Future<void> start() async {
    await _c!.prepareForVideoRecording();
    await _c!.startVideoRecording();
  }

  @override
  Future<String> stop() async => (await _c!.stopVideoRecording()).path;

  @override
  Future<void> close() {
    final c = _c;
    _c = null;
    // One at a time, and it doesn't matter if it was already gone.
    return _closed = _closed.then((_) => c?.dispose()).catchError((_) {});
  }
}
