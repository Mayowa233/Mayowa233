import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'icons.dart';

/// Fetches a photo from the server. Set when the app starts.
Future<Uint8List> Function(String url) loadPhoto = (url) async => throw StateError('No server for $url');

/// Photos taken by sellers have an address. The rest come with the app and have a name.
bool fromServer(String name) => name.startsWith('/');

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
      OneFrameImageStreamCompleter(_load(decode));

  Future<ImageInfo> _load(ImageDecoderCallback decode) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(await _bytes());
      final codec = await decode(
        buffer,
        getTargetSize: (w, _) => ui.TargetImageSize(width: width == null ? w : math.min(w, width!)),
      );
      return ImageInfo(image: (await codec.getNextFrame()).image, scale: 1);
    } catch (_) {
      // So it's tried again next time it's on screen.
      PaintingBinding.instance.imageCache.evict(this);
      rethrow;
    }
  }

  Future<Uint8List> _bytes() async {
    if (!keep) return loadPhoto(url);
    final file = File('${Directory.systemTemp.path}/photos/${url.split('/').last}');
    if (file.existsSync() && file.lengthSync() > 0) return file.readAsBytes();
    final bytes = await loadPhoto(url);
    try {
      await file.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
    } on FileSystemException {
      // No room for it. It's fetched again next time.
    }
    return bytes;
  }

  @override
  bool operator ==(Object other) => other is NetPhoto && other.url == url && other.width == width;
  @override
  int get hashCode => Object.hash(url, width);
}

/// A photo that covers the space it's given.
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
        final dots = b.biggest.longestSide * MediaQuery.devicePixelRatioOf(context) * (LiteMode.of(context) ? .5 : 1);
        final fit = whole ? BoxFit.contain : BoxFit.cover;
        if (!fromServer(name)) {
          return SizedBox.expand(
            child: Image.asset(
              'assets/img/$name.webp',
              fit: fit,
              gaplessPlayback: true,
              semanticLabel: label,
              excludeFromSemantics: label == null,
            ),
          );
        }
        // The server keeps a small copy too.
        final url = dots.isFinite && dots <= 460 ? name.replaceFirst(RegExp(r'\.jpg$'), '-s.jpg') : name;
        return SizedBox.expand(
          child: ColoredBox(
            color: whole ? const Color(0x00000000) : C.tile,
            child: Image(
              image: NetPhoto(url, width: dots.isFinite ? math.max(dots.ceil(), 48) : null),
              fit: fit,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              semanticLabel: label,
              excludeFromSemantics: label == null,
              frameBuilder: (_, child, frame, now) => now || calm(context)
                  ? child
                  : AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 220),
                      child: child,
                    ),
              errorBuilder: (_, _, _) => const Center(child: Ic('cam', color: C.mute)),
            ),
          ),
        );
      }),
    ),
  );
}

