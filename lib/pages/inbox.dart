import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Thumb;

import '../actions.dart';
import '../data/catalog.dart';
import '../data/menu.dart';
import '../data/models.dart';
import '../data/times.dart';
import '../logic/chats.dart';
import '../logic/orders.dart';
import '../logic/phone.dart';
import '../logic/server.dart';
import '../logic/store.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/fetching.dart';
import '../widgets/board.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import 'desk.dart' show Counters;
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
    final items = [for (final id in store.savedItems) products[id]!];
    final following = store.followed;
    String count(String name, int n) => n > 0 ? '$name ($n)' : name;
    return Pg(
      top: const TabBarTitle('Saved'),
      body: CustomScrollView(key: ValueKey(_tab), primary: false, slivers: [
        PinnedHeaderSliver(
          child: TabStrip(
            [
              ('Items', count('Items', items.length)),
              ('Shops', count('Shops', following.length)),
            ],
            at: _tab,
            onTap: (t) => setState(() => _tab = t),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _tab == 'Items' ? _items(items) : _shops(following),
          ),
        ),
        const UnderBar(),
      ]),
    );
  }

  List<Widget> _items(List<Product> all) {
    if (all.isEmpty) {
      return [
        Empty(
          top: 26,
          title: 'Nothing saved yet',
          body: Says(
            TextSpan(children: [
              const TextSpan(text: 'Tap '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Semantics(
                  label: 'the heart',
                  child: const Ic('heart', size: 19, color: C.link),
                ),
              ),
              const TextSpan(
                text:
                    ' on anything you like to keep it here.',
              ),
            ]),
            textAlign: TextAlign.center,
            style: ts(16, c: C.mute),
          ),
          buttons: [Btn('Start shopping', onTap: () => nav.tab('home'))],
        ),
        const MoreToSee(2),
      ];
    }
    final dropped = all.where((p) => p.was > p.price).toList();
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
        HRow(gap: 8, pad: const EdgeInsets.fromLTRB(20, 2, 20, 0), [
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
    ];
  }

  List<Widget> _shops(List<String> ids) {
    if (ids.isEmpty) {
      return [
        Empty(
          top: 26,
          title: 'No shops yet',
          text: 'Follow a shop to find it quickly and see what’s new there.',
          buttons: [Btn('See shops in Malete', onTap: () => nav.tab('shops'))],
        ),
      ];
    }
    return [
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
        button: Pill(
          'Following',
          label: 'Stop following ${s.name}',
          toggles: false,
          onTap: () => nav.unfollow(id),
        ),
        details: [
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
    final store = context.store, nav = context.nav, selling = store.side == Side.shop;
    final chats = store.chats.where((c) => store.wordsIn(c).isNotEmpty).toList();
    final inside = store.who != null;
    if (selling ? store.desk == null : store.unheard) return Fetching('Messages', tab: selling);
    return Pg(
      top: selling ? const Column(children: [TabBarTitle('Messages'), Counters(always: false)]) : const Bar('Messages'),
      body: Scroll(fresh: true, [
        if (chats.isEmpty)
          Empty(
            title: inside ? 'No messages yet' : 'Log in to see your messages',
            text: selling
                ? 'When a buyer writes to you, it shows here.'
                : inside
                    ? 'Ask a shop about size, colour or price.'
                    : null,
            buttons: [
              if (!inside)
                Btn('Log in', onTap: () => nav.go('login'))
              else if (!selling)
                Btn('See shops in Malete', onTap: () => nav.tab('shops')),
            ],
          ),
        for (final c in chats) _ChatRow(c, key: ValueKey(c.id)),
        const SizedBox(height: 20),
      ]),
    );
  }
}

/// Whether what the chat is about is food.
bool _isFood(Store store, Chat c) => store.side == Side.shop
    ? store.desks[Side.food]?.chats.any((x) => x.id == c.id) ?? false
    : store.chatOrder(c)?.food ?? dishes.containsKey(c.item);

/// The picture of what a chat is about.
String? _photoOf(Store store, Chat c) {
  final o = c.order == null ? null : store.chatOrder(c);
  if (o != null) return o.lines.firstOrNull?.photo;
  return store.side == Side.shop
      ? store.itemOf(c)?.words('photos').firstOrNull
      : products[c.item]?.photos.first ?? dishes[c.item]?.picture;
}

/// A shop's own picture, or the first letter of the name.
class ChatFace extends StatelessWidget {
  const ChatFace(this.c, {super.key, this.size = 52});
  final Chat c;
  final double size;

  @override
  Widget build(BuildContext context) => Face(
    context.store.side == Side.shop ? '' : shops[c.shop]?.photo ?? kitchens[c.shop]?.photo ?? '',
    c.name,
    size: size,
  );
}

/// One line of text that ends in … if it is too long.
Widget _line(String s, double size, int w, Color c) => tx(s, size, w, c, 0, 1.35, null, 1);

class _ChatRow extends StatelessWidget {
  const _ChatRow(this.c, {super.key});
  final Chat c;

  @override
  Widget build(BuildContext context) {
    final store = context.store, last = store.wordsIn(c).last, unread = c.unread > 0;
    final narrow = MediaQuery.sizeOf(context).width <= 350;
    final photo = narrow ? null : _photoOf(store, c);
    return Tap(
      onTap: () => context.nav.go('chat', [c.id]),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.skin.line))),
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
                  unread ? C.link : C.mute,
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
                else if (last.failed)
                  const CountDot('!', size: 20, color: C.danger),
              ]),
              _line(store.chatSubject(c), 14, 400, C.mute),
            ]),
          ),
          if (photo != null) ...[const SizedBox(width: 13), Thumb(photo, w: 46, h: 50, round: _isFood(store, c))],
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
        if (context.store.side != Side.shop && (shops[c.shop]?.verified ?? false)) const Verified(),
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

  /// The last thing they sent had an account number in it.
  bool _hid = false;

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

  Future<void> _say(Chat c, String text, {Message? again}) async {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    var hid = false;
    if (await nav.attempt(() async => hid = await store.sendMessage(c, text, again: again)) && mounted) {
      setState(() => _hid = hid);
      await store.pull();
    }
  }

  void _send(Chat c) {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    _text.clear();
    _say(c, t);
  }

  @override
  Widget build(BuildContext context) {
    final c = store.chatBy(widget.id);
    if (c == null) return const Fetching('Messages');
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
        decoration: BoxDecoration(
          color: context.skin.bar,
          border: Border(top: BorderSide(color: context.skin.line, width: 2)),
        ),
        padding: EdgeInsets.only(bottom: floorGap(MediaQuery.paddingOf(context).bottom)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_text.text.trim().isEmpty && quick.isNotEmpty)
              HRow(gap: 8, pad: const EdgeInsets.fromLTRB(16, 10, 16, 0), [
                for (final q in quick) Pill(q, toggles: false, onTap: () => _say(c, q)),
              ]),
            Composer(to: c.name, text: _text, focus: _focus, onSend: () => _send(c)),
          ],
        ),
      ),
    );
  }

  bool get _selling => store.side == Side.shop;

  Widget _top(Chat c) {
    final s = _selling ? null : shops[c.shop], k = _selling ? null : kitchens[c.shop];
    final note = s != null ? s.hours : k != null ? k.time : store.chatSubject(c);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Row(spacing: 9, children: [
        const BackBtn(),
        Expanded(
          child: Tap(
            onTap: s != null
                ? () => nav.go('shop', [c.shop])
                : k != null
                    ? () => nav.go('kitchen', [c.shop])
                    : null,
            child: Row(children: [
              ChatFace(c, size: 44),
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
        if (!_selling) Ib('more', 'More', size: 24, width: 3.2, onTap: () => nav.sheet((_) => ChatMenuSheet(c))),
      ]),
    );
  }

  /// What the chat is about, with a way to buy it or follow it.
  Widget? _about(Chat c) {
    final o = store.chatOrder(c), p = _selling || o != null ? null : products[c.item], photo = _photoOf(store, c);
    if (o == null && p == null) return null;
    void open() => p != null
        ? nav.go('product', [p.id])
        : _selling
            ? nav.go('sale', [o!.id])
            : nav.go('order', [o!.id]);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 9, 12, 9),
      decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: context.skin.line))),
      child: Row(children: [
        Expanded(
          child: Tap(
            onTap: open,
            child: Row(children: [
              if (photo != null) Thumb(photo, w: 46, h: 50, round: _isFood(store, c)),
              const SizedBox(width: 11),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(p?.name ?? store.orderName(o!), 15.5, 600, null, 0, 1.25),
                  small(p != null ? naira(p.price) : 'Order ${o!.id}'),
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
                : Btn('See order', style: BtnStyle.soft, height: 44, size: 15, onTap: open),
          ),
        ),
      ]),
    );
  }

  Widget _messages(Chat c) {
    final s = _selling ? null : shops[c.shop], m = store.wordsIn(c), fresh = m.isEmpty && s != null;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        controller: _scroll,
        // Starts at the newest message and stays there when the keyboard opens.
        reverse: true,
        padding: EdgeInsets.fromLTRB(16, 14, 16, 10 + MediaQuery.paddingOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(0, box.maxHeight - 24 - MediaQuery.paddingOf(context).bottom),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: fresh ? MainAxisAlignment.spaceBetween : MainAxisAlignment.end,
            children: [
              if (!_selling)
                Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  decoration:
                      BoxDecoration(color: context.skin.panel, borderRadius: BorderRadius.circular(22)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 9, children: [
                    const Ic('shield', size: 20, color: C.soft),
                    Expanded(
                      child: small(
                        'Never pay a shop yourself. We can’t get that money back for you.',
                        size: 14,
                      ),
                    ),
                  ]),
                ),
              if (fresh) ...[_intro(c, s), const SizedBox(height: 10)],
              for (final (i, x) in m.indexed) ...[
                if (i == 0 || midnight(m[i - 1].at) != midnight(x.at)) _note(cap(store.dayOf(x.at))),
                _bubble(c, m, i),
              ],
              if (_hid) _warning(),
              if (s != null && !s.open && (m.lastOrNull?.mine ?? false))
                _note(closedText(s.name, s.opensAt)),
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
          Rated(s.rating, s.count, word: 'review'),
          tx(s.verified ? 'Verified shop in ${s.area}' : s.area, 15, 400, C.mute, 0, 1.4, TextAlign.center),
        ]),
      );

  Widget _bubble(Chat c, List<Message> list, int i) {
    final m = list[i], next = list.elementAtOrNull(i + 1);
    final end = next == null ||
        next.mine != m.mine ||
        next.at.difference(m.at) > const Duration(minutes: 5);
    return Column(
      key: ObjectKey(m),
      crossAxisAlignment: m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Bubble(m, end: end),
        if (m.failed)
          Row(mainAxisSize: MainAxisSize.min, children: [
            tx('Not sent.', 13, 550, C.red),
            Lk('Try again', color: C.red, size: 13, pad: 8, onTap: () => _say(c, m.text, again: m)),
          ])
        else if (end || m.auto)
          Padding(
            padding: const EdgeInsets.fromLTRB(5, 3, 5, 9),
            child: small(
              m.sending ? 'Sending' : clock12(m.at),
              size: 13,
            ),
          ),
      ],
    );
  }

  Widget _warning() => Container(
        margin: const EdgeInsets.only(top: 10, bottom: 4),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        decoration: BoxDecoration(color: context.skin.warn, borderRadius: BorderRadius.circular(24)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
          const Ic('shield', size: 25, color: C.amber),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              tx('We hid the account number', 16.5, 650),
              tx(
                _selling
                    ? 'Buyers pay in the app. Money sent outside it isn’t covered.'
                    : 'If you pay a shop yourself, we can’t get that money back for you.',
                15,
                400,
                C.soft,
              ),
            ]),
          ),
        ]),
      );
}

