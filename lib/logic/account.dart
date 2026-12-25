import 'dart:math';

import '../data/models.dart';
import 'cart.dart';
import 'store.dart';
import 'text.dart';

const passwordHint = 'At least 8 characters. A few words together are easy to remember.';
const phoneMessage = 'Enter an 11-digit number, like 0803 000 0000';
const easyMessage = 'This one is easy to guess. Try a few words together.';

bool emailOk(String v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(v.trim());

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

/// Places a buyer has things brought to. They're only on this phone.
extension AddressLogic on Store {
  Address? get mainAddress => addresses.where((a) => a.main).firstOrNull ?? addresses.firstOrNull;

  /// Fills checkout in with this address.
  void useAddress(Address a) {
    form
      ..address = a.address
      ..landmark = a.landmark
      ..addressId = a.id
      ..name = a.who.isEmpty ? who?.name ?? form.name : a.who
      ..phone = a.phone.isEmpty ? phoneText(who?.phone ?? form.phone) : a.phone
      ..ready = true;
    if (form.name.isEmpty || !phoneOk(form.phone)) form.ready = false;
    changed();
  }

  /// Keeps checkout in step after addresses change.
  void syncAddresses() {
    final m = mainAddress;
    if (m == null) {
      form
        ..address = ''
        ..landmark = ''
        ..ready = false;
    } else {
      m.main = true;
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
