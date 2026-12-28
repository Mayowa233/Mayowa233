/// When a shop opens and closes, as buyers read it.
library;

import 'package:clock/clock.dart';

import '../logic/text.dart';

/// How far the phone's clock is behind the server's. Zero when it's close enough.
Duration clockShift = Duration.zero;

/// What time it really is.
DateTime rightNow() => clock.now().add(clockShift);

const _week = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// at 9 am, tomorrow at 9 am, on Monday at 9 am
String atText(DateTime t) {
  final days = (midnight(t).difference(midnight(rightNow())).inHours / 24).round();
  return switch (days) {
    <= 0 => 'at ${clock12(t)}',
    1 => 'tomorrow at ${clock12(t)}',
    _ => 'on ${_week[t.weekday - 1]} at ${clock12(t)}',
  };
}

/// Sellers who close their shop themselves don't say when it opens again.
String opensText(DateTime? at) => at == null ? 'Closed for now' : 'Opens ${atText(at)}';

/// Mama Bisi opens tomorrow at 9 am
String closedText(String name, DateTime? at) => at == null ? '$name is closed for now' : '$name opens ${atText(at)}';

/// 9:50 am, 9:50 am tomorrow, 9:50 am on Monday
String byText(DateTime t) {
  final day = atText(t).split(' at ');
  return day.length < 2 ? clock12(t) : '${clock12(t)} ${day.first}';
}
