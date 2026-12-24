import 'package:material_ui/material_ui.dart' hide Thumb;

import '../actions.dart';
import '../data/help.dart';
import '../data/models.dart';
import '../data/terms.dart' show Section, website;
import '../logic/account.dart';
import '../logic/chats.dart';
import '../logic/orders.dart';
import '../logic/search.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/fields.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import 'login.dart';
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
  Widget build(BuildContext context) =>
      context.store.user == null ? const _Guest() : const _Member();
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
                child: Ic(icon, size: 25, color: C.violet),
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
    final nav = context.nav, store = context.store;
    return DoorPage(
      back: false,
      street: const Street(plate: 'You', k: 1.26, items: ['pack', 'head']),
      children: [
        const Intro('Your account'),
        const _Why([
          ('pin', 'Skip the form', 'Your address is filled in when you order'),
          ('truck', 'Follow your orders', 'See when they leave the shop and arrive'),
          ('heart', 'Keep what you save', 'Your saved items, on any phone'),
        ]),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Two([
            Btn('Create account', onTap: () => nav.go('signup')),
            Btn('Log in', style: BtnStyle.soft, onTap: () => nav.go('login')),
          ]),
        ),
        small('You can shop and order without one.', size: 13.5, align: TextAlign.center),
        Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 22, children: [
          Lk(
            store.openOrders.isNotEmpty ? 'See your orders' : 'Find an order',
            onTap: () => nav.go(store.orders.isEmpty ? 'find' : 'orders'),
          ),
          Lk('Help', onTap: () => nav.go('help')),
        ]),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _Member extends StatelessWidget {
  const _Member();

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, store = context.store, u = store.user!;
    final open = store.openOrders, o = _nearest(open), saved = store.saved.length;
    return Pg(
      topColor: C.lilac,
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
              FittedBox(fit: BoxFit.scaleDown, child: tx(phoneText(u.phone), 16, 400, C.soft)),
              const SizedBox(height: 9),
              Tap(
                onTap: () => nav.go('edit'),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration:
                      BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(12)),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: tx('Edit profile', 16, 600, C.violet),
                  ),
                ),
              ),
            ]),
          ),
        ),
        if (o != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
            child: Tap(
              onTap: () => nav.go('order', [o.key]),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: C.line),
                ),
                child: Row(spacing: 14, children: [
                  Thumb(o.items.first, w: 56, h: 62),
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
          const SizedBox(height: 10),
        RowLink(
          'My orders',
          icon: 'bag',
          sub: open.isEmpty ? null : '${open.length} still to come',
          onTap: () => nav.go('orders'),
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
        band,
        RowLink('Settings', icon: 'gear', onTap: () => nav.go('settings')),
        RowLink('Help', icon: 'ask', onTap: () => nav.go('help')),
        band,
        RowLink('Log out', icon: 'out', arrow: false, onTap: () {
          store.logOut();
          nav.tab('account');
          nav.toast('You’re logged out');
        }),
        const SizedBox(height: 18),
      ]),
    );
  }
}

