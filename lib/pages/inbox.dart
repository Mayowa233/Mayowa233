import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Thumb;

import '../actions.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../logic/chats.dart';
import '../logic/orders.dart';
import '../logic/samples.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import '../widgets/pic.dart';
import '../widgets/viewer.dart';
import 'orders.dart';
import 'shopping.dart';

class SavedPage extends StatefulWidget {
  const SavedPage({super.key});
  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends PageState<SavedPage> {
  static const _dropped = 'Price dropped';
  String _tab = 'Items', _show = 'All';

  @override
  Widget build(BuildContext context) {
    final items = [for (final id in store.saved.toList().reversed) products[id]!];
    final following = [...store.following];
    String count(String name, int n) => n > 0 ? '$name ($n)' : name;
    return Pg(
      top: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TabBarTitle('Saved'),
        TabStrip(
          [
            ('Items', count('Items', items.length)),
            ('Shops', count('Shops', following.length)),
          ],
          at: _tab,
          onTap: (t) => setState(() => _tab = t),
        ),
      ]),
      body: Scroll(key: ValueKey(_tab), _tab == 'Items' ? _items(items) : _shops(following)),
    );
  }

  List<Widget> _items(List<Product> all) {
    if (all.isEmpty) {
      return [
        Empty(
          top: 26,
          title: 'Nothing saved yet',
          body: Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Tap '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Semantics(
                  label: 'the heart',
                  child: const Ic('heart', size: 19, color: C.violet),
                ),
              ),
              const TextSpan(
                text:
                    ' on anything you like. It waits for you here, and we’ll show you if the price drops.',
              ),
            ]),
            textAlign: TextAlign.center,
            style: ts(16, c: C.mute),
          ),
          buttons: [Btn('Start shopping', onTap: () => nav.tab('home'))],
        ),
        const Popular(['runner', 'pack']),
      ];
    }
    final dropped = all.where((p) => oldPrices.containsKey(p.id)).toList();
    final cats = {for (final p in all) p.cat};
    // The chosen group may have just lost its last item.
    final show = _show == _dropped && dropped.isNotEmpty || cats.contains(_show) ? _show : 'All';
    final list = switch (show) {
      'All' => all,
      _dropped => dropped,
      _ => all.where((p) => p.cat == show).toList(),
    };
    return [
      if (all.length > 3)
        HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 12, 20, 0), [
          for (final g in ['All', if (dropped.isNotEmpty) _dropped, ...cats])
            Pill(g, on: g == show, onTap: () => setState(() => _show = g)),
        ]),
      Grid2(
        pad: const EdgeInsets.fromLTRB(20, 18, 20, 22),
        gap: 26,
        across: 16,
        stretch: true,
        [for (final p in list) SavedCard(p.id, key: ValueKey(p.id))],
      ),
      if (store.user == null)
        AskRow(
          'Saved on this phone',
          'Log in to see them on any phone.',
          'Log in',
          top: 8,
          onTap: () => nav.go('login'),
        ),
    ];
  }

  List<Widget> _shops(List<String> ids) {
    if (ids.isEmpty) {
      return [
        Empty(
          top: 26,
          title: 'No shops yet',
          text: 'Follow a shop to find it quickly and see what’s new there.',
          buttons: [Btn('See shops in Malete', onTap: () => nav.go('shops'))],
        ),
      ];
    }
    return [
      const SizedBox(height: 14),
      for (final id in ids) _followed(id),
      const SizedBox(height: 12),
    ];
  }

  Widget _followed(String id) {
    final s = shops[id]!;
    final fresh = products.values.where((p) => p.shop == id && p.rank <= 5).length;
    return Padding(
      key: ValueKey(id),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: ShopCard(
        id,
        visit: false,
        button: Tap(
          label: 'Stop following ${s.name}',
          onTap: () => nav.unfollow(id),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: C.lilac, borderRadius: BorderRadius.circular(11)),
            child: Center(widthFactor: 1, child: tx('Following', 15, 650, C.violet)),
          ),
        ),
        details: [
          OpenText(s),
          small(fresh > 0 ? '${plural(fresh, 'new item')} this week' : 'Nothing new this week'),
        ],
      ),
    );
  }
}

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, member = store.user != null;
    final chats = store.chats.where((c) => c.messages.isNotEmpty).toList();
    return Pg(
      top: const Bar('Messages'),
      body: Scroll(chats.isEmpty
          ? [
              Empty(
                title: member ? 'No messages yet' : 'Log in to see your messages',
                text: member
                    ? 'Ask a shop about size, colour or price before you buy. Their replies show up here.'
                    : 'Your chats with shops and drivers stay on your account.',
                buttons: member
                    ? [Btn('See shops in Malete', onTap: () => nav.go('shops'))]
                    : [
                        Btn('Log in', onTap: () => nav.go('login')),
                        Btn('Get help', style: BtnStyle.soft, onTap: nav.talkToUs),
                      ],
              ),
            ]
          : [
              for (final c in chats) _ChatRow(c, key: ValueKey(c.id)),
              AskRow(
                'Need help from us?',
                'We reply every day, 8 am to 8 pm.',
                'Get help',
                onTap: nav.talkToUs,
              ),
            ]),
    );
  }
}

