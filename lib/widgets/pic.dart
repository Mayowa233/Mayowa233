import 'dart:math' as math;

import 'package:flutter/widgets.dart';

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
    final s = imgSizes[name]!;
    final k = math.min((maxW ?? double.infinity) / s.width, (maxH ?? double.infinity) / s.height);
    return k.isFinite ? s * k : s;
  }

  @override
  Widget build(BuildContext context) {
    final s = sizeFor(name, maxW, maxH);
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
