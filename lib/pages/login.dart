import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../logic/account.dart';
import '../logic/orders.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/fields.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';
import 'buying.dart';

/// A page with doors at the top and a form under them.
class DoorPage extends StatelessWidget {
  const DoorPage({super.key, required this.street, required this.children, this.back = true});
  final Street street;
  final List<Widget> children;
  final bool back;

  @override
  Widget build(BuildContext context) => Pg(
        topColor: street.color,
        body: Scroll([
          Stack(children: [
            street,
            if (back) const Positioned(left: 12, top: 6, child: BackBtn(bg: C.white)),
          ]),
          ...children,
        ]),
      );
}

Widget _ask(String question, String link, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [tx(question, 16, 400, C.mute), Lk(link, size: 16, onTap: onTap)],
      ),
    );

/// Keeps what was typed when moving between signing up, logging in and resetting.
mixin _Typed<T extends StatefulWidget> on Fields<T> {
  Widget typed(String k, String label, FieldKind kind, {String? hint}) => field(
        k,
        label,
        kind: kind,
        hint: hint,
        start: store.auth[k] ?? '',
        onChanged: (v) => store.auth[k] = v,
      );

  void keepTyped() {
    for (final k in ['name', 'phone', 'no']) {
      if (fieldOrder.contains(k)) store.auth[k] = text(k).text;
    }
  }
}

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key, this.fromOrder = false});

  /// Coming from an order that was just placed: only a password is missing.
  final bool fromOrder;
  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends PageState<SignUpPage> with Fields, _Typed {
  @override
  List<String> get fieldOrder => widget.fromOrder ? const ['pw'] : const ['name', 'phone', 'pw'];
  @override
  String? get passwordPhone => store.auth['phone'];
  @override
  String? get passwordName => store.auth['name'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = store.auth, o = store.placed;
    if (widget.fromOrder && o != null) {
      a['name'] ??= o.name;
      a['phone'] ??= phoneText(o.phone);
    } else if (a['phone'] == '' && text('phone').text.isNotEmpty) {
      // "Use a different number" was tapped.
      text('phone').clear();
    }
  }

  @override
  void submit() {
    keepTyped();
    final a = store.auth;
    final ok = check({
      if (!widget.fromOrder) ...{
        'name': (a['name'] ?? '').trim().length > 1 ? null : 'Enter your full name',
        'phone': phoneOk(a['phone']) ? null : phoneMessage,
      },
      'pw': newPasswordError(text('pw').text, phone: a['phone'], name: a['name']),
    });
    if (!ok) return;
    a['hash'] = hashPassword(text('pw').text);
    wait(() => nav.go('code', ['signup']));
  }

  /// A link that flows with the sentence around it.
  WidgetSpan _inText(String what, String page) => WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Tap(onTap: () => nav.go(page), child: tx(what, 14.5, 650, C.violet, 0, 1.45)),
      );

  @override
  Widget build(BuildContext context) {
    final a = store.auth, o = widget.fromOrder ? store.placed : null;
    return DoorPage(
      street: Street(plate: plateName(a['name'])),
      children: [
        if (o != null)
          Intro(
            'Save your details for next time',
            text: rich([
              'Add a password to keep what you typed for order ${o.number}. We’ll text a code to check your number.',
            ]),
          )
        else
          const Intro('Create your account'),
        AutofillGroup(
          child: Padding(
            padding: formPad,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (o != null)
                WhoBox(
                  o.name,
                  [phoneText(o.phone), store.form.address],
                  margin: const EdgeInsets.only(bottom: 18),
                  right: Lk('Change', onTap: () => nav.swap('signup')),
                )
              else ...[
                typed('name', 'Full name', FieldKind.name),
                typed(
                  'phone',
                  'Phone number',
                  FieldKind.phone,
                  hint: 'We’ll text you a code to check it’s yours.',
                ),
              ],
              field(
                'pw',
                o != null ? 'Password' : 'Choose a password',
                kind: FieldKind.newPassword,
                hint: passwordHint,
                strength: true,
              ),
              const SizedBox(height: 4),
              Btn(busy ? 'Sending your code' : 'Create account', busy: busy, onTap: submit),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'By creating an account you agree to the '),
              _inText('Terms', 'terms'),
              const TextSpan(text: ' and '),
              _inText('Privacy policy', 'privacy'),
              const TextSpan(text: '.'),
            ]),
            style: ts(14.5, c: C.mute, lh: 1.45),
          ),
        ),
        _ask('Have an account?', 'Log in', () => nav.swap('login')),
      ],
    );
  }
}

