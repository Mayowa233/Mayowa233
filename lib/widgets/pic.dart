import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../data/menu.dart' show dishDrawings;
import '../logic/api.dart' show Problem;
import '../theme.dart';
import 'icons.dart';
import 'motion.dart';

/// Fetches a photo from the server. Set when the app starts.
Future<Uint8List> Function(String url) loadPhoto = (url) async => throw StateError('No server for $url');

/// Photos taken by sellers have an address. The rest come with the app and have a name.
bool fromServer(String name) => name.startsWith('/');

/// Photos that fill the space they're given. The others are cut out, and stand on a tile.
bool fills(String name) => fromServer(name) || name.startsWith('f-');

/// A photo from the server. It's kept on the phone, so it only uses data once.
@immutable
class NetPhoto extends ImageProvider<NetPhoto> {
  const NetPhoto(this.url, {this.width});
  final String url;

  /// How wide it's drawn, in dots.
  final int? width;

  /// Off in tests, which have no phone to keep them on.
  static bool keep = true;

  @override
  Future<NetPhoto> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(NetPhoto key, ImageDecoderCallback decode) =>
      _Arriving(_load(decode));

  Future<ImageInfo> _load(ImageDecoderCallback decode) async {
    File? file;
    try {
      file = _file;
      final buffer = await ui.ImmutableBuffer.fromUint8List(await _bytes(file));
      final codec = await decode(
        buffer,
        getTargetSize: (w, _) => ui.TargetImageSize(width: width == null ? w : math.min(w, width!)),
      );
      return ImageInfo(image: (await codec.getNextFrame()).image, scale: 1);
    } catch (_) {
      // So it's tried again next time it's on screen, and a copy that can't be read isn't kept.
      PaintingBinding.instance.imageCache.evict(this);
      try {
        if (file?.existsSync() ?? false) file!.deleteSync();
      } on FileSystemException {
        // It goes when the phone clears up.
      }
      rethrow;
    }
  }

  static Directory get _folder => Directory('${Directory.systemTemp.path}/photos');
  File? get _file => keep ? File('${_folder.path}/${url.split('/').last}') : null;

  /// Photos on their way. The same one is often drawn twice at once, and only has to come once.
  static final _coming = <String, Future<Uint8List>>{};

  Future<Uint8List> _bytes(File? file) {
    if (file == null) return loadPhoto(url);
    if (file.existsSync() && file.lengthSync() > 0) return file.readAsBytes();
    // The braces matter: handing back what's removed would make it wait for itself, and it would never be drawn.
    return _coming[url] ??= _fetch(file).whenComplete(() {
      _coming.remove(url);
    });
  }

  Future<Uint8List> _fetch(File file) async {
    final bytes = await loadPhoto(url);
    // Under another name until all of it is there. The app may be closed half way, or the phone may be full.
    final part = File('${file.path}.part${_count++}');
    try {
      await part.create(recursive: true);
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(file.path);
    } on FileSystemException {
      // It's fetched again next time.
      part.delete().ignore();
    }
    return bytes;
  }

  static int _count = 0;

  /// Lets the oldest photos go when they take up more than [most] bytes.
  static Future<void> tidy([int most = 80 << 20]) async {
    try {
      if (!await _folder.exists()) return;
      final all = <(File, FileStat)>[];
      await for (final f in _folder.list()) {
        if (f is File) all.add((f, await f.stat()));
      }
      all.sort((a, b) => b.$2.modified.compareTo(a.$2.modified));
      var sum = 0;
      for (final (f, s) in all) {
        sum += s.size;
        if (sum > most || f.path.contains('.part')) await f.delete();
      }
    } on FileSystemException {
      // Another time.
    }
  }

  @override
  bool operator ==(Object other) => other is NetPhoto && other.url == url && other.width == width;
  @override
  int get hashCode => Object.hash(url, width);
}

/// A photo on its way. On a slow network the page is often gone before it arrives, and then nobody needs it.
class _Arriving extends ImageStreamCompleter {
  _Arriving(Future<ImageInfo> photo) {
    photo.then(
      (i) => _gone ? i.dispose() : setImage(i),
      onError: (Object e, StackTrace s) {
        if (!_gone) reportError(context: ErrorDescription('while fetching a photo'), exception: e, stack: s, silent: true);
      },
    );
  }
  bool _gone = false;