/// The bar at the bottom of a form. The button is grey until something changes.
Widget _saveBar(String text, VoidCallback? onTap) => Foot([Expanded(child: Btn(text, onTap: onTap))]);

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends PageState<EditProfilePage> with Fields {
  static final _email = RegExp(r'^\S+@\S+\.\S{2,}$');

  @override
  List<String> get fieldOrder => const ['name', 'mail'];

  bool get _changed {
    final u = store.user;
    return u != null &&
        (text('name', u.name).text.trim() != u.name || text('mail', u.email).text.trim() != u.email);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.entry
      ..dirty = (() => _changed)
      ..save = submit;
  }

  @override
  void submit() {
    if (!_changed) return;
    final u = store.user!, name = value('name'), mail = value('mail');
    final ok = check({
      'name': name.length > 1 ? null : 'Enter your full name',
      'mail': mail.isEmpty || _email.hasMatch(mail)
          ? null
          : 'Check the email. It should look like name@example.com',
    });
    if (!ok) return;
    if (store.form.name == u.name) store.form.name = name;
    u
      ..name = name
      ..email = mail;
    store.changed();
    nav.back(drop: true);
    nav.toast('Profile saved');
  }

  @override
  Widget build(BuildContext context) {
    final u = store.user;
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
              field(
                'name',
                'Full name',
                kind: FieldKind.name,
                hint: 'Shops and drivers see your first name.',
              ),
              tx('Phone number', 15.5, 600),
              const SizedBox(height: 6),
              Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
                decoration:
                    BoxDecoration(color: C.field, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      tx(phoneText(u.phone), 17),
                      Row(spacing: 4, children: [
                        const Ic('chk', size: 16, width: 3, color: C.green),
                        tx('Confirmed', 14, 600, C.green),
                      ]),
                    ]),
                  ),
                  Lk(
                    'Change',
                    pad: 12,
                    label: 'Change phone number',
                    onTap: () => nav.go('newphone'),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              field(
                'mail',
                'Email',
                tag: 'optional',
                kind: FieldKind.email,
                start: u.email,
                hint: 'For receipts only. We don’t send adverts.',
              ),
            ]),
          ),
        ),
      ]),
      bottom: _saveBar('Save changes', _changed ? submit : null),
    );
  }
}

class NewPhonePage extends StatefulWidget {
  const NewPhonePage({super.key});
  @override
  State<NewPhonePage> createState() => _NewPhonePageState();
}

class _NewPhonePageState extends PageState<NewPhonePage> with Fields {
  @override
  List<String> get fieldOrder => const ['phone'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set by the code page when the new number turns out to have an account.
    if (store.auth.remove('taken') != null) {
      errors['phone'] = 'This number already has an account. Log out and log in to that one.';
    }
  }

  @override
  void submit() {
    final v = text('phone').text;
    final ok = check({
      'phone': phoneDigits(v) == store.user!.phone
          ? 'That’s the number you’re using now'
          : phoneOk(v)
              ? null
              : phoneMessage,
    });
    if (!ok) return;
    store.auth['phone'] = v;
    wait(() => nav.go('code', ['phone']));
  }

  @override
  Widget build(BuildContext context) {
    final u = store.user;
    if (u == null) return const SizedBox();
    return Pg(
      top: const Bar(''),
      body: Scroll([
        Intro(
          'Change your phone number',
          top: 4,
          text: rich([
            'You’re using ',
            B(phoneText(u.phone)),
            ' now. You’ll log in with the new one from today.',
          ]),
        ),
        Padding(
          padding: formPad,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            field(
              'phone',
              'New phone number',
              kind: FieldKind.phone,
              hint: 'We’ll text you a code to check it’s yours.',
            ),
            const SizedBox(height: 4),
            Btn(busy ? 'Sending your code' : 'Send code', busy: busy, onTap: submit),
          ]),
        ),
      ]),
    );
  }
}

/// A small picture in a door-shaped frame.
class _DoorIcon extends StatelessWidget {
  const _DoorIcon(this.icon);
  final String icon;

