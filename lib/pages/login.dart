import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../actions.dart';
import '../logic/account.dart';
import '../logic/api.dart';
import '../logic/google.dart';
import '../logic/server.dart';
import '../logic/text.dart';
import '../nav.dart';
import '../data/models.dart' show Side;
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/doors.dart';
import '../widgets/fields.dart';
import '../widgets/icons.dart';
import '../widgets/motion.dart';

/// A page with doors at the top and a form under them.
class DoorPage extends StatelessWidget {
  const DoorPage({super.key, required this.street, required this.children, this.back = true});
  final Street street;
  final List<Widget> children;
  final bool back;

  @override
  Widget build(BuildContext context) => Pg(
        topColor: street.color ?? context.skin.street,
        body: Scroll([
          Stack(children: [
            street,
            if (back) const Positioned(left: 14, top: 8, child: BackBtn(over: true)),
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

/// Where someone who wants to deliver reads what they'd agree to.
class _BikerTerms extends StatelessWidget {
  const _BikerTerms();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Center(child: Lk('Terms for bikers', size: 16, onTap: () => context.nav.go('biker-terms'))),
      );
}

/// What the log in pages share. [role] is shop, ride, or empty for someone who's buying.
mixin _GettingIn<T extends StatefulWidget> on Fields<T> {
  String get role;

  /// They'd rather type an email address than use Google.
  bool byEmail = false;
  bool _asking = false;

  Widget email(String start) => field(
        'email',
        'Email',
        kind: FieldKind.email,
        start: start,
        onChanged: (v) => store.auth['typed'] = v,
      );
  String get typedEmail => store.auth['typed'] ?? store.auth['email'] ?? '';

  /// Once they're in: on to their shop or deliveries, or back to where they were.
  void enter() {
    // They stopped waiting for it, and are looking at something else now.
    if (!authPages.contains(nav.top.name)) return;
    TextInput.finishAutofillContext();
    final side = Side.values.where((s) => s.name == role).firstOrNull;
    side == null ? nav.leave('Welcome, ${firstName(store.who?.name)}') : nav.work(side);
  }

  Future<void> _google() async {
    if (_asking) return;
    setState(() => _asking = true);
    var ok = false;
    await nav.attempt(() async {
      final token = await askGoogle(store.google!);
      if (token == null) return;
      await store.googleIn(token);
      ok = true;
    });
    if (!mounted) return;
    setState(() => _asking = false);
    if (ok) enter();
  }

  /// Google first, then a way to use an email address. The form comes when that's tapped.
  List<Widget> ways(List<Widget> form) {
    final google = store.google != null;
    return [
      if (google)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: GoogleBtn(busy: _asking, onTap: _google),
        ),
      if (google && !byEmail)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: Btn('Use email', style: BtnStyle.soft, onTap: () => setState(() => byEmail = true)),
        )
      else ...[
        if (google)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Row(spacing: 12, children: [
              Expanded(child: ColoredBox(color: context.skin.line, child: const SizedBox(height: 1.5))),
              tx('or', 15, 500, C.mute),
              Expanded(child: ColoredBox(color: context.skin.line, child: const SizedBox(height: 1.5))),
            ]),
          ),
        AutofillGroup(
          child: Padding(
            padding: formPad,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: form),
          ),
        ),
      ],
    ];
  }
}

/// Google's own button: white, with its mark.
class GoogleBtn extends StatelessWidget {
  const GoogleBtn({super.key, required this.onTap, this.busy = false});
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) => Tap(
        onTap: busy ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: rounded(16),
            border: Border.all(color: const Color(0xFF747775), width: 1.2),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, spacing: 12, children: [
            if (busy) const Spinner() else const _G(),
            Flexible(
              child: Text('Continue with Google', style: ts(17, w: 620, c: const Color(0xFF1F1F1F), lh: 1.2)),
            ),
          ]),
        ),
      );
}

class _G extends StatelessWidget {
  const _G();

