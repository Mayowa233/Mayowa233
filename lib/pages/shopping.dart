import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../actions.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../logic/cart.dart';
import '../logic/search.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/choices.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/pic.dart';
import '../widgets/reviews.dart';
import '../widgets/viewer.dart';

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    return Pg(
      top: const TabBarTitle('Categories', right: CartBtn()),
      body: Scroll([
        SearchLink('Search all categories', onTap: () => nav.go('search')),
        Grid2(pad: const EdgeInsets.fromLTRB(20, 18, 20, 28), gap: 22, [
          for (final c in categories)
            Tap(
              onTap: () => nav.go('list', [c.name]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Arch(
                  height: 150,
                  top: 84,
                  bottom: 16,
                  lower: 0,
                  color: c.tone.color,
                  align: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: LayoutBuilder(
                      builder: (_, b) => Align(
                        alignment: Alignment.bottomCenter,
                        child: Pic(
                          c.image,
                          maxW: b.maxWidth * c.width * .0106,
                          maxH: 118,
                          shadow: .15,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                tx(c.name, 18, 700, null, -.3),
                tx(c.note, 14, 400, C.mute, 0, 1.3),
              ]),
            ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Box(
            pad: EdgeInsets.zero,
            child: RowLink(
              'Browse by shop',
              sub: 'See every seller in Malete',
              bold: true,
              minHeight: 72,
              onTap: () => nav.go('shops'),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Items in a category, or search results. Arguments: name, search words, where to search.
class ListPage extends StatefulWidget {
  const ListPage(this.name, {super.key, this.query = '', this.scope = ''});
  final String name, query, scope;
  @override
  State<ListPage> createState() => _ListPageState();
}

class _ListPageState extends PageState<ListPage> {
  Filters _f = Filters();
  String _sort = sorts.first, _sub = '';
  final _scroll = ScrollController();
  late final Found? _found =
      widget.query.isEmpty ? null : search(widget.query, widget.scope);
  late final List<Product> _all = _found?.items ?? itemsIn(widget.name);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool _within(Product p) => _sub.isEmpty || p.searchText.contains(subKeyword[_sub]!);
  void _clear() => setState(() {
        _f = Filters();
        _sub = '';
      });

  @override
  Widget build(BuildContext context) {
    final cat = categories.where((c) => c.name == widget.name).firstOrNull;
    final items = sorted(_all.where((p) => _within(p) && _f.matches(p)), _sort);
    final chosen = <(String, VoidCallback)>[
      for (final v in _f.prices) (priceBands[v].$1, () => _f.prices.remove(v)),
      for (final v in _f.sizes) ('Size $v', () => _f.sizes.remove(v)),
      for (final v in _f.colours) (v, () => _f.colours.remove(v)),
      for (final v in _f.conditions) (v, () => _f.conditions.remove(v)),
      for (final v in _f.shops) (shops[v]!.name, () => _f.shops.remove(v)),
      if (_f.rating > 0)
        ('${_f.rating == 4 ? '4' : _f.rating} stars and up', () => _f.rating = 0),
    ];
    final q = widget.query;
    return Pg(
      top: q.isNotEmpty
          ? _SearchTop(q, widget.scope)
          : Bar(widget.name, right: const [CartBtn()]),
      body: CustomScrollView(controller: _scroll, primary: false, slivers: [
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (q.isNotEmpty) ...[
              if (widget.scope.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    children: [
                      tx('In ${widget.scope}.', 15.5),
                      Lk('Search everywhere', onTap: () => nav.swap('list', ['Results', q])),
                    ],
                  ),
                ),
              if (_found!.corrected != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: rich(
                    ['Showing results for ', B(_found.corrected!), '. You typed “$q”.'],
                    style: ts(15.5),
                  ),
                ),
            ] else if (cat != null) ...[
              SearchLink('Search in ${cat.name}', onTap: () => nav.go('search', [cat.name])),
              if (cat.subs.isNotEmpty)
                HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 12, 20, 0), [
                  for (final s in ['All', ...cat.subs])
                    Pill(
                      s,
                      on: (_sub.isEmpty ? 'All' : _sub) == s,
                      onTap: () => setState(() => _sub = s == 'All' ? '' : s),
                    ),
                ]),
            ],
          ]),
        ),
        PinnedHeaderSliver(
          child: Container(
            color: C.page,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Row(children: [
              Expanded(
                child: Wrap(spacing: 10, runSpacing: 8, children: [
                  Pill(
                    'Filter',
                    grey: true,
                    lead: const Ic('filt', size: 20),
                    trail: _f.count > 0 ? CountDot(_f.count, size: 20) : null,
                    onTap: () => nav.sheet((_) => FilterSheet(
                          items: _all,
                          start: _f,
                          within: _within,
                          onApply: (f) {
                            setState(() => _f = f);
                            if (_scroll.hasClients) _scroll.jumpTo(0);
                          },
                        )),
                  ),
                  Pill(
                    _sort,
                    grey: true,
                    lead: const Ic('sort', size: 19),
                    onTap: () => nav.sheet(
                      (_) => SortSheet(now: _sort, onPick: (s) => setState(() => _sort = s)),
                    ),
                  ),
                ]),
              ),
              const SizedBox(width: 8),
              Semantics(liveRegion: true, child: small(plural(items.length, 'item'))),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (chosen.isNotEmpty)
              HRow(
                gap: 8,
                align: CrossAxisAlignment.center,
                pad: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                [
                  for (final (text, remove) in chosen)
                    Pill(
                      text,
                      soft: true,
                      label: 'Remove $text',
                      trail: const Ic('x', size: 16, width: 2.2, color: C.link),
                      onTap: () => setState(remove),
                    ),
                  Lk('Clear all', pad: 6, onTap: _clear),
                ],
              ),
            if (items.isEmpty)
              Empty(
                art: null,
                title: 'Nothing matches all your filters',
                text: 'Remove one of them to see more.',
                buttons: [Btn('Clear all filters', onTap: _clear)],
              )
            else
              Grid2([for (final p in items) ProductCard(p.id, key: ValueKey(p.id))]),
          ]),
        ),
      ]),
    );
  }
}

/// The words searched for, shown where the search box was.
class _SearchTop extends StatelessWidget {
  const _SearchTop(this.query, this.scope);
  final String query, scope;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 8, 8),
        child: Row(spacing: 4, children: [
          const BackBtn(),
          Expanded(
            child: SearchLink(
              query,
              dark: true,
              inset: false,
              onTap: () => context.nav.go('search', [scope, query]),
            ),
          ),
          const CartBtn(),
        ]),
      );
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.scope = '', this.text = ''});
  final String scope, text;
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends PageState<SearchPage> {
  late final _c = TextEditingController(text: widget.text);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    after(280, _focus.requestFocus);
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _search(String text) {
    final q = text.trim();
    if (q.isEmpty) return;
    store.recent = [
      q,
      ...store.recent.where((x) => x.toLowerCase() != q.toLowerCase()),
    ].take(4).toList();
    store.keep();
    final found = search(q, widget.scope).items.isNotEmpty;
    nav.swap(found ? 'list' : 'none', found ? ['Results', q, widget.scope] : [q, widget.scope]);
  }

  @override
  Widget build(BuildContext context) => Pg(
        top: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 16, 8),
          child: Row(spacing: 4, children: [
            const BackBtn(),
            Expanded(
              child: SearchBox(
                controller: _c,
                focus: _focus,
                hint: widget.scope.isEmpty ? 'Shoes, gadgets, shops' : 'Search in ${widget.scope}',
                onChanged: (_) => setState(() {}),
                onSubmitted: _search,
                trail: Tap(
                  label: 'Search',
                  onTap: () => _search(_c.text),
                  child: SizedBox(
                    width: 50,
                    height: 48,
                    child: Center(
                      child: Container(
                        width: 44,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: C.violet,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Ic('se', size: 20, width: 2.3, color: C.on),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
        body: Scroll(_c.text.trim().isEmpty ? _start() : _suggestions(_c.text.trim())),
      );

  Widget _label(String s, {double top = 18, Widget? right}) => Padding(
        padding: EdgeInsets.fromLTRB(20, top, 20, 4),
        child: Row(children: [
          Expanded(child: Semantics(header: true, child: tx(s, 15, 650, C.mute))),
          ?right,
        ]),
      );

  List<Widget> _start() => [
        if (widget.scope.isEmpty && store.recent.isNotEmpty) ...[
          _label('Recent searches', top: 8, right: Lk('Clear', onTap: () {
            store.recent = [];
            store.changed();
          })),
          for (final r in store.recent)
            Row(children: [
              Expanded(child: _row(icon: 'clock', text: tx(r, 16.5), onTap: () => _search(r))),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Ib('x', 'Remove $r', size: 19, color: C.mute, onTap: () {
                  store.recent = [...store.recent]..remove(r);
                  store.changed();
                }),
              ),
            ]),
        ],
        _label('People in Malete are searching for'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final w in const ['Sneakers', 'Earbuds', 'Backpack', 'Hoodie', 'Juice', 'Phone case'])
              Pill(w, toggles: false, onTap: () => _search(w)),
          ]),
        ),
        _label('Browse a category', top: 24),
        const CategoryDoors(pad: EdgeInsets.fromLTRB(20, 12, 20, 24)),
      ];

  Widget _row({String? icon, Widget? lead, required Widget text, String? sub, Widget? trail, required VoidCallback onTap}) =>
      Tap(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(children: [
              lead ?? Ic(icon!, size: 21, color: C.mute),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  text,
                  if (sub != null) small(sub, size: 14),
                ]),
              ),
              ?trail,
            ]),
          ),
        ),
      );

  /// The part already typed is grey, so the rest stands out.
  Widget _completed(String word, String typed) {
    final i = word.indexOf(typed.toLowerCase());
    if (i < 0) return tx(word, 16.5);
    final end = i + typed.length;
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: word.substring(0, i)),
        TextSpan(text: word.substring(i, end), style: const TextStyle(color: C.mute)),
        TextSpan(text: word.substring(end), style: const TextStyle(fontWeight: FontWeight(700))),
      ]),
      style: ts(16.5),
    );
  }

  List<Widget> _suggestions(String v) {
    final s = suggest(v, widget.scope);
    if (s.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: tx('No suggestions for “$v” yet. Press search to look anyway.', 15.5),
        ),
      ];
    }
    return [
      if (s.didYouMean != null)
        _row(
          icon: 'se',
          text: rich(['Did you mean ', B(s.didYouMean!), '?'], style: ts(16.5)),
          onTap: () => _search(s.didYouMean!),
        ),
      for (final (i, w) in s.words.indexed)
        _row(
          icon: 'se',
          text: _completed(w, v),
          sub: i == 0 && firstCategoryOf(w) != null ? 'in ${firstCategoryOf(w)}' : null,
          onTap: () => _search(w),
        ),
      if (s.items.isNotEmpty) _label('Items'),
      for (final p in s.items)
        _row(
          lead: Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: lamp(p.tone.color),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Pic(p.photos().first, maxW: 44, maxH: 42),
          ),
          text: tx(p.name, 16.5),
          sub: shops[p.shop]!.name,
          trail: tx(naira(p.price), 16.5, 700),
          onTap: () => nav.go('product', [p.id]),
        ),
      if (s.shopIds.isNotEmpty) _label('Shops'),
      for (final k in s.shopIds)
        _row(
          lead: ShopFace(k, size: 54),
          text: tx(shops[k]!.name, 16.5),
          sub: shops[k]!.kind,
          trail: const Ic('right', size: 20, color: C.mute),
          onTap: () => nav.go('shop', [k]),
        ),
    ];
  }
}

