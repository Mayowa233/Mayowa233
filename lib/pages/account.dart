import 'package:material_ui/material_ui.dart' hide Thumb;

import '../actions.dart';
import '../data/help.dart';
import '../data/models.dart';
import '../data/terms.dart' show Section;
import '../logic/account.dart';
import '../logic/api.dart';
import '../logic/chats.dart';
import '../logic/orders.dart';
import '../logic/search.dart';
import '../logic/server.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../tour.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/fetching.dart';
import '../widgets/fields.dart';
import '../widgets/board.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import 'orders.dart' show linePic;
import 'shopping.dart' show SearchBox;

/// The order most worth showing: on its way first, then the furthest along.
Order? _nearest(List<Order> open) {
  int rank(Order o) => o.stage + (o.stage == 2 && o.delivery ? 10 : 0);
  Order? best;
  for (final o in open) {
    if (best == null || rank(o) > rank(best)) best = o;
  }
  return best;
}

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) => context.store.who == null ? const _Guest() : const _Member();
}

/// Icon, bold line and explanation. Used to say what an account is good for.
class _Why extends StatelessWidget {
  const _Why(this.rows, {this.gap = 13});
  final List<(String, String, String)> rows;
  final double gap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: formPad,
        child: Column(spacing: gap, children: [
          for (final (icon, title, text) in rows)
            Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 14, children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Ic(icon, size: 25, color: C.link),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  tx(title, 16.5, 650, null, 0, 1.35),
                  tx(text, 15.5, 400, C.mute, 0, 1.35),
                ]),
              ),
            ]),
        ]),
      );
}

class _Guest extends StatelessWidget {
  const _Guest();

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    return Pg(
      top: const TabBarTitle('Account'),
      body: Scroll([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
          child: ClipRRect(
            borderRadius: rounded(24),
            child: const Street(plate: 'You', items: ['backpack', 'headphones']),
          ),
        ),
        const _Why([
          ('truck', 'Follow your orders', 'See where they are, from the shop to your door'),
          ('msg', 'Chat with shops', 'Ask about size, colour or price'),
          ('cash', 'Your wallet', 'Money from cancelled orders comes back here'),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Spot(
            'join',
            child: Two([
              Btn('Create account', onTap: () => nav.go('signup')),
              Btn('Log in', style: BtnStyle.soft, onTap: () => nav.go('login')),
            ]),
          ),
        ),
        Group([
          RowLink('Settings', icon: 'gear', onTap: () => nav.go('settings')),
          RowLink('Help', icon: 'ask', onTap: () => nav.go('help')),
        ]),
        const Working(),
      ]),
    );
  }
}

