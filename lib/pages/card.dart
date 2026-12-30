import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../logic/api.dart';
import '../logic/food.dart';
import '../logic/phone.dart';
import '../logic/store.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/fetching.dart';
import '../widgets/icons.dart';
import '../widgets/pic.dart' show NetPhoto;

/// What's on a shop's card. Its pictures are here already, so nothing is missing when it's sent.
class ShopFront {
  const ShopFront({
    required this.name,
    required this.kind,
    required this.area,
    this.food = false,
    this.verified = false,
    this.rating = 0,
    this.count = 0,
    this.photo,
    this.items = const [],
    this.drawing,
  });
  final String name, kind, area;
  final bool food, verified;
  final double rating;
  final int count;

  /// The shop's own picture, some of what it sells, and our drawing for one that has neither.
  final ui.Image? photo, drawing;
  final List<ui.Image> items;
}

/// A picture of a shop to send to people: its name under an awning, and what it sells.
class ShopFrontCard extends StatelessWidget {
  const ShopFrontCard(this.front, {super.key});
  final ShopFront front;

  static const size = Size(360, 540);
  static const _awning = 62.0, _foot = 98.0;

  @override
  Widget build(BuildContext context) {
    final food = front.food, skin = food ? Skin.food : Skin.market;
    final ink = food ? F.ink : C.ink, soft = food ? F.soft : C.mute;
    return SkinScope(
      skin: skin,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling, boldText: false),
        child: SizedBox.fromSize(
          size: size,
          child: ColoredBox(
            color: skin.page,
            child: Stack(children: [
              Positioned.fill(
                top: _awning + 18,
                bottom: _foot + 18,
                child: Center(
                  // Nothing is cut off, however much a seller wrote.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(width: size.width, child: Column(mainAxisSize: MainAxisSize.min, children: _middle(ink, soft))),
                  ),
                ),
              ),
              Positioned(left: 0, right: 0, bottom: 0, height: _foot, child: _Find(food)),
              Positioned(left: 0, right: 0, top: 0, height: _awning + 14, child: CustomPaint(painter: _Awning(food))),
            ]),
          ),
        ),
      ),
    );
  }

  List<Widget> _middle(Color ink, Color soft) {
    final f = front, bare = f.items.isEmpty;
    return [
      if (f.photo != null) ...[
        _Own(f.photo!, height: bare ? 176 : 80, round: bare ? 28 : 20),
        SizedBox(height: bare ? 18 : 12),
      ],
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, spacing: 9, children: [
            Text(f.name, style: f.food ? fs(38, w: 800, ls: -.6, lh: 1.1) : ts(37, w: 800, ls: -1.5, lh: 1.1), maxLines: 1),
            if (f.verified) const Verified(size: 27),
          ]),
        ),
      ),
      const SizedBox(height: 7),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: f.kind, style: TextStyle(color: ink, fontWeight: const FontWeight(650))),
            if (f.area.isNotEmpty) ...[
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(padding: EdgeInsets.only(left: f.kind.isEmpty ? 0 : 12, right: 4), child: Ic('pin', size: 17, color: soft)),
              ),
              TextSpan(text: f.area),
            ],
          ]),
          style: ts(15.5, w: 450, c: soft, lh: 1.35),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      if (f.count > 0) ...[
        const SizedBox(height: 6),
        Row(mainAxisSize: MainAxisSize.min, spacing: 5, children: [
          const StarIcon(size: 18),
          Text(f.rating.toStringAsFixed(1), style: ts(16, w: 700, c: ink, lh: 1.2)),
          Text('(${f.count})', style: ts(15.5, c: soft, lh: 1.2)),
        ]),
      ],
      if (!bare) ...[
        SizedBox(height: f.photo == null ? 24 : 17),
        f.food ? _Dishes(f.items, large: f.photo == null) : _Window(f.items, large: f.photo == null),
      ] else if (f.photo == null && f.drawing != null) ...[
        const SizedBox(height: 20),
        ClipRRect(borderRadius: rounded(24), child: RawImage(image: f.drawing, width: 290, height: 181, fit: BoxFit.cover, filterQuality: FilterQuality.medium)),
      ],
    ];
  }
}