class LogInPage extends StatefulWidget {
  const LogInPage({super.key});
  @override
  State<LogInPage> createState() => _LogInPageState();
}

class _LogInPageState extends PageState<LogInPage> with Fields, _Typed {
  @override
  List<String> get fieldOrder => const ['phone', 'pw'];

  @override
  void initState() {
    super.initState();
    every(1000, () => mounted && store.lockedUntil != null ? setState(() {}) : null);
  }

  @override
  void submit() {
    if (busy || store.lockSeconds > 0) return;
    keepTyped();
    final ok = check({
      'phone': phoneOk(store.auth['phone']) ? null : phoneMessage,
      'pw': text('pw').text.isEmpty ? 'Enter your password' : null,
    });
    if (!ok) return;
    wait(() {
      switch (store.logIn(text('pw').text)) {
        case LogIn.ok:
          TextInput.finishAutofillContext();
          nav.leave('Welcome back, ${firstName(store.user!.name)}');
        case LogIn.locked:
          text('pw').clear();
          setState(() {});
        case LogIn.wrong:
          final n = store.triesLeft;
          check({
            'pw': 'The phone number and password don’t match.'
                '${n < 3 ? ' You have ${plural(n, 'more try', 'more tries')}.' : ' Check both and try again.'}',
          });
          final c = text('pw');
          c.selection = TextSelection(baseOffset: 0, extentOffset: c.text.length);
      }
    });
  }

  void _byCode() {
    keepTyped();
    if (check({'phone': phoneOk(store.auth['phone']) ? null : phoneMessage})) {
      nav.go('code', ['login']);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = store.lockSeconds;
    return DoorPage(
      street: const Street(color: C.sand, items: ['pack', 'slip'], side: ['sun', 'orange']),
      children: [
        const Intro('Log in'),
        if (lock > 0)
          StatusBox(
            warn: true,
            lead: const Ic('clock', size: 26, color: C.amber),
            title: 'Too many tries',
            text:
                'You can use your password again in ${minSec(lock)}. To get in now, use a code or reset your password.',
          ),
        AutofillGroup(
          child: Padding(
            padding: formPad,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              typed('phone', 'Phone number', FieldKind.phone),
              field('pw', 'Password', kind: FieldKind.password),
              Align(
                alignment: Alignment.centerLeft,
                child: Transform.translate(
                  offset: const Offset(0, -8),
                  child: Lk('Forgot password?', onTap: () {
                    keepTyped();
                    nav.go('reset');
                  }),
                ),
              ),
              Btn(
                busy ? 'Logging in' : 'Log in',
                busy: busy,
                onTap: lock > 0 ? null : submit,
              ),
              const SizedBox(height: 10),
              Btn('Text me a code instead', style: BtnStyle.soft, onTap: _byCode),
            ]),
          ),
        ),
        _ask('New here?', 'Create an account', () => nav.swap('signup')),
      ],
    );
  }
}

class ResetPage extends StatefulWidget {
  const ResetPage({super.key});
  @override
  State<ResetPage> createState() => _ResetPageState();
}