  @override
  void onDisposed() {
    _gone = true;
    super.onDisposed();
  }
}

/// All of a photo, whatever its shape. The space next to it takes on the photo's own colours.
class Whole extends StatelessWidget {
  const Whole(this.name, {super.key, this.width, this.height, this.r = 0, this.label});
  final String name;
  final double? width, height;
  final double r;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final ours = fromServer(name) ? dishDrawings[name] : name;
    return ClipRRect(
      borderRadius: rounded(r),
      child: SizedBox(
        width: width,
        height: height,
        child: LayoutBuilder(builder: (context, b) => Stack(fit: StackFit.expand, children: [
          ColoredBox(color: C.tile),
          // The same photo, a few dots wide. Drawn this large it's only a soft blur, and costs next to nothing.
          Opacity(
            opacity: .5,
            child: ours == null
                ? _Fetched(NetPhoto(sized(name, _dots(context, b)), width: 5), fit: BoxFit.cover, blur: true)
                : Image(
                    image: ResizeImage(AssetImage('assets/img/$ours.webp'), width: 5),
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.high,
                    excludeFromSemantics: true,
                  ),
          ),
          Cover(name, whole: true, label: label),
        ])),
      ),
    );
  }

  static double _dots(BuildContext context, BoxConstraints b) =>
      b.biggest.longestSide * MediaQuery.devicePixelRatioOf(context) * (LiteMode.of(context) ? .5 : 1);

  /// The server keeps a small copy too, which is enough for anything up to [dots] wide.
  static String sized(String name, double dots) => dots.isFinite && dots <= 460 ? name.replaceFirst(RegExp(r'\.jpg$'), '-s.jpg') : name;
}

/// A photo that covers the space it's given, for faces and for food in circles.
class Cover extends StatelessWidget {
  const Cover(this.name, {super.key, this.width, this.height, this.r = 0, this.label, this.whole = false});
  final String name;
  final double? width, height;
  final double r;
  final String? label;

  /// Shows all of it, with space around it if it has another shape.
  final bool whole;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: rounded(r),
    child: SizedBox(
      width: width,
      height: height,
      child: LayoutBuilder(builder: (context, b) {
        final dots = Whole._dots(context, b);
        final fit = whole ? BoxFit.contain : BoxFit.cover;
        final ours = fromServer(name) ? dishDrawings[name] : name;
        if (ours != null) {
          return SizedBox.expand(
            child: Image.asset(
              'assets/img/$ours.webp',
              cacheWidth: whole || !dots.isFinite || b.biggest.aspectRatio > 1.05 ? null : math.max(dots.ceil(), 48),
              filterQuality: FilterQuality.medium,
              fit: fit,
              gaplessPlayback: true,
              semanticLabel: label,
              excludeFromSemantics: label == null,
            ),
          );
        }
        final url = Whole.sized(name, dots);
        return SizedBox.expand(
          child: _Fetched(NetPhoto(url, width: dots.isFinite ? math.max(dots.ceil(), 48) : null), fit: fit, label: label),
        );
      }),
    ),
  );
}

/// Goes up when photos that didn't load should be tried again, such as when the connection is back.
final photosAgain = ValueNotifier(0);

/// A photo from the server that fades in. If it doesn't load, it's tried again for as long as it's on the page.
class _Fetched extends StatefulWidget {
  const _Fetched(this.photo, {required this.fit, this.label, this.blur = false});
  final NetPhoto photo;
  final BoxFit fit;
  final String? label;

  /// It's only the soft colours next to the real one, which already shows how it's going.
  final bool blur;
  @override
  State<_Fetched> createState() => _FetchedState();
}

class _FetchedState extends State<_Fetched> {
  bool _failed = false;
  int _at = 0, _tries = 0;
  Timer? _next;

  @override
  void initState() {
    super.initState();
    photosAgain.addListener(_now);
  }

  @override
  void didUpdateWidget(_Fetched old) {
    super.didUpdateWidget(old);
    if (old.photo.url == widget.photo.url) return;
    _next?.cancel();
    _next = null;
    _failed = false;
    _tries = 0;
  }

  @override
  void dispose() {
    photosAgain.removeListener(_now);
    _next?.cancel();
    super.dispose();
  }

