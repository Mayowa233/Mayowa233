import 'package:flutter/widgets.dart';

/// Colours from the design.
abstract final class C {
  static const violet = Color(0xFF594C99);
  static const ink = Color(0xFF22202B);
  static const mute = Color(0xFF66636F);
  static const soft = Color(0xFF3B3846);
  static const line = Color(0xFFE8E6EE);
  static const field = Color(0xFFF2F1F5);
  static const panel = Color(0xFFF7F6FA);
  static const lilac = Color(0xFFEAE7F5);
  static const sand = Color(0xFFF6EEDF);
  static const sage = Color(0xFFE2F0E8);
  static const sky = Color(0xFFE1EDF6);
  static const blush = Color(0xFFF9E9E5);
  static const star = Color(0xFFC98A12);
  static const green = Color(0xFF1B7044);
  static const red = Color(0xFFB3261E);
  static const amber = Color(0xFF8A5A00);
  static const white = Color(0xFFFFFFFF);
  static const door = Color(0xFF8073BC);
  static const outline = Color(0xFFC9C5D6);
}

/// Text style in the app's font. [w] is any weight from 300 to 900.
TextStyle ts(double size, {int w = 400, Color? c, double ls = 0, double? lh}) => TextStyle(
  fontFamily: 'Figtree',
  fontFamilyFallback: const ['Naira'],
  fontSize: size,
  fontWeight: FontWeight(w),
  color: c ?? C.ink,
  letterSpacing: ls,
  height: lh ?? 1.4,
  leadingDistribution: TextLeadingDistribution.even,
  decoration: TextDecoration.none,
);

/// True when the phone asks for less movement.
bool calm(BuildContext context) => MediaQuery.disableAnimationsOf(context);

const slideCurve = Cubic(.2, .8, .2, 1);
const popCurve = Cubic(.2, 1.3, .4, 1);