/// Pixel size of every photo, so a photo has its shape before it has loaded.
const imgSizes = <String, Size>{
  // Food starts with f, and the kitchens' own photos with c.
  'c-akara': Size(960, 640),
  'c-crunch': Size(960, 640),
  'c-iya': Size(960, 640),
  'c-oven': Size(960, 640),
  'c-sip': Size(960, 640),
  'c-suya': Size(960, 640),
  'f-akara': Size(640, 319),
  'f-amala': Size(590, 640),
  'f-bbq': Size(640, 547),
  'f-beans': Size(527, 528),
  'f-burger': Size(617, 545),
  'f-chickenrice': Size(640, 551),
  'f-crispy': Size(640, 632),
  'f-dodo': Size(640, 516),
  'f-doughnut': Size(640, 521),
  'f-eggrice': Size(640, 635),
  'f-egusi': Size(640, 403),
  'f-fish': Size(640, 450),
  'f-friedrice': Size(640, 478),
  'f-fries': Size(640, 487),
  'f-jollof': Size(610, 640),
  'f-mango': Size(459, 640),
  'f-noodles': Size(640, 584),
  'f-orange': Size(279, 640),
  'f-pancakes': Size(549, 436),
  'f-parfait': Size(388, 640),
  'f-pie': Size(640, 505),
  'f-pizza': Size(627, 640),
  'f-puff': Size(606, 640),
  'f-ricebeans': Size(503, 513),
  'f-ricestew': Size(575, 640),
  'f-shawarma': Size(640, 545),
  'f-spaghetti': Size(640, 638),
  'f-suya': Size(357, 640),
  'f-zobo': Size(512, 640),
  // Shops start with s. The last is the drawing for a shop that hasn't added a photo.
  's-campus': Size(960, 600),
  's-fola': Size(960, 600),
  's-home': Size(960, 600),
  's-step': Size(960, 600),
  's-tobi': Size(960, 600),
  's-shop': Size(960, 600),
  'armchair': Size(584, 640),
  'backpack': Size(487, 640),
  'banana': Size(224, 640),
  'blush': Size(760, 456),
  'brown-purse': Size(640, 432),
  'carrot': Size(224, 640),
  'case': Size(322, 645),
  'cushion-w': Size(760, 717),
  'cushion': Size(640, 603),
  'game-controller': Size(420, 275),
  'green-earbuds': Size(501, 415),
  'greens': Size(224, 640),
  'hat': Size(640, 298),
  'headphones': Size(472, 443),
  'hood-k': Size(630, 760),
  'hood-o': Size(632, 760),
  'hood-w': Size(631, 760),
  'mat': Size(405, 501),
  'mini-speakers': Size(398, 290),
  'mug': Size(428, 344),
  'navy': Size(678, 292),
  'olive': Size(760, 456),
  'orange': Size(224, 640),
  'pink-purse': Size(591, 526),
  'polo-k': Size(760, 734),
  'polo-w': Size(760, 735),
  'purple-band': Size(211, 362),
  'redtee': Size(640, 580),
  'runner': Size(678, 331),
  'shoulderbag': Size(514, 637),
  'slip-b1': Size(760, 254),
  'slip-b2': Size(570, 760),
  'slip-b3': Size(760, 453),
  'slip-b4': Size(721, 397),
  'slip-g1': Size(760, 254),
  'slip-g2': Size(570, 760),
  'slip-g3': Size(760, 453),
  'slip-g4': Size(721, 397),
  'slip-y1': Size(760, 254),
  'slip-y2': Size(570, 760),
  'slip-y3': Size(760, 453),
  'slip-y4': Size(721, 397),
  'sunglasses': Size(465, 302),
  'tealtee': Size(640, 577),
  'watch': Size(600, 600),
  'white': Size(760, 456),
  'wine': Size(678, 292),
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
/// photo's hue and are about equally light, so white things and black things both stand out. Every
/// photo of the same pair of shoes has the same one.
const _tints = <String, int>{
  'armchair': 0xFFF7E3DC,
  'backpack': 0xFFEDE6E0,
  'banana': 0xFFF7F1DC,
  'blush': 0xFFF7DCE0,
  'brown-purse': 0xFFF7E4DC,
  'carrot': 0xFFF7E6DC,
  'case': 0xFFDCF4F7,
  'cushion': 0xFFE6DDF5,
  'cushion-w': 0xFFEDE9E5,
  'game-controller': 0xFFEDE6E0,
  'green-earbuds': 0xFFDCF7F5,
  'greens': 0xFFDCF7DC,
  'hat': 0xFFF3EBE0,
  'headphones': 0xFFEDE6E0,
  'hood-k': 0xFFEDE6EA,
  'hood-o': 0xFFF7E9DC,
  'hood-w': 0xFFF0E8E3,
  'mat': 0xFFDCF5F7,
  'mini-speakers': 0xFFEDF2D7,
  'mug': 0xFFEDE6E0,
  'navy': 0xFFDCE7F7,
  'olive': 0xFFEEF5DA,
  'orange': 0xFFF7EDDC,
  'pink-purse': 0xFFF7DFDC,
  'polo-k': 0xFFEDE6E0,
  'polo-w': 0xFFEDE6E9,
  'purple-band': 0xFFF1DCF7,
  'redtee': 0xFFF7DEDC,
  'runner': 0xFFEDE6E0,
  'shoulderbag': 0xFFDFE5F4,
  'slip-b1': 0xFFDCE7F7,
  'slip-b2': 0xFFDCE7F7,
  'slip-b3': 0xFFDCE7F7,
  'slip-b4': 0xFFDCE7F7,
  'slip-g1': 0xFFE0F3E7,
  'slip-g2': 0xFFE0F3E7,
  'slip-g3': 0xFFE0F3E7,
  'slip-g4': 0xFFE0F3E7,
  'slip-y1': 0xFFF7EFDC,
  'slip-y2': 0xFFF7EFDC,
  'slip-y3': 0xFFF7EFDC,
  'slip-y4': 0xFFF7EFDC,
  'sunglasses': 0xFFF7E8DC,
  'tealtee': 0xFFDCF7F5,
  'watch': 0xFFF3E9E0,
  'white': 0xFFEDE6E0,
  'wine': 0xFFF7DDDC,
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

/// A photo that fills its space, cut at the edges.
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
  Widget build(BuildContext context) => fromServer(name) ? Cover(name, width: width, height: height) : SizedBox(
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
    if (fromServer(name)) return Size(maxW ?? maxH ?? 80, maxH ?? maxW ?? 80);
    final s = imgSizes[name]!;
    final k = math.min((maxW ?? double.infinity) / s.width, (maxH ?? double.infinity) / s.height);
    return k.isFinite ? s * k : s;
  }

  @override
  Widget build(BuildContext context) {
    final s = sizeFor(name, maxW, maxH);
    if (fromServer(name)) return Cover(name, width: s.width, height: s.height, r: math.min(14, s.shortestSide * .16), label: label);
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
      frameBuilder: shadow == 0 || name == 'watch'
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