/// A real search box, with a violet outline while typing.
class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.controller, required this.focus, required this.hint, required this.onChanged, required this.onSubmitted, this.trail, this.lead});
  final TextEditingController controller;
  final FocusNode focus;
  final String hint;
  final ValueChanged<String> onChanged, onSubmitted;
  final Widget? trail, lead;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: focus,
        builder: (_, child) => Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.only(left: 14),
          decoration: BoxDecoration(
            color: focus.hasFocus ? C.card : C.field,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: focus.hasFocus ? C.link : const Color(0x00000000),
              width: 2,
            ),
          ),
          child: child,
        ),
        child: Row(children: [
          if (lead != null) ...[lead!, const SizedBox(width: 10)],
          Expanded(
            child: TextField(
              key: const ValueKey('search'),
              controller: controller,
              focusNode: focus,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              style: ts(17, lh: 1.25),
              cursorColor: C.link,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: ts(17, c: C.mute, lh: 1.25),
                hintMaxLines: 1,
                border: InputBorder.none,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
          trail ?? const SizedBox(width: 14),
        ]),
      );
}

/// Nothing found.
class NoResultsPage extends StatelessWidget {
  const NoResultsPage(this.query, {super.key, this.scope = ''});
  final String query, scope;

  @override
  Widget build(BuildContext context) {
    final elsewhere = scope.isNotEmpty && search(query).items.isNotEmpty;
    return Pg(
      top: _SearchTop(query, scope),
      body: Scroll([
        Empty(
          art: const EmptyDoors(crossed: true),
          title: 'No results for “$query”',
          text: elsewhere
              ? 'Nothing like this in $scope, but other places have it.'
              : 'No shop in Malete is selling this right now. Check the spelling or try a shorter word.',
          buttons: [
            if (elsewhere)
              Btn(
                'Search everywhere',
                onTap: () => context.nav.swap('list', ['Results', query]),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
          child: tx('Browse instead', 15, 650, C.mute),
        ),
        const CategoryDoors(pad: EdgeInsets.fromLTRB(20, 10, 20, 0)),
        const Popular(['head', 'pack', 'runner', 'buds']),
      ]),
    );
  }
}

class ProductPage extends StatefulWidget {
  const ProductPage(this.id, {super.key});
  final String id;
  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends PageState<ProductPage> {
  late final Product p = products[widget.id]!;
  final _photos = PageController();
  final _sizes = GlobalKey();
  int _photo = 0;
  bool _missing = false, _help = false;

  @override
  void dispose() {
    _photos.dispose();
    super.dispose();
  }

  void _add() {
    if (store.addPicked(p.id) == AddResult.added) {
      setState(() => _missing = false);
      nav.sheet((_) => AddedSheet(p.id));
      return;
    }
    setState(() => _missing = true);
    Scrollable.ensureVisible(
      _sizes.currentContext!,
      alignment: .3,
      duration: Duration(milliseconds: calm(context) ? 0 : 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = shops[p.shop]!, k = store.pick(p.id), saved = store.saved.contains(p.id);
    final photos = p.photos(k.colour);
    final reviews = reviewsOf(p);
    final buyerPhotos = [for (final r in reviews) ...r.photos];
    if (_photo >= photos.length) _photo = 0;
    return Pg(
      topColor: p.tone.color,
      body: Scroll([
        _gallery(photos, saved),
        if (photos.length > 1)
          HRow(gap: 9, pad: const EdgeInsets.fromLTRB(20, 12, 20, 0), [
            for (final (i, n) in photos.indexed)
              Tap(
                label: 'Photo ${i + 1}',
                selected: i == _photo,
                onTap: () => calm(context)
                    ? _photos.jumpToPage(i)
                    : _photos.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      ),
                child: Container(
                  width: 64,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: lamp(p.tone.color),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: i == _photo ? C.link : const Color(0x00000000),
                      width: 2,
                    ),
                  ),
                  child: Pic(n, maxW: 50, maxH: 44),
                ),
              ),
          ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            heading(p.name, 25, ls: -.7, lh: 1.12),
            const SizedBox(height: 4),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                tx(naira(p.price), 27, 700, null, -.7),
                Tap(
                  onTap: () => nav.go('reviews', [p.id]),
                  child: SizedBox(
                    height: 44,
                    child: Center(widthFactor: 1, child: Rate(p.rating, '${p.count} reviews')),
                  ),
                ),
              ],
            ),
            if (p.sold) tx('Sold out for now', 16, 600),
            if (p.condition != 'New')
              tx('${p.condition}. The photos show the exact item.', 16, 600),
            Choices(
              p.id,
              sizeKey: _sizes,
              missing: _missing && k.size == null,
              help: p.cat == 'Shoes' && p.sizes.isNotEmpty
                  ? () => setState(() => _help = !_help)
                  : null,
              helpOpen: _help,
            ),
          ]),
        ),
        Facts([
          if (p.large) ...[
            (
              'truck',
              'Too big for our bikes',
              'You don’t pay us for delivery. When you’ve bought it, we ask the shop in your chat if they can bring it.',
            ),
            ('bag', 'Or pick it up yourself', s.area),
          ] else ...[
            (
              'truck',
              'Delivery in Malete for ${naira(deliveryFee)}',
              '${naira(p.price + deliveryFee)} in total. Arrives today or tomorrow.',
            ),
            ('bag', 'Free pickup', '${s.area}, ready in 2 hours'),
          ],
          ('shield', 'We keep your money safe', 'The shop is paid 2 days after you get it'),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: ShopStrip(p.shop, button: 'Visit', onTap: () => nav.go('shop', [p.shop])),
        ),
        const Hd('About this item'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: tx(
            p.about ??
                'In good condition and ready to go. Message the shop if you want more photos or a short video before you buy.',
            16,
            400,
            C.soft,
            0,
            1.55,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Table3(heading: false, [
            ['Condition', p.condition],
            if (p.sizes.isNotEmpty)
              ['Sizes', p.sizes.length > 1 ? '${p.sizes.first} to ${p.sizes.last}' : p.sizes.first],
            [p.colours.length > 1 ? 'Colours' : 'Colour', p.colours.join(', ')],
            if (p.id == 'slip') ['Material', 'Canvas, rubber sole'],
          ]),
        ),
        Hd('Reviews', link: 'See all ${p.count}', onTap: () => nav.go('reviews', [p.id])),
        ReviewSummary(p, onStars: (n) => nav.go('reviews', [p.id, '$n'])),
        ReviewCard(reviews.first, all: buyerPhotos),
        Hd(p.cat == 'Shoes' ? 'Similar shoes' : 'Similar items'),
        HRow(pad: const EdgeInsets.fromLTRB(20, 0, 20, 26), [
          for (final x in products.values.where((x) => x.cat == p.cat && x != p).take(4))
            SizedBox(width: 150, child: ProductCard(x.id, height: 138)),
        ]),
      ]),
      bottom: Foot([
        Tap(
          label: 'Message ${s.name}',
          onTap: () => nav.talkToShop(p.shop, About.product(p.id)),
          child: Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: C.outline, width: 1.5),
            ),
            child: const Ic('msg', size: 25, color: C.link),
          ),
        ),
        Expanded(
          child: p.sold
              ? Btn(
                  store.tellMe.contains(p.id) ? 'We’ll tell you' : 'Tell me when it’s back',
                  onTap: () => nav.tellMeWhenBack(p.id),
                )
              : Btn('Add to cart', onTap: _add),
        ),
      ]),
    );
  }

  Widget _gallery(List<String> photos, bool saved) => SizedBox(
        height: 322,
        child: Stack(children: [
          PageView(
            controller: _photos,
            onPageChanged: (i) => setState(() => _photo = i),
            children: [
              for (final (i, n) in photos.indexed)
                DecoratedBox(
                  decoration: BoxDecoration(gradient: lamp(p.tone.color)),
                  child: p.full
                      ? Image.asset(
                          'assets/img/$n.webp',
                          fit: BoxFit.cover,
                          semanticLabel: p.name,
                        )
                      : LayoutBuilder(
                          builder: (_, b) => Padding(
                            padding: const EdgeInsets.only(top: 30),
                            child: Center(
                              child: Pic(
                                n,
                                maxW: b.maxWidth * (p.width > 60 ? .76 : .46),
                                maxH: n.endsWith('2') ? 232 : 248,
                                shadow: .17,
                                drop: 16,
                                label: '${p.name}, photo ${i + 1}',
                              ),
                            ),
                          ),
                        ),
                ),
            ],
          ),
          Positioned(
            left: 12,
            right: 12,
            top: 8,
            child: Row(spacing: 8, children: [
              const BackBtn(bg: C.lift),
              const Spacer(),
              Ib('share', 'Share', size: 23, bg: C.lift, onTap: () => nav.later('Sharing')),
              Ib(
                'heart',
                'Save',
                size: 24,
                bg: C.lift,
                fill: saved,
                color: saved ? C.link : null,
                selected: saved,
                onTap: () => nav.toggleSaved(p.id),
              ),
              const CartBtn(bg: C.lift),
            ]),
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: Ib(
              'zoom',
              'View larger photo',
              size: 22,
              bg: C.lift,
              onTap: () => showPhotos(nav, photos, _photo),
            ),
          ),
        ]),
      );
}