class _Member extends StatelessWidget {
  const _Member();

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store, u = store.who!;
    final open = store.ordersOf(food: false).where((o) => o.open).toList(), o = _nearest(open);
    final saved = store.savedItems.length;
    return Pg(
      top: const TabBarTitle('Account'),
      body: Scroll([
        MyStreet(
          name: u.name,
          text: Align(
            alignment: Alignment.topLeft,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                header: true,
                child: Text(
                  u.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(
                    MediaQuery.sizeOf(context).width <= 350 ? 23 : 26,
                    w: 700,
                    ls: -.8,
                    lh: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              FittedBox(fit: BoxFit.scaleDown, child: tx(u.email, 16, 400, C.soft)),
              const SizedBox(height: 9),
              Tap(
                onTap: () => nav.go('edit'),
                child: Board(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: tx('Edit profile', 15.5, 620),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),

        if (o != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Tap(
              onTap: () => nav.go('order', [o.id]),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 18, 14),
                decoration: BoxDecoration(
                  color: context.skin.chosen,
                  borderRadius: rounded(20),
                ),
                child: Row(spacing: 14, children: [
                  Thumb(o.lines.first.photo, w: 56, h: 62, round: o.food),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      tx(store.aboutOrder(o).$1, 17, 700, null, -.3, 1.25),
                      small(store.orderName(o)),
                    ]),
                  ),
                  const Ic('right', size: 20, color: C.mute),
                ]),
              ),
            ),
          )
        else
          const SizedBox(height: 18),
        Group([
          Spot(
            'orders',
            child: RowLink(
              'My orders',
              icon: 'bag',
              sub: open.isEmpty ? null : '${open.length} still to come',
              onTap: () => nav.go('orders'),
            ),
          ),
          Spot(
            'wallet',
            child: RowLink('Wallet', icon: 'cash', sub: naira(store.mine?.wallet ?? 0), onTap: () => nav.go('wallet')),
          ),
          RowLink(
            'Messages',
            icon: 'msg',
            count: store.unreadMessages,
            onTap: () => nav.go('messages'),
          ),
          RowLink(
            'Saved',
            icon: 'heart',
            sub: saved == 0 ? null : plural(saved, 'item'),
            onTap: () => nav.tab('saved'),
          ),
          RowLink(
            'My addresses',
            icon: 'pin',
            sub: store.mainAddress?.address ?? 'Add one for quicker checkout',
            onTap: () => nav.go('addresses'),
          ),
        ]),
        Group([
          RowLink('Settings', icon: 'gear', onTap: () => nav.go('settings')),
          RowLink('Help', icon: 'ask', count: store.unreadHelp, onTap: () => nav.go('help')),
          RowLink('Log out', icon: 'out', arrow: false, onTap: nav.logOut),
        ]),
        const Working(),
      ]),
    );
  }
}

/// The ways in for sellers and bikers.
class Working extends StatelessWidget {
  const Working({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, w = context.store.who;
    return Group([
      RowLink(w?.shop ?? false ? 'My shop' : 'Sell on Malete', icon: 'shop', onTap: () => nav.work(Side.shop)),
      RowLink(w?.biker == null ? 'Deliver as a biker' : 'My deliveries', icon: 'bike', onTap: () => nav.work(Side.ride)),
    ]);
  }
}

/// The bar at the bottom of a form. The button is grey until something changes.
Widget _saveBar(String text, VoidCallback? onTap, {bool busy = false}) =>
    Foot([Expanded(child: Btn(text, busy: busy, onTap: onTap))]);

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends PageState<EditProfilePage> with Fields {
  @override
  List<String> get fieldOrder => const ['name', 'phone'];

  bool get _changed {
    final u = store.who;
    return u != null &&
        (text('name', u.name).text.trim() != u.name ||
            text('phone', phoneText(u.phone)).text.trim() != phoneText(u.phone));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.entry
      ..dirty = (() => _changed)
      ..save = submit;
  }

  @override
  Future<void> submit() async {
    if (!_changed) return;
    final name = value('name'), phone = value('phone');
    if (!check({
      'name': name.length > 1 ? null : 'Enter your full name',
      'phone': phoneOk(phone) ? null : phoneMessage,
    })) {
      return;
    }
    final here = nav.staying();
    if (!await attempt(() => store.editMe(name, phone))) return;
    if (here()) nav.back(drop: true);
    nav.toast('Saved');
  }

  @override
  Widget build(BuildContext context) {
    final u = store.who;
    if (u == null) return const SizedBox();
    final typed = text('name', u.name).text.trim();
    return Pg(
      top: const Bar('Edit profile'),
      body: Scroll([
        ExcludeSemantics(child: MyStreet(name: typed, centred: true)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          child: AutofillGroup(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              field('name', 'Full name', kind: FieldKind.name, start: u.name),
              field('phone', 'Phone number', kind: FieldKind.phone, start: phoneText(u.phone)),
              tx('Email', 15.5, 600),
              const SizedBox(height: 6),
              Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(color: context.skin.field, borderRadius: rounded(16)),
                child: Row(children: [
                  Expanded(child: tx(u.email, 17, 400, C.soft)),
                  const Ic('lock', size: 18, color: C.mute),
                ]),
              ),
            ]),
          ),
        ),
      ]),
      bottom: _saveBar('Save changes', _changed ? submit : null, busy: busy),
    );
  }
}