/// The shop's own picture, in its own shape.
class _Own extends StatelessWidget {
  const _Own(this.photo, {required this.height, required this.round});
  final ui.Image photo;
  final double height, round;

  @override
  Widget build(BuildContext context) {
    final shape = photo.width / photo.height, wide = height * 1.75;
    // A very long one is less tall, so all of it still fits.
    final size = shape > 1.75 ? Size(wide, wide / shape) : Size(height * shape, height);
    return ClipRRect(borderRadius: rounded(round), child: RawImage(image: photo, width: size.width, height: size.height, fit: BoxFit.fill, filterQuality: FilterQuality.medium));
  }
}

/// Some of what a shop sells: next to each other, or a large one with two beside it where there's room.
class _Window extends StatelessWidget {
  const _Window(this.items, {required this.large});
  final List<ui.Image> items;
  final bool large;

  @override
  Widget build(BuildContext context) {
    if (large && items.length > 2) {
      return Row(mainAxisSize: MainAxisSize.min, spacing: 10, children: [
        _Framed(items[0], size: 198, round: 24),
        Column(spacing: 10, children: [for (final p in items.skip(1).take(2)) _Framed(p, size: 94, round: 20)]),
      ]);
    }
    final side = switch (items.length) { 1 => large ? 206.0 : 138.0, 2 => large ? 149.0 : 134.0, _ => 96.0 };
    return Row(mainAxisSize: MainAxisSize.min, spacing: 10, children: [for (final p in items.take(3)) _Framed(p, size: side, round: 22)]);
  }
}

/// Some of what a kitchen makes, the first one in front.
class _Dishes extends StatelessWidget {
  const _Dishes(this.items, {required this.large});
  final List<ui.Image> items;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final big = large ? 176.0 : 132.0, side = large ? 122.0 : 100.0;
    Widget round(ui.Image p, double size) => Container(
          padding: const EdgeInsets.all(5),
          decoration: const BoxDecoration(color: F.page, shape: BoxShape.circle),
          child: ClipOval(child: RawImage(image: p, width: size, height: size, fit: BoxFit.cover, filterQuality: FilterQuality.medium)),
        );
    if (items.length < 3) return Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [for (final p in items) round(p, items.length == 1 ? big + 14 : large ? 142 : 128)]);
    return SizedBox(
      width: 316,
      height: big + 10,
      child: Stack(children: [
        Align(alignment: Alignment.centerLeft, child: round(items[1], side)),
        Align(alignment: Alignment.centerRight, child: round(items[2], side)),
        Center(child: round(items[0], big)),
      ]),
    );
  }
}

/// All of a photo in a square. Its own colours fill what's left of it.
class _Framed extends StatelessWidget {
  const _Framed(this.photo, {required this.size, required this.round});
  final ui.Image photo;
  final double size, round;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: ClipRRect(
          borderRadius: rounded(round),
          child: Stack(fit: StackFit.expand, children: [
            const ColoredBox(color: C.tile),
            Opacity(
              opacity: .5,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16, tileMode: TileMode.clamp),
                child: RawImage(image: photo, fit: BoxFit.cover),
              ),
            ),
            RawImage(image: photo, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
          ]),
        ),
      );
}

/// Where to buy from them.
class _Find extends StatelessWidget {
  const _Find(this.food);
  final bool food;