class ReviewsPage extends StatefulWidget {
  const ReviewsPage(this.id, {super.key, this.stars = 0});
  final String id;
  final int stars;
  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  late int _stars = widget.stars;

  @override
  Widget build(BuildContext context) {
    final p = products[widget.id]!, all = reviewsOf(p);
    final photos = [for (final r in all) ...r.photos];
    final shown = all.where((r) => _stars == 0 || r.stars == _stars).toList();
    return Pg(
      top: const Bar('Reviews', right: [CartBtn()]),
      body: Scroll([
        ReviewSummary(
          p,
          on: _stars,
          onStars: (n) => setState(() => _stars = _stars == n ? 0 : n),
        ),
        if (p.cat == 'Shoes')
          Box(
            line: false,
            color: C.panel,
            radius: 14,
            margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            pad: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(children: [
              tx('Fit', 15),
              const SizedBox(width: 12),
              Expanded(
                child: tx('${(p.count * .82).round()} of ${p.count} say true to size', 15, 650, null,
                    0, 1.4, TextAlign.right),
              ),
            ]),
          ),
        if (photos.isNotEmpty) ...[const Hd('Photos from buyers'), BuyerPhotos(photos, all: photos)],
        Hd(
          _stars > 0 ? '$_stars-star reviews' : 'Newest reviews',
          link: 'Show all',
          onTap: _stars > 0 ? () => setState(() => _stars = 0) : null,
        ),
        for (final r in shown) ReviewCard(r, all: photos),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: tx('No written reviews with $_stars stars yet.', 15.5),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: small('Only people who bought this item can review it.',
              size: 13.5, align: TextAlign.center),
        ),
      ]),
    );
  }
}