/// A small picture on a tile.
class _DoorIcon extends StatelessWidget {
  const _DoorIcon(this.icon);
  final String icon;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 46,
        child: Board(child: Center(child: Ic(icon, size: 23))),
      );
}

String _placeIcon(String label) =>
    const {'Hostel': 'home', 'Home': 'home', 'Shop': 'shop', 'Work': 'work'}[label] ?? 'pin';

class AddressesPage extends StatelessWidget {
  const AddressesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final list = context.store.addresses, nav = context.nav;
    return Pg(
      top: const Bar('My addresses'),
      body: Scroll(list.isEmpty
          ? const [
              Empty(
                title: 'No addresses yet',
                text: 'Add one for a quicker checkout.',
              ),
            ]
          : [
              const SizedBox(height: 4),
              for (final a in list) _AddressCard(a, key: ValueKey(a.id)),
              const SizedBox(height: 12),
            ]),
      bottom: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.paddingOf(context).bottom + 4),
        child: Btn('Add an address', onTap: () => nav.go('addr')),
      ),
    );
  }
}

class _AddressCard extends StatefulWidget {
  const _AddressCard(this.a, {super.key});
  final Address a;
  @override
  State<_AddressCard> createState() => _AddressCardState();
}

class _AddressCardState extends State<_AddressCard> {
  late final bool _isNew = widget.a.fresh;

  @override
  void initState() {
    super.initState();
    if (_isNew) widget.a.fresh = false;
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.a, store = context.store, nav = context.nav;
    final card = Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      decoration: BoxDecoration(color: context.skin.panel, borderRadius: rounded(20)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _DoorIcon(_placeIcon(a.label)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            heading(a.label, 17.5, ls: -.2, lh: 1.4),
            tx(a.address, 15.5),
            if (a.landmark.isNotEmpty) tx(a.landmark, 15.5, 400, C.mute),
            if (a.who.isNotEmpty) tx('For ${a.who}, ${a.phone}', 15.5, 400, C.mute),
            const SizedBox(height: 5),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              if (a.main)
                Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                  const Ic('chk', size: 17, width: 3, color: C.green),
                  tx('Used first', 15, 650, C.green),
                ])
              else
                Lk('Use first', label: 'Use ${a.label} first', onTap: () {
                  store.setMain(a);
                  nav.toast('${a.label} will be used first');
                }),
              Lk('Edit', pad: 6, label: 'Edit ${a.label}', onTap: () => nav.go('addr', ['${a.id}'])),
            ]),
          ]),
        ),
      ]),
    );
    return _isNew
        ? PopIn(ms: 420, from: .97, rise: 22, curve: const Cubic(.2, .8, .3, 1), child: card)
        : card;
  }
}

/// Adding an address, or changing the one with this id.
class AddressPage extends StatefulWidget {
  const AddressPage({super.key, this.id});
  final String? id;
  @override
  State<AddressPage> createState() => _AddressPageState();
}

class _AddressPageState extends PageState<AddressPage> with Fields {
  static const _known = ['Hostel', 'Home', 'Work'];
  Address? _a;
  bool _ready = false, _forOther = false, _main = false, _noLabel = false;
  String _label = '';
  late List<Object> _before;

  @override
  List<String> get fieldOrder => [
        if (_label == 'Other') 'lab',
        'addr',
        'mark',
        if (_forOther) ...['who', 'phone'],
      ];