/// The box for writing a message, with its send button.
class Composer extends StatelessWidget {
  const Composer({super.key, required this.to, required this.text, required this.focus, required this.onSend, this.busy = false});
  final String to;
  final TextEditingController text;
  final FocusNode focus;
  final VoidCallback onSend;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final can = text.text.trim().isNotEmpty && !busy;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Board(
        r: 20,
        color: context.skin.field,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                label: 'Message $to',
                child: TextField(
                  key: const ValueKey('field-message'),
                  controller: text,
                  focusNode: focus,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1000,
                  buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.send,
                  textCapitalization: TextCapitalization.sentences,
                  // Keeps the keyboard open after sending.
                  onEditingComplete: () {},
                  onSubmitted: (_) => can ? onSend() : null,
                  style: ts(17, c: context.skin.tint(C.ink), lh: 1.35),
                  cursorColor: context.skin.link,
                  decoration: InputDecoration(
                    hintText: 'Message',
                    hintStyle: ts(17, c: context.skin.tint(C.mute), lh: 1.35),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.fromLTRB(6, 13, 10, 13),
                  ),
                ),
              ),
            ),
            Tap(
              label: 'Send',
              onTap: can ? onSend : null,
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: can ? context.skin.main : context.skin.wash,
                  borderRadius: rounded(14),
                ),
                child: busy ? const Spinner() : Ic('send', size: 24, color: can ? context.skin.on : C.soft),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// One message. One that was just sent springs up from its corner.