  @override
  Widget build(BuildContext context) => Container(
        color: food ? F.bar : C.main,
        padding: const EdgeInsets.symmetric(horizontal: 26),
        child: Row(spacing: 14, children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: C.page, borderRadius: rounded(15)),
            child: const Logo(size: 36),
          ),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Find us on', style: ts(14, w: 500, c: food ? F.mute : C.far, lh: 1.3)),
              Text('Malete Marketplace', style: ts(19, w: 750, ls: -.4, c: C.on, lh: 1.25)),
              Text('maletemarketplace.tech', style: ts(14.5, w: 500, c: food ? F.mute : C.far, lh: 1.35)),
            ]),
          ),
        ]),
      );
}

/// The striped cloth over a shop's window.
class _Awning extends CustomPainter {
  const _Awning(this.food);
  final bool food;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 9;
    final w = size.width / n, r = w / 2, flat = size.height - 14 - r;
    Path cloth(int i) => Path()
      ..moveTo(i * w, 0)
      ..lineTo((i + 1) * w, 0)
      ..lineTo((i + 1) * w, flat)
      ..arcToPoint(Offset(i * w, flat), radius: Radius.circular(r))
      ..close();
    final all = Path();
    for (var i = 0; i < n; i++) {
      all.addPath(cloth(i), Offset.zero);
    }
    canvas.drawPath(
      all.shift(const Offset(0, 5)),
      Paint()
        ..color = Color(food ? 0x59200508 : 0x2E5A1E14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    final (a, b) = food ? (F.orange, F.ink) : (C.main, C.far);
    for (var i = 0; i < n; i++) {
      canvas.drawPath(cloth(i), Paint()..color = i.isEven ? a : b);
    }
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 9), Paint()..color = const Color(0x24000000));
  }

  @override
  bool shouldRepaint(_Awning old) => old.food != food;
}

/// The seller's card, to send to people or keep on the phone.
class CardPage extends StatefulWidget {
  const CardPage({super.key});
  @override
  State<CardPage> createState() => _CardPageState();
}

class _CardPageState extends PageState<CardPage> {
  final _card = GlobalKey();
  final _photos = <ImageInfo>[];
  ShopFront? _front;
  String? _of;

  /// Photos on their way, and when we go on without them.
  final _coming = <VoidCallback>{};
  Timer? _enough;

  void _stopWaiting() {
    _enough?.cancel();
    for (final stop in _coming.toList()) {
      stop();
    }
  }

