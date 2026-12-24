import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../data/models.dart';
import 'cart.dart';
import 'store.dart';
import 'text.dart';

/// The code in the sample text message. A real one will come from the server.
const sampleCode = '482915';
const sampleAddress = 'Room 12, Unity Hostel';
const sampleLandmark = 'Opposite the water tank';

User sampleUser(String phone, {String passwordHash = ''}) => User(
  name: 'Aisha Bello',
  phone: phone,
  passwordHash: passwordHash,
  address: sampleAddress,
  landmark: sampleLandmark,
  sample: true,
);

/// Passwords are never kept as typed, only as a salted hash.
String hashPassword(String pw, [String? salt]) {
  final s =
      salt ?? base64Url.encode([for (var i = 0, r = Random.secure(); i < 12; i++) r.nextInt(256)]);
  var d = utf8.encode('$s:$pw') as List<int>;
  for (var i = 0; i < 2000; i++) {
    d = sha256.convert(d).bytes;
  }
  return '$s:${base64Url.encode(d)}';
}

bool passwordMatches(User u, String pw) =>
    u.passwordHash.isNotEmpty &&
    hashPassword(pw, u.passwordHash.split(':').first) == u.passwordHash;

const passwordHint = 'At least 8 characters. A few words together are easy to remember.';
const phoneMessage = 'Enter an 11-digit number, like 0803 000 0000';
const easyMessage = 'This one is easy to guess. Try a few words together.';

bool easyToGuess(String v, {String? phone, String? name}) {
  final l = v.toLowerCase().replaceAll(RegExp(r'\s'), '');
  final n = (name ?? '').toLowerCase().replaceAll(RegExp(r'\s'), '');
  return RegExp(r'^(.)\1+$').hasMatch(l) ||
      RegExp('password|qwerty|malete').hasMatch(l) ||
      '01234567890123456789'.contains(l) ||
      '98765432109876543210'.contains(l) ||
      l == phoneDigits(phone) ||
      n.isNotEmpty && l.replaceFirst(RegExp(r'\d+$'), '') == n;
}

String? newPasswordError(String v, {String? phone, String? name}) => v.isEmpty
    ? 'Choose a password'
    : v.length < 8
    ? 'Make it at least 8 characters'
    : easyToGuess(v, phone: phone, name: name)
    ? easyMessage
    : null;

enum LogIn { ok, wrong, locked }

extension AccountLogic on Store {
  String get authPhone => phoneDigits(auth['phone']);
  User? get authUser => known[authPhone];

  int get lockSeconds {
    final l = lockedUntil;
    if (l == null) return 0;
    return max(0, (l.difference(now()).inMilliseconds / 1000).ceil());
  }

  LogIn logIn(String password) {
    if (lockSeconds > 0) return LogIn.locked;
    final u = authUser;
    // Until there is a server, any new number with a long password opens the sample account.
    if (u != null ? passwordMatches(u, password) : password.length > 7) {
      enter(u ?? (known[authPhone] = sampleUser(authPhone, passwordHash: hashPassword(password))));
      return LogIn.ok;
    }
    wrongPasswords++;
    if (wrongPasswords > 4) {
      wrongPasswords = 0;
      lockedUntil = now().add(const Duration(minutes: 15));
      changed();
      return LogIn.locked;
    }
    keep();
    return LogIn.wrong;
  }

  int get triesLeft => 5 - wrongPasswords;

  /// Logs [u] in and brings along what was saved, typed or ordered as a guest.
  void enter(User u) {
    user = u;
    known[u.phone] = u;
    if (u.sample) {
      const had = ['cush', 'pad', 'mini', 'runner', 'head'];
      saved = {...saved.where((i) => !had.contains(i)), ...had};
      following = {'fola', 'campus', ...following};
    }
    for (final o in mine) {
      if (o.owner.isEmpty && phoneDigits(o.contact?.phone) == u.phone) o.owner = u.phone;
    }
    for (final o in ownFood) {
      if (o.owner.isEmpty && phoneDigits(o.contact.phone) == u.phone) o.owner = u.phone;
    }
    lockedUntil = null;
    wrongPasswords = 0;
    if (form.name.isEmpty) {
      form.name = u.name;
      form.phone = phoneText(u.phone);
      if (u.address.isNotEmpty) {
        form.address = u.address;
        form.landmark = u.landmark;
      }
      form.ready = u.address.isNotEmpty;
    }
    auth.clear();
    if (addresses.isNotEmpty && form.address.isEmpty) syncAddresses();
    changed();
  }