class Bubble extends StatefulWidget {
  const Bubble(this.message, {super.key, required this.end});
  final Message message;
  final bool end;
  @override
  State<Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<Bubble> {
  late final bool _springs = widget.message.sending;

  @override
  Widget build(BuildContext context) {
    final m = widget.message, mine = m.mine;
    final color = m.failed ? context.skin.chosen : mine ? context.skin.main : context.skin.field;
    final fg = mine && !m.failed ? context.skin.on : m.failed ? C.link : C.ink;
    const big = Radius.circular(22), tail = Radius.circular(5);
    final placed = Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: math.min(560, MediaQuery.sizeOf(context).width - 32) * .8,
        ),
        child: Container(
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
          child: tx(m.text, 16.5, 400, fg, 0, 1.35),
        ),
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

/// What an alert is about, as a small picture.
const _bellIcons = {
  'market': 'bag', 'food': 'pot', 'pickup': 'truck', 'door': 'door', 'hurry': 'clock', 'problem': 'ask', //
  'message': 'msg', 'order': 'truck', 'money': 'cash', 'points': 'star',
};

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends PageState<NotesPage> {
  /// The ones that were new when the page was opened stay marked while it's open.
  Set<int>? _fresh;
  bool _allowed = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_fresh != null) return;
    _fresh = {for (final b in store.bells) if (!b.seen) b.id};
    Phone.alerts().then((a) => mounted ? setState(() => _allowed = a.allowed) : null);
    if (_fresh!.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => store.readBells().ignore());
  }