  /// save or share, while it's happening.
  String? _busy;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final d = store.desk;
    if (d == null || _of == _key(d)) return;
    _stopWaiting();
    _of = _key(d);
    _front = null;
    _enough = Timer(const Duration(seconds: 15), _stopWaiting);
    _draw(d).ignore();
  }

  static List<J> _onSale(Desk d) => d.items.where((i) => i.s('status') == 'live').toList();

  /// Another shop, or something on the card is different.
  static String _key(Desk d) => '${d.side} ${d.name} ${d.shop.s('photo')} ${d.shop.s('kind')} ${d.shop.s('area')} ${[for (final i in _onSale(d)) i.s('id')]}';

  @override
  void dispose() {
    _stopWaiting();
    for (final p in _photos) {
      p.dispose();
    }
    super.dispose();
  }

  Future<void> _draw(Desk d) async {
    final of = _of, live = _onSale(d), id = live.firstOrNull?.s('id');
    final shop = d.food ? null : shops[products[id]?.shop], kitchen = d.food ? kitchens[dishes[id]?.kitchen] : null;
    // What people like most, then the newest.
    final stars = {for (final i in live) i.s('id'): i.n('count')};
    live.sort((a, b) => stars[b.s('id')]!.compareTo(stars[a.s('id')]!));
    final names = <String>{for (final i in live) i.words('photos').firstOrNull ?? ''}.where((p) => p.isNotEmpty && !dishDrawings.containsKey(p));
    final [own, ...items] = await Future.wait([
      _photo(d.shop.s('photo'), 520),
      for (final p in names.take(6)) _photo(p, 460),
    ]);
    final got = items.nonNulls.take(3).toList();
    final drawing = own == null && got.isEmpty ? await _photo(d.food ? 'c-kitchen' : 's-shop', 960) : null;
    if (!mounted || of != _of) return;
    _enough?.cancel();
    setState(() => _front = ShopFront(
          name: d.name,
          kind: d.shop.s('kind'),
          area: d.shop.s('area'),
          food: d.food,
          verified: shop?.verified ?? kitchen?.verified ?? false,
          rating: shop?.rating ?? kitchen?.rating ?? 0,
          count: shop?.count ?? kitchen?.count ?? 0,
          photo: own,
          items: got,
          drawing: drawing,
        ));
  }

  /// Null when there isn't one, or it can't be fetched now.
  Future<ui.Image?> _photo(String name, int width) {
    if (name.isEmpty) return Future.value();
    final got = Completer<ui.Image?>();
    final ImageProvider from = name.startsWith('/') ? NetPhoto(name, width: width) : AssetImage('assets/img/$name.webp');
    final stream = from.resolve(ImageConfiguration.empty);
    late final ImageStreamListener ear;
    late final VoidCallback stop;
    void done(ImageInfo? i) {
      if (got.isCompleted) return i?.dispose();
      if (i != null) _photos.add(i);
      got.complete(i?.image);
      _coming.remove(stop);
      stream.removeListener(ear);
    }

    stop = () => done(null);
    ear = ImageStreamListener((i, _) => done(i), onError: (_, _) => done(null));
    _coming.add(stop);
    stream.addListener(ear);
    return got.future;
  }

  Future<void> _send({required bool share}) async {
    final f = _front;
    if (f == null || _busy != null) return;
    setState(() => _busy = share ? 'share' : 'save');
    var ok = false;
    try {
      final shot = await (_card.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 3);
      final png = await shot.toByteData(format: ui.ImageByteFormat.png);
      shot.dispose();
      ok = await Phone.picture(
        png!.buffer.asUint8List(),
        name: f.name,
        share: share,
        words: '${f.food ? 'Order from' : 'Shop with'} ${f.name} on Malete Marketplace\nhttps://maletemarketplace.tech',
      );
    } catch (_) {
      // The phone has no room for it. They're told below.
    }
    if (!mounted) return;
    setState(() => _busy = null);
    if (!ok) {
      nav.toast('That didn’t work. Try again');
    } else if (!share) {
      nav.toast('Saved to your photos');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = store.desk, f = _front;
    final title = d?.food ?? false ? 'Share my kitchen' : 'Share my shop';
    if (d == null) return Fetching(title);
    return Pg(
      top: Bar(title),
      body: Scroll([
        const SizedBox(height: 12),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
              child: AspectRatio(
                aspectRatio: ShopFrontCard.size.aspectRatio,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.skin.panel,
                    borderRadius: rounded(22),
                    boxShadow: const [BoxShadow(color: Color(0x1C481C12), blurRadius: 26, offset: Offset(0, 10))],
                  ),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(borderRadius: rounded(22)),
                    foregroundDecoration: BoxDecoration(borderRadius: rounded(22), border: Border.all(color: context.skin.line, width: 1.2)),
                    child: AnimatedSwitcher(
                      duration: Duration(milliseconds: calm(context) ? 0 : 260),
                      child: f == null
                          ? const Center(child: Spinner())
                          : FittedBox(
                              child: Semantics(
                                image: true,
                                label: 'A picture of ${f.name}',
                                excludeSemantics: true,
                                child: RepaintBoundary(key: _card, child: ShopFrontCard(f)),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
      bottom: Foot([
        Expanded(child: Btn('Save', icon: 'save', style: BtnStyle.soft, busy: _busy == 'save', onTap: f == null ? null : () => _send(share: false))),
        Expanded(child: Btn('Share', icon: 'share', busy: _busy == 'share', onTap: f == null ? null : () => _send(share: true))),
      ]),
    );
  }
}