  void signUp(String passwordHash) => enter(
    User(
      name: auth['name']!.trim(),
      phone: authPhone,
      passwordHash: passwordHash,
      address: form.address,
      landmark: form.landmark,
    ),
  );

  void logOut() {
    user = null;
    form = CheckoutForm();
    changed();
  }

  void setPassword(User u, String pw) {
    u.passwordHash = hashPassword(pw);
    devices = [];
    changed();
  }

  void changePhone(String phone) {
    final u = user!, old = u.phone;
    known.remove(old);
    for (final o in mine) {
      if (o.owner == old) o.owner = phone;
    }
    for (final o in ownFood) {
      if (o.owner == old) o.owner = phone;
    }
    if (phoneDigits(form.phone) == old) form.phone = phoneText(phone);
    u.phone = phone;
    known[phone] = u;
    changed();
  }

  void deleteAccount() {
    final u = user!;
    known.remove(u.phone);
    mine.removeWhere((o) => o.owner == u.phone);
    ownFood.removeWhere((o) => o.owner == u.phone);
    user = null;
    form = CheckoutForm();
    auth.clear();
    saved = {};
    following = {};
    ownChats = [];
    changed();
  }

  // ---- addresses ----

  List<Address> get addresses {
    final u = user;
    if (u == null) return [];
    return u.addresses ??= u.sample
        ? [
            Address(id: 1, label: 'Hostel', address: u.address, landmark: u.landmark, main: true),
            Address(
              id: 2,
              label: 'Shop',
              address: 'Bello Provisions, main market road',
              landmark: 'Beside the pharmacy',
              who: 'Mrs Bello',
              phone: '0803 111 1111',
            ),
          ]
        : u.address.isNotEmpty
        ? [Address(id: 1, label: 'Home', address: u.address, landmark: u.landmark, main: true)]
        : [];
  }

  Address? get mainAddress => addresses.where((a) => a.main).firstOrNull ?? addresses.firstOrNull;

  /// Fills checkout in with this address.
  void useAddress(Address a) {
    form
      ..address = a.address
      ..landmark = a.landmark
      ..addressId = a.id
      ..name = a.who.isEmpty ? user!.name : a.who
      ..phone = a.phone.isEmpty ? phoneText(user!.phone) : a.phone
      ..ready = true;
    changed();
  }

  /// Keeps the profile and checkout in step after addresses change.
  void syncAddresses() {
    final m = mainAddress;
    if (m == null) {
      user!
        ..address = ''
        ..landmark = '';
      form
        ..address = ''
        ..landmark = ''
        ..ready = false;
    } else {
      m.main = true;
      user!
        ..address = m.address
        ..landmark = m.landmark;
      if (live.isEmpty || form.address.isEmpty || !addresses.any((a) => a.id == form.addressId)) {
        useAddress(m);
      }
    }
    changed();
  }

  void setMain(Address a) {
    for (final x in addresses) {
      x.main = x == a;
    }
    syncAddresses();
    if (live.isEmpty || form.addressId != null) useAddress(a);
  }

  /// Returns a function that puts it back.
  void Function() deleteAddress(Address a) {
    final l = addresses, i = l.indexOf(a), wasMain = a.main;
    l.removeAt(i);
    a.main = false;
    if (form.addressId == a.id) form.addressId = null;
    syncAddresses();
    return () {
      if (wasMain) {
        for (final x in l) {
          x.main = false;
        }
        a.main = true;
      }
      l.insert(min(i, l.length), a);
      syncAddresses();
    };
  }
}
