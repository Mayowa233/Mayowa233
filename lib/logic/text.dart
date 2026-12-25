/// Small text helpers shared by every screen.
library;

String naira(int n) {
  final s = '$n';
  final b = StringBuffer('₦');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
String uncap(String s) => s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);
String plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : many ?? '${one}s'}';

/// Fola Wears, Kike Home and Tobi Gadgets
String listed(List<String> l) => l.length < 2 ? l.join() : '${l.sublist(0, l.length - 1).join(', ')} and ${l.last}';
String firstName(String? n) => (n ?? '').trim().split(RegExp(r'\s+')).first;

/// Digits only, with 234 turned into a leading 0.
String phoneDigits(String? v) {
  final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
  return d.length == 13 && d.startsWith('234') ? '0${d.substring(3)}' : d;
}

bool phoneOk(String? v) => RegExp(r'^0\d{10}$').hasMatch(phoneDigits(v));

/// 08030000000 becomes 0803 000 0000.
String phoneText(String? v) {
  final d = phoneDigits(v);
  if (d.length < 5) return d;
  final a = d.substring(0, 4);
  final b = d.substring(4, d.length < 7 ? d.length : 7);
  return '$a $b${d.length > 7 ? ' ${d.substring(7)}' : ''}';
}

/// The name on a door plate, shortened to fit.
String plateName(String? n) {
  final f = firstName(n);
  if (f.isEmpty) return 'You';
  return f.length > 11 ? '${f.substring(0, 10)}.' : f;
}

const months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', //
  'October', 'November', 'December',
];

/// A space that never breaks onto a new line.
const nb = '\u00a0';

DateTime midnight(DateTime t) => DateTime(t.year, t.month, t.day);
String dayMonth(DateTime t) => '${t.day}$nb${months[t.month - 1]}';
String clock12(DateTime t) =>
    '${t.hour % 12 == 0 ? 12 : t.hour % 12}${t.minute > 0 ? ':${'${t.minute}'.padLeft(2, '0')}' : ''}$nb${t.hour < 12 ? 'am' : 'pm'}';
String minSec(int seconds) => '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}';