  static const _parts = [
    (0xFFEA4335, 'M24 9.500c3.540 0 6.710 1.220 9.210 3.600l6.850-6.850C35.900 2.380 30.470 0 24 0 14.620 0 6.510 5.380 2.560 13.220l7.980 6.190C12.430 13.720 17.740 9.500 24 9.500z'),
    (0xFF4285F4, 'M46.980 24.550c0-1.570-.150-3.090-.380-4.550H24v9.020h12.940c-.580 2.960-2.260 5.480-4.780 7.180l7.730 6c4.510-4.180 7.090-10.360 7.090-17.650z'),
    (0xFFFBBC05, 'M10.530 28.590c-.480-1.450-.760-2.990-.760-4.590s.270-3.140.760-4.590l-7.980-6.190C.920 16.460 0 20.120 0 24c0 3.880.920 7.540 2.560 10.780l7.970-6.190z'),
    (0xFF34A853, 'M24 48c6.480 0 11.930-2.130 15.890-5.810l-7.730-6c-2.150 1.450-4.920 2.300-8.160 2.300-6.260 0-11.570-4.220-13.470-9.910l-7.980 6.190C6.510 42.620 14.620 48 24 48z'),
  ];

  @override
  Widget build(BuildContext context) => Drawing(const Size(48, 48), width: 21, (c) {
        for (final (color, d) in _parts) {
          c.drawPath(svgPath(d), Paint()..color = Color(color));
        }
      });
}

class LogInPage extends StatefulWidget {
  const LogInPage(this.role, {super.key});
  final String role;
  @override
  State<LogInPage> createState() => _LogInPageState();
}

class _LogInPageState extends PageState<LogInPage> with Fields, _GettingIn {
  @override
  String get role => widget.role;
  @override
  List<String> get fieldOrder => const ['email', 'pw'];

  @override
  Future<void> submit() async {
    final mail = value('email'), pw = text('pw').text;
    if (!check({
      'email': emailOk(mail) ? null : 'Enter your email address',
      'pw': pw.isEmpty ? 'Enter your password' : null,
    })) {
      return;
    }
    var inside = false;
    final here = nav.staying();
    if (!await attempt(() async => inside = await store.logIn(mail, pw))) return;
    if (inside) return enter();
    if (here()) nav.go('code', ['login', role]);
  }

  void _signUp() => switch (role) {
        'shop' => nav.openSite('/signup', title: 'Open a shop'),
        'ride' => nav.openSite('/drive/join', title: 'Become a biker'),
        _ => nav.swap('signup'),
      };

  @override
  Widget build(BuildContext context) => DoorPage(
        street: switch (role) {
          'shop' => const Street(items: ['mug', 'slip-y3'], side: ['sunglasses', 'hat']),
          'ride' => const Street(items: ['mini-speakers', 'greens'], side: ['backpack', 'orange']),
          _ => const Street(items: ['backpack', 'slip-y3'], side: ['sunglasses', 'orange']),
        },
        children: [
          Intro(switch (role) {
            'shop' => 'Sign in as a seller',
            'ride' => 'Sign in as a biker',
            _ => 'Log in',
          }),
          ...ways([
            email(typedEmail),
            field('pw', 'Password', kind: FieldKind.password),
            Align(
              alignment: Alignment.centerLeft,
              child: Transform.translate(
                offset: const Offset(0, -8),
                child: Lk('Forgot password?', onTap: () => nav.go('forgot', [role])),
              ),
            ),
            Btn(role.isEmpty ? 'Log in' : 'Sign in', busy: busy, onTap: submit),
          ]),
          _ask('Don’t have an account?', 'Sign up', _signUp),
          if (role == 'ride') const _BikerTerms(),
        ],
      );
}

/// For buyers. Sellers and bikers give more details, so they join on the website.
class SignUpPage extends StatefulWidget {
  const SignUpPage(this.role, {super.key});
  final String role;
  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends PageState<SignUpPage> with Fields, _GettingIn {
  @override
  String get role => widget.role;
  @override
  List<String> get fieldOrder => const ['name', 'email', 'pw'];
  @override
  String? get passwordName => value('name');

  @override
  Future<void> submit() async {
    final name = value('name'), mail = value('email'), pw = text('pw').text;
    if (!check({
      'name': name.length > 1 ? null : 'Enter your full name',
      'email': emailOk(mail) ? null : 'Enter your email address',
      'pw': newPasswordError(pw, name: name),
    })) {
      return;
    }
    var inside = false;
    final here = nav.staying();
    if (!await attempt(() async => inside = await store.signUp(name, mail, pw))) return;
    if (inside) return enter();
    if (here()) nav.go('code', ['signup', role]);
  }

  /// A link that flows with the sentence around it.
  WidgetSpan _inText(String what, String page) => WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Tap(onTap: () => nav.go(page), child: tx(what, 14.5, 650, C.link, 0, 1.45)),
      );