class _ResetPageState extends PageState<ResetPage> with Fields, _Typed {
  @override
  List<String> get fieldOrder => const ['phone'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (store.user != null) store.auth['phone'] ??= phoneText(store.user!.phone);
  }

  @override
  void submit() {
    keepTyped();
    if (check({'phone': phoneOk(store.auth['phone']) ? null : phoneMessage})) {
      wait(() => nav.go('code', ['reset']));
    }
  }

  @override
  Widget build(BuildContext context) => DoorPage(
        street: const Street(color: C.sky, items: ['pack', 'mini'], side: ['head', 'mug']),
        children: [
          Intro(
            'Reset your password',
            text: rich(['Enter your phone number and we’ll text you a code.']),
          ),
          Padding(
            padding: formPad,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              typed('phone', 'Phone number', FieldKind.phone),
              const SizedBox(height: 4),
              Btn(busy ? 'Sending your code' : 'Send code', busy: busy, onTap: submit),
            ]),
          ),
          if (store.user == null) _ask('Remembered it?', 'Log in', nav.back),
        ],
      );
}

class NewPasswordPage extends StatefulWidget {
  const NewPasswordPage({super.key});
  @override
  State<NewPasswordPage> createState() => _NewPasswordPageState();
}

class _NewPasswordPageState extends PageState<NewPasswordPage> with Fields {
  @override
  List<String> get fieldOrder => const ['pw'];
  @override
  String? get passwordPhone => store.auth['phone'];

  @override
  void submit() {
    final pw = text('pw').text;
    if (!check({'pw': newPasswordError(pw, phone: passwordPhone)})) return;
    wait(() {
      final u = store.authUser ?? sampleUser(store.authPhone);
      store.setPassword(u, pw);
      store.enter(u);
      nav.swap('inside', ['reset']);
    });
  }

  @override
  Widget build(BuildContext context) => DoorPage(
        street: const Street(color: C.sage, items: ['pack', 'runner'], side: ['sun', 'greens']),
        children: [
          const Intro('Choose a new password'),
          Padding(
            padding: formPad,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              field(
                'pw',
                'New password',
                kind: FieldKind.newPassword,
                hint: passwordHint,
                strength: true,
              ),
              const SizedBox(height: 4),
              Btn(busy ? 'Saving' : 'Save password', busy: busy, onTap: submit),
              const SizedBox(height: 16),
              small('This logs you out on any other phone.'),
              const SizedBox(height: 20),
            ]),
          ),
        ],
      );
}

/// The number typed at sign up already has an account.
class ExistsPage extends StatelessWidget {
  const ExistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, u = store.authUser;
    if (u == null) return const SizedBox();
    final first = firstName(u.name);
    return DoorPage(
      street: Street(
        plate: plateName(u.name),
        color: C.sky,
        items: const ['pack', 'mini'],
        side: const ['head', 'mug'],
      ),
      children: [
        Intro(
          'You already have an account',
          text: rich([
            B(phoneText(u.phone)),
            ' belongs to an account in the name of $first. Your saved address and orders are in it.',
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
            Btn('Log in to this account', onTap: () => logInWithCode(context)),
            Btn('Use a different number', style: BtnStyle.soft, onTap: () {
              store.auth['phone'] = '';
              final below = nav.under;
              if (below?.name == 'signup' && below!.args.isEmpty) {
                nav.back();
                store.changed();
              } else {
                nav.swap('signup');
              }
            }),
          ]),
        ),
      ],
    );
  }
}

/// The code was right, so no password is needed.
void logInWithCode(BuildContext context) {
  final store = context.store, nav = context.nav;
  final u = store.authUser ?? sampleUser(store.authPhone);
  store.enter(u);
  nav.leave('Welcome back, ${firstName(u.name)}');
}

/// The account is ready: the buyer's own door opens.
class InsidePage extends StatelessWidget {
  const InsidePage({super.key, this.afterReset = false});
  final bool afterReset;

