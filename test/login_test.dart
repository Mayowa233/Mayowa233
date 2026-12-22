import 'package:material_ui/material_ui.dart';

import 'robot.dart';

Future<void> signUp(Robot r, String name, String phone, String pw) async {
  await r.fill('name', name);
  await r.fill('phone', phone);
  await r.fill('pw', pw);
  await r.enter();
  await r.sent();
}

Future<void> logIn(Robot r, String phone, String pw) async {
  await r.fill('phone', phone);
  await r.fill('pw', pw);
  await r.enter();
  await r.sent();
}

void main() {
  buyer('signing up, from the first mistake to a working account', (r) async {
    await r.tab('Account');
    await r.tap('Create account');
    await r.tap('Create account');
    r.has(['Enter your full name', 'Enter an 11-digit number', 'Choose a password']);
    await signUp(r, 'Oluwadamilola Ade', '08030000001', 'short');
    expect(r.page, 'signup');
    r.has(['Make it at least 8 characters', 'Oluwadamil.']);
    expect(r.value('phone'), '0803 000 0001');
    for (final w in ['password1', '12345678', 'aaaaaaaa', '08030000001']) {
      await r.fill('pw', w);
      r.has(['easy to guess']);
      await r.enter();
      expect(r.page, 'signup', reason: w);
    }
    await r.fill('pw', 'rice beans');
    r.has(['Good password']);
    bool hidden() => r.t.widget<TextField>(r.field('pw')).obscureText;
    await r.tap('Show password');
    expect(hidden(), isFalse);
    await r.tap('Hide password');
    expect(hidden(), isTrue);
    await r.tap('Create account');
    await r.sent();
    expect(r.page, 'code');
    r.has(['0803 000 0001']);
    // Changing the number keeps everything typed.
    await r.tap('Change number');
    expect(r.page, 'signup');
    expect(r.value('name'), 'Oluwadamilola Ade');
    expect(r.value('pw'), 'rice beans');
    await r.tap('Create account');
    await r.sent();
    await r.code('111111');
    r.has(['not the right code']);
    // The next digit starts again.
    await r.fill('code', '1111114');
    expect(r.value('code'), '4');
    await r.code('48 2a915');
    expect(r.page, 'inside');
    r.has(['Welcome, Oluwadamilola']);
    r.hasNot(['address']);
    await r.tap('Start shopping');
    expect(r.page, 'home');
    await r.tab('Account');
    r.has(['Oluwadamilola Ade']);
    expect(r.store.user!.passwordHash, isNot(contains('rice')));
    await r.tap('Log out');
    r.has(['Create account']);

    // The same number again finds the old account.
    await r.tap('Create account');
    await signUp(r, 'Someone Else', '+2348030000001', 'green table lamp');
    expect(r.page, 'code');
    for (var i = 0; i < 5; i++) {
      await r.code('000000');
    }
    r.has(['Too many wrong codes']);
    expect(r.t.widget<TextField>(r.field('code')).readOnly, isTrue);
    await r.tap('Send a new code');
    expect(r.t.widget<TextField>(r.field('code')).readOnly, isFalse);
    r.has(['ask again']);
    await r.settle(61000);
    r.has(['Call me instead']);
    await r.code('482915');
    expect(r.page, 'exists');
    r.has(['Oluwadamilola']);
    await r.tap('Use a different number');
    expect(r.page, 'signup');
    expect(r.value('phone'), '');

    // Logging in: nothing typed, wrong, then right.
    await r.tap('Log in');
    await r.settle();
    expect(r.pages, ['account', 'login']);
    await r.tap('Log in');
    r.has(['Enter an 11-digit number', 'Enter your password']);
    await logIn(r, '08030000001', 'wrong one here');
    expect(r.page, 'login');
    r.has(['don’t match']);
    await logIn(r, '08030000001', 'rice beans');
    expect(r.page, 'account');
    r.has(['Oluwadamilola Ade']);
  });

  buyer('five wrong passwords lock the password, but a code still works', (r) async {
    r.logIn();
    r.store.logOut();
    await r.tab('Account');
    await r.tap('Log in');
    for (var i = 0; i < 5; i++) {
      await logIn(r, phone, 'nope');
      if (i == 3) r.has(['You have 1 more try.']);
    }
    r.has(['Too many tries']);
    expect(r.enabled('Log in'), isFalse);
    // Even the right password has to wait.
    await logIn(r, phone, password);
    expect(r.page, 'login');
    await r.tap('Text me a code instead');
    expect(r.page, 'code');
    r.has(['If 0803 000 0000 has an account']);
    await r.code('482915');
    expect(r.page, 'account');
    r.has(['Aisha Bello']);
  });

  buyer('resetting a password', (r) async {
    r.logIn();
    r.store.logOut();
    await r.tab('Account');
    await r.tap('Log in');
    await r.fill('phone', phone);
    await r.tap('Forgot password?');
    expect(r.page, 'reset');
    expect(r.value('phone'), '0803 000 0000');
    await r.tap('Send code');
    await r.sent();
    await r.code('482915');
    expect(r.page, 'newpass');
    await r.back();
    expect(r.page, 'reset');
    await r.tap('Send code');
    await r.sent();
    await r.code('482915');
    await r.fill('pw', 'blue kettle 22');
    await r.tap('Save password');
    await r.sent();
    expect(r.page, 'inside');
    r.has(['Password changed']);
    expect(r.store.devices, isEmpty);
    await r.tap('Start shopping');
    await r.tab('Account');
    await r.tap('Log out');
    await r.tap('Log in');
    await logIn(r, phone, password);
    expect(r.page, 'login');
    await logIn(r, phone, 'blue kettle 22');
    expect(r.page, 'account');
  });

  buyer('logging in at checkout fills the form in', (r) async {
    await r.open('cart', 'details');
    await r.tap('Log in to fill this in');
    await logIn(r, '08030000002', 'longenough');
    expect(r.page, 'details');
    r.has(['Aisha Bello', 'Unity Hostel']);
    r.hasNot(['Have an account']);
    await r.tap('Go to payment');
    expect(r.page, 'payment');
    await r.tap('Pay on delivery');
    await r.tap('Place order');
    expect(r.page, 'placed');
    r.hasNot(['Create an account']);
  });

  buyer('signing up at checkout keeps what was typed', (r) async {
    await r.open('cart', 'details');
    await r.fill('name', 'Tobi Ola');
    await r.fill('phone', '08051234567');
    await r.fill('address', 'Block C, room 4');
    await r.tap('Log in to fill this in');
    await r.tap('Create an account');
    await r.settle();
    await signUp(r, 'Tobi Ola', '08051234567', 'small red bus');
    await r.code('482915');
    r.has(['Block C, room 4']);
    await r.tap('Back to checkout');
    expect(r.page, 'details');
    expect(r.value('address'), 'Block C, room 4');
  });

  buyer('after an order, only a password is missing', (r) async {
    r.store.form
      ..name = 'Aisha Bello'
      ..phone = '0803 000 0000'
      ..address = 'Room 12, Unity Hostel'
      ..ready = true;
    r.store.placeOrder();
    await r.open('placed');
    await r.tap('Create an account');
    expect(r.within(find.byType(TextField)), findsOneWidget);
    await r.tap('Change');
    await r.settle();
    expect(r.value('phone'), '0803 000 0000');
    expect(r.value('name'), 'Aisha Bello');
    await r.tap('Log in');
    await r.settle();
    await r.back();
    expect(r.page, 'placed');
    await r.tap('Create an account');
    await r.fill('pw', 'rice beans plantain');
    await r.tap('Create account');
    await r.sent();
    await r.code('482915');
    await r.tap('Back to your order');
    expect(r.page, 'placed');
    r.hasNot(['Save your details']);
    expect(r.store.orders, hasLength(2));
  });

  buyer('the sample text message fills the code in', (r) async {
    r.store.auth.addAll({'name': 'A B', 'phone': '08030000009', 'hash': hashPassword(password)});
    await r.open('account', 'code', ['signup']);
    await r.settle(1900);
    await r.t.tap(r.button('482 915', any: true));
    await r.settle(950);
    await r.settle(700);
    expect(r.page, 'inside');
  });

  buyer('the sample text goes away with the page', (r) async {
    r.store.auth['phone'] = phone;
    await r.open('account', 'code', ['login']);
    await r.settle(1900);
    expect(r.nav.sms.value, isNotNull);
    await r.back();
    await r.settle(300);
    expect(r.nav.sms.value, isNull);
  });

  test('passwords that are easy to guess', () {
    expect(easyToGuess('Aisha Bello 1', name: 'Aisha Bello'), isTrue);
    expect(easyToGuess('0803 000 0000', phone: phone), isTrue);
    expect(easyToGuess('two green mangoes'), isFalse);
  });

  test('the same password looks different for two people', () {
    expect(hashPassword(password), isNot(hashPassword(password)));
    expect(passwordMatches(sampleUser(phone, passwordHash: hashPassword(password)), password), isTrue);
    expect(passwordMatches(sampleUser(phone, passwordHash: hashPassword(password)), 'Rice beans'), isFalse);
  });
}