  List<Object> get _state => [
        _label, _forOther, _main, value('lab'), value('addr'), value('mark'), //
        if (_forOther) ...[value('who'), value('phone')],
      ];
  bool get _changed {
    final s = _state;
    return s.length != _before.length || [for (final (i, x) in s.indexed) x != _before[i]].contains(true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final list = store.addresses;
    final a = _a = list.where((x) => '${x.id}' == widget.id).firstOrNull;
    final known = _known.contains(a?.label);
    _label = a != null ? (known ? a.label : 'Other') : list.isEmpty ? 'Hostel' : '';
    _forOther = a?.who.isNotEmpty ?? false;
    _main = a?.main ?? list.isEmpty;
    text('lab', a != null && !known ? a.label : '');
    text('addr', a?.address ?? '');
    text('mark', a?.landmark ?? '');
    text('who', a?.who ?? '');
    text('phone', a?.phone ?? '');
    _before = _state;
    context.entry
      ..dirty = (() => _changed)
      ..save = submit;
  }

  @override
  void submit() {
    if (_a != null && !_changed) return;
    setState(() => _noLabel = _label.isEmpty);
    final ok = check({
      if (_label == 'Other') 'lab': value('lab').length > 1 ? null : 'Give this place a name',
      'addr': value('addr').length > 3 ? null : 'Say where the biker should bring it',
      if (_forOther) ...{
        'who': value('who').length > 1 ? null : 'Enter their full name',
        'phone': phoneOk(value('phone')) ? null : phoneMessage,
      },
    });
    if (!ok || _noLabel) return;
    final list = store.addresses, isNew = _a == null;
    final a = _a ??
        (Address(id: store.now().millisecondsSinceEpoch, label: '', address: '')..fresh = true);
    a
      ..label = _label == 'Other' ? value('lab') : _label
      ..address = value('addr')
      ..landmark = value('mark')
      ..who = _forOther ? value('who') : ''
      ..phone = _forOther ? phoneText(value('phone')) : '';
    if (isNew) list.add(a);
    if (_main || list.length == 1) {
      for (final x in list) {
        x.main = x == a;
      }
    }
    store.syncAddresses();
    // Added on the way to paying, so use it for this order.
    if (store.form.addressId == a.id || const {'details', 'basket', 'fhome'}.contains(nav.under?.name)) store.useAddress(a);
    nav.back(drop: true);
    nav.toast(isNew ? 'Address added' : 'Address saved');
  }

  void _delete() {
    final undo = store.deleteAddress(_a!);
    nav.back(drop: true);
    nav.toast('${_a!.label} deleted', action: 'Undo', onAction: undo);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SizedBox();
    final a = _a, alone = store.addresses.isEmpty;
    return Pg(
      top: Bar(a == null ? 'Add an address' : 'Edit address'),
      body: Scroll([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            tx('What is this place?', 15.5, 600),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final l in [..._known, 'Other'])
                Pill(l, on: _label == l, onTap: () {
                  setState(() {
                    _label = l;
                    _noLabel = false;
                  });
                  if (l == 'Other') after(30, () => focusField('lab'));
                }),
            ]),
            if (_noLabel)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Semantics(
                  liveRegion: true,
                  child: tx('Choose one, so you can tell your addresses apart', 14.5, 550, C.red),
                ),
              ),
            const SizedBox(height: 16),
            if (_label == 'Other')
              field('lab', 'Name for this place', kind: FieldKind.name, max: 18),
            field('addr', 'Hostel or house address', kind: FieldKind.address),
            field(
              'mark',
              'Nearest landmark',
              tag: 'optional',
              placeholder: 'Such as a shop, gate or mosque',
            ),
            Divider(height: 1, color: context.skin.line),
            Toggle(
              'Someone else will receive it',
              'The biker calls them, not you',
              on: _forOther,
              onTap: () {
                setState(() => _forOther = !_forOther);
                if (_forOther) after(30, () => focusField('who'));
              },
            ),
            if (_forOther) ...[
              const SizedBox(height: 8),
              field('who', 'Their full name', kind: FieldKind.name),
              field(
                'phone',
                'Their phone number',
                kind: FieldKind.phone,
              ),
            ],
            if (!alone && !(a?.main ?? false)) ...[
              Divider(height: 1, color: context.skin.line),
              Toggle(
                'Use this address first',
                'We’ll fill it in at checkout',
                on: _main,
                onTap: () => setState(() => _main = !_main),
              ),
            ],
          ]),
        ),
        if (a != null)
          RowLink('Delete this address', icon: 'bin', color: C.red, arrow: false, onTap: _delete),
        const SizedBox(height: 10),
      ]),
      bottom: _saveBar(
        a == null ? 'Save address' : 'Save changes',
        a == null || _changed ? submit : null,
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, member = store.who != null;
    return Pg(
      top: const Bar('Settings'),
      body: Scroll([
        const SizedBox(height: 6),
        Group([
          RowLink('Notifications', icon: 'bell', onTap: () => nav.go('alerts')),
          Toggle('Use less data', 'Load smaller photos', icon: 'data', on: store.lite, onTap: () {
            store.lite = !store.lite;
            store.changed();
          }),
          if (member)
            Toggle(
              'News by email',
              'New shops and offers',
              icon: 'send',
              on: store.who!.news,
              onTap: () => nav.attempt(() => store.setNews(!store.who!.news)),
            ),
          if (member)
            store.who!.password
                ? RowLink('Change password', icon: 'lock', onTap: () => nav.go('password'))
                : RowLink('Add a password', icon: 'lock', onTap: () => nav.go('password')),
        ]),
        Group([
          RowLink('Take the tour', icon: 'pin', sub: 'See where everything is', onTap: nav.takeTour),
          RowLink('Terms', icon: 'doc', onTap: () => nav.go('terms')),
          RowLink('Privacy policy', icon: 'shield', onTap: () => nav.go('privacy')),
        ]),
        if (member)
          Group([RowLink('Delete account', icon: 'bin', color: C.red, onTap: () => nav.go('delacc'))]),
        const SizedBox(height: 6),
        small('Malete Marketplace, version ${store.build == 0 ? '1.0' : '1.${store.build}'}', size: 13.5, align: TextAlign.center),
        Center(
          child: Lk(
            'Photo, font and software licences',
            size: 13.5,
            onTap: () => showLicensePage(
              context: nav.root.currentContext!,
              applicationName: 'Malete Marketplace',
              applicationVersion: store.build == 0 ? '1.0' : '1.${store.build}',
            ),
          ),
        ),
        const SizedBox(height: 12),
      ]),
    );
  }
}