  @override
  Widget build(BuildContext context) {
    final store = context.store, nav = context.nav, u = store.user;
    if (u == null) return const SizedBox();
    final first = firstName(u.name), n = store.saved.length, talk = nav.nextTalk;
    final before = nav.stack.where((e) => !authPages.contains(e.name)).lastOrNull?.name;
    final returns = talk != null || before == 'details' || before == 'placed';
    return DoorPage(
      back: false,
      street: Street(
        plate: plateName(u.name),
        k: 1.26,
        open: true,
        items: const ['pack', 'slip'],
        color: afterReset ? C.sage : C.lilac,
      ),
      children: [
        Intro(
          afterReset ? 'Password changed' : 'Welcome, $first',
          text: rich([
            afterReset
                ? 'You’re logged in, $first. Any other phone using this account has been logged out.'
                : 'Your account is ready.',
          ]),
        ),
        if (!afterReset)
          Facts(margin: const EdgeInsets.fromLTRB(20, 4, 20, 0), [
            ('call', 'Phone number confirmed', phoneText(u.phone)),
            if (store.form.address.isNotEmpty)
              ('pin', 'Delivery address saved', store.form.address),
            if (n > 0) ('heart', '${plural(n, 'saved item')} kept', 'They’re on your account now'),
          ]),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Btn(
            talk != null
                ? 'Message ${shops[talk.shop]!.name}'
                : before == 'details'
                    ? 'Back to checkout'
                    : before == 'placed'
                        ? 'Back to your order'
                        : 'Start shopping',
            onTap: () => returns ? nav.leave() : nav.tab('home'),
          ),
        ),
      ],
    );
  }
}

enum _Code { typing, checking, wrong, right }

/// Six little doors to type the code into. Reasons: signup, login, reset, find, phone.
class CodePage extends StatefulWidget {
  const CodePage(this.why, {super.key});
  final String why;
  @override
  State<CodePage> createState() => _CodePageState();
}

class _CodePageState extends PageState<CodePage> {
  final _c = TextEditingController();
  final _focus = FocusNode();
  late DateTime _askAgain;
  _Code _state = _Code.typing;
  int _wrong = 0;
  bool _ready = false;
  late Nav _nav;

