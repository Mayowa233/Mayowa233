import 'package:flutter/widgets.dart';

import '../nav.dart';
import '../theme.dart';
import 'common.dart';
import 'pic.dart';

/// Photos at full size. Swipe for more, pinch or double-tap to zoom.
void showPhotos(Nav nav, List<String> photos, [int start = 0, String? say]) {
  final hint = say ?? (photos.length == 1 ? 'Double-tap to zoom' : 'Double-tap to zoom, swipe for more');
  nav.close();
  nav.root.currentState!.push(PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 180),
    reverseTransitionDuration: const Duration(milliseconds: 140),
    pageBuilder: (_, a, _) => FadeTransition(opacity: a, child: _Viewer(photos, start, hint)),
  ));
}

class _Viewer extends StatefulWidget {
  const _Viewer(this.photos, this.start, this.hint);
  final List<String> photos;
  final int start;
  final String hint;
  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late final _pages = PageController(initialPage: widget.start);
  late int _at = widget.start;
  final _zoom = TransformationController();
  Offset _tap = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() {
      final z = _zoom.value.getMaxScaleOnAxis() > 1.01;
      if (z != _zoomed) setState(() => _zoomed = z);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  void _doubleTap() => _zoom.value = _zoomed
      ? Matrix4.identity()
      : (Matrix4.translationValues(-_tap.dx, -_tap.dy, 0)..scaleByDouble(2, 2, 1, 1));

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: context.skin.page,
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(children: [
                const SizedBox(width: 12),
                Expanded(child: heading(widget.photos.length == 1 ? 'Photo' : '${_at + 1} of ${widget.photos.length}', 20, ls: -.4)),
                Ib('x', 'Close', size: 26, onTap: context.nav.close),
              ]),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                onPageChanged: (i) => setState(() {
                  _at = i;
                  _zoom.value = Matrix4.identity();
                }),
                children: [
                  for (final (i, n) in widget.photos.indexed)
                    LayoutBuilder(
                      builder: (_, b) => GestureDetector(
                        onDoubleTapDown: (d) => _tap = d.localPosition,
                        onDoubleTap: _doubleTap,
                        child: InteractiveViewer(
                          transformationController: i == _at ? _zoom : null,
                          maxScale: 4,
                          child: SizedBox(
                            width: b.maxWidth,
                            height: b.maxHeight,
                            child: fills(n)
                                ? Cover(n, whole: true, label: 'Photo ${i + 1}')
                                : Center(
                              child: Pic(
                                n,
                                maxW: b.maxWidth * (n.endsWith('2') ? .72 : .92),
                                maxH: b.maxHeight * .94,
                                label: 'Photo ${i + 1}',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: tx(widget.hint, 16, 400, C.mute, 0, 1.4, TextAlign.center),
            ),
          ]),
        ),
      );
}