/// One line of text that ends in … if it is too long.
Widget _line(String s, double size, int w, Color c) => Text(
      s,
      style: ts(size, w: w, c: c, lh: 1.35),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

class _ChatRow extends StatelessWidget {
  const _ChatRow(this.c, {super.key});
  final Chat c;

  @override
  Widget build(BuildContext context) {
    final store = context.store, last = c.messages.last, unread = c.unread > 0;
    final narrow = MediaQuery.sizeOf(context).width <= 350;
    final thumb = narrow ? null : context.thumbFor(c.about);
    return Tap(
      onTap: () => context.nav.go('chat', [c.id]),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Row(children: [
          ChatFace(c),
          const SizedBox(width: 13),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: _ChatName(c, size: 16.5, w: unread ? 700 : 600)),
                const SizedBox(width: 8),
                tx(
                  store.listTime(last.at),
                  14,
                  unread ? 650 : 400,
                  unread ? C.violet : C.mute,
                  0,
                  1.35,
                ),
              ]),
              Row(children: [
                Expanded(
                  child: _line(
                    store.chatPreview(c),
                    15.5,
                    unread ? 700 : 400,
                    unread ? C.ink : C.soft,
                  ),
                ),
                const SizedBox(width: 8),
                if (unread)
                  Semantics(label: '${c.unread} new', child: CountDot(c.unread, size: 20))
                else if (last.status == Sent.failed)
                  const CountDot('!', size: 20, color: C.red),
              ]),
              _line(store.chatSubject(c), 14, 400, C.mute),
            ]),
          ),
          if (thumb != null) ...[const SizedBox(width: 13), thumb],
        ]),
      ),
    );
  }
}

/// Who the chat is with, and a tick for verified shops.
class _ChatName extends StatelessWidget {
  const _ChatName(this.c, {required this.size, required this.w});
  final Chat c;
  final double size;
  final int w;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
        Flexible(child: _line(c.name, size, w, C.ink)),
        if (c.kind == ChatKind.shop && shops[c.id]!.verified) const Verified(),
      ]);
}

