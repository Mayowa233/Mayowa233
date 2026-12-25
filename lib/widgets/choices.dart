import 'package:flutter/widgets.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../nav.dart';
import '../theme.dart';
import 'common.dart';
import 'pic.dart';

/// Buttons four or five to a row, for sizes.
class SizeGrid extends StatelessWidget {
  const SizeGrid({super.key, required this.sizes, required this.on, required this.onTap, this.out = const [], this.across = 4});
  final List<String> sizes, out;
  final bool Function(String) on;
  final void Function(String) onTap;
  final int across;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
        final w = (b.maxWidth - 8 * (across - 1)) / across;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final z in sizes)
            SizedBox(
              width: w - .01,
              child: Pill(
                z,
                on: on(z),
                height: 48,
                fill: true,
                crossed: out.contains(z),
                label: out.contains(z) ? '$z, sold out' : null,
                onTap: out.contains(z) ? null : () => onTap(z),
              ),
            ),
        ]);
      });
}

/// Colour and size choices, on the product page and in the quick add sheet.
class Choices extends StatelessWidget {
  const Choices(this.id, {super.key, this.missing = false, this.help, this.helpOpen = false, this.sizeKey, this.soldOutNote = true});
  final String id;

  /// Asks for a size in red.
  final bool missing;
  final VoidCallback? help;
  final bool helpOpen, soldOutNote;
  final Key? sizeKey;

  @override
  Widget build(BuildContext context) {
    final p = products[id]!, store = context.store, k = store.pick(id);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (p.choosesColour) ...[
        const SizedBox(height: 14),
        rich(['Colour: ', B(p.colours[k.colour])], style: ts(16)),
        const SizedBox(height: 6),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final (i, c) in p.colours.indexed)
            Tap(
              onTap: () {
                k.colour = i;
                store.changed();
              },
              label: c,
              selected: i == k.colour,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: rounded(19),
                  border: Border.all(
                    color: i == k.colour ? C.link : const Color(0x00000000),
                    width: 2,
                  ),
                ),
                child: Tile(
                  photo: p.photos(i).first,
                  width: 74,
                  height: 58,
                  r: 14,
                  child: Pic(p.photos(i).first, maxW: 60, maxH: 44),
                ),
              ),
            ),
        ]),
      ],
      if (p.sizes.isNotEmpty) ...[
        ConstrainedBox(
          key: sizeKey,
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(children: [
            Expanded(
              child: missing
                  ? Semantics(
                      liveRegion: true,
                      child: tx(p.sized ? 'Choose your size first' : 'Choose one first', 16, 650, C.red),
                    )
                  : rich([p.sized ? 'Size: ' : 'Which one: ', B(k.size ?? 'choose')], style: ts(16)),
            ),
            if (help != null) Lk(helpOpen ? 'Hide size help' : 'Size help', onTap: help),
          ]),
        ),
        SizeGrid(
          sizes: p.sizes,
          out: p.out,
          on: (z) => k.size == z,
          onTap: (z) {
            k.size = z;
            store.changed();
          },
        ),
        if (soldOutNote && p.out.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: small('${p.sized ? 'Size ' : ''}${p.out.join(', ')} ${p.out.length == 1 ? 'is' : 'are'} sold out'),
          ),
        if (helpOpen) ...[
          Table3(const [
            ['Size (EU)', 'UK', 'Foot length'],
            ['39', '5.5', '24.5 cm'],
            ['40', '6.5', '25 cm'],
            ['41', '7', '26 cm'],
            ['42', '8', '26.5 cm'],
            ['43', '9', '27.5 cm'],
          ]),
          small('Stand on paper, mark your heel and longest toe, then measure.'),
        ],
      ],
    ]);
  }
}

/// A plain table with thin lines. The first row is the heading.
class Table3 extends StatelessWidget {
  const Table3(this.rows, {super.key, this.heading = true});
  final List<List<String>> rows;
  final bool heading;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Column(children: [
          for (final (i, r) in rows.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
              child: Row(children: [
                for (final (j, c) in r.indexed)
                  Expanded(
                    flex: r.length == 2 && j == 1 ? 2 : 1,
                    child: tx(c, 15, 400, heading ? (i == 0 ? C.mute : null) : (j == 0 ? C.mute : null),
                        0, 1.35, j == r.length - 1 ? TextAlign.right : null),
                  ),
              ]),
            ),
        ]),
      );
}

/// Picture, name, choice and price of one product, at the top of a sheet.
class ItemSummary extends StatelessWidget {
  const ItemSummary(this.item, {super.key, required this.lines});
  final CartItem item;
  final List<Widget> lines;

  @override
  Widget build(BuildContext context) {
    final p = products[item.id]!;
    return Row(children: [
      Tile(
        photo: p.photos(item.colour).first,
        width: 84,
        height: 84,
        r: 18,
        child: Pic(p.photos(item.colour).first, maxW: 72, maxH: 66),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [tx(p.name, 16.5, 650, null, 0, 1.3), ...lines],
        ),
      ),
    ]);
  }
}