  @override
  Widget build(BuildContext context) => DoorPage(
        street: Street(plate: plateName(value('name').isEmpty ? null : value('name'))),
        children: [
          const Intro('Create your account'),
          ...ways([
            field('name', 'Full name', kind: FieldKind.name),
            email(typedEmail),
            field(
              'pw',
              'Choose a password',
              kind: FieldKind.newPassword,
              hint: passwordHint,
              strength: true,
            ),
            const SizedBox(height: 4),
            Btn('Create account', busy: busy, onTap: submit),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: Says(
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
          _ask('Have an account?', 'Log in', () => nav.swap('login', [role])),
        ],
      );
}

class ForgotPage extends StatefulWidget {
  const ForgotPage(this.role, {super.key});
  final String role;
  @override
  State<ForgotPage> createState() => _ForgotPageState();
}

class _ForgotPageState extends PageState<ForgotPage> with Fields {
  @override
  List<String> get fieldOrder => const ['email'];

  @override
  Future<void> submit() async {
    final mail = value('email');
    if (!check({'email': emailOk(mail) ? null : 'Enter your email address'})) return;
    final here = nav.staying();
    if (await attempt(() => store.sendCode(mail)) && here()) nav.go('code', ['forgot', widget.role]);
  }

  @override
  Widget build(BuildContext context) => DoorPage(
        street: const Street(items: ['backpack', 'mini-speakers'], side: ['headphones', 'mug']),
        children: [
          Intro('Forgot your password?', text: rich(['We’ll email you a code to get in.'])),
          Padding(
            padding: formPad,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              field('email', 'Email', kind: FieldKind.email, start: store.auth['typed'] ?? store.who?.email ?? ''),
              const SizedBox(height: 4),
              Btn('Send code', busy: busy, onTap: submit),
              const SizedBox(height: 24),
            ]),
          ),
        ],
      );
}

/// After getting in with a code.
class NewPasswordPage extends StatefulWidget {
  const NewPasswordPage(this.role, {super.key});
  final String role;
  @override
  State<NewPasswordPage> createState() => _NewPasswordPageState();
}

class _NewPasswordPageState extends PageState<NewPasswordPage> with Fields, _GettingIn {
  @override
  String get role => widget.role;
  @override
  List<String> get fieldOrder => const ['pw'];
  @override
  String? get passwordName => store.who?.name;

  @override
  Future<void> submit() async {
    final pw = text('pw').text;
    if (!check({'pw': newPasswordError(pw, name: passwordName)})) return;
    if (!await attempt(() => store.send('password', {'password': pw}))) return;
    enter();
    nav.toast('Password changed');
  }

  @override
  Widget build(BuildContext context) => DoorPage(
        back: false,
        street: const Street(items: ['backpack', 'runner'], side: ['sunglasses', 'greens']),
        children: [
          const Intro('Choose a new password'),
          Padding(
            padding: formPad,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              field('pw', 'New password', kind: FieldKind.newPassword, hint: passwordHint, strength: true),
              const SizedBox(height: 4),
              Btn('Save password', busy: busy, onTap: submit),
              const SizedBox(height: 10),
              Btn('Skip', style: BtnStyle.soft, onTap: enter),
              const SizedBox(height: 20),
            ]),
          ),
        ],
      );
}

/// Logged in, but they don't have a shop yet, or haven't asked to deliver.
class ApplyPage extends StatelessWidget {
  const ApplyPage(this.role, {super.key});
  final String role;