class ChatPage extends StatefulWidget {
  const ChatPage(this.id, {super.key});
  final String id;
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends PageState<ChatPage> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    _focus.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final c = store.chatBy(widget.id);
    if (c != null && c.unread > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? store.readChat(c) : null);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _say(Chat c, {String text = '', String? photo}) {
    store.sendMessage(c, text: text, photo: photo);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _send(Chat c) {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    _text.clear();
    _say(c, text: t);
  }

  void _photo(Chat c) => nav.sheet((_) => SendPhotoSheet(onPick: () {
        nav.close();
        _say(c, photo: 'slip-b3');
        nav.toast('Sample photo sent');
      }));

  @override
  Widget build(BuildContext context) {
    final c = store.chatBy(widget.id);
    if (c == null) return const Pg(top: Bar('Messages'), body: SizedBox());
    final quick = store.quickReplies(c);
    return Pg(
      top: Column(children: [_top(c), ?_about(c)]),
      body: Semantics(
        container: true,
        label: 'Chat with ${c.name}',
        explicitChildNodes: true,
        child: _messages(c),
      ),
      bottom: Container(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
        padding: EdgeInsets.only(bottom: math.max(10, MediaQuery.paddingOf(context).bottom)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_text.text.trim().isEmpty && quick.isNotEmpty)
            HRow(gap: 8, pad: const EdgeInsets.fromLTRB(16, 10, 16, 2), [
              for (final q in quick)
                Pill(q, soft: true, toggles: false, onTap: () => _say(c, text: q)),
            ]),
          _composer(c),
        ]),
      ),
    );
  }

  Widget _top(Chat c) {
    final s = shops[c.id];
    final note = switch (c.kind) {
      ChatKind.rider => 'Bringing your order',
      ChatKind.help => 'Usually replies in a few minutes',
      ChatKind.shop => s!.open ? s.replies : 'Closed, ${uncap(s.hours)}',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
      child: Row(children: [
        const BackBtn(),
        Expanded(
          child: Tap(
            onTap: s == null ? null : () => nav.go('shop', [c.id]),
            child: Row(children: [
              ChatFace(c, size: 42),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _ChatName(c, size: 16.5, w: 650),
                  _line(note, MediaQuery.sizeOf(context).width <= 350 ? 12.5 : 13.5, 400, C.mute),
                ]),
              ),
            ]),
          ),
        ),
        if (c.kind != ChatKind.help)
          Ib('call', 'Call ${c.name}', size: 23, onTap: () => nav.call(c.name)),
        if (c.kind == ChatKind.shop)
          Ib(
            'more',
            'More',
            size: 24,
            width: 3.2,
            onTap: () => nav.sheet((_) => ChatMenuSheet(c)),
          ),
      ]),
    );
  }

  /// What the chat is about, with a way to buy it or follow it.
  Widget? _about(Chat c) {
    final p = products[c.about?.product];
    final o = c.about?.order == null ? null : store.orderBy(c.about!.order!);
    if (p == null && o == null) return null;
    void open() => p != null ? nav.go('product', [p.id]) : nav.go('order', [o!.key]);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 9, 12, 9),
      decoration: const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: C.line))),
      child: Row(children: [
        Expanded(
          child: Tap(
            onTap: open,
            child: Row(children: [
              ?context.thumbFor(c.about),
              const SizedBox(width: 11),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(p?.name ?? store.aboutOrder(o!).$1, 15.5, 600, null, 0, 1.25),
                  small(p != null ? naira(p.price) : store.orderName(o!)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .44),
          child: IntrinsicWidth(
            child: p != null
                ? BuyBtn(p.id)
                : Btn('View order', style: BtnStyle.soft, height: 44, size: 15, onTap: open),
          ),
        ),
      ]),
    );
  }

  Widget _messages(Chat c) {
    final s = shops[c.id], m = c.messages, fresh = m.isEmpty && s != null;
    final last = m.lastOrNull;
    return LayoutBuilder(
      builder: (_, box) => SingleChildScrollView(
        controller: _scroll,
        // Starts at the newest message and stays there when the keyboard opens.
        reverse: true,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(0, box.maxHeight - 24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: fresh ? MainAxisAlignment.spaceBetween : MainAxisAlignment.end,
            children: [
              if (s != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  decoration:
                      BoxDecoration(color: C.panel, borderRadius: BorderRadius.circular(14)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 9, children: [
                    const Ic('shield', size: 20, color: C.violet),
                    Expanded(
                      child: small(
                        'Pay only on the checkout page, so we can help if anything goes wrong.',
                        size: 14,
                      ),
                    ),
                  ]),
                ),
              if (fresh) ...[_intro(c, s), const SizedBox(height: 10)],
              for (final (i, x) in m.indexed) ...[
                if (i == 0 || midnight(m[i - 1].at) != midnight(x.at)) _note(cap(store.dayOf(x.at))),
                if (x.system) _note(x.text) else _bubble(c, i),
              ],
              if (m.isEmpty && c.kind == ChatKind.help)
                const _Bubble(mine: false, end: true, text: 'Hello. What do you need help with?'),
              if (c.typing) _Typing(c.name),
              if (s != null && !s.open && (last?.mine ?? false) && last!.status != Sent.failed)
                _note(
                  '${s.name} is closed now. They’ll see this when they open at${s.hours.replaceFirst('Opens', '')}.',
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _note(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
        child: small(s, size: 13.5, align: TextAlign.center),
      );

  Widget _intro(Chat c, Shop s) => Padding(
        padding: const EdgeInsets.fromLTRB(26, 16, 26, 16),
        child: Column(children: [
          ChatFace(c, size: 84),
          const SizedBox(height: 12),
          heading(s.name, 21, ls: -.5, align: TextAlign.center),
          Rate(s.rating, '${s.count} reviews'),
          tx(
            s.verified
                ? 'We checked the owner’s ID and visited the shop'
                : 'Not verified yet. We still keep your money until 2 days after you get your order.',
            15,
            400,
            C.mute,
            0,
            1.4,
            TextAlign.center,
          ),
        ]),
      );

  Widget _bubble(Chat c, int i) {
    final list = c.messages, m = list[i], next = list.elementAtOrNull(i + 1);
    final end = next == null ||
        next.mine != m.mine ||
        next.system ||
        next.at.difference(m.at) > const Duration(minutes: 5);
    final failed = m.status == Sent.failed;
    return Column(
      key: ObjectKey(m),
      crossAxisAlignment: m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        _Bubble(
          message: m,
          mine: m.mine,
          end: end,
          text: m.text,
          onPhoto: m.photo == null
              ? null
              : () {
                  final all = [for (final x in list) ?x.photo];
                  showPhotos(nav, all, all.indexOf(m.photo!), 'Photos in this chat');
                },
        ),
        if (failed)
          Row(mainAxisSize: MainAxisSize.min, children: [
            tx('Not sent.', 13, 550, C.red),
            Lk('Try again', color: C.red, size: 13, pad: 8, onTap: () => store.retryMessage(c, m)),
          ])
        else if (end || m.auto)
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 3, 5, 9),
            child: small(
              m.status == Sent.waiting
                  ? 'Sending'
                  : clock12(m.at) +
                      (m.auto
                          ? ', sent automatically'
                          : m.mine && m.status != null
                              ? ', sent'
                              : ''),
              size: 13,
            ),
          ),
        if (m.hidesAccount) _warning(),
      ],
    );
  }

  Widget _warning() => Container(
        margin: const EdgeInsets.only(top: 10, bottom: 4),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        decoration: BoxDecoration(color: C.sand, borderRadius: BorderRadius.circular(18)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
          const Ic('shield', size: 25, color: C.amber),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx('Don’t pay outside the app', 16.5, 650),
              tx(
                'If you send money straight to someone’s account, we can’t help you get it back. We’ve hidden the number.',
                15,
                400,
                C.soft,
              ),
              Lk('Report this shop',
                  color: C.amber, onTap: () => nav.later('Report a problem')),
            ]),
          ),
        ]),
      );

  Widget _composer(Chat c) {
    final can = _text.text.trim().isNotEmpty;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(19),
          borderSide: BorderSide(color: color, width: 2),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Ib('cam', 'Send a photo', color: C.mute, onTap: () => _photo(c)),
        const SizedBox(width: 4),
        Expanded(
          child: Semantics(
            label: 'Message ${c.name}',
            child: TextField(
              key: const ValueKey('field-message'),
              controller: _text,
              focusNode: _focus,
              minLines: 1,
              maxLines: 4,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.send,
              textCapitalization: TextCapitalization.sentences,
              // Keeps the keyboard open after sending.
              onEditingComplete: () {},
              onSubmitted: (_) => _send(c),
              style: ts(17, lh: 1.35),
              cursorColor: C.violet,
              decoration: InputDecoration(
                hintText: 'Message',
                hintStyle: ts(17, c: const Color(0xFF6F6C78), lh: 1.35),
                filled: true,
                fillColor: _focus.hasFocus ? C.white : C.field,
                hoverColor: const Color(0x00000000),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                enabledBorder: border(const Color(0x00000000)),
                focusedBorder: border(C.violet),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tap(
          label: 'Send',
          onTap: can ? () => _send(c) : null,
          child: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: can ? C.violet : const Color(0xFFE3E0EC),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
                bottom: Radius.circular(13),
              ),
            ),
            child: Ic('send', size: 22, width: 2, color: can ? C.white : const Color(0xFF7A7786)),
          ),
        ),
      ]),
    );
  }
}

