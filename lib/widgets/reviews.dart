import 'package:flutter/widgets.dart';

import '../data/models.dart';
import '../logic/search.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import 'common.dart';
import 'pic.dart';
import 'viewer.dart';

/// The big number and how many people gave each number of stars.
class ReviewSummary extends StatelessWidget {
  const ReviewSummary(this.product, {super.key, this.on = 0, required this.onStars});
  final Product product;
  final int on;
  final void Function(int) onStars;

  @override
  Widget build(BuildContext context) {
    final p = product, counts = starCounts(p);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(children: [
        SizedBox(
          width: 112,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tx('${p.rating}', 54, 700, null, -2, 1),
            const SizedBox(height: 6),
            Stars(p.rating),
            const SizedBox(height: 4),
            small('${p.count} reviews'),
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
                        child: tx('$i', 14.5, on == i ? 700 : 400, on == i ? C.violet : null),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: SizedBox(
                            height: 9,
                            child: ColoredBox(
                              color: const Color(0xFFEDEBF2),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: counts[i]! / p.count,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: C.star,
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
                            on == i ? C.violet : C.mute, 0, 1.4, TextAlign.right),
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

/// Square photos from buyers.
class BuyerPhotos extends StatelessWidget {
  const BuyerPhotos(this.photos, {super.key, required this.all, this.pad = const EdgeInsets.symmetric(horizontal: 20)});
  final List<String> photos, all;
  final EdgeInsets pad;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    return HRow(gap: 8, pad: pad, [
      for (final (i, n) in photos.indexed)
        Tap(
          onTap: () => showPhotos(nav, all, all.indexOf(n), 'Photos from buyers, swipe for more'),
          label: 'Buyer photo ${i + 1}',
          child: Container(
            width: 92,
            height: 92,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const [C.sand, C.sky, C.blush, C.sage][i % 4],
              borderRadius: BorderRadius.circular(14),
            ),
            child: Pic(n, maxW: 78, maxH: 70),
          ),
        ),
    ]);
  }
}

class ReviewCard extends StatelessWidget {
  const ReviewCard(this.r, {super.key, required this.all});
  final Review r;

  /// Every buyer photo on the page, so they can be swiped through together.
  final List<String> all;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Expanded(child: tx(r.name, 16, 650)), small(r.date)]),
          const SizedBox(height: 3),
          Stars(r.stars.toDouble()),
          const SizedBox(height: 3),
          small('Bought ${r.bought}'),
          const SizedBox(height: 8),
          tx(r.text, 16, 400, null, 0, 1.5),
          if (r.photos.isNotEmpty)
            BuyerPhotos(r.photos, all: all, pad: const EdgeInsets.only(top: 10)),
          if (r.reply != null)
            Container(
              margin: const EdgeInsets.fromLTRB(14, 12, 0, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: const BoxDecoration(
                color: C.lilac,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tx('Reply from Fola Wears', 15.5, 650, C.violet, 0, 1.45),
                tx(r.reply!, 15.5, 400, null, 0, 1.45),
              ]),
            ),
        ]),
      );
}