  void _now() {
    _tries = 0;
    _again();
  }

  void _again() {
    _next?.cancel();
    _next = null;
    if (!_failed || !mounted) return;
    setState(() {
      _failed = false;
      _at++;
    });
  }

  /// Soon the first time, then less and less often. One that isn't there any more isn't asked for again.
  void _missed(Object why) {
    _failed = true;
    if (why is Problem && !why.unsure) return;
    _next ??= Timer(Duration(seconds: math.min(3 << math.min(_tries++, 5), 60)), _again);
  }

  @override
  Widget build(BuildContext context) => Image(
    key: ValueKey(_at),
    image: widget.photo,
    fit: widget.fit,
    gaplessPlayback: true,
    filterQuality: widget.blur ? FilterQuality.high : FilterQuality.medium,
    semanticLabel: widget.label,
    excludeFromSemantics: widget.label == null,
    frameBuilder: widget.blur ? null : (context, child, frame, now) => now || frame != null && calm(context)
        ? child
        : Stack(fit: StackFit.expand, children: [
            child,
            AnimatedOpacity(opacity: frame == null ? 1 : 0, duration: const Duration(milliseconds: 220), child: _Waiting(on: frame == null)),
          ]),
    errorBuilder: (context, why, _) {
      _missed(why);
      if (widget.blur) return const SizedBox();
      final food = context.skin == Skin.food;
      return ColoredBox(color: _Waiting.shade(context), child: Center(child: Ic('cam', color: food ? F.outline : C.mute)));
    },
  );
}

/// The space of a photo that's on its way. It slowly gets lighter and darker, so nobody takes it for an empty one.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.on});
  final bool on;

  static Color shade(BuildContext context) => context.skin == Skin.food ? F.card : C.tile;

  @override
  Widget build(BuildContext context) {
    final from = shade(context), to = context.skin == Skin.food ? F.raised : C.line;
    if (!on || LiteMode.of(context)) return ColoredBox(color: from);
    return RepaintBoundary(
      child: Loop(
        ms: 1500,
        builder: (_, t) => ColoredBox(color: Color.lerp(from, to, .5 - math.cos(t * 2 * math.pi) / 2)!),
      ),
    );
  }
}

/// Pixel size of every photo, so a photo has its shape before it has loaded.
const imgSizes = <String, Size>{
  'c-kitchen': Size(960, 600),
  // Shops start with s. The last is the drawing for a shop that hasn't added a photo.
  's-shop': Size(960, 600),
  'backpack': Size(487, 640),
  'carrot': Size(224, 640),
  'cushion': Size(640, 603),
  'green-earbuds': Size(501, 415),
  'greens': Size(224, 640),
  'hat': Size(640, 298),
  'headphones': Size(472, 443),
  'mini-speakers': Size(398, 290),
  'mug': Size(428, 344),
  'orange': Size(224, 640),
  'pink-purse': Size(591, 526),
  'redtee': Size(640, 580),
  'runner': Size(678, 331),
  'shoulderbag': Size(514, 637),
  'slip-y3': Size(760, 453),
  'sunglasses': Size(465, 302),
  'white': Size(760, 456),
  'yellow-earbuds': Size(472, 407),
};

/// Set by the "Use less data" switch. Photos are decoded at half the detail.
class LiteMode extends InheritedWidget {
  const LiteMode({super.key, required this.on, required super.child});
  final bool on;
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LiteMode>()?.on ?? false;
  @override
  bool updateShouldNotify(LiteMode old) => old.on != on;
}

/// A pale shade of what's in each photo, for the tile behind it. They all have the
/// photo's hue and are about equally light, so white things and black things both stand out.
const _tints = <String, int>{
  'backpack': 0xFFEDE6E0,
  'carrot': 0xFFF7E6DC,
  'cushion': 0xFFE6DDF5,
  'green-earbuds': 0xFFDCF7F5,
  'greens': 0xFFDCF7DC,
  'hat': 0xFFF3EBE0,
  'headphones': 0xFFEDE6E0,
  'mini-speakers': 0xFFEDF2D7,
  'mug': 0xFFEDE6E0,
  'orange': 0xFFF7EDDC,
  'pink-purse': 0xFFF7DFDC,
  'redtee': 0xFFF7DEDC,
  'runner': 0xFFEDE6E0,
  'shoulderbag': 0xFFDFE5F4,
  'slip-y3': 0xFFF7EFDC,
  'sunglasses': 0xFFF7E8DC,
  'white': 0xFFEDE6E0,
  'yellow-earbuds': 0xFFF6F2DB,
};