/// Tabs with a violet line under the open one.
class TabStrip extends StatelessWidget {
  const TabStrip(this.names, {super.key, required this.at, required this.onTap});

  /// Name, and the text to show.
  final List<(String, String)> names;
  final String at;
  final void Function(String) onTap;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: C.page,
          border: Border(bottom: BorderSide(color: C.line)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(spacing: 26, children: [
          for (final (name, text) in names)
            Tap(
              tab: true,
              selected: name == at,
              onTap: () => onTap(name),
              child: Container(
                constraints: const BoxConstraints(minHeight: 50, minWidth: 44),
                decoration: name == at
                    ? const BoxDecoration(
                        border: Border(bottom: BorderSide(color: C.link, width: 3)),
                      )
                    : const BoxDecoration(
                        border: Border(bottom: BorderSide(color: Color(0x00000000), width: 3)),
                      ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: tx(text, 16.5, name == at ? 650 : 550, name == at ? C.link : C.mute),
                ),
              ),
            ),
        ]),
      );
}

class ShopPage extends StatefulWidget {
  const ShopPage(this.id, {super.key});
  final String id;
  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends PageState<ShopPage> {
  String _tab = 'Items', _cat = 'All';

  @override
  Widget build(BuildContext context) {
    final id = widget.id, s = shops[id]!;
    final items = products.values.where((p) => p.shop == id).toList();
    final following = store.following.contains(id);
    return Pg(
      top: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(spacing: 2, children: [
          const BackBtn(),
          Expanded(
            child: SearchLink(
              'Search in this shop',
              inset: false,
              height: 44,
              onTap: () => nav.go('search', [s.name]),
            ),
          ),
          const CartBtn(),
        ]),
      ),
      body: CustomScrollView(primary: false, slivers: [
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _window(s),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Semantics(header: true, child: ShopName(id, size: 26, tick: 22, w: 700)),
                const SizedBox(height: 3),
                tx(s.kind, 16, 400, C.mute),
                const SizedBox(height: 10),
                Wrap(spacing: 18, runSpacing: 4, children: [
                  Rate(s.rating, '${s.count} reviews'),
                  OpenText(s, hours: true),
                ]),
                const SizedBox(height: 5),
                Wrap(spacing: 18, runSpacing: 4, children: [
                  for (final (i, t) in [('pin', s.area), ('msg', s.replies)])
                    Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                      Ic(i, size: 18),
                      Flexible(child: tx(t, 15.5, 400, null, 0, 1.3)),
                    ]),
                ]),
                const SizedBox(height: 16),
                Two([
                  Btn('Message shop', height: 50, size: 16, onTap: () => nav.talkToShop(id)),
                  Btn(
                    following ? 'Following' : 'Follow',
                    height: 50,
                    size: 16,
                    style: BtnStyle.soft,
                    onTap: () => nav.toggleFollow(id),
                  ),
                ]),
                const SizedBox(height: 14),
              ]),
            ),
          ]),
        ),
        PinnedHeaderSliver(
          child: TabStrip(
            [('Items', 'Items (${items.length})'), ('Reviews', 'Reviews'), ('About', 'About')],
            at: _tab,
            onTap: (t) => setState(() => _tab = t),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: switch (_tab) {
              'Items' => _items(items),
              'Reviews' => _reviews(s, items),
              _ => _about(s, items),
            },
          ),
        ),
      ]),
    );
  }

  Widget _window(Shop s) => Container(
        height: 204,
        color: C.dusk,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 10, children: [
          for (final (i, d) in s.display.indexed)
            Expanded(
              child: Arch(
                height: i == 1 ? 160 : 146,
                top: 58,
                bottom: 0,
                lower: 0,
                color: C.dusk,
                light: room,
                align: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 13),
                  child: LayoutBuilder(
                    builder: (_, b) => Align(
                      alignment: Alignment.bottomCenter,
                      child: Pic(
                        products[d]!.photos().first,
                        maxW: b.maxWidth * math.min(products[d]!.width, 88) * .0092,
                        maxH: 120,
                        shadow: .17,
                        drop: 7,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );

  List<Widget> _items(List<Product> items) => [
        HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 12, 20, 16), [
          for (final c in {'All', for (final p in items) p.cat})
            Pill(c, on: c == _cat, onTap: () => setState(() => _cat = c)),
        ]),
        Grid2([
          for (final p in items)
            if (_cat == 'All' || p.cat == _cat) ProductCard(p.id, key: ValueKey(p.id), shop: false),
        ]),
      ];

  List<Widget> _reviews(Shop s, List<Product> items) {
    final list = s.id == 'fola' ? slipReviews.take(3).toList() : reviewsOf(items.first);
    final photos = [for (final r in list) ...r.photos];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
        child: Wrap(spacing: 4, children: [
          Rate(s.rating, '${s.count} reviews'),
          tx('from people who bought from this shop', 15.5),
        ]),
      ),
      for (final r in list) ReviewCard(r, all: photos),
      const SizedBox(height: 20),
    ];
  }

  List<Widget> _about(Shop s, List<Product> items) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: tx(s.about, 16, 400, C.soft, 0, 1.55),
        ),
        Facts([
          ('pin', s.area, 'Malete, Kwara'),
          ('clock', s.open ? 'Open now' : 'Closed', s.hours),
          s.verified
              ? ('chk', 'Verified shop', 'We checked the owner’s ID and visited the shop')
              : ('shop', 'Not verified yet', 'Pay only when you collect the item'),
          ('bag', s.since, '${items.length} items for sale'),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Lk('Report this shop',
                color: C.red, onTap: () => nav.later('Reporting a shop')),
          ),
        ),
      ];
}