  bool get _spent => _wrong > 4;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _nav = nav;
    if (_ready) return;
    _ready = true;
    _askAgain = store.now().add(const Duration(seconds: 30));
    _focus.addListener(() => setState(() {}));
    after(300, _focus.requestFocus);
    _text(1800);
    every(1000, () => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    final n = _nav;
    WidgetsBinding.instance.addPostFrameCallback((_) => n.sms.value = null);
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Pretends to be the phone's text message, so the app can be tried without one.
  void _text(int ms) => after(ms, () {
        if (nav.top.name != 'code' || _state != _Code.typing) return;
        void use() {
          nav.sms.value = null;
          if (!mounted || _state == _Code.checking || _state == _Code.right) return;
          _c.text = sampleCode;
          _changed(sampleCode);
        }

        nav.sms.value = use;
        after(12000, () => nav.sms.value == use ? nav.sms.value = null : null);
      });

  void _changed(String v) {
    setState(() => _state = _Code.typing);
    if (v.length < 6) return;
    nav.sms.value = null;
    setState(() => _state = _Code.checking);
    after(900, () {
      if (_c.text != sampleCode) {
        setState(() {
          _wrong++;
          _state = _Code.wrong;
        });
        _spent ? _focus.unfocus() : _focus.requestFocus();
        return;
      }
      setState(() => _state = _Code.right);
      after(650, _done);
    });
  }

  void _resend(bool call) {
    _c.clear();
    setState(() {
      _wrong = 0;
      _state = _Code.typing;
      _askAgain = store.now().add(const Duration(seconds: 60));
    });
    _focus.requestFocus();
    nav.toast(call ? 'Calling you now with the code' : 'New code sent');
    _text(1600);
  }

  void _done() {
    final phone = store.authPhone;
    switch (widget.why) {
      case 'phone':
        nav.pop();
        if (store.known.containsKey(phone)) {
          store.auth['taken'] = '1';
          store.changed();
          return;
        }
        store.auth.clear();
        store.changePhone(phone);
        nav.pop();
        nav.toast('Phone number changed');
      case 'reset':
        nav.swap('newpass');
      case 'find':
        final o = store.findOrder(store.auth['no'] ?? '', phone);
        store.auth.clear();
        nav.pop();
        nav.swap('order', [o.key]);
      case 'signup':
        if (store.known.containsKey(phone)) return nav.swap('exists');
        TextInput.finishAutofillContext();
        store.signUp(store.auth['hash']!);
        nav.swap('inside', ['new']);
      default:
        logInWithCode(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = B(phoneText(store.auth['phone']));
    final wait = (_askAgain.difference(store.now()).inMilliseconds / 1000).ceil();
    final waiting = wait > 0 && !_spent;
    return Pg(
      top: const Bar(''),
      body: Scroll([
        Intro(
          'Enter the code',
          top: 4,
          text: rich(switch (widget.why) {
            'signup' || 'phone' => ['We texted a 6-digit code to ', phone, '.'],
            'find' => [
                'If ',
                phone,
                ' was used for that order, we’ve texted it a 6-digit code.',
              ],
            _ => ['If ', phone, ' has an account, we’ve texted it a 6-digit code.'],
          }),
        ),
        Padding(
          padding: formPad,
          child: Transform.translate(
            offset: const Offset(0, -12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Lk('Change number', onTap: nav.back),
            ),
          ),
        ),
        Padding(padding: formPad, child: _boxes()),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 24),
            child: Semantics(
              liveRegion: true,
              child: switch (_state) {
                _Code.typing => const SizedBox(),
                _Code.checking => tx('Checking…', 15.5, 400, C.mute),
                _Code.wrong => tx(
                    _spent
                        ? 'Too many wrong codes. Ask for a new one below.'
                        : 'That’s not the right code. Check the text and try again.',
                    15.5,
                    550,
                    C.red,
                  ),
                _Code.right => tx('That’s it', 15.5, 650, C.green),
              },
            ),
          ),
        ),
        if (waiting)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: rich(['No text yet? You can ask again in ', B(minSec(wait))]),
          )
        else
          Box(
            line: false,
            color: C.panel,
            margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            pad: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              heading(_spent ? 'Get a new code' : 'Still waiting?', 19, ls: -.4, lh: 1.3),
              const SizedBox(height: 3),
              tx(
                _spent
                    ? 'The old code no longer works.'
                    : 'Texts can be slow when the network is busy.',
                15.5,
                400,
                C.mute,
              ),
              const SizedBox(height: 14),
              Btn('Send a new code', height: 50, size: 16, onTap: () => _resend(false)),
              const SizedBox(height: 10),
              Btn(
                'Call me instead',
                icon: 'call',
                height: 50,
                size: 16,
                style: BtnStyle.soft,
                onTap: () => _resend(true),
              ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
            const Ic('shield', size: 22, color: C.violet),
            Expanded(
              child: small('Never tell anyone this code. We won’t ask you for it.', size: 15),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _boxes() {
    final v = _c.text, at = v.length < 6 ? v.length : 5;
    final wrong = _state == _Code.wrong, right = _state == _Code.right;
    return Stack(children: [
      ExcludeSemantics(
        child: Row(spacing: MediaQuery.sizeOf(context).width <= 350 ? 6 : 9, children: [
          for (var i = 0; i < 6; i++)
            Expanded(
              child: AnimatedContainer(
                duration: Duration(milliseconds: calm(context) ? 0 : 150),
                height: 78,
                padding: const EdgeInsets.only(top: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: wrong
                      ? const Color(0xFFFCEBE9)
                      : right
                          ? C.sage
                          : _focus.hasFocus && i == at
                              ? C.white
                              : i < v.length
                                  ? C.lilac
                                  : C.field,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(27),
                    bottom: Radius.circular(11),
                  ),
                  border: Border.all(
                    width: 2,
                    color: wrong
                        ? C.red
                        : _state == _Code.typing && _focus.hasFocus && i == at
                            ? C.violet
                            : const Color(0x00000000),
                  ),
                ),
                child: i < v.length
                    ? MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.15,
                        child: tx(v[i], 29, 700, wrong ? C.red : right ? C.green : C.violet, 0, 1.2),
                      )
                    : _state == _Code.typing && _focus.hasFocus && i == at
                        ? Loop(
                            ms: 1100,
                            builder: (_, t) => Container(
                              width: 2,
                              height: 27,
                              color: t < .5 ? C.violet : const Color(0x00000000),
                            ),
                          )
                        : null,
              ),
            ),
        ]),
      ),
      // The real text box is invisible and lies over the doors.
      Positioned.fill(
        child: Opacity(
          opacity: 0,
          alwaysIncludeSemantics: true,
          child: Semantics(
            label: '6-digit code',
            child: TextField(
              key: const ValueKey('field-code'),
              controller: _c,
              focusNode: _focus,
              readOnly: _state == _Code.checking || right || _spent,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              showCursor: false,
              expands: true,
              maxLines: null,
              enableInteractiveSelection: true,
              inputFormatters: [_CodeFormat(() => _state == _Code.wrong)],
              onChanged: _changed,
              onTap: () => _c.selection = TextSelection.collapsed(offset: _c.text.length),
              decoration: const InputDecoration(border: InputBorder.none),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// Six digits. After a wrong code, the next digit starts a new one.
class _CodeFormat extends TextInputFormatter {
  _CodeFormat(this.startOver);
  final bool Function() startOver;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue now) {
    var t = now.text;
    if (startOver() && t.length > old.text.length && t.startsWith(old.text)) {
      t = t.substring(old.text.length);
    }
    t = t.replaceAll(RegExp(r'\D'), '');
    if (t.length > 6) t = t.substring(0, 6);
    return TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
  }
}

/// For orders made without an account, or with another number.
class FindOrderPage extends StatefulWidget {
  const FindOrderPage({super.key});
  @override
  State<FindOrderPage> createState() => _FindOrderPageState();
}

class _FindOrderPageState extends PageState<FindOrderPage> with Fields, _Typed {
  @override
  List<String> get fieldOrder => const ['no', 'phone'];

  @override
  void submit() {
    keepTyped();
    final no = store.auth['no'] ?? '';
    final ok = check({
      'no': RegExp(r'^\s*(mm)?[\s-]*\d{5}\s*$', caseSensitive: false).hasMatch(no)
          ? null
          : no.trim().isEmpty
              ? 'Enter the order number'
              : 'Order numbers look like MM-20397',
      'phone': phoneOk(store.auth['phone']) ? null : phoneMessage,
    });
    if (ok) wait(() => nav.go('code', ['find']));
  }

  @override
  Widget build(BuildContext context) => DoorPage(
        street: const Street(color: C.sky, items: ['pack', 'slip'], side: ['head', 'mug']),
        children: [
          Intro(
            'Find an order',
            text: rich(['For orders made without an account, or with another number.']),
          ),
          Padding(
            padding: formPad,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              typed(
                'no',
                'Order number',
                FieldKind.number,
                hint: 'It’s in the text we sent you, like MM-20397.',
              ),
              typed('phone', 'Phone number used for the order', FieldKind.phone),
              const SizedBox(height: 4),
              Btn(busy ? 'Looking for it' : 'Find order', busy: busy, onTap: submit),
              const SizedBox(height: 20),
            ]),
          ),
        ],
      );
}