  Future<void> _allow() async {
    final on = await Phone.askAlerts();
    if (mounted) setState(() => _allowed = on);
  }

  @override
  Widget build(BuildContext context) {
    final all = store.bells;
    final today = all.where((n) => store.dayOf(n.at) == 'today').toList();
    final earlier = all.where((n) => !today.contains(n)).toList();
    return Pg(
      top: Bar('Notifications', right: [
        Ib('gear', 'Settings for notifications', size: 24, onTap: () => nav.go('alerts')),
      ]),
      body: Scroll(fresh: true, [
        if (!_allowed)
          AskRow('Notifications are off', 'Turn them on to hear about your orders.', 'Turn on', top: 8, onTap: _allow),
        if (all.isEmpty)
          Empty(
            top: 34,
            title: 'Nothing new',
            text: store.who == null ? 'Log in to see news about your orders.' : 'News about your orders shows here.',
            buttons: [if (store.who == null) Btn('Log in', onTap: () => nav.go('login'))],
          ),
        if (today.isNotEmpty) const Hd('Today', top: 14),
        for (final n in today) _BellRow(n, fresh: _fresh!.contains(n.id)),
        if (earlier.isNotEmpty) Hd('Earlier', top: today.isEmpty ? 14 : 24),
        for (final n in earlier) _BellRow(n, fresh: _fresh!.contains(n.id)),
        const SizedBox(height: 24),
      ]),
    );
  }
}

class _BellRow extends StatelessWidget {
  const _BellRow(this.n, {required this.fresh});
  final Bell n;
  final bool fresh;

  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => context.nav.openUrl(n.url),
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          padding: const EdgeInsets.fromLTRB(12, 14, 14, 14),
          decoration: BoxDecoration(
            color: fresh ? context.skin.panel : context.skin.page,
            borderRadius: rounded(20),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fresh ? context.skin.main : context.skin.chosen,
                shape: BoxShape.circle,
              ),
              child: Ic(_bellIcons[n.kind] ?? 'bell', size: 23, color: fresh ? context.skin.on : C.link),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tx(n.title, 16.5, fresh ? 700 : 550, null, 0, 1.35),
                if (n.text.isNotEmpty) tx(n.text, 15, 400, C.soft, 0, 1.35),
                small(cap(context.store.when(n.at)), size: 14),
              ]),
            ),
          ]),
        ),
      );
}