  @override
  Widget build(BuildContext context) => Arch(
        width: 44,
        height: 48,
        color: C.lilac,
        lower: 4,
        child: Center(child: Ic(icon, size: 22, color: C.violet)),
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
                text:
                    'Add one now for a quicker checkout. We also save the one you use when you order.',
              ),
            ]
          : [
              const SizedBox(height: 4),
              for (final a in list) _AddressCard(a, key: ValueKey(a.id)),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: small('An address you type at checkout is saved here too.'),
              ),
            ]),
      bottom: Container(
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: C.line))),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Btn(
          'Add an address',
          style: list.isEmpty ? BtnStyle.main : BtnStyle.soft,
          onTap: () => nav.go('addr'),
        ),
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
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 5),
      decoration: BoxDecoration(
        color: a.main ? const Color(0xFFFBFAFE) : C.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: a.main ? const Color(0xFFBDB4DF) : C.line, width: 1.5),
      ),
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
    if (_ready || store.user == null) return;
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
      'addr': value('addr').length > 3 ? null : 'Tell the driver where to bring it',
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
    if (store.form.addressId == a.id || nav.under?.name == 'details') store.useAddress(a);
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
    if (store.user == null || !_ready) return const SizedBox();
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
              hint: 'A shop, gate or mosque helps the driver find you.',
            ),
            const Divider(height: 1, color: C.line),
            Toggle(
              'Someone else will receive it',
              'The driver calls them, not you',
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
                hint: 'The driver calls this number.',
              ),
            ],
            if (!alone && !(a?.main ?? false)) ...[
              const Divider(height: 1, color: C.line),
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
    final store = context.store, nav = context.nav, member = store.user != null;
    final on = ['orders', 'messages', 'saved', 'shops'].where((k) => store.tellAbout[k]!).length;
    return Pg(
      top: const Bar('Settings'),
      body: Scroll([
        RowLink(
          'Notifications',
          icon: 'bell',
          sub: store.push == true ? 'On, for $on of 4 things' : 'Off on this phone',
          onTap: () => nav.sheet((_) => const NotifySheet()),
        ),
        Toggle('Use less data', 'Load smaller photos', icon: 'data', on: store.lite, onTap: () {
          store.lite = !store.lite;
          store.changed();
        }),
        if (member) ...[
          band,
          RowLink('Change password', icon: 'lock', onTap: () => nav.go('password')),
          RowLink(
            'Phones logged in',
            icon: 'phone',
            sub: store.devices.isEmpty
                ? 'Only this one'
                : 'This one and ${store.devices.length} more',
            onTap: () => nav.go('phones'),
          ),
        ],
        band,
        RowLink('Terms', icon: 'doc', onTap: () => nav.go('terms')),
        RowLink('Privacy policy', icon: 'shield', onTap: () => nav.go('privacy')),
        if (member) ...[
          band,
          RowLink(
            'Delete account',
            icon: 'bin',
            color: C.red,
            onTap: () => nav.go('delacc'),
          ),
        ],
        const SizedBox(height: 16),
        small('Malete Marketplace, version 1.0', size: 13.5, align: TextAlign.center),
        Center(
          child: Lk(
            'Photo, font and software licences',
            size: 13.5,
            onTap: () => showLicensePage(
              context: nav.root.currentContext!,
              applicationName: 'Malete Marketplace',
              applicationVersion: '1.0',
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
  @override
  List<String> get fieldOrder => const ['now', 'pw'];
  @override
  String? get passwordPhone => store.user?.phone;
  @override
  String? get passwordName => store.user?.name;

  @override
  void submit() {
    final u = store.user!, now = text('now').text, pw = text('pw').text;
    final ok = check({
      'now': now.isEmpty
          ? 'Enter the password you use now'
          // Logging in with a code leaves nothing to compare with.
          : u.passwordHash.isNotEmpty && !passwordMatches(u, now)
              ? 'That’s not the password you use now'
              : null,
      'pw': newPasswordError(pw, phone: u.phone, name: u.name) ??
          (pw == now ? 'Choose one that’s different from the old one' : null),
    });
    if (!ok) return;
    wait(() {
      store.setPassword(u, pw);
      nav.back(drop: true);
      nav.toast('Password changed');
    });
  }

  @override
  Widget build(BuildContext context) => Pg(
        top: const Bar('Change password'),
        body: Scroll([
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              field('now', 'Password you use now', kind: FieldKind.password),
              field(
                'pw',
                'New password',
                kind: FieldKind.newPassword,
                hint: passwordHint,
                strength: true,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Transform.translate(
                  offset: const Offset(0, -8),
                  child: Lk('I don’t remember my password', onTap: () => nav.go('reset')),
                ),
              ),
              Btn(busy ? 'Saving' : 'Save password', busy: busy, onTap: submit),
              const SizedBox(height: 16),
              small('This logs you out on any other phone.'),
            ]),
          ),
        ]),
      );
}

class PhonesPage extends StatelessWidget {
  const PhonesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, list = store.devices;
    Widget row(String icon, String name, String note, [Widget? right]) => Container(
          margin: formPad,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
          child: Row(children: [
            _DoorIcon(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                tx(name, 16.5, 600, null, 0, 1.35),
                small(note),
              ]),
            ),
            ?right,
          ]),
        );
    void logOut(List<dynamic> left, String message) {
      store.devices = left.cast();
      store.changed();
      nav.toast(message);
    }

    return Pg(
      top: const Bar('Phones logged in'),
      body: Scroll([
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: tx(
            'If you don’t know one of these, log it out and change your password.',
            15.5,
            400,
            C.soft,
          ),
        ),
        row('phone', 'This phone', 'Malete, using it now'),
        for (final d in list)
          row(
            d.isComputer ? 'lap' : 'phone',
            d.name,
            d.note,
            Lk(
              'Log out',
              label: 'Log out ${d.name}',
              onTap: () => logOut([...list]..remove(d), '${d.name} is logged out'),
            ),
          ),
        if (list.length > 1)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Btn(
              'Log out everywhere else',
              style: BtnStyle.soft,
              onTap: () => logOut(const [], 'Logged out everywhere else'),
            ),
          ),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: tx('You’re not logged in anywhere else.', 15.5, 400, C.mute),
          ),
      ]),
    );
  }
}

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});
  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends PageState<DeleteAccountPage> with Fields {
  @override
  List<String> get fieldOrder => const ['pw'];

  @override
  void submit() {
    final u = store.user!, pw = text('pw').text;
    final ok = check({
      'pw': pw.isEmpty
          ? 'Enter your password'
          : u.passwordHash.isNotEmpty && !passwordMatches(u, pw)
              ? 'That’s not your password'
              : null,
    });
    if (!ok) return;
    wait(() {
      store.deleteAccount();
      nav.tab('account');
      nav.toast('Your account is deleted');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (store.user == null) return const SizedBox();
    final open = store.openOrders, n = open.length;
    return Pg(
      top: const Bar('Delete account'),
      body: Scroll(n > 0
          ? [
              Intro(
                'You still have ${n == 1 ? 'an order' : '$n orders'} to come',
                top: 12,
                text: rich([
                  'You can delete your account once ${n == 1 ? 'it has' : 'they have'} arrived or been cancelled.',
                ]),
              ),
              for (final o in open)
                RowLink(
                  store.orderName(o),
                  lead: Thumb(o.items.first, w: 54, h: 60),
                  sub: store.aboutOrder(o).$1,
                  onTap: () => nav.go('order', [o.key]),
                ),
            ]
          : [
              const Intro('What will happen', top: 12),
              const _Why(gap: 18, [
                ('bin', 'Gone for good', 'Your profile, addresses, saved items and messages'),
                (
                  'doc',
                  'Kept for our records',
                  'Your past orders and payments, for refunds and tax',
                ),
                (
                  'ret',
                  'You can’t undo this',
                  'You’re welcome to make a new account with the same number',
                ),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  field(
                    'pw',
                    'Your password',
                    kind: FieldKind.password,
                    hint: 'So we know it’s you.',
                  ),
                  Btn(
                    busy ? 'Deleting' : 'Delete my account',
                    busy: busy,
                    style: BtnStyle.danger,
                    onTap: submit,
                  ),
                  const SizedBox(height: 10),
                  Btn('Keep my account', style: BtnStyle.soft, onTap: nav.back),
                ]),
              ),
            ]),
    );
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

List<Widget> _questions(Iterable<HelpHit> hits) => [
      for (final (i, h) in hits.indexed) ...[if (i > 0) thinLine, _Question(h)],
    ];

/// The violet box with two ways to reach a person.
class _TalkToUs extends StatelessWidget {
  const _TalkToUs(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav;
    final buttons = [
      Btn('Chat with us', icon: 'msg', pad: 8, onTap: nav.talkToUs),
      Btn(
        'Call us',
        icon: 'call',
        pad: 8,
        style: BtnStyle.white,
        onTap: () => nav.call('Malete Marketplace'),
      ),
    ];
    return Box(
      line: false,
      color: C.lilac,
      margin: const EdgeInsets.fromLTRB(20, 22, 20, 4),
      pad: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        heading(title, 19, ls: -.4, lh: 1.3),
        const SizedBox(height: 3),
        tx('A person replies every day, 8 am to 8 pm.', 15.5, 400, C.soft),
        const SizedBox(height: 14),
        if (MediaQuery.sizeOf(context).width <= 350)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: buttons,
          )
        else
          Two(buttons),
      ]),
    );
  }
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
    if (hits.isNotEmpty) return [..._questions(hits), const _TalkToUs('Not what you’re looking for?')];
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
    final o = _nearest(store.openOrders);
    return [
      if (o != null) _aboutOrder(o),
      const Hd('People often ask', top: 18),
      ..._questions(const [
        (topic: 0, item: 1),
        (topic: 0, item: 4),
        (topic: 1, item: 1),
        (topic: 2, item: 0),
      ]),
      const _TalkToUs('Talk to us'),
      const Hd('All topics'),
      for (final (i, t) in helpTopics.indexed)
        RowLink(t.title, icon: t.icon, onTap: () => nav.go('topic', ['$i'])),
      const SizedBox(height: 20),
    ];
  }

  Widget _aboutOrder(Order o) {
    void open() => nav.go('order', [o.key]);
    final rider = o.rider;
    Widget pill(String s, VoidCallback onTap) =>
        Pill(s, soft: true, toggles: false, onTap: onTap);
    return Box(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      radius: 18,
      pad: const EdgeInsets.only(top: 6, bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        RowLink(
          store.aboutOrder(o).$1,
          bold: true,
          pad: 14,
          lead: Thumb(o.items.first, w: 54, h: 60),
          sub: store.orderName(o),
          onTap: open,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            pill('Where is it?', open),
            if (o.canCancel)
              pill('Cancel it', open)
            else if (rider != null && o.stage == 2)
              pill('Call $rider', () => nav.call(rider))
            else
              pill('Cancel it', () => nav.go('answer', ['0', '4'])),
            pill('Ask us', nav.talkToUs),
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
        ..._questions([for (var i = 0; i < t.items.length; i++) (topic: topic, item: i)]),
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
    if (kind == 'talk') return nav.talkToUs();
    // Only for people with an account.
    nav.go(name == 'edit' && store.user == null ? 'login' : name);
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
                const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: C.line))),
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
                    Scrollable.ensureVisible(
                      c,
                      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
                    );
                  });
                }),
              ],
            ]),
          )
        else
          KeyedSubtree(key: _talk, child: const _TalkToUs('Let’s sort it out')),
        if (more.isNotEmpty) ...[const Hd('Related'), ..._questions(more)],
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
                    width: 9,
                    height: 10,
                    margin: const EdgeInsets.only(top: 7, right: 13),
                    decoration: const BoxDecoration(
                      color: C.violet,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(5),
                        bottom: Radius.circular(2),
                      ),
                    ),
                  ),
                  Expanded(child: tx(t, 16, 400, C.soft, 0, 1.5)),
                ]),
              ),
          ],
          Tip(
            icon: 'doc',
            size: 21,
            color: C.panel,
            margin: const EdgeInsets.fromLTRB(20, 18, 20, 26),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Shops and drivers have their own parts, on our website:', style: tipStyle),
              Lk('Copy $website/$at', onTap: () => context.nav.copy('https://$website/$at', 'Address')),
            ]),
          ),
        ]),
      );
}