  @override
  Widget build(BuildContext context) {
    final nav = context.nav, shop = role == 'shop', who = context.store.who;
    return DoorPage(
      street: Street(plate: plateName(who?.name), items: const ['mug', 'slip-y3']),
      children: [
        Intro(
          shop ? 'Open your shop' : 'Start delivering',
          text: rich([
            shop
                ? 'Tell us about your shop and add what you sell.'
                : 'Tell us about you and your bike. We check every biker before they start.',
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Btn(shop ? 'Open a shop' : 'Apply', onTap: () => nav.openSite(shop ? '/signup' : '/drive/apply')),
        ),
        _ask('Not ${firstName(who?.name)}?', 'Use another account', () async {
          final here = nav.staying();
          await context.store.logOut();
          if (here()) nav.swap('login', [role]);
        }),
        if (!shop) const _BikerTerms(),
      ],
    );
  }
}

enum _Code { typing, checking, wrong, right }

/// Six little doors to type the emailed code into. [why] is signup, login or forgot.
class CodePage extends StatefulWidget {
  const CodePage(this.why, {super.key, this.role = ''});
  final String why, role;
  @override
  State<CodePage> createState() => _CodePageState();
}

class _CodePageState extends PageState<CodePage> with Fields, _GettingIn {
  final _c = TextEditingController();
  final _focus = FocusNode();
  DateTime? _askAgain;
  _Code _state = _Code.typing;
  String _said = '';

  @override
  String get role => widget.role;
  @override
  List<String> get fieldOrder => const [];
  @override
  void submit() {}

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_askAgain != null) return;
    _askAgain = store.now().add(const Duration(seconds: 60));
    _focus.addListener(() => setState(() {}));
    after(300, _focus.requestFocus);
    every(1000, () => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _changed(String v) async {
    setState(() => _state = _Code.typing);
    if (v.length < 6) return;
    setState(() => _state = _Code.checking);
    try {
      await store.useCode(v, newAccount: widget.why == 'signup');
    } on Problem catch (p) {
      if (!mounted) return;
      setState(() {
        _state = _Code.wrong;
        _said = p.fields['code'] ?? p.message;
      });
      return _focus.requestFocus();
    }
    if (!mounted) return;
    setState(() => _state = _Code.right);
    after(500, () => widget.why == 'forgot' ? nav.swap('newpass', [role]) : enter());
  }

  Future<void> _resend() async {
    _c.clear();
    setState(() {
      _state = _Code.typing;
      _askAgain = store.now().add(const Duration(seconds: 60));
    });
    await nav.attempt(() => store.newCode(again: widget.why == 'signup'), done: 'New code sent');
    if (mounted) _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final wait = _askAgain!.difference(store.now()).inSeconds;
    return Pg(
      top: const Bar(''),
      body: Scroll([
        Intro(
          'Enter the code',
          top: 4,
          text: rich(['We emailed a 6-digit code to ', B(store.auth['email'] ?? ''), '.']),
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
                _Code.wrong => tx(_said, 15.5, 550, C.red),
                _Code.right => tx('That’s it', 15.5, 650, C.green),
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: wait > 0
              ? tx('No email yet? Check your spam folder. You can get a new code in ${minSec(wait)}.', 15.5, 400, C.mute, 0, 1.45)
              : Btn('Send a new code', style: BtnStyle.soft, onTap: _resend),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
            const Ic('shield', size: 22, color: C.link),
            Expanded(child: small('Never tell anyone this code. We won’t ask you for it.', size: 15)),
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
                      ? context.skin.bad
                      : right
                          ? context.skin.good
                          : _focus.hasFocus && i == at
                              ? context.skin.card
                              : i < v.length
                                  ? context.skin.chosen
                                  : context.skin.field,
                  borderRadius: rounded(16),
                  border: Border.all(
                    width: 2,
                    color: wrong
                        ? context.skin.tint(C.red)
                        : _state == _Code.typing && _focus.hasFocus && i == at
                            ? context.skin.link
                            : const Color(0x00000000),
                  ),
                ),
                child: i < v.length
                    ? MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.15,
                        child: tx(v[i], 29, 700, wrong ? C.red : right ? C.green : C.link, 0, 1.2),
                      )
                    : _state == _Code.typing && _focus.hasFocus && i == at
                        ? Loop(
                            ms: 1100,
                            builder: (_, t) => Container(
                              width: 2,
                              height: 27,
                              color: t < .5 ? context.skin.link : const Color(0x00000000),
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
              readOnly: _state == _Code.checking || right,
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