class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});
  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends PageState<PasswordPage> with Fields {
  /// Someone who joined with Google hasn't got one yet.
  late final bool _had = store.who?.password ?? true;

  @override
  List<String> get fieldOrder => [if (_had) 'old', 'pw'];
  @override
  String? get passwordPhone => store.who?.phone;
  @override
  String? get passwordName => store.who?.name;

  @override
  Future<void> submit() async {
    final old = text('old').text, pw = text('pw').text;
    if (!check({
      'old': _had && old.isEmpty ? 'Enter the password you use now' : null,
      'pw': newPasswordError(pw, phone: passwordPhone, name: passwordName) ??
          (_had && pw == old ? 'Choose one that’s different from the old one' : null),
    })) {
      return;
    }
    final here = nav.staying();
    if (!await attempt(() => store.send('password', {'old': old, 'password': pw}))) return;
    if (here()) nav.back(drop: true);
    store.pullMe().ignore();
    nav.toast(_had ? 'Password changed' : 'Password added');
  }

  @override
  Widget build(BuildContext context) => Pg(
        top: Bar(_had ? 'Change password' : 'Add a password'),
        body: Scroll([
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_had) field('old', 'Password you use now', kind: FieldKind.password),
              field('pw', 'New password', kind: FieldKind.newPassword, hint: passwordHint, strength: true),
              if (_had) Align(
                alignment: Alignment.centerLeft,
                child: Transform.translate(
                  offset: const Offset(0, -8),
                  child: Lk('I don’t remember my password', onTap: () => nav.go('forgot')),
                ),
              ),
              Btn('Save password', busy: busy, onTap: submit),
              const SizedBox(height: 16),
              small('You’ll be logged out on your other phones.'),
            ]),
          ),
        ]),
      );
}

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});
  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends PageState<DeleteAccountPage> with Fields {
  J? _how;
  bool _lost = false, _leave = false, _noTick = false;

  @override
  List<String> get fieldOrder => const ['pw'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<bool> _load() async {
    try {
      final how = await store.askToLeave();
      if (mounted) {
        setState(() {
          _how = how;
          _lost = false;
        });
      }
      return true;
    } on Problem {
      if (mounted) setState(() => _lost = _how == null);
      return false;
    }
  }

  @override
  Future<void> submit() async {
    final how = _how!, pw = text('pw').text;
    setState(() => _noTick = how.n('wallet') > 0 && !_leave);
    if (!check({'pw': how.b('password') && pw.isEmpty ? 'Enter your password' : null}) || _noTick) return;
    J? r;
    final sent = await attempt(() async => r = await store.deleteAccount(pw, leave: _leave));
    if (!mounted) return;
    // Something came in while the page was open, such as an order.
    if (!sent) return _load().ignore();
    if (!r!.b('gone')) return setState(() => _how = r);
    nav.fresh();
    // Work ended with the account, so the app is back at its first page.
    if (store.started) nav.tab('account');
    nav.toast('Your account is deleted');
  }

  Future<void> _keep() async {
    final here = nav.staying();
    if (await attempt(store.keepAccount)) {
      if (here()) nav.back(drop: true);
      nav.toast('Your account stays open');
    }
  }

  @override
  Widget build(BuildContext context) {
    final how = _how, u = store.who;
    if (u == null) return const SizedBox();
    return Pg(
      top: const Bar('Delete account'),
      body: how == null
          ? _lost
              ? Scroll([Unreachable(onTry: _load)])
              : const Center(child: Spinner())
          : Scroll(how.n('closing') > 0 ? _closing(how, u.email) : _ask(how, u.email)),
    );
  }

  Widget _foot(List<Widget> buttons) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: buttons),
      );

  List<Widget> _closing(J how, String email) => [
        Intro(
          'We’re closing your account',
          top: 12,
          text: rich([
            how.n('owed') > 0
                ? 'We’ll send you ${naira(how.n('owed'))} first. Then $email is deleted.'
                : '$email will be deleted in a few minutes.',
          ]),
        ),
        _foot([Btn('Keep my account', busy: busy, onTap: _keep)]),
      ];

  List<Widget> _ask(J how, String email) {
    final wallet = how.n('wallet'), owed = how.n('owed'), left = how.words('unfinished'), shop = how.s('shop');
    if (left.isNotEmpty || !how.b('bank')) {
      return [
        const Intro('Not yet', top: 12),
        for (final t in left)
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 10), child: tx(t, 17, 400, C.soft, 0, 1.45)),
        if (!how.b('bank'))
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: tx('We owe you ${naira(owed)}. Add your bank account so we can send it.', 17, 400, C.soft, 0, 1.45),
          ),
        _foot([
          if (!how.b('bank'))
            Btn('Add bank account', onTap: () async {
              await nav.openSite(how.b('biker') && shop.isEmpty ? '/drive/me' : '/settings', title: 'Bank account');
              if (mounted) await _load();
            }),
          Btn('Go back', style: BtnStyle.soft, onTap: nav.back),
        ]),
      ];
    }
    return [
      Intro('Delete your account?', top: 12, text: tx(email, 16, 500, C.mute, 0, 1.35, null, 1)),
      _Why(gap: 18, [
        ('bin', 'Gone for good', shop.isEmpty ? 'Your profile, addresses, saved items and messages' : '$shop, your items, photos and messages'),
        const ('doc', 'What stays', 'Records of finished orders and payments, without your name'),
        if (owed > 0) ('cash', 'We send you ${naira(owed)} first', 'Your account closes once it’s in your bank'),
      ]),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (wallet > 0)
            Container(
              margin: const EdgeInsets.only(bottom: 18),
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              decoration: BoxDecoration(color: context.skin.panel, borderRadius: rounded(20)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                heading('${naira(wallet)} in your wallet', 18, ls: -.3),
                const SizedBox(height: 12),
                Btn('Send it to my bank', height: 50, size: 16, onTap: () => nav.go('cashout')),
                CheckRow('I don’t want this money', on: _leave, onTap: () => setState(() {
                  _leave = !_leave;
                  _noTick = false;
                })),
                if (_noTick)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Semantics(liveRegion: true, child: tx('Send it to your bank, or tick the box', 14.5, 550, C.red)),
                  ),
              ]),
            ),
          if (how.b('password')) field('pw', 'Your password', kind: FieldKind.password),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
          Btn('Delete my account', busy: busy, style: BtnStyle.danger, onTap: submit),
          Btn('Keep my account', style: BtnStyle.soft, onTap: nav.back),
        ]),
      ),
    ];
  }
}

