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
import '../widgets/board.dart';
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
      top: TabBarTitle(
        'Categories',
        right: Ib('se', 'Search all categories', onTap: () => nav.go('search')),
      ),
      body: Scroll([
        Grid2(pad: const EdgeInsets.fromLTRB(20, 8, 20, 30), gap: 26, [
          for (final c in categories)
            Tap(
              onTap: () => nav.go('list', [c.name]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Arch(
                  height: 176,
                  top: 90,
                  bottom: 26,
                  lower: 0,
                  align: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: LayoutBuilder(
                      builder: (_, b) => Align(
                        alignment: Alignment.bottomCenter,
                        child: Pic(
                          c.image,
                          maxW: b.maxWidth * c.width * .0106,
                          maxH: 134,
                          shadow: .2,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    tx(c.name, 19, 700, null, -.4),
                    tx(c.note, 14.5, 400, C.mute, 0, 1.3),
                  ]),
                ),
              ]),
            ),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Box(
            pad: const EdgeInsets.symmetric(horizontal: 4),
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
          : Bar(widget.name, right: [
              Ib(
                'se',
                'Search in ${cat?.name ?? 'all shops'}',
                onTap: () => nav.go('search', [cat?.name ?? '']),
              ),
            ]),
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
            ] else if (cat != null && cat.subs.isNotEmpty)
              HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 8, 20, 0), [
                for (final s in ['All', ...cat.subs])
                  Pill(
                    s,
                    on: (_sub.isEmpty ? 'All' : _sub) == s,
                    onTap: () => setState(() => _sub = s == 'All' ? '' : s),
                  ),
              ]),
          ]),
        ),
        PinnedHeaderSliver(
          child: Afloat(scrolls: false, [
            Pill(
              'Filter',
              toggles: false,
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
              toggles: false,
              lead: const Ic('sort', size: 19),
              onTap: () => nav.sheet(
                (_) => SortSheet(now: _sort, onPick: (s) => setState(() => _sort = s)),
              ),
            ),
          ]),
        ),
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 20, 12),
              child: Semantics(liveRegion: true, child: small(plural(items.length, 'item'))),
            ),
            if (chosen.isNotEmpty)
              HRow(
                gap: 8,
                align: CrossAxisAlignment.center,
                pad: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                [
                  for (final (text, remove) in chosen)
                    Pill(
                      text,
                      label: 'Remove $text',
                      toggles: false,
                      trail: const Ic('x', size: 16, width: 2.2),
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
        const UnderBar(),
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
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        child: Row(spacing: 9, children: [
          const BackBtn(),
          Expanded(
            child: SearchLink(
              query,
              dark: true,
              inset: false,
              height: 46,
              onTap: () => context.nav.go('search', [scope, query]),
            ),
          ),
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
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: Row(spacing: 9, children: [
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
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: C.lamp, borderRadius: doorway(18)),
                        child: const Ic('se', size: 22, color: C.lampInk),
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
                child: Tap(
                  label: 'Remove $r',
                  onTap: () {
                    store.recent = [...store.recent]..remove(r);
                    store.changed();
                  },
                  child: const SizedBox.square(
                    dimension: 46,
                    child: Center(child: Ic('x', size: 19, color: C.mute)),
                  ),
                ),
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
              gradient: tile,
              borderRadius: BorderRadius.circular(16),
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

/// A real search box, with an outline while typing.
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
          padding: const EdgeInsets.only(left: 16),
          decoration: BoxDecoration(
            color: focus.hasFocus ? context.skin.card : context.skin.field,
            borderRadius: doorway(20),
            border: Border.all(
              color: focus.hasFocus ? context.skin.link : const Color(0x00000000),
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
              cursorColor: context.skin.link,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: ts(17, c: context.skin.tint(C.mute), lh: 1.25),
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

  /// Leaves room for the photos that float over the bottom of the big one.
  bool get _more => p.photos(store.pick(p.id).colour).length > 1;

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
      body: _floating(saved, Scroll([
        _gallery(photos),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            heading(p.name, 30, ls: -1.1, lh: 1.1),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                tx(naira(p.price), 25, 700, null, -.7),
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
            SizedBox(width: 164, child: ProductCard(x.id, height: 164)),
        ]),
      ])),
      bottom: Foot([
        Tap(
          label: 'Message ${s.name}',
          onTap: () => nav.talkToShop(p.shop, About.product(p.id)),
          child: const SizedBox.square(
            dimension: 56,
            child: Board(top: 24, child: Center(child: Ic('msg', size: 26))),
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

  /// Back, save and cart stay in reach while the page moves behind them.
  Widget _floating(bool saved, Widget page) => Stack(children: [
        Positioned.fill(child: page),
        Positioned(
          left: 14,
          right: 14,
          top: 8,
          child: Row(spacing: 9, children: [
              const BackBtn(over: true),
              const Spacer(),
              Ib(
                'heart',
                'Save',
                over: true,
                fill: saved,
                selected: saved,
                onTap: () => nav.toggleSaved(p.id),
              ),
              const CartBtn(over: true),
            ]),
        ),
      ]);

  /// Leaves the name and price in sight on a short phone.
  double get _tall => (MediaQuery.sizeOf(context).height * .5).clamp(316, 408);

  Widget _gallery(List<String> photos) => Container(
        height: _tall,
        margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        clipBehavior: Clip.antiAlias,
        // A doorway as wide as the page. The buttons are in the corners beside its top.
        decoration: const ShapeDecoration(gradient: tile, shape: DoorShape(16)),
        child: Stack(children: [
          PageView(
            controller: _photos,
            onPageChanged: (i) => setState(() => _photo = i),
            children: [
              for (final (i, n) in photos.indexed)
                Tap(
                  label: 'View larger photo',
                  onTap: () => showPhotos(nav, photos, _photo),
                  child: SizedBox.expand(
                    child: p.full
                        ? Image.asset(
                            'assets/img/$n.webp',
                            fit: BoxFit.cover,
                            semanticLabel: p.name,
                          )
                        : LayoutBuilder(
                            builder: (_, b) => Padding(
                              padding: EdgeInsets.only(top: 74, bottom: _more ? 72 : 16),
                              child: Center(
                                child: Pic(
                                  n,
                                  maxW: b.maxWidth * (p.width > 60 ? .8 : .5),
                                  maxH: _tall - 158,
                                  shadow: .4,
                                  drop: 16,
                                  label: '${p.name}, photo ${i + 1}',
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
            ],
          ),
          if (photos.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Center(child: _thumbs(photos)),
            ),
        ]),
      );

  /// The other photos, on a board over the big one.
  Widget _thumbs(List<String> photos) => Board(
        over: true,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(5),
          child: Row(mainAxisSize: MainAxisSize.min, spacing: 3, children: [
            for (final (i, n) in photos.indexed)
              Tap(
                label: 'Photo ${i + 1}',
                selected: i == _photo,
                onTap: () => calm(context)
                    ? _photos.jumpToPage(i)
                    : _photos.animateToPage(
                        i,
                        duration: const Duration(milliseconds: 320),
                        curve: slideCurve,
                      ),
                child: SizedBox(
                  width: 56,
                  height: 46,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: i == _photo ? tile : null,
                      borderRadius: doorway(18),
                    ),
                    child: Center(child: Pic(n, maxW: 42, maxH: 34)),
                  ),
                ),
              ),
          ]),
        ),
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
      top: const Bar('Reviews'),
      body: Scroll([
        ReviewSummary(
          p,
          on: _stars,
          onStars: (n) => setState(() => _stars = _stars == n ? 0 : n),
        ),
        if (p.cat == 'Shoes')
          Box(
            radius: 22,
            margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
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

/// The parts of a page, side by side on a board. A lighter one slides to the part that's open.
class TabStrip extends StatelessWidget {
  const TabStrip(this.names, {super.key, required this.at, required this.onTap});

  /// Name, and the text to show.
  final List<(String, String)> names;
  final String at;
  final void Function(String) onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        child: Board(
          child: Places(
            at: names.indexWhere((n) => n.$1 == at),
            children: [
              for (final (name, text) in names)
                Tap(
                  tab: true,
                  selected: name == at,
                  onTap: () => onTap(name),
                  child: SizedBox(
                    height: 44,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: tx(text, 15.5, name == at ? 700 : 550),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(spacing: 9, children: [
          const BackBtn(),
          Expanded(
            child: SearchLink(
              'Search in this shop',
              inset: false,
              height: 46,
              onTap: () => nav.go('search', [s.name]),
            ),
          ),
        ]),
      ),
      body: CustomScrollView(primary: false, slivers: [
        SliverToBoxAdapter(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _window(s),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Semantics(header: true, child: ShopName(id, size: 31, tick: 24, w: 700)),
                const SizedBox(height: 4),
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
                const SizedBox(height: 10),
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
        const UnderBar(),
      ]),
    );
  }

  Widget _window(Shop s) => Container(
        height: 214,
        margin: const EdgeInsets.fromLTRB(20, 6, 20, 0),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(color: C.panel, borderRadius: doorway(34, 14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 9, children: [
          for (final (i, d) in s.display.indexed)
            Expanded(
              child: Arch(
                height: i == 1 ? 172 : 156,
                top: 54,
                bottom: 0,
                lower: 0,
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
                        shadow: .3,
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
        if ({for (final p in items) p.cat}.length > 1)
          HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 4, 20, 16), [
            for (final c in {'All', for (final p in items) p.cat})
              Pill(c, on: c == _cat, onTap: () => setState(() => _cat = c)),
          ]),
        Grid2([
          for (final p in items)
            if (_cat == 'All' || p.cat == _cat) ProductCard(p.id, key: ValueKey(p.id)),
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
      top: Bar('Shops', right: [
        Ib('se', 'Search shops by name', onTap: () => context.nav.go('search')),
      ]),
      body: CustomScrollView(primary: false, slivers: [
        PinnedHeaderSliver(
          child: Afloat([
            for (final g in _groups.keys)
              Pill(g, on: g == _show, onTap: () => setState(() => _show = g)),
          ]),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          sliver: SliverList.list(children: [
            for (final s in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ShopCard(s.id, details: [
                  Rate(s.rating, '${s.count}', size: 15),
                  OpenText(s),
                  small(s.area),
                ]),
              ),
          ]),
        ),
        const UnderBar(),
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
        top: Bar(name),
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
                        colors: const [C.panel, C.raised, C.panel],
                      ),
                    ),
                  );
              return Scroll([
                HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 12, 20, 0), [
                  for (final w in const [58.0, 96.0, 104.0, 92.0]) bone(w, 44, 22),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Row(spacing: 8, children: [bone(100, 44, 22), bone(150, 44, 22)]),
                ),
                Grid2([
                  for (var i = 0; i < 6; i++)
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      bone(null, 190, 26),
                      const SizedBox(height: 12),
                      bone(130, 14, 7),
                      const SizedBox(height: 9),
                      bone(72, 18, 9),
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
        top: Bar(name),
        body: Scroll([
          Empty(
            top: 40,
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