/// The colour of the tile behind [photo].
Color tintOf(String photo) => switch (_tints[photo]) {
  final int c => Color(c),
  null => C.tile,
};

/// A light tile with a photo on it.
class Tile extends StatelessWidget {
  const Tile({
    super.key,
    this.photo,
    this.color,
    this.width,
    this.height,
    this.r = 16,
    this.align = Alignment.center,
    this.pad = EdgeInsets.zero,
    this.child,
  });

  /// The tile takes a pale shade of this photo, unless it has a [color].
  final String? photo;
  final Color? color;
  final double? width, height;
  final double r;
  final Alignment align;
  final EdgeInsets pad;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    padding: pad,
    alignment: align,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: color ?? (photo == null ? C.tile : tintOf(photo!)),
      borderRadius: rounded(r),
    ),
    child: child,
  );
}

/// One of our drawings, filling its space. Photos are shown whole.
class FillPic extends StatelessWidget {
  const FillPic(this.name, {super.key, required this.width, required this.height});
  final String name;
  final double width, height;

  /// How much larger than its file a photo is drawn, to fill the space both ways.
  static double scale(String name, double width, double height) {
    final s = imgSizes[name]!;
    return math.max(width / s.width, height / s.height);
  }

  @override
  Widget build(BuildContext context) => fills(name) ? Whole(name, width: width, height: height) : SizedBox(
    width: width,
    height: height,
    child: OverflowBox(
      maxWidth: double.infinity,
      maxHeight: double.infinity,
      child: Pic(name, maxW: imgSizes[name]!.width * scale(name, width, height)),
    ),
  );
}

/// A cut-out product photo, as large as fits inside the limits given.
/// The soft shadow is a small blurred image made ahead of time, which keeps scrolling smooth.
class Pic extends StatelessWidget {
  const Pic(
    this.name, {
    super.key,
    this.maxW,
    this.maxH,
    this.shadow = 0,
    this.drop = 8,
    this.label,
  });
  final String name;
  final double? maxW, maxH;

  /// Shadow strength from 0 to 1, and how far below the photo it falls.
  final double shadow, drop;
  final String? label;

  static Size sizeFor(String name, double? maxW, double? maxH) {
    // Sellers' photos fill the space there is.
    if (fills(name)) return Size(maxW ?? maxH ?? 80, maxH ?? maxW ?? 80);
    final s = imgSizes[name]!;
    final k = math.min((maxW ?? double.infinity) / s.width, (maxH ?? double.infinity) / s.height);
    return k.isFinite ? s * k : s;
  }

  @override
  Widget build(BuildContext context) {
    final s = sizeFor(name, maxW, maxH);
    if (fills(name)) return Whole(name, width: s.width, height: s.height, r: math.min(14, s.shortestSide * .16), label: label);
    final px = MediaQuery.devicePixelRatioOf(context) * (LiteMode.of(context) ? .5 : 1);
    final natural = imgSizes[name]!.width;
    final photo = Image.asset(
      'assets/img/$name.webp',
      width: s.width,
      height: s.height,
      fit: BoxFit.fill,
      cacheWidth: math.min(natural, s.width * px).ceil().clamp(1, 2000),
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      semanticLabel: label,
      excludeFromSemantics: label == null,
      // The shadow waits for the photo, so there's never a shadow of nothing.
      frameBuilder: shadow == 0
          ? null
          : (_, child, frame, now) => _shade(s, frame != null || now, child),
    );
    return photo;
  }

  Widget _shade(Size s, bool ready, Widget photo) {
    final pad = s.width / 4;
    return SizedBox(
      width: s.width,
      height: s.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (ready) Positioned(
            left: -pad,
            right: -pad,
            top: drop - pad,
            bottom: -drop - pad,
            child: Image.asset(
              'assets/shadow/$name.webp',
              fit: BoxFit.fill,
              opacity: AlwaysStoppedAnimation(math.min(1, shadow * 1.6)),
              excludeFromSemantics: true,
            ),
          ),
          photo,
        ],
      ),
    );
  }
}