// ---- help ----

class _Question extends StatelessWidget {
  const _Question(this.hit);
  final HelpHit hit;

  @override
  Widget build(BuildContext context) => RowLink(
        helpAt(hit).question,
        onTap: () => context.nav.go('answer', ['${hit.topic}', '${hit.item}']),
      );
}

Widget _questions(Iterable<HelpHit> hits) => Group([for (final h in hits) _Question(h)]);

/// The way to reach a person.
class _TalkToUs extends StatelessWidget {
  const _TalkToUs(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Box(
        color: context.skin.chosen,
        margin: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        pad: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading(title, 19, ls: -.4, lh: 1.3),
          const SizedBox(height: 3),
          tx('Someone on our team answers every day.', 15.5, 400, C.soft),
          const SizedBox(height: 14),
          Btn(context.store.who == null ? 'Email us' : 'Message us', icon: 'msg', onTap: context.nav.askUs),
        ]),
      );
}

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});
  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends PageState<HelpPage> {
  final _c = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _c.text.trim();
    return Pg(
      top: Column(children: [
        const Bar('Help'),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
          child: SearchBox(
            controller: _c,
            focus: _focus,
            hint: 'Search for help',
            lead: const Ic('se', size: 21, color: C.mute),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _focus.unfocus(),
          ),
        ),
      ]),
      body: Scroll(v.length > 1 ? _results(v) : _start()),
    );
  }

  List<Widget> _results(String v) {
    final hits = searchHelp(v);
    if (hits.isNotEmpty) return [_questions(hits), const _TalkToUs('Not what you’re looking for?')];
    return [
      Empty(
        art: null,
        top: 24,
        title: 'Nothing for “$v”',
        text: 'Try a shorter word, or ask us.',
      ),
      const _TalkToUs('Ask us'),
    ];
  }

  List<Widget> _start() {
    final o = _nearest(store.ordersOf(food: store.side == Side.food).where((o) => o.open).toList());
    return [
      if (o != null) _aboutOrder(o),
      const Hd('People often ask', top: 18),
      _questions(const [
        (topic: 0, item: 0),
        (topic: 0, item: 6),
        (topic: 1, item: 1),
        (topic: 2, item: 0),
      ]),
      const _TalkToUs('Talk to us'),
      const Hd('All topics'),
      Group([
        for (final (i, t) in helpTopics.indexed)
          RowLink(t.title, icon: t.icon, onTap: () => nav.go('topic', ['$i'])),
      ]),
    ];
  }

  Widget _aboutOrder(Order o) {
    void open() => nav.openOrder(o.id);
    final biker = o.biker;
    Widget pill(String s, VoidCallback onTap) =>
        Pill(s, toggles: false, onTap: onTap);
    return Box(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      pad: const EdgeInsets.only(top: 8, bottom: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        RowLink(
          store.aboutOrder(o).$1,
          bold: true,
          pad: 14,
          lead: linePic(o, size: 54),
          sub: store.orderName(o),
          onTap: open,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            pill('Where is it?', open),
            if (o.canCancel)
              pill('Cancel it', open)
            else if (biker != null)
              pill('Call ${biker.first}', () => nav.call(biker.phone)),
            pill('Ask us', () => nav.askUs('Order ${o.id}')),
          ]),
        ),
      ]),
    );
  }
}