/// One message. A new one springs up from its corner.
class _Bubble extends StatefulWidget {
  const _Bubble({required this.mine, required this.end, required this.text, this.message, this.onPhoto});
  final Message? message;
  final bool mine, end;
  final String text;
  final VoidCallback? onPhoto;
  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> {
  late final bool _springs = widget.message?.fresh ?? false;

  @override
  void initState() {
    super.initState();
    if (_springs) widget.message!.fresh = false;
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.message, mine = widget.mine, failed = m?.status == Sent.failed;
    final color = failed ? const Color(0xFFE9E5F6) : mine ? C.violet : const Color(0xFFF1EFF7);
    final fg = mine && !failed ? C.white : failed ? C.violet : C.ink;
    const big = Radius.circular(19), tail = Radius.circular(5);
    final photo = m?.photo;
    final Widget body = photo != null
        ? Tap(
            label: 'Open photo',
            onTap: widget.onPhoto,
            child: Container(
              width: 212,
              height: 200,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: C.sky, borderRadius: BorderRadius.circular(19)),
              child: Pic(photo, maxW: 174, maxH: 176),
            ),
          )
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.only(
                topLeft: big,
                topRight: big,
                bottomLeft: !mine && widget.end ? tail : big,
                bottomRight: mine && widget.end ? tail : big,
              ),
            ),
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: widget.text),
                if (m?.hidesAccount ?? false)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDEDAEA),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: tx('account number hidden', 15, 400, C.mute),
                    ),
                  ),
              ]),
              style: ts(16.5, c: fg, lh: 1.35),
            ),
          );
    final placed = Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: math.min(560, MediaQuery.sizeOf(context).width - 32) * .8,
        ),
        child: body,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: _springs
          ? PopIn(
              ms: 280,
              from: .7,
              rise: 12,
              curve: const Cubic(.2, 1.2, .4, 1),
              origin: mine ? Alignment.bottomRight : Alignment.bottomLeft,
              child: placed,
            )
          : placed,
    );
  }
}

