import 'package:flutter/widgets.dart';

import '../data/models.dart';
import '../logic/api.dart';
import '../logic/search.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../sheets.dart';
import '../theme.dart';
import 'cards.dart' show Thumb;
import 'common.dart';
import 'icons.dart';

/// Fetches what buyers said about an item or a shop, and hands it to [builder].
class ReviewsFor extends StatefulWidget {
  const ReviewsFor({super.key, this.item, this.shop, required this.builder});
  final String? item, shop;
  final List<Widget> Function(List<Review>) builder;
  @override
  State<ReviewsFor> createState() => _ReviewsForState();
}

class _ReviewsForState extends PageState<ReviewsFor> {
  List<Review>? _all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _load() : null);
  }

  Future<void> _load() async {
    final item = widget.item, shop = widget.shop, id = item ?? shop!;
    if (int.tryParse(id) == null) return setState(() => _all = const []);
    try {
      final r = await store.api.get('reviews?${item != null ? 'item' : 'shop'}=$id');
      if (mounted) setState(() => _all = [for (final x in r.l('reviews')) Review.of(x)]);
    } on Problem {
      // Tried again when the page is opened next.
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: widget.builder(_all ?? const []),
  );
}

/// The big number and how many people gave each number of stars.
class ReviewSummary extends StatelessWidget {
  const ReviewSummary(this.rating, this.count, this.all, {super.key, this.on = 0, required this.onStars});
  final double rating;
  final int count;
  final List<Review> all;
  final int on;
  final void Function(int) onStars;

  @override
  Widget build(BuildContext context) {
    final counts = starCounts(all);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(children: [
        SizedBox(
          width: 112,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tx(rating.toStringAsFixed(1), 54, 700, null, -2, 1),
            const SizedBox(height: 6),
            Stars(rating),
            const SizedBox(height: 4),
            small(plural(count, 'review')),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(children: [
            for (final i in const [5, 4, 3, 2, 1])
              Opacity(
                opacity: counts[i] == 0 ? .5 : 1,
                child: Tap(
                  onTap: counts[i] == 0 ? null : () => onStars(i),
                  label: '${plural(counts[i]!, 'review')} with ${plural(i, 'star')}',
                  selected: on == i,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 34),
                    child: Row(children: [
                      SizedBox(
                        width: 14,
                        child: tx('$i', 14.5, on == i ? 700 : 400, on == i ? C.link : null),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: SizedBox(
                            height: 9,
                            child: ColoredBox(
                              color: context.skin.line,
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: all.isEmpty ? 0 : counts[i]! / all.length,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: context.skin.star,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 26,
                        child: tx('${counts[i]}', 14.5, on == i ? 700 : 400,
                            on == i ? C.link : C.mute, 0, 1.4, TextAlign.right),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

class ReviewCard extends StatelessWidget {
  const ReviewCard(this.r, {super.key});
  final Review r;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.skin.line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Expanded(child: tx(r.name, 16, 650)), small(context.store.whenShort(r.at))]),
          const SizedBox(height: 3),
          Stars(r.stars.toDouble()),
          if (r.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            tx(r.text, 16, 400, null, 0, 1.5),
          ],
        ]),
      );
}

/// Asks about the last thing that was delivered. A tap on a star is enough to start.
class RateCard extends StatelessWidget {
  const RateCard(this.order, {super.key});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, name = order.lines.first.name;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.fromLTRB(12, 12, 2, 8),
      decoration: BoxDecoration(color: context.skin.panel, borderRadius: rounded(20)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
        Thumb(order.lines.first.photo, w: 66, h: 70, round: order.food, more: order.lines.length - 1),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 3),
            tx('How was it?', 17, 700, null, -.2, 1.25),
            tx(name, 15, 400, C.mute, 0, 1.3, null, 1),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Transform.translate(
                offset: const Offset(-6, 0),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 1; i < 6; i++)
                    Tap(
                      onTap: () => nav.sheet((_) => RateSheet(order, stars: i)),
                      label: plural(i, 'star'),
                      child: const Padding(padding: EdgeInsets.all(7), child: StarIcon(size: 30, hollow: true)),
                    ),
                ]),
              ),
            ),
          ]),
        ),
        Tap(
          label: 'Not now',
          onTap: () {
            store.unrated = [order.id, ...store.unrated].take(30).toList();
            store.changed();
          },
          child: const SizedBox.square(dimension: 46, child: Center(child: Ic('x', size: 18, color: C.mute))),
        ),
      ]),
    );
  }
}