class TopicPage extends StatelessWidget {
  const TopicPage(this.topic, {super.key});
  final int topic;

  @override
  Widget build(BuildContext context) {
    final t = helpTopics[topic];
    return Pg(
      top: Bar(t.title),
      body: Scroll([
        _questions([for (var i = 0; i < t.items.length; i++) (topic: topic, item: i)]),
        const _TalkToUs('Can’t find it?'),
        const SizedBox(height: 20),
      ]),
    );
  }
}

class AnswerPage extends StatefulWidget {
  const AnswerPage(this.hit, {super.key});
  final HelpHit hit;
  @override
  State<AnswerPage> createState() => _AnswerPageState();
}

class _AnswerPageState extends PageState<AnswerPage> {
  bool? _helped;
  final _talk = GlobalKey();

  void _open(String target) {
    final [kind, name] = target.split(':');
    if (kind == 'talk') {
      nav.askUs();
      return;
    }
    // Only for people with an account.
    nav.go(name == 'edit' && store.who == null ? 'login' : name);
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.hit, q = helpAt(h), t = helpTopics[h.topic];
    final more = [
      for (var i = 0; i < t.items.length; i++)
        if (i != h.item) (topic: h.topic, item: i),
    ].take(3);
    return Pg(
      top: Bar(t.title),
      body: Scroll([
        Intro(q.question, top: 12, bottom: 4),
        for (final p in q.answer)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: tx(p, 17, 400, C.soft, 0, 1.5),
          ),
        if (q.target.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Btn(q.link, onTap: () => _open(q.target)),
          ),
        if (_helped != false)
          Container(
            constraints: const BoxConstraints(minHeight: 74),
            margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration:
                BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: context.skin.line))),
            child: Row(spacing: 8, children: [
              Expanded(
                child: Semantics(
                  liveRegion: _helped != null,
                  child: tx(
                    _helped == null ? 'Did this help?' : 'Good. Thanks for telling us.',
                    16.5,
                    600,
                  ),
                ),
              ),
              if (_helped == null) ...[
                Pill('Yes', toggles: false, onTap: () => setState(() => _helped = true)),
                Pill('No', toggles: false, onTap: () {
                  setState(() => _helped = false);
                  // Once it is on screen.
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    final c = _talk.currentContext;
                    if (c == null) return;
                    Scrollable.ensureVisible(c, alignment: .4);
                  });
                }),
              ],
            ]),
          )
        else
          KeyedSubtree(key: _talk, child: const _TalkToUs('Let’s sort it out')),
        if (more.isNotEmpty) ...[const Hd('Related'), _questions(more)],
        const SizedBox(height: 20),
      ]),
    );
  }
}

/// The terms, or what we keep about people, in plain words.
class WordsPage extends StatelessWidget {
  const WordsPage(this.title, this.parts, this.at, {super.key});
  final String title, at;
  final List<Section> parts;

  @override
  Widget build(BuildContext context) => Pg(
        top: Bar(title),
        body: Scroll([
          for (final (i, p) in parts.indexed) ...[
            Hd(p.title, top: i == 0 ? 14 : 26),
            for (final t in p.points)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.only(top: 9, right: 13),
                    decoration: BoxDecoration(color: context.skin.main, shape: BoxShape.circle),
                  ),
                  Expanded(child: tx(t, 16, 400, C.soft, 0, 1.5)),
                ]),
              ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
            child: Btn('Read the full page', style: BtnStyle.soft, onTap: () => context.nav.openSite('/$at', title: title)),
          ),
        ]),
      );
}