/// Three dots that hop one after the other.
class _Typing extends StatelessWidget {
  const _Typing(this.name);
  final String name;

  static double _hop(double t) {
    if (t < 0) t += 1;
    if (t < .3) return -5 * Curves.easeInOut.transform(t / .3);
    if (t < .6) return -5 * (1 - Curves.easeInOut.transform((t - .3) / .3));
    return 0;
  }

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        label: '$name is typing',
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(top: 3),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: const BoxDecoration(
              color: Color(0xFFF1EFF7),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(19),
                topRight: Radius.circular(19),
                bottomRight: Radius.circular(19),
                bottomLeft: Radius.circular(5),
              ),
            ),
            child: Loop(
              ms: 1100,
              builder: (_, t) => Row(mainAxisSize: MainAxisSize.min, spacing: 5, children: [
                for (var i = 0; i < 3; i++)
                  Transform.translate(
                    offset: Offset(0, _hop(t - i * .15 / 1.1)),
                    child: const SizedBox.square(
                      dimension: 8,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: Color(0xFF9C95B5), shape: BoxShape.circle),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      );
}

class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, all = store.notes;
    final today = all.where((n) => store.dayOf(n.at) == 'today').toList();
    final earlier = all.where((n) => !today.contains(n)).toList();
    return Pg(
      top: Bar('Notifications', right: [
        Ib(
          'gear',
          'Choose what we tell you about',
          size: 24,
          onTap: () => nav.sheet((_) => const NotifySheet()),
        ),
      ]),
      body: Scroll([
        if (store.push == null) const _AskPush(),
        if (all.isEmpty)
          const Empty(
            top: 34,
            title: 'Nothing new',
            text:
                'Order updates, replies from shops and price drops on things you saved will show up here.',
          ),
        if (today.isNotEmpty) ...[
          Hd(
            'Today',
            top: 14,
            link: 'Mark all as read',
            onTap: store.unreadNotes == 0
                ? null
                : () {
                    store.readAllNotes();
                    nav.toast('All marked as read');
                  },
          ),
          for (final (i, n) in today.indexed) _NoteRow(n, first: i == 0),
        ],
        if (earlier.isNotEmpty) ...[
          const Hd('Earlier'),
          for (final (i, n) in earlier.indexed) _NoteRow(n, first: i == 0),
        ],
        const SizedBox(height: 24),
      ]),
    );
  }
}