class ShopsPage extends StatefulWidget {
  const ShopsPage({super.key});
  @override
  State<ShopsPage> createState() => _ShopsPageState();
}

class _ShopsPageState extends State<ShopsPage> {
  String _show = 'All';

  static final _groups = <String, bool Function(Shop)>{
    'All': (_) => true,
    'Open now': (s) => s.open,
    'Verified': (s) => s.verified,
    'Shoes': (s) => s.kind.contains('hoes'),
    'Clothes': (s) => s.kind.contains('lothes'),
    'Gadgets': (s) => s.kind.contains('Phones'),
  };

  @override
  Widget build(BuildContext context) {
    final list = shops.values.where(_groups[_show]!).toList()
      ..sort((a, b) => b.rating.compareTo(a.rating));
    return Pg(
      top: const Bar('Shops in Malete', right: [CartBtn()]),
      body: Scroll([
        SearchLink('Search shops by name', onTap: () => context.nav.go('search')),
        HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 12, 20, 6), [
          for (final g in _groups.keys)
            Pill(g, on: g == _show, onTap: () => setState(() => _show = g)),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: small('${plural(list.length, 'shop')}, best rated first'),
        ),
        for (final s in list)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: ShopCard(s.id, details: [
              Rate(s.rating, '${s.count}', size: 14.5),
              OpenText(s),
              small(s.area),
            ]),
          ),
        const SizedBox(height: 12),
      ]),
    );
  }
}

