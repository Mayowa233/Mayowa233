import 'package:flutter/widgets.dart';

import '../data/models.dart';
import '../logic/api.dart';
import '../logic/search.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import 'common.dart';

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
  const ReviewSummary(this.product, this.all, {super.key, this.on = 0, required this.onStars});
  final Product product;
  final List<Review> all;
  final int on;
  final void Function(int) onStars;

  @override
  Widget build(BuildContext context) {
    final p = product, counts = starCounts(all);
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
            small(plural(p.count, 'review')),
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
                              color: C.line,
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: all.isEmpty ? 0 : counts[i]! / all.length,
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