class _AskPush extends StatelessWidget {
  const _AskPush();

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav;
    void answer(bool on) {
      store.push = on;
      store.changed();
      if (on) nav.toast('Notifications are on');
    }

    return Box(
      line: false,
      color: C.lilac,
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 6),
      pad: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              heading('Know when your order is close', 19, ls: -.4, lh: 1.2),
              const SizedBox(height: 4),
              tx(
                'We’ll tell you when the driver sets off and when a shop replies.',
                15.5,
                400,
                C.soft,
              ),
            ]),
          ),
          const SizedBox(width: 14),
          const Padding(
            padding: EdgeInsets.only(top: 4, right: 6),
            child: Ic('bell', size: 30, color: C.violet),
          ),
        ]),
        const SizedBox(height: 14),
        Two([
          Btn('Turn on', onTap: () => answer(true)),
          Btn('Not now', style: BtnStyle.white, onTap: () => answer(false)),
        ]),
      ]),
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow(this.n, {required this.first});
  final Note n;
  final bool first;

  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => context.nav.openNote(n),
        child: ColoredBox(
          color: n.unread ? const Color(0xFFF8F6FC) : C.white,
          child: Stack(children: [
            if (!first)
              Positioned(
                left: MediaQuery.sizeOf(context).width <= 350 ? 20 : 92,
                right: 20,
                top: 0,
                height: 1,
                child: const ColoredBox(color: C.line),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              child: Row(spacing: 14, children: [
                Stack(clipBehavior: Clip.none, children: [
                  context.thumbFor(n.about, w: 58, h: 64) ?? const SizedBox(width: 58, height: 64),
                  Positioned(
                    right: -6,
                    bottom: -5,
                    child: Container(
                      width: 27,
                      height: 27,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: C.violet,
                        shape: BoxShape.circle,
                        border: Border.all(color: C.white, width: 2),
                      ),
                      child: Ic(n.icon, size: 15, width: 2.2, color: C.white),
                    ),
                  ),
                ]),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    tx(n.title, 16.5, n.unread ? 700 : 550, null, 0, 1.35),
                    tx(n.text(), 15, 400, C.soft, 0, 1.35),
                    small(cap(context.store.when(n.at)), size: 14),
                  ]),
                ),
                if (n.unread)
                  Semantics(
                    label: 'New',
                    child: const SizedBox.square(
                      dimension: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: C.violet, shape: BoxShape.circle),
                      ),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      );
}