/// Grey shapes that shimmer. For when lists come from a server.
class LoadingPage extends StatelessWidget {
  const LoadingPage(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) => Pg(
        top: Bar(name, right: const [CartBtn()]),
        body: Semantics(
          label: 'Loading',
          child: Loop(
            ms: 1400,
            still: .1,
            builder: (_, t) {
              Widget bone(double? w, double h, [double r = 13]) => Container(
                    width: w,
                    height: h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(r),
                      gradient: LinearGradient(
                        begin: Alignment(-3 + 4 * t, -.2),
                        end: Alignment(-1 + 4 * t, .2),
                        colors: const [Color(0xFF2A2735), Color(0xFF383445), Color(0xFF2A2735)],
                      ),
                    ),
                  );
              return Scroll([
                SearchLink('Search in $name', onTap: () => context.nav.go('search', [name])),
                HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 12, 20, 0), [
                  for (final w in const [52.0, 88.0, 96.0, 84.0]) bone(w, 44),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Row(spacing: 10, children: [bone(96, 44), bone(142, 44)]),
                ),
                Grid2([
                  for (var i = 0; i < 6; i++)
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      bone(null, 172, 16),
                      const SizedBox(height: 12),
                      bone(130, 14, 7),
                      const SizedBox(height: 9),
                      bone(72, 18, 9),
                      const SizedBox(height: 9),
                      bone(96, 13, 6),
                    ]),
                ]),
              ]);
            },
          ),
        ),
      );
}

/// No network. For when lists come from a server.
class OfflinePage extends StatelessWidget {
  const OfflinePage(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) => Pg(
        top: Bar(name, right: const [CartBtn()]),
        body: Scroll([
          Empty(
            top: 70,
            art: const EmptyDoors(dashed: true),
            title: 'You’re offline',
            text:
                'Check your data or Wi-Fi, then try again. Your cart and saved items are safe.',
            buttons: [Btn('Try again', onTap: context.nav.back)],
          ),
          const Popular(['slip', 'navy'], title: 'Seen earlier'),
        ]),
      );
}
